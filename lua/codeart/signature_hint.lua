-- End-of-line (optional inline) virtual-text hint for the active LSP parameter.
--
-- blink.cmp's signature help covers the floating window; this module restores
-- the current-parameter hint that lsp_signature.nvim used to provide. It works
-- even when blink.cmp is disabled.

local M = {}

local NS = vim.api.nvim_create_namespace("CodeArtSignatureHint")
local HL = "CodeArtSignatureHint"
local DEFAULT_HL = "LspSignatureActiveParameter"
local FALLBACK_HL = "Comment"
local DEBOUNCE_MS = 80
local LOOKBACK_LINES = 30

local config = {
  enabled = true,
  prefix = "",
  inline = false,
  hl = DEFAULT_HL,
}

local timers = {} ---@type table<integer, uv.uv_timer_t>
local pending = {} ---@type table<integer, { client: vim.lsp.Client, id: integer }[]>
local generation = {} ---@type table<integer, integer>
local attached = {} ---@type table<integer, boolean>

local function buf_valid(bufnr)
  return type(bufnr) == "number" and vim.api.nvim_buf_is_valid(bufnr)
end

---Slice `text` by LSP offsets (UTF-16 code units, 0-based). Fall back to bytes.
---@param text string
---@param start_off integer
---@param end_off integer
---@return string
local function slice_label(text, start_off, end_off)
  start_off = start_off or 0
  end_off = end_off or 0
  if end_off < start_off then
    start_off, end_off = end_off, start_off
  end
  local ok_s, start_b = pcall(vim.str_byteindex, text, "utf-16", start_off)
  local ok_e, end_b = pcall(vim.str_byteindex, text, "utf-16", end_off)
  if ok_s and ok_e and type(start_b) == "number" and type(end_b) == "number" then
    return text:sub(start_b + 1, end_b)
  end
  return text:sub(start_off + 1, end_off)
end

---Return the active parameter's label, or nil.
---Signature-level `activeParameter` wins over the help-level value.
---@param help table|nil
---@return string|nil
function M.active_parameter_label(help)
  if type(help) ~= "table" or type(help.signatures) ~= "table" then
    return nil
  end
  local sig_index = (help.activeSignature or 0) + 1
  local sig = help.signatures[sig_index] or help.signatures[1]
  if type(sig) ~= "table" or type(sig.parameters) ~= "table" then
    return nil
  end
  local param_index = (sig.activeParameter or help.activeParameter or 0) + 1
  local param = sig.parameters[param_index]
  if type(param) ~= "table" then
    return nil
  end
  local label = param.label
  if type(label) == "string" then
    if label == "" then
      return nil
    end
    return label
  end
  if type(label) == "table" and type(sig.label) == "string" then
    local text = slice_label(sig.label, label[1], label[2])
    if text == "" then
      return nil
    end
    return text
  end
  return nil
end

---Whether `text` (everything before the cursor) looks like an argument list
---or ends on a trigger/retrigger character.
---@param text string
---@param trigger_chars table<string, boolean>|nil
---@return boolean
function M.should_request(text, trigger_chars)
  text = text or ""
  local depth = 0
  local i, n = 1, #text
  local quote ---@type string|nil
  while i <= n do
    local c = text:sub(i, i)
    if quote then
      if c == "\\" and i < n then
        i = i + 2
      elseif c == quote then
        quote = nil
        i = i + 1
      else
        i = i + 1
      end
    elseif c == "'" or c == '"' or c == "`" then
      quote = c
      i = i + 1
    elseif c == "(" then
      depth = depth + 1
      i = i + 1
    elseif c == ")" then
      if depth > 0 then
        depth = depth - 1
      end
      i = i + 1
    else
      i = i + 1
    end
  end
  if depth > 0 then
    return true
  end
  if trigger_chars and trigger_chars[text:sub(-1)] then
    return true
  end
  return false
end

---@param bufnr integer
---@return table<string, boolean>
local function trigger_chars_for(bufnr)
  local chars = { ["("] = true, [","] = true }
  for _, client in
    ipairs(vim.lsp.get_clients({
      bufnr = bufnr,
      method = "textDocument/signatureHelp",
    }))
  do
    local prov = client.server_capabilities and client.server_capabilities.signatureHelpProvider
    if type(prov) == "table" then
      for _, list in ipairs({ prov.triggerCharacters, prov.retriggerCharacters }) do
        if type(list) == "table" then
          for _, ch in ipairs(list) do
            if type(ch) == "string" and ch ~= "" then
              chars[ch] = true
            end
          end
        end
      end
    end
  end
  return chars
