-- Installs the tools of the active language packs with Mason and the
-- treesitter parsers with nvim-treesitter, and implements :CodeArtLanguages.
--
-- Auto-install runs once per start on VeryLazy, only with a UI attached
-- (never in headless or scripted runs) and only when something is missing:
-- an up-to-date install costs a few stat() calls and loads nothing.
-- Turn it off with config.language_packs.auto_install = false and run
-- :CodeArtLanguages install yourself.

local M = {}

local uv = vim.uv
local is_win = vim.fn.has("win32") == 1

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "CodeArt" })
end

local function settings()
  local ok, s = pcall(require, "codeart.settings")
  return ok and type(s) == "table" and s or require("codeart.schema_v3").defaults_v2()
end

---Mason's install root (config.mason.install_root_dir or Mason's default).
function M.mason_root()
  local mason = settings().config.mason
  if type(mason) == "table" and type(mason.install_root_dir) == "string" then
    return mason.install_root_dir
  end
  return vim.fs.joinpath(vim.fn.stdpath("data"), "mason")
end

---Install directory of a Mason package, or nil when it is not installed.
---@param name string
---@return string?
function M.package_path(name)
  local path = vim.fs.joinpath(M.mason_root(), "packages", name)
  local stat = uv.fs_stat(path)
  if stat and stat.type == "directory" then
    return path
  end
  return nil
end

---Full path of an executable from Mason's bin directory, else from PATH.
---@param name string
---@return string?
function M.bin(name)
  local base = vim.fs.joinpath(M.mason_root(), "bin", name)
  for _, ext in ipairs(is_win and { ".cmd", ".exe", "" } or { "" }) do
    if vim.fn.executable(base .. ext) == 1 then
      return base .. ext
    end
  end
  local exe = vim.fn.exepath(name)
  return exe ~= "" and exe or nil
end

local musl
---True on musl libc systems such as Alpine, where most of Mason's prebuilt
---binaries (lua-language-server, ...) do not run.
function M.is_musl()
  if musl == nil then
    musl = not is_win and #vim.fn.glob("/lib/ld-musl-*.so.1", true, true) > 0
  end
  return musl
end

---On musl systems, a tool installed with the system package manager (on PATH,
---outside Mason) counts as installed, so Mason does not try its glibc build.
---Returns its path, or nil.
---@param name string Mason package name (the executable for most tools)
---@return string?
function M.system_bin(name)
  if not M.is_musl() then
    return nil
  end
  local exe = vim.fn.exepath(name)
  if exe == "" or vim.startswith(exe, M.mason_root()) then
    return nil
  end
  return exe
end

---True when one of the programs in `needs` is on PATH (or needs is empty).
---@param needs string[]
function M.needs_ok(needs)
  if not needs or #needs == 0 then
    return true
  end
  for _, prog in ipairs(needs) do
    if vim.fn.executable(prog) == 1 then
      return true
    end
  end
  return false
end

---True when a parser for `lang` is on the runtimepath (Neovim ships a few:
---lua, vim, vimdoc, query, c, markdown).
function M.parser_installed(lang)
  return #vim.api.nvim_get_runtime_file("parser/" .. lang .. ".*", false) > 0
end

