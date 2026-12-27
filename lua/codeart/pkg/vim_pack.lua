-- Experimental opt-in plugin backend using Neovim's built-in vim.pack (0.12+).
--
-- Activated only by plugins.backend = "vim_pack" or CODEART_PLUGINS_BACKEND=vim_pack.
-- Keeps lazy-lock.json untouched (vim.pack manages its own nvim-pack-lock.json).
local M = {}

local LAZY_ONLY_FIELDS = { "cond", "priority", "version", "import", "specs", "dev", "optional", "submodules" }

function M.has_packspec()
  return vim.fn.has("nvim-0.13") == 1
end

local function is_enabled(spec)
  if type(spec) ~= "table" then
    return true
  end
  if spec.enabled == false then
    return false
  end
  if type(spec.enabled) == "function" then
    local ok, res = pcall(spec.enabled)
    return ok and res ~= false
  end
  return true
end

-- A lazy.nvim spec may name a plugin by its short name (no "owner/"), which
-- lazy.nvim resolves to the plugin declared elsewhere with that name, e.g.
-- nvim-dap's dependency "nvim-dap-ui" is "rcarriga/nvim-dap-ui". Returns the
-- short name, or nil when the spec carries a full source.
local function short_name(spec)
  local s
  if type(spec) == "string" then
    s = spec
  elseif type(spec) == "table" and type(spec.src) ~= "string" and type(spec.url) ~= "string" then
    s = spec[1]
  end
  if type(s) ~= "string" or s == "" then
    return nil
  end
  if s:match("^https?://") or s:match("^git@") or s:find("/", 1, true) or vim.startswith(s, "~") then
    return nil
  end
  return s
end

local function to_src(spec)
  if type(spec) == "string" then
    if spec:match("^https?://") or spec:match("^git@") then
      return spec
    end
    return "https://github.com/" .. spec
  end
  if type(spec) ~= "table" then
    return nil
  end
  if type(spec.src) == "string" then
    return spec.src
  end
  if type(spec.url) == "string" then
    return spec.url
  end
  if type(spec[1]) == "string" then
    local s = spec[1]
    if s:match("^https?://") or s:match("^git@") then
      return s
    end
    return "https://github.com/" .. s
  end
  return nil
end

local function plugin_name(spec, src)
  if type(spec) == "table" and type(spec.name) == "string" and spec.name ~= "" then
    return spec.name
  end
  if type(src) == "string" then
    local tail = src:match("([^/]+)$") or src
    return (tail:gsub("%.git$", ""))
  end
  return nil
end