end

---@param bufnr integer
---@return string
local function text_before_cursor(bufnr)
  local win = vim.fn.bufwinid(bufnr)
  local pos
  if win ~= -1 then
    pos = vim.api.nvim_win_get_cursor(win)
  else
    pos = vim.api.nvim_win_get_cursor(0)
  end
  local row, col = pos[1], pos[2]
  local start = math.max(0, row - LOOKBACK_LINES)
  local lines = vim.api.nvim_buf_get_lines(bufnr, start, row, false)
  if #lines == 0 then
    return ""
  end
  -- col is a byte index into the current line.
  lines[#lines] = lines[#lines]:sub(1, col)
  return table.concat(lines, "\n")
end

local function define_hl()
  local link = config.hl or DEFAULT_HL
  if vim.fn.hlexists(link) == 0 then
    link = FALLBACK_HL
  end
  vim.api.nvim_set_hl(0, HL, { default = true, link = link })
end

---@param bufnr integer
function M.clear(bufnr)
  if not buf_valid(bufnr) then
    return
  end
  vim.api.nvim_buf_clear_namespace(bufnr, NS, 0, -1)
end

---Place (or replace) the hint on the current line.
---@param bufnr integer
---@param text string
function M.set_hint(bufnr, text)
  if not buf_valid(bufnr) or type(text) ~= "string" or text == "" then
    return
  end
  M.clear(bufnr)
  local win = vim.fn.bufwinid(bufnr)
  local pos
  if win ~= -1 then
    pos = vim.api.nvim_win_get_cursor(win)
  else
    pos = vim.api.nvim_win_get_cursor(0)
  end
  local row, col = pos[1] - 1, pos[2]
  local prefix = config.prefix or ""
  local virt = { { prefix .. text, HL } }
  local opts = {
    virt_text = virt,
    virt_text_pos = config.inline and "inline" or "eol",
    hl_mode = "combine",
  }
  -- inline extmarks must be on a valid column; eol can sit at column 0.
  if not config.inline then
    col = 0
  end
  pcall(vim.api.nvim_buf_set_extmark, bufnr, NS, row, col, opts)
end

---Return the current hint text in `bufnr`, or nil. Exported for tests.
---@param bufnr integer
---@return string|nil
function M.hint_text(bufnr)
  if not buf_valid(bufnr) then
    return nil
  end
  local marks = vim.api.nvim_buf_get_extmarks(bufnr, NS, 0, -1, { details = true })
  if #marks == 0 then
    return nil
  end
  local virt = marks[1][4] and marks[1][4].virt_text
  if type(virt) ~= "table" or type(virt[1]) ~= "table" then
    return nil
  end
  return virt[1][1]
end

---Apply a SignatureHelp result, ignoring stale ticks. Returns true if shown.
---@param bufnr integer
---@param help table|nil
---@param tick integer|nil
---@return boolean
function M.apply(bufnr, help, tick)
  if not buf_valid(bufnr) then
    return false
  end
  if tick and vim.api.nvim_buf_get_changedtick(bufnr) ~= tick then
    return false
  end
  local label = M.active_parameter_label(help)
  if not label then
    M.clear(bufnr)
    return false
  end
  M.set_hint(bufnr, label)
  return true
end

---@param bufnr integer
local function cancel_requests(bufnr)
  local list = pending[bufnr]
  pending[bufnr] = nil
  if not list then
    return
  end
  for _, item in ipairs(list) do
    pcall(function()
      item.client:cancel_request(item.id)
    end)
  end
end

---@param bufnr integer
local function stop_timer(bufnr)
  local timer = timers[bufnr]
  if timer then
    timer:stop()
    timer:close()
    timers[bufnr] = nil
  end
end

---@param bufnr integer
function M.request(bufnr)
  if not buf_valid(bufnr) then
    return
  end
  if vim.fn.mode() ~= "i" then
    cancel_requests(bufnr)
    M.clear(bufnr)
    return
  end
  if not M.should_request(text_before_cursor(bufnr), trigger_chars_for(bufnr)) then
    cancel_requests(bufnr)
    M.clear(bufnr)
    return
  end

  local clients = vim.lsp.get_clients({
    bufnr = bufnr,
    method = "textDocument/signatureHelp",
  })
  if #clients == 0 then
    cancel_requests(bufnr)
    M.clear(bufnr)
    return
  end

  cancel_requests(bufnr)
  local tick = vim.api.nvim_buf_get_changedtick(bufnr)
  local gen = (generation[bufnr] or 0) + 1
  generation[bufnr] = gen

  local ids = {}
  local remaining = #clients
  local chosen ---@type table|nil

  local function finish()
    if generation[bufnr] ~= gen then
      return
    end
    pending[bufnr] = nil
    if chosen then
      M.apply(bufnr, chosen, tick)
    else
      M.clear(bufnr)
    end
  end

  for _, client in ipairs(clients) do
    local params
    local ok_params, result = pcall(vim.lsp.util.make_position_params, 0, client.offset_encoding)
    if ok_params then
      params = result
    else
      remaining = remaining - 1
    end
    if params then
      local ok, req_id = client:request("textDocument/signatureHelp", params, function(err, res)
        remaining = remaining - 1
        if generation[bufnr] ~= gen or not buf_valid(bufnr) then
          return
        end
        if vim.api.nvim_buf_get_changedtick(bufnr) ~= tick then
          return
        end
        if not err and type(res) == "table" and type(res.signatures) == "table" and #res.signatures > 0 then
          if not chosen then
            chosen = res
          end
        end
        if remaining <= 0 then
          finish()
        end
      end, bufnr)
      if ok and req_id then
        ids[#ids + 1] = { client = client, id = req_id }
      else
        remaining = remaining - 1
      end
    end
  end

  pending[bufnr] = ids
  if remaining <= 0 then
    finish()
  end
end

---@param bufnr integer
function M.schedule(bufnr)
  if not buf_valid(bufnr) then
    return
  end
  local timer = timers[bufnr]
  if not timer then
    timer = vim.uv.new_timer()
    timers[bufnr] = timer
  end
  timer:stop()
  timer:start(
    DEBOUNCE_MS,
    0,
    vim.schedule_wrap(function()
      M.request(bufnr)
    end)
  )
end

local function attach(bufnr)
  if attached[bufnr] then
    return
  end
  attached[bufnr] = true
  local group = vim.api.nvim_create_augroup("CodeArtSignatureHint", { clear = false })
  vim.api.nvim_create_autocmd({ "TextChangedI", "CursorMovedI" }, {
    group = group,
    buffer = bufnr,
    callback = function()
      M.schedule(bufnr)
    end,
  })
  vim.api.nvim_create_autocmd({ "InsertLeave", "BufLeave" }, {
    group = group,
    buffer = bufnr,
    callback = function()
      stop_timer(bufnr)
      cancel_requests(bufnr)
      M.clear(bufnr)
    end,
  })
  vim.api.nvim_create_autocmd("BufWipeout", {
    group = group,
    buffer = bufnr,
    callback = function()
      stop_timer(bufnr)
      cancel_requests(bufnr)
      attached[bufnr] = nil
      generation[bufnr] = nil
    end,
  })
end

---@param opts table|nil
function M.setup(opts)
  if type(opts) == "table" then
    if opts.enabled == false then
      return
    end
    if opts.prefix ~= nil then
      config.prefix = opts.prefix
    end
    if opts.inline ~= nil then
      config.inline = opts.inline and true or false
    end
    if type(opts.hl) == "string" and opts.hl ~= "" then
      config.hl = opts.hl
    end
  end

  define_hl()
  local group = vim.api.nvim_create_augroup("CodeArtSignatureHint", { clear = true })
  attached = {}
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = define_hl,
  })
  vim.api.nvim_create_autocmd("LspAttach", {
    group = group,
    callback = function(args)
      local client = vim.lsp.get_client_by_id(args.data.client_id)
      if not client then
        return
      end
      local ok, supported = pcall(function()
        return client:supports_method("textDocument/signatureHelp", { bufnr = args.buf })
      end)
      if not ok then
        supported = client.server_capabilities and client.server_capabilities.signatureHelpProvider ~= nil
      end
      if not supported then
        return
      end
      attach(args.buf)
    end,
  })
end

-- Exported for tests.
M.namespace = NS
M.config = config
M.attach = attach

return M