---What is missing for the active packs.
---@param tools? table merged pack tools (default: the active packs)
---@return { install: string[], skipped: { name: string, needs: string[] }[], parsers: string[] }
function M.missing(tools)
  tools = tools or require("codeart.languages").get_tools()
  local s = settings()
  local r = { install = {}, skipped = {}, parsers = {} }
  if not s.disable_plugins.mason then
    for _, e in ipairs(tools.mason) do
      if not M.package_path(e.name) and not M.system_bin(e.name) then
        if M.needs_ok(e.needs) then
          r.install[#r.install + 1] = e.name
        else
          r.skipped[#r.skipped + 1] = e
        end
      end
    end
  end
  if not s.disable_plugins.treesitter then
    for _, lang in ipairs(tools.treesitter) do
      if not M.parser_installed(lang) then
        r.parsers[#r.parsers + 1] = lang
      end
    end
  end
  return r
end

local function skipped_text(skipped)
  local by_need = {}
  local order = {}
  for _, e in ipairs(skipped) do
    local key = table.concat(e.needs, " or ")
    if not by_need[key] then
      by_need[key] = {}
      order[#order + 1] = key
    end
    table.insert(by_need[key], e.name)
  end
  local parts = {}
  for _, key in ipairs(order) do
    parts[#parts + 1] = string.format("%s (needs %s)", table.concat(by_need[key], ", "), key)
  end
  return table.concat(parts, "; ")
end

-- Remember which skipped tools were reported so auto-install does not repeat
-- the same notice on every start.
local function skipped_marker()
  return vim.fs.joinpath(vim.fn.stdpath("state"), "codeart", "language_packs_skipped")
end

local function report_skipped(skipped, always)
  if #skipped == 0 then
    os.remove(skipped_marker())
    return
  end
  local text = skipped_text(skipped)
  if not always then
    local fd = io.open(skipped_marker(), "rb")
    local old = fd and fd:read("*a") or nil
    if fd then
      fd:close()
    end
    if old == text then
      return
    end
  end
  vim.fn.mkdir(vim.fs.dirname(skipped_marker()), "p")
  local fd = io.open(skipped_marker(), "wb")
  if fd then
    fd:write(text)
    fd:close()
  end
  notify(
    "Language packs: not installing " .. text .. ". Install the missing program, then run :CodeArtLanguages install.",
    vim.log.levels.WARN
  )
end

local function install_mason(names, quiet)
  local ok_load = pcall(function()
    require("lazy").load({ plugins = { "mason.nvim" } })
  end)
  local ok, registry = pcall(require, "mason-registry")
  if not ok_load or not ok then
    notify("Language packs: mason.nvim is not available, so " .. table.concat(names, ", ") .. " were not installed.")
    return
  end
  registry.refresh(function()
    local started, failed, pending = {}, {}, 0
    local function finish()
      if #failed > 0 then
        notify(
          "Language packs: could not install "
            .. table.concat(failed, ", ")
            .. ". Open :Mason and press `L` for the log.",
          vim.log.levels.ERROR
        )
      elseif not quiet or #started > 0 then
        notify("Language packs: installed " .. table.concat(started, ", ") .. ".")
      end
    end
    for _, name in ipairs(names) do
      local okp, pkg = pcall(registry.get_package, name)
      if not okp then
        failed[#failed + 1] = name .. " (not in the Mason registry)"
      elseif not pkg:is_installed() and not pkg:is_installing() then
        started[#started + 1] = name
        pending = pending + 1
        pkg:install({}, function(success)
          vim.schedule(function()
            if not success then
              failed[#failed + 1] = name
              for i, n in ipairs(started) do
                if n == name then
                  table.remove(started, i)
                  break
                end
              end
            end
            pending = pending - 1
            if pending == 0 then
              finish()
            end
          end)
        end)
      end
    end
    vim.schedule(function()
      if #started > 0 then
        notify(
          "Language packs: installing " .. table.concat(started, ", ") .. " in the background (:Mason shows progress)."
        )
      elseif #failed > 0 then
        finish()
      end
    end)
  end)
end

local function install_parsers(langs)
  local ok = pcall(function()
    require("lazy").load({ plugins = { "nvim-treesitter" } })
  end)
  local okts, ts = pcall(require, "nvim-treesitter")
  if not ok or not okts then
    return
  end
  ts.install(langs)
end

---Install whatever the active packs are missing.
---@param opts? { quiet?: boolean } quiet: say nothing when all is installed
function M.install(opts)
  opts = opts or {}
  local m = M.missing()
  report_skipped(m.skipped, not opts.quiet)
  if #m.install == 0 and #m.parsers == 0 then
    if not opts.quiet then
      notify("Language packs: everything is installed.")
    end
    return m
  end
  if #m.install > 0 then
    install_mason(m.install, opts.quiet)
  end
  if #m.parsers > 0 then
    install_parsers(m.parsers)
  end
  return m
end

---:CodeArtLanguages status lines.
function M.status_lines()
  local languages = require("codeart.languages")
  local lines = {}
  local function add(text, hl)
    lines[#lines + 1] = { text, hl or "Normal" }
  end
  local active = #languages.names > 0 and table.concat(languages.names, ", ") or "none"
  add(string.format("Language packs: %s  (available: %s)", active, table.concat(languages.available, ", ")), "Title")
  local msg = languages.message(languages.unknown, languages.invalid)
  if msg then
    add(msg, "WarningMsg")
  end
  local missing_any = false
  for _, pack in ipairs(languages.packs) do
    add(string.format("%s: %s%s", pack.name, pack.description or "", pack.user and " (your pack)" or ""), "Title")
    local parts = {}
    for _, entry in ipairs(pack.mason or {}) do
      local e = languages.mason_entry(entry)
      if M.package_path(e.name) then
        parts[#parts + 1] = "✓ " .. e.name
      elseif M.system_bin(e.name) then
        parts[#parts + 1] = "✓ " .. e.name .. " (system)"
      elseif M.needs_ok(e.needs) then
        parts[#parts + 1] = "✗ " .. e.name
        missing_any = true
      else
        parts[#parts + 1] = string.format("- %s (needs %s)", e.name, table.concat(e.needs, " or "))
      end
    end
    add("  tools:   " .. table.concat(parts, "  "))
    local ps = {}
    for _, lang in ipairs(pack.treesitter or {}) do
      local okp = M.parser_installed(lang)
      missing_any = missing_any or not okp
      ps[#ps + 1] = (okp and "✓ " or "✗ ") .. lang
    end
    add("  parsers: " .. table.concat(ps, "  "))
    local servers = vim.deepcopy(pack.lsp or {})
    local managed = vim.tbl_keys(pack.lsp_managed or {})
    table.sort(managed)
    for _, server in ipairs(managed) do
      servers[#servers + 1] = string.format("%s (started by %s)", server, pack.lsp_managed[server])
    end
    add("  servers: " .. table.concat(servers, ", "))
  end
  if missing_any then
    add("Run :CodeArtLanguages install to install what is missing (✗).", "WarningMsg")
  end
  return lines
end

---:CodeArtLanguages [install]
function M.command(arg)
  arg = vim.trim(arg or "")
  if arg == "install" then
    M.install({ quiet = false })
  elseif arg == "" then
    local lines = M.status_lines()
    local chunks = {}
    for i, l in ipairs(lines) do
      chunks[#chunks + 1] = { l[1] .. (i < #lines and "\n" or ""), l[2] }
    end
    vim.api.nvim_echo(chunks, true, {})
  else
    notify(string.format("Unknown argument %q. Use :CodeArtLanguages or :CodeArtLanguages install.", arg))
  end
end

---Put Mason's bin directory on PATH now, like mason.nvim does when it loads,
---so pack formatters, linters and debuggers resolve before Mason is loaded.
local function add_mason_path(values)
  if values.disable_plugins.mason then
    return
  end
  local mason = values.config.mason
  local mode = type(mason) == "table" and mason.PATH or "prepend"
  if mode == "skip" then
    return
  end
  local bin = vim.fs.joinpath(M.mason_root(), "bin")
  local sep = is_win and ";" or ":"
  local path = vim.env.PATH or ""
  if (sep .. path .. sep):find(sep .. bin .. sep, 1, true) then
    return
  end
  vim.env.PATH = mode == "append" and (path .. sep .. bin) or (bin .. sep .. path)
end

---Schedule auto-install (see the top of this file).
function M.setup(values)
  add_mason_path(values)
  local opts = values.config.language_packs or {}
  if opts.auto_install == false then
    return
  end
  vim.api.nvim_create_autocmd("User", {
    pattern = "VeryLazy",
    once = true,
    group = vim.api.nvim_create_augroup("CodeArtLanguagePacks", { clear = true }),
    callback = function()
      if #vim.api.nvim_list_uis() == 0 then
        return
      end
      vim.defer_fn(function()
        M.install({ quiet = true })
      end, 200)
    end,
  })
end

return M