---@param raw any
---@param by_short? table<string, table> short plugin name -> declared spec with a full source
function M.normalize_spec(raw, by_short)
  if not is_enabled(raw) then
    return nil
  end
  local short = short_name(raw)
  if short then
    local declared = by_short and by_short[short]
    if not declared then
      return nil
    end
    raw = declared
  end
  local src = to_src(raw)
  if not src then
    return nil
  end
  local tbl = type(raw) == "table" and raw or {}
  local skipped = {}
  for _, field in ipairs(LAZY_ONLY_FIELDS) do
    if tbl[field] ~= nil then
      skipped[#skipped + 1] = field
    end
  end
  return {
    src = src,
    name = plugin_name(tbl, src),
    raw = tbl,
    skipped = skipped,
  }
end

local function dependencies(raw)
  if type(raw) ~= "table" or type(raw.dependencies) ~= "table" then
    return {}
  end
  return raw.dependencies
end

---Short plugin names -> the declared spec with a full source. Disabled
---declarations are indexed too; flatten_specs then skips a short-name
---reference whose declared plugin is disabled.
local function index_short_names(specs)
  local by_short = {}
  local function visit(raw)
    if short_name(raw) == nil then
      local src = to_src(raw)
      if src then
        local name = plugin_name(type(raw) == "table" and raw or {}, src)
        if name and by_short[name] == nil then
          by_short[name] = raw
        end
        local tail = (src:match("([^/]+)$") or src):gsub("%.git$", "")
        if by_short[tail] == nil then
          by_short[tail] = raw
        end
      end
    end
    for _, dep in ipairs(dependencies(raw)) do
      visit(dep)
    end
  end
  for _, spec in ipairs(specs or {}) do
    visit(spec)
  end
  return by_short
end

function M.flatten_specs(specs)
  local ordered = {}
  local seen = {} -- src -> index in ordered
  local skipped_set = {}
  local by_short = index_short_names(specs)

  local function record_skipped(norm)
    for _, f in ipairs(norm.skipped) do
      skipped_set[string.format("%s.%s", norm.name or norm.src, f)] = true
    end
  end

  local function visit(raw)
    if not is_enabled(raw) then
      return
    end
    local short = short_name(raw)
    local declared = short and by_short[short] or nil
    if short and (not declared or not is_enabled(declared)) then
      return
    end
    local norm = M.normalize_spec(raw, by_short)
    if not norm then
      return
    end
    -- A short-name reference stands for the declared plugin: follow that
    -- plugin's own dependencies and lazy fields as well.
    for _, dep in ipairs(dependencies(norm.raw)) do
      visit(dep)
    end
    local at = seen[norm.src]
    if at then
      -- Keep the declared spec (with its config, keys, ...) over a bare
      -- short-name reference that was listed first.
      if ordered[at].short and not short then
        record_skipped(norm)
        norm.short = nil
        ordered[at] = norm
      end
      return
    end
    record_skipped(norm)
    norm.short = short ~= nil
    seen[norm.src] = #ordered + 1
    ordered[#ordered + 1] = norm
  end

  for _, spec in ipairs(specs or {}) do
    visit(spec)
  end

  for _, spec in ipairs(ordered) do
    spec.short = nil
  end
  local skipped = vim.tbl_keys(skipped_set)
  table.sort(skipped)
  return ordered, skipped
end

local function run_build(spec, path)
  local build = spec.raw.build
  if not build then
    return
  end
  if type(build) == "function" then
    pcall(build, { dir = path, name = spec.name })
  elseif type(build) == "string" then
    if build:sub(1, 1) == ":" then
      pcall(vim.cmd, build:sub(2))
    else
      vim.fn.system({ "sh", "-c", build }, nil)
    end
  end
end

local function run_config(spec)
  local raw = spec.raw
  if type(raw.config) == "function" then
    pcall(raw.config, spec, raw.opts)
  elseif raw.opts ~= nil or raw.config == true then
    local main = raw.main or spec.name
    if type(main) == "string" then
      local mod = main:gsub("%.nvim$", ""):gsub("%.lua$", "")
      local ok, m = pcall(require, mod)
      if ok and type(m) == "table" and type(m.setup) == "function" then
        pcall(m.setup, type(raw.opts) == "table" and raw.opts or {})
      end
    end
  end
end

local function is_lazy_spec(raw)
  return raw.lazy ~= false and (raw.cmd ~= nil or raw.ft ~= nil or raw.event ~= nil or raw.keys ~= nil)
end

local function setup_shims(spec, load_once)
  local raw = spec.raw

  if raw.cmd ~= nil then
    local cmds = type(raw.cmd) == "table" and raw.cmd or { raw.cmd }
    for _, cmd in ipairs(cmds) do
      if type(cmd) == "string" then
        vim.api.nvim_create_user_command(cmd, function(args)
          pcall(vim.api.nvim_del_user_command, cmd)
          load_once()
          local bang = args.bang and "!" or ""
          local rest = args.args ~= "" and (" " .. args.args) or ""
          pcall(vim.cmd, cmd .. bang .. rest)
        end, { nargs = "*", bang = true, complete = "file" })
      end
    end
  end

  if raw.ft ~= nil then
    local fts = type(raw.ft) == "table" and raw.ft or { raw.ft }
    vim.api.nvim_create_autocmd("FileType", {
      pattern = fts,
      once = true,
      callback = function()
        load_once()
      end,
    })
  end

  if raw.event ~= nil then
    local events = type(raw.event) == "table" and raw.event or { raw.event }
    local real_events = {}
    local has_very_lazy = false
    for _, ev in ipairs(events) do
      if ev == "VeryLazy" then
        has_very_lazy = true
      elseif type(ev) == "string" then
        real_events[#real_events + 1] = ev
      end
    end
    if has_very_lazy then
      vim.api.nvim_create_autocmd("VimEnter", {
        once = true,
        callback = function()
          vim.schedule(load_once)
        end,
      })
    end
    if #real_events > 0 then
      vim.api.nvim_create_autocmd(real_events, {
        once = true,
        callback = load_once,
      })
    end
  end

  if type(raw.keys) == "table" then
    for _, key in ipairs(raw.keys) do
      local lhs, rhs, mode, desc
      if type(key) == "string" then
        lhs = key
        mode = "n"
      elseif type(key) == "table" then
        lhs = key[1]
        rhs = key[2]
        mode = key.mode or "n"
        desc = key.desc
      end
      if type(lhs) == "string" then
        vim.keymap.set(mode, lhs, function()
          pcall(vim.keymap.del, mode, lhs)
          load_once()
          if type(rhs) == "function" then
            rhs()
          elseif type(rhs) == "string" then
            vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(rhs, true, false, true), "m", false)
          else
            vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(lhs, true, false, true), "m", false)
          end
        end, { desc = desc, silent = true })
      end
    end
  end
end

function M.setup(plugins, state)
  state = state or {}
  if not vim.pack or type(vim.pack.add) ~= "function" then
    vim.notify("vim.pack is unavailable in this Neovim version (requires 0.12+).", vim.log.levels.ERROR, {
      title = "CodeArt",
    })
    return false
  end

  local flattened, skipped = M.flatten_specs(plugins)
  state.skipped_fields = skipped

  local by_name = {}
  local pack_specs = {}
  for _, spec in ipairs(flattened) do
    if spec.name then
      by_name[spec.name] = spec
    end
    local entry = { src = spec.src }
    if spec.name then
      entry.name = spec.name
    end
    pack_specs[#pack_specs + 1] = entry
  end

  vim.api.nvim_create_autocmd("PackChanged", {
    group = vim.api.nvim_create_augroup("CodeArtVimPackBuild", { clear = true }),
    callback = function(ev)
      local data = ev.data or {}
      local kind = data.kind
      if kind ~= "install" and kind ~= "update" then
        return
      end
      local name = data.spec and data.spec.name
      local spec = name and by_name[name]
      if spec then
        run_build(spec, data.path)
      end
    end,
  })

  local loaded = {}
  vim.pack.add(pack_specs, {
    confirm = false,
    load = function(plug_data)
      local name = plug_data.spec and plug_data.spec.name
      local spec = name and by_name[name]
      if not spec then
        pcall(vim.cmd.packadd, name or "")
        return
      end
      if type(spec.raw.init) == "function" then
        pcall(spec.raw.init, spec)
      end
      local function load_once()
        if loaded[spec.src] then
          return
        end
        loaded[spec.src] = true
        pcall(vim.cmd.packadd, spec.name)
        run_config(spec)
      end
      if is_lazy_spec(spec.raw) then
        setup_shims(spec, load_once)
      else
        load_once()
      end
    end,
  })

  if #skipped > 0 then
    vim.schedule(function()
      vim.notify(
        string.format(
          "vim.pack (experimental) skipped %d lazy-only spec field(s): %s",
          #skipped,
          table.concat(skipped, ", ")
        ),
        vim.log.levels.WARN,
        { title = "CodeArt" }
      )
    end)
  end

  return true
end

return M
