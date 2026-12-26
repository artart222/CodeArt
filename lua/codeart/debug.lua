-- Debugging extras on top of nvim-dap (docs/debugging.md):
--   * .vscode/launch.json: found in the working directory or the nearest
--     folder above the buffer, VS Code debugger types mapped to CodeArt's
--     adapters, and only the configurations for the buffer's language.
--   * Persistent breakpoints, saved per file in the state folder.
--   * The debug UI (nvim-dap-ui, or nvim-dap-view with config.debug.ui) opens
--     when a session starts.
-- Options: config.debug in user/settings.lua.
local M = {}

local function opts()
  local ok, settings = pcall(require, "codeart.settings")
  local o = ok and settings.config and settings.config.debug
  return type(o) == "table" and o or {}
end

---@param key string
local function option(key)
  local v = opts()[key]
  if v == nil then
    return require("codeart.schema_v3").defaults_v2().config.debug[key]
  end
  return v
end

------------------------------------------------------------------------------
-- The debug UI: nvim-dap-ui (the default) or nvim-dap-view (config.debug.ui)
------------------------------------------------------------------------------

-- The values of config.debug.ui and the plugin each one loads.
M.uis = { "dap-ui", "dap-view" }
M.ui_plugins = { ["dap-ui"] = "rcarriga/nvim-dap-ui", ["dap-view"] = "igorlfs/nvim-dap-view" }

---The debug UI in use. An unknown value (reported by :checkhealth codeart)
---means the default, nvim-dap-ui.
---@return "dap-ui"|"dap-view"
function M.ui()
  local ui = option("ui")
  return vim.tbl_contains(M.uis, ui) and ui or "dap-ui"
end

---Open the debug UI.
function M.open_ui()
  if M.ui() == "dap-view" then
    local ok, dapview = pcall(require, "dap-view")
    if ok then
      dapview.open()
    end
    return
  end
  local ok, dapui = pcall(require, "dapui")
  if ok then
    dapui.open()
  end
end

------------------------------------------------------------------------------
-- launch.json
------------------------------------------------------------------------------

-- VS Code debugger types and the CodeArt adapter that runs them. An alias is
-- only added when no adapter of that name exists (install cpptools and set
-- up `cppdbg` yourself and yours is used).
M.type_aliases = {
  lldb = "codelldb", -- CodeLLDB
  cppdbg = "codelldb", -- Microsoft C/C++ (gdb/lldb)
  cppvsdbg = "codelldb", -- Microsoft C/C++ (Visual Studio debugger)
  debugpy = "python",
  go = "delve",
  PowerShell = "ps1",
  ["lua-local"] = "local-lua",
  rdbg = "ruby",
  msedge = "pwa-chrome",
  ["pwa-msedge"] = "pwa-chrome",
  dotnet = "coreclr",
}

local c_family = { "c", "cpp", "objc", "objcpp", "rust", "zig", "swift" }
local js = { "javascript", "typescript", "javascriptreact", "typescriptreact" }
local browser = vim.list_extend(vim.deepcopy(js), { "vue", "svelte", "html" })

-- Adapter (or VS Code type) → filetypes it debugs. Types not listed here
-- debug the filetype of the same name.
M.type_to_filetypes = {
  codelldb = c_family,
  lldb = c_family,
  ["lldb-dap"] = c_family,
  cppdbg = { "c", "cpp", "objc", "objcpp", "rust" },
  cppvsdbg = { "c", "cpp", "rust" },
  gdb = { "c", "cpp", "rust", "zig" },
  python = { "python" },
  debugpy = { "python" },
  delve = { "go" },
  go = { "go" },
  coreclr = { "cs", "fsharp", "razor" },
  netcoredbg = { "cs", "fsharp", "razor" },
  dotnet = { "cs", "fsharp", "razor" },
  ["pwa-node"] = js,
  node = js,
  ["pwa-chrome"] = browser,
  chrome = browser,
  msedge = browser,
  ["pwa-msedge"] = browser,
  ps1 = { "ps1" },
  PowerShell = { "ps1" },
  ["local-lua"] = { "lua" },
  ["lua-local"] = { "lua" },
  ruby = { "ruby", "eruby" },
  rdbg = { "ruby", "eruby" },
  bashdb = { "sh", "bash" },
  mix_task = { "elixir", "eelixir", "heex" },
  java = { "java" },
  kotlin = { "kotlin" },
  php = { "php", "blade" },
  dart = { "dart" },
}

---The .vscode/launch.json for `bufnr`: the working directory's, or the one
---in the nearest folder above the buffer's file.
---@param bufnr? integer
---@return string? path, string? root the folder that holds .vscode
function M.find_launch_json(bufnr)
  local function at(dir)
    local p = vim.fs.joinpath(dir, ".vscode", "launch.json")
    if vim.uv.fs_stat(p) then
      return p, dir
    end
  end
  local cwd = vim.fn.getcwd()
  local p, root = at(cwd)
  if p then
    return p, root
  end
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local name = vim.api.nvim_buf_is_valid(bufnr) and vim.api.nvim_buf_get_name(bufnr) or ""
  if name == "" or name:find("^%a[%w+.-]*://") then
    return nil
  end
  for dir in vim.fs.parents(vim.fs.normalize(vim.fn.fnamemodify(name, ":p"))) do
    p, root = at(dir)
    if p then
      return p, root
    end
  end
end

---Replace ${workspaceFolder} (and its basename) in every string of `t`, in
---place: a launch.json above the working directory is resolved against the
---folder it is in, like VS Code does.
local function set_workspace(t, root, seen)
  seen = seen or {}
  if seen[t] then
    return
  end
  seen[t] = true
  local base = vim.fs.basename(root)
  for k, v in pairs(t) do
    if type(v) == "string" then
      t[k] = v:gsub("%${workspaceFolder}", function()
        return root
      end):gsub("%${workspaceFolderBasename}", function()
        return base
      end)
    elseif type(v) == "table" then
      set_workspace(v, root, seen)
    end
  end
end

---Does configuration type `t` debug filetype `ft`?
---@param t string
---@param ft string
function M.type_matches(t, ft)
  local fts = M.type_to_filetypes[t]
  if not fts then
    local alias = M.type_aliases[t]
    fts = alias and M.type_to_filetypes[alias] or { t }
  end
  return vim.tbl_contains(fts, ft)
end

---The launch.json configurations for `bufnr` (the dap.launch.json provider).
---@param bufnr? integer
---@return table[]
function M.launch_configs(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local path, root = M.find_launch_json(bufnr)
  if not path then
    return {}
  end
  local ok, configs = pcall(require("dap.ext.vscode").getconfigs, path)
  if not ok then
    vim.notify_once(string.format("Can't read %s:\n%s", path, configs), vim.log.levels.WARN, { title = "CodeArt" })
    return {}
  end
  if root ~= vim.fn.getcwd() then
    for _, c in ipairs(configs) do
      set_workspace(c, root)
    end
  end
  if option("filter_launch_json") and vim.api.nvim_buf_is_valid(bufnr) then
    local ft = vim.b[bufnr]["dap-srcft"] or vim.bo[bufnr].filetype
    local mine = vim.tbl_filter(function(c)
      return type(c.type) == "string" and M.type_matches(c.type, ft)
    end, configs)
    -- None for this filetype (a README, a JSON file, ...): offer them all.
    if #mine > 0 then
      return mine
    end
  end
  return configs
end

---Settings of a Microsoft C/C++ (cppdbg) configuration in codelldb's names.
local function from_cppdbg(config)
  if type(config.environment) == "table" and config.env == nil then
    local env = {}
    for _, e in ipairs(config.environment) do
      if type(e) == "table" and e.name then
        env[e.name] = e.value
      end
    end
    config.env = env
  end
  if config.stopAtEntry ~= nil and config.stopOnEntry == nil then
    config.stopOnEntry = config.stopAtEntry
  end
  return config
end

---Add the VS Code type aliases that are missing to `dap.adapters`.
---Each one looks the real adapter up when a session starts, so adapters
---set up later (by a language server, for example) are found too.
---@param dap table nvim-dap
function M.add_aliases(dap)
  for alias, name in pairs(M.type_aliases) do
    if dap.adapters[alias] == nil then
      dap.adapters[alias] = function(cb, config)
        local a = dap.adapters[name]
        if a == nil then
          vim.notify(
            string.format(
              "No debug adapter for `%s` launch configurations: `%s` is not set up. Turn on the language pack (:CodeArtLanguages).",
              alias,
              name
            ),
            vim.log.levels.WARN,
            { title = "CodeArt" }
          )
          return
        end
        if config.type == alias then
          config.type = name
        end
        if alias == "cppdbg" or alias == "cppvsdbg" then
          from_cppdbg(config)
        end
        if type(a) == "function" then
          a(cb, config)
        else
          cb(a)
        end
      end
    end
  end
  local vscode = require("dap.ext.vscode")
  for t, fts in pairs(M.type_to_filetypes) do
    if vscode.type_to_filetypes[t] == nil then
      vscode.type_to_filetypes[t] = fts
    end
  end
end

------------------------------------------------------------------------------
-- Persistent breakpoints
------------------------------------------------------------------------------

local store ---@type table<string, table[]>|nil

function M.store_path()
  return vim.fs.joinpath(vim.fn.stdpath("state"), "codeart", "breakpoints.json")
end

local function load_store()
  if store then
    return store
  end
  store = {}
  local fd = io.open(M.store_path(), "r")
  if fd then
    local ok, data = pcall(vim.json.decode, fd:read("*a"), { luanil = { object = true, array = true } })
    fd:close()
    if ok and type(data) == "table" then
      store = data
    end
  end
  return store
end

local function write_store()
  local path = M.store_path()
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  local fd = io.open(path, "w")
  if fd then
    fd:write(vim.json.encode(next(store or {}) and store or vim.empty_dict()))
    fd:close()
  end
end

local function buf_key(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) or vim.bo[bufnr].buftype ~= "" then
    return nil
  end
  local name = vim.api.nvim_buf_get_name(bufnr)
  if name == "" or name:find("^%a[%w+.-]*://") then
    return nil
  end
  return vim.fs.normalize(vim.fn.fnamemodify(name, ":p"))
end

---Save the breakpoints of `bufnr` (all loaded buffers when nil).
---@param bufnr? integer
function M.save(bufnr)
  if not option("persistent_breakpoints") or not package.loaded["dap"] then
    return
  end
  local bps = require("dap.breakpoints")
  load_store()
  local bufs = bufnr and { bufnr } or vim.tbl_filter(vim.api.nvim_buf_is_loaded, vim.api.nvim_list_bufs())
  local changed = false
  for _, b in ipairs(bufs) do
    local key = buf_key(b)
    if key then
      local list = {}
      for _, bp in ipairs((bps.get(b) or {})[b] or {}) do
        list[#list + 1] = {
          line = bp.line,
          condition = bp.condition,
          hitCondition = bp.hitCondition,
          logMessage = bp.logMessage,
        }
      end
      table.sort(list, function(x, y)
        return x.line < y.line
      end)
      local new = #list > 0 and list or nil
      if not vim.deep_equal(store[key], new) then
        store[key] = new
        changed = true
      end
    end
  end
  if changed then
    write_store()
  end
end

---Put the saved breakpoints of `bufnr` back (loads nvim-dap when there are
---any) and send them to running debug sessions.
---@param bufnr integer
function M.restore(bufnr)
  if not option("persistent_breakpoints") then
    return
  end
  local key = buf_key(bufnr)
  local saved = key and load_store()[key]
  if not saved or #saved == 0 then
    return
  end
  local ok, dap = pcall(require, "dap")
  if not ok then
    return
  end
  local bps = require("dap.breakpoints")
  if next((bps.get(bufnr) or {})[bufnr] or {}) then
    return -- already there
  end
  local count = vim.api.nvim_buf_line_count(bufnr)
  for _, bp in ipairs(saved) do
    if type(bp.line) == "number" and bp.line >= 1 and bp.line <= count then
      bps.set({
        condition = bp.condition,
        hit_condition = bp.hitCondition,
        log_message = bp.logMessage,
      }, bufnr, bp.line)
    end
  end
  local now = bps.get(bufnr)
  for _, s in pairs(dap.sessions()) do
    pcall(s.set_breakpoints, s, now)
  end
end

---Forget every saved breakpoint (also those of files that are not open).
function M.clear_saved()
  store = {}
  write_store()
end

------------------------------------------------------------------------------
-- Setup
------------------------------------------------------------------------------

---At startup (the nvim-dap spec's init): bring breakpoints back when a file
---that has saved ones is opened. Costs nothing until then.
function M.init()
  if not option("persistent_breakpoints") then
    return
  end
  local group = vim.api.nvim_create_augroup("CodeArtBreakpoints", { clear = true })
  vim.api.nvim_create_autocmd("BufReadPost", {
    group = group,
    callback = function(ev)
      -- After the file's filetype and modelines are set.
      vim.schedule(function()
        if vim.api.nvim_buf_is_loaded(ev.buf) then
          M.restore(ev.buf)
        end
      end)
    end,
  })
  -- Lines move with your edits: save where they are now.
  vim.api.nvim_create_autocmd({ "BufWritePost", "BufUnload" }, {
    group = group,
    callback = function(ev)
      M.save(ev.buf)
    end,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = function()
      M.save()
    end,
  })
end

---When nvim-dap loads (lua/codeart/plugins/dap.lua).
---@param dap table
function M.setup(dap)
  if option("launch_json") then
    dap.providers.configs["dap.launch.json"] = M.launch_configs
  end
  M.add_aliases(dap)

  if option("persistent_breakpoints") then
    for _, name in ipairs({ "toggle_breakpoint", "set_breakpoint" }) do
      local orig = dap[name]
      dap[name] = function(...)
        local r = orig(...)
        M.save(vim.api.nvim_get_current_buf())
        return r
      end
    end
    local clear = dap.clear_breakpoints
    dap.clear_breakpoints = function(...)
      local r = clear(...)
      M.clear_saved()
      return r
    end
    -- Files opened before nvim-dap loaded.
    for _, b in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_loaded(b) then
        M.restore(b)
      end
    end
  end

  -- A visible line where the program stopped, in every color scheme.
  local function hl()
    vim.api.nvim_set_hl(0, "DapStoppedLine", { default = true, link = "Visual" })
  end
  hl()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("CodeArtDapHighlights", { clear = true }),
    callback = hl,
  })

  -- The UI opens when a session starts. It stays open after the program
  -- ends, so its output can still be read; <leader>du closes it.
  if option("auto_open_ui") then
    dap.listeners.after.event_initialized["codeart_dapui"] = function()
      M.open_ui()
    end
  end
end

return M
