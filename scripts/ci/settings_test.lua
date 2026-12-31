-- Headless tests for the settings loader, migration, unknown-key warnings,
-- language packs, the lua/codeart/ module layout, :CodeArtConfig,
-- :CodeArtSetup, :checkhealth codeart and :CodeArtUpdate (local git repos
-- only, no network).
--
-- Run from the repo root after plugins are installed (CI: after `Lazy! sync`):
--   nvim -l scripts/ci/settings_test.lua
--
-- Every case boots CodeArt in a fresh sandbox: a copy of this checkout as
-- XDG_CONFIG_HOME/<app name> and its own XDG_STATE_HOME/XDG_CACHE_HOME. Plugins
-- are read from the current data dir (XDG_DATA_HOME and NVIM_APPNAME, as for
-- the Neovim running this script). Nothing outside the sandbox is written.
-- Set CODEART_TEST_FILTER to a Lua pattern to run only matching cases.

local uv = vim.uv
local ROOT = vim.env.CODEART_ROOT or vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h")
local NVIM = vim.v.progpath
local FILTER = vim.env.CODEART_TEST_FILTER
-- Children use the same app name so they find the plugins this Neovim sees.
local APPNAME = (vim.env.NVIM_APPNAME and vim.env.NVIM_APPNAME ~= "") and vim.env.NVIM_APPNAME or "nvim"
local TMP = vim.fn.tempname()
vim.fn.mkdir(TMP, "p")
vim.opt.rtp:prepend(ROOT)

-- Windows runners set core.autocrlf=true globally, which turns the LF files
-- the tests commit, stash and restore into CRLF. Every git started from here
-- (the test helper, and the Neovim children that run :CodeArtUpdate) keeps
-- line endings as they are.
if (vim.env.GIT_CONFIG_COUNT or "") == "" then
  vim.env.GIT_CONFIG_COUNT = "1"
  vim.env.GIT_CONFIG_KEY_0 = "core.autocrlf"
  vim.env.GIT_CONFIG_VALUE_0 = "false"
end

local passed, failed, skipped = 0, 0, 0
local failures = {}

-- Files a CodeArt config needs (docs, media and scripts are left out).
local CONFIG_PATHS = { "init.lua", "lua", "colors", "user_settings.example.lua", "lazy-lock.json", ".gitignore" }

local function read(path)
  local fd = io.open(path, "rb")
  if not fd then
    return nil
  end
  local s = fd:read("*a")
  fd:close()
  return s
end

local function write(path, content)
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  local fd = assert(io.open(path, "wb"))
  fd:write(content)
  fd:close()
end

local function exists(path)
  return uv.fs_stat(path) ~= nil
end

local function sh(cmd, cwd)
  local res = vim.system(cmd, { cwd = cwd, text = true, env = { GIT_TERMINAL_PROMPT = "0" } }):wait(120000)
  return res.code, vim.trim(res.stdout or ""), vim.trim(res.stderr or "")
end

local function git(cwd, ...)
  local args = { ... }
  -- core.commitGraph=false: git 2.56's `clone --no-hardlinks` can fail with
  -- "failed to copy file to '.../commit-graphs/commit-graph-chain.lock'".
  local cmd = vim.list_extend({
    "git",
    "-c",
    "user.name=CI",
    "-c",
    "user.email=ci@example.com",
    "-c",
    "core.commitGraph=false",
    "-c",
    "fetch.writeCommitGraph=false",
  }, args)
  local function run()
    return sh(cmd, cwd)
  end
  local code, out, err = run()
  if code ~= 0 and args[1] == "clone" then
    local dest = args[#args]
    for _ = 1, 3 do
      if dest and not dest:match("^%-") then
        vim.fn.delete(cwd and vim.fs.joinpath(cwd, dest) or dest, "rf")
      end
      code, out, err = run()
      if code == 0 then
        break
      end
    end
  end
  assert(code == 0, "git " .. table.concat(args, " ") .. " failed: " .. err)
  return out
end

local function copy_tree(src, dst)
  for _, rel in ipairs(CONFIG_PATHS) do
    local from = vim.fs.joinpath(src, rel)
    local stat = uv.fs_stat(from)
    if stat and stat.type == "file" then
      write(vim.fs.joinpath(dst, rel), read(from))
    elseif stat then
      for name, kind in vim.fs.dir(from, { depth = 20 }) do
        if kind == "file" then
          write(vim.fs.joinpath(dst, rel, name), read(vim.fs.joinpath(from, name)))
        end
      end
    end
  end
end

-- Runs inside the child Neovim after startup and writes a JSON snapshot.
local PROBE_HEAD = [[
local out = vim.env.CODEART_TEST_OUT
local R = {}
-- Neovim 0.13 (and nightly before it) runs :checkhealth in the background
-- (vim.async, neovim#41673), so the buffer is still empty right after the
-- command. The "checkhealth" filetype is set once every check has written
-- its section. Returns the finished report.
local function run_checkhealth()
  vim.cmd("checkhealth codeart")
  vim.wait(10000, function()
    return vim.bo.filetype == "checkhealth"
  end)
  return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
end
local ok, err = pcall(function()
  vim.wait(200)
  local uc = require("codeart.user_config")
  local function rel(p)
    if p == nil then return "none" end
    if p == uc.user_file then return "user" end
    if p == uc.legacy_file then return "legacy" end
    return p
  end
  R.source = rel(uc.source)
  R.pending = uc.pending_migration
  R.load_error = uc.load_error
  R.issues = vim.tbl_map(function(i) return i.message end, uc.issues or {})
  R.user_file_exists = vim.uv.fs_stat(uc.user_file) ~= nil
  local v = require("codeart.settings")
  R.disable = vim.deepcopy(v.disable_plugins)
  R.resize = vim.deepcopy(v.config.resize)
  R.statusline_hide = vim.deepcopy(v.config.statusline_hide)
  R.has_config_cmd = vim.fn.exists(":CodeArtConfig") == 2
]]
local PROBE_TAIL = [[
  vim.wait(200)
  R.notes = _G.__codeart_notes
end)
R.probe_error = not ok and tostring(err) or nil
local function finish()
  R.notes = _G.__codeart_notes
  vim.fn.writefile({ vim.json.encode(R) }, out)
  vim.cmd("qa!")
end
-- Async probes set _G.__codeart_async = function(R, done) and call done()
-- from the event loop (for work that needs timers or SafeState to run).
if ok and _G.__codeart_async then
  vim.defer_fn(function()
    local ok2, err2 = pcall(_G.__codeart_async, R, finish)
    if not ok2 then
      R.probe_error = tostring(err2)
      finish()
    end
  end, 10)
else
  finish()
end
]]
local HOOK = [[lua _G.__codeart_notes = {}
vim.notify = function(msg, level) table.insert(_G.__codeart_notes, { msg = tostring(msg), level = level or 2 }) end]]

---Boot CodeArt in `box` and return the probe's snapshot.
local function boot(box, extra)
  local outfile = vim.fs.joinpath(box.dir, "out.json")
  os.remove(outfile)
  local probe = vim.fs.joinpath(box.dir, "probe.lua")
  write(probe, PROBE_HEAD .. (extra or "") .. "\n" .. PROBE_TAIL)
  -- box.env: extra variables for one box (a shorter PATH, for example).
  local env = vim.tbl_extend("force", {
    XDG_CONFIG_HOME = box.xdg_config,
    XDG_STATE_HOME = vim.fs.joinpath(box.dir, "state"),
    XDG_CACHE_HOME = vim.fs.joinpath(box.dir, "cache"),
    NVIM_APPNAME = APPNAME,
    CODEART_TEST_OUT = outfile,
  }, box.env or {})
  -- box.cmd: a command run before init.lua (after the notify hook).
  local cmd = { NVIM, "--headless", "--cmd", HOOK }
  if box.cmd then
    vim.list_extend(cmd, { "--cmd", box.cmd })
  end
  vim.list_extend(cmd, { "-c", "luafile " .. probe })
  local res = vim.system(cmd, { text = true, env = env }):wait(120000)
  local json = read(outfile)
  assert(json, "child Neovim wrote no result (exit " .. tostring(res.code) .. "):\n" .. (res.stderr or ""))
  local r = vim.json.decode(json, { luanil = { object = true, array = true } })
  assert(not r.probe_error, "probe error: " .. tostring(r.probe_error))
  return r
end

local box_id = 0
---A fresh sandbox with a copy of this checkout as its config.
local function new_box(opts)
  opts = opts or {}
  box_id = box_id + 1
  local dir = vim.fs.joinpath(TMP, "box" .. box_id)
  local box = { dir = dir, xdg_config = vim.fs.joinpath(dir, "config") }
  box.config = vim.fs.joinpath(box.xdg_config, APPNAME)
  if opts.config_dir then
    vim.fn.mkdir(box.xdg_config, "p")
    -- A directory link: a junction on Windows (no privilege needed).
    assert(uv.fs_symlink(opts.config_dir, box.config, { dir = true, junction = true }))
  else
    copy_tree(ROOT, box.config)
  end
  box.user_dir = vim.fs.joinpath(box.config, "user")
  box.user_file = vim.fs.joinpath(box.user_dir, "settings.lua")
  box.old_user_file = vim.fs.joinpath(box.config, "codeart_settings.lua")
  box.legacy_file = vim.fs.joinpath(box.config, "lua", "user_settings.lua")
  box.example_file = vim.fs.joinpath(box.config, "user_settings.example.lua")
  -- On Windows Neovim's state (and data) folder is "<app name>-data".
  box.state = vim.fs.joinpath(dir, "state", vim.fn.has("win32") == 1 and (APPNAME .. "-data") or APPNAME, "codeart")
  return box
end

local function has_note(r, pattern, level)
  for _, n in ipairs(r.notes or {}) do
    if n.msg:find(pattern) and (level == nil or n.level == level) then
      return true
    end
  end
  return false
end

local function count_notes(r, pattern)
  local c = 0
  for _, n in ipairs(r.notes or {}) do
    if n.msg:find(pattern) then
      c = c + 1
    end
  end
  return c
end

local function eq(a, b, what)
  if not vim.deep_equal(a, b) then
    error(string.format("%s: expected %s, got %s", what or "value", vim.inspect(b), vim.inspect(a)), 2)
  end
end

local function check(cond, what)
  if not cond then
    error(what or "assertion failed", 2)
  end
end

local function test(name, fn)
  if FILTER and not name:find(FILTER) then
    return
  end
  local ok, err = xpcall(fn, debug.traceback)
  if ok then
    passed = passed + 1
    print("ok    " .. name)
  elseif type(err) == "string" and (err:find("^SKIP") or err:find(":%d+: SKIP")) then
    local reason = err:match("^SKIP%s*(.*)") or err:match(":%d+: SKIP%s*(.*)") or err
    skipped = skipped + 1
    print("skip  " .. name .. " (" .. reason:gsub("\n.*", "") .. ")")
  else
    failed = failed + 1
    failures[#failures + 1] = name
    print("FAIL  " .. name .. "\n" .. tostring(err))
  end
end

local ERROR, WARN = vim.log.levels.ERROR, vim.log.levels.WARN

-- Edit the shipped legacy file (2.1 user_settings.lua) like a user would.
local function edit_legacy(path)
  local s = read(path)
  local edited = s:gsub("catppuccin = true,", "catppuccin = false,", 1)
  check(edited ~= s, "could not edit the legacy file")
  write(path, edited)
end

------------------------------------------------------------------------------
-- Settings loader
------------------------------------------------------------------------------

test("fresh install creates user/settings.lua from the example", function()
  local box = new_box()
  local r = boot(box)
  eq(r.source, "user", "source")
  check(r.user_file_exists, "user/settings.lua was not created")
  eq(read(box.user_file), read(box.example_file), "created file")
  eq(r.issues, {}, "issues")
  check(not has_note(r, ".", ERROR), "unexpected error notification")
  eq(r.disable.catppuccin, true, "default catppuccin")
  check(r.has_config_cmd, ":CodeArtConfig missing")
end)

test("the unedited example merges to exactly the defaults", function()
  local uc = require("codeart.user_config")
  local merged = uc.merge(dofile(vim.fs.joinpath(ROOT, "user_settings.example.lua")))
  local defaults = require("codeart.schema_v3").defaults_v2()
  local function strip(t)
    if type(t) == "function" then
      return "<function>"
    elseif type(t) ~= "table" then
      return t
    end
    local o = {}
    for k, v in pairs(t) do
      o[k] = strip(v)
    end
    return o
  end
  eq(strip(merged), strip(defaults), "merged example")
  eq(require("codeart.schema").check(dofile(vim.fs.joinpath(ROOT, "user_settings.example.lua"))), {}, "example issues")
end)

test("partial settings merge over the defaults", function()
  local box = new_box()
  local content = "return { disable_plugins = { catppuccin = false }, config = { resize = { step_h = 7 } } }\n"
  write(box.user_file, content)
  local r = boot(box)
  eq(r.disable.catppuccin, false, "catppuccin")
  eq(r.disable.telescope, false, "telescope default")
  eq(r.resize, { keys = "ctrl_arrows", step_h = 7, step_v = 1 }, "resize")
  eq(read(box.user_file), content, "file untouched")
  eq(r.issues, {}, "issues")
end)

test("lists in settings replace the default list", function()
  local box = new_box()
  write(box.user_file, 'return { config = { statusline_hide = { "foo" } } }\n')
  local r = boot(box)
  eq(r.statusline_hide, { "foo" }, "statusline_hide")
end)

test("a syntax error falls back to the defaults and keeps the file", function()
  local box = new_box()
  local content = "local M = {\nreturn M\n"
  write(box.user_file, content)
  local r = boot(box)
  check(has_note(r, "Error in .*user/settings%.lua", ERROR), "no error notification")
  check(r.load_error ~= nil, "load_error not set")
  eq(r.disable.catppuccin, true, "defaults used")
  eq(read(box.user_file), content, "broken file was overwritten")
end)

test("a runtime error falls back to the defaults", function()
  local box = new_box()
  write(box.user_file, 'error("boom")\n')
  local r = boot(box)
  check(has_note(r, "boom", ERROR), "no error notification")
  eq(r.disable.catppuccin, true, "defaults used")
end)

test("a file that returns a non-table falls back to the defaults", function()
  local box = new_box()
  write(box.user_file, 'return "oops"\n')
  local r = boot(box)
  check(has_note(r, "must return a table", ERROR), "no error notification")
end)

test("a file that returns nothing uses the defaults without errors", function()
  local box = new_box()
  write(box.user_file, "-- empty\n")
  local r = boot(box)
  check(not has_note(r, ".", ERROR), "unexpected error notification")
  eq(r.load_error, nil, "load_error")
  eq(r.disable.catppuccin, true, "defaults used")
end)

------------------------------------------------------------------------------
-- 2.5 module move: everything lives under lua/codeart/
------------------------------------------------------------------------------

local OLD_MODULES = { "user_settings", "utils", "settings", "maps", "theme", "plugins" }

test("modules: no top-level modules left in lua/ (v3.0 removed lua/user_settings.lua)", function()
  for name, kind in vim.fs.dir(vim.fs.joinpath(ROOT, "lua")) do
    if name ~= "codeart" then
      error("unexpected top-level entry in lua/: " .. name .. ":" .. kind)
    end
  end
  eq(uv.fs_stat(vim.fs.joinpath(ROOT, "lua", "codeart", "compat.lua")), nil, "compat.lua must be deleted")
  eq(uv.fs_stat(vim.fs.joinpath(ROOT, "lua", "user_settings.lua")), nil, "lua/user_settings.lua must be deleted")
end)

test("modules: no code requires a pre-2.5 module name, and every codeart.* require resolves", function()
  local files = { vim.fs.joinpath(ROOT, "init.lua"), vim.fs.joinpath(ROOT, "user_settings.example.lua") }
  for name, kind in vim.fs.dir(vim.fs.joinpath(ROOT, "lua", "codeart"), { depth = 10 }) do
    if kind == "file" and name:match("%.lua$") then
      files[#files + 1] = vim.fs.joinpath(ROOT, "lua", "codeart", name)
    end
  end
  for _, dir in ipairs({ "scripts", "docs" }) do
    for name, kind in vim.fs.dir(vim.fs.joinpath(ROOT, dir), { depth = 10 }) do
      -- Test files quote the old names on purpose.
      if kind == "file" and (name:match("%.lua$") or name:match("%.md$")) and not name:match("_test%.lua$") then
        files[#files + 1] = vim.fs.joinpath(ROOT, dir, name)
      end
    end
  end
  local seen = 0
  for _, file in ipairs(files) do
    local src = read(file)
    for _, old in ipairs(OLD_MODULES) do
      for _, q in ipairs({ '"', "'" }) do
        for _, tail in ipairs({ q .. ")", "." }) do
          local needle = "require(" .. q .. old .. tail
          -- A docs page may quote an old name next to its new one (rename
          -- tables, error messages); code must not.
          local renamed = "codeart." .. (({ user_settings = "settings", settings = "options" })[old] or old)
          if src:find(needle, 1, true) and not (file:match("%.md$") and src:find(renamed, 1, true)) then
            error(file .. " still uses " .. needle)
          end
        end
      end
    end
    if file:match("%.lua$") then
      for mod in src:gmatch('require%("(codeart%.[%w_%.%-]+)"%)') do
        seen = seen + 1
        local path = vim.fs.joinpath(ROOT, "lua", (mod:gsub("%.", "/")))
        check(
          exists(path .. ".lua") or exists(vim.fs.joinpath(path, "init.lua")),
          file .. ": " .. mod .. " does not resolve"
        )
      end
    end
  end
  check(seen > 50, "expected many codeart.* requires, saw " .. seen)
end)

test("v3.0: in-memory auto-conversion of v2 settings with one-time notice", function()
  local box = new_box()
  write(
    box.user_file,
    [[
return {
  languages = { "lua", "python" },
  disable_plugins = { catppuccin = false, smooth_scroll = false, better_escape = true },
  config = {
    picker = "snacks",
    other_configs = function()
      vim.g.codeart_v2_hook_ran = true
    end,
  },
}
]]
  )
  local r = boot(
    box,
    [[
    local uc = require("codeart.user_config")
    local s = require("codeart.settings")
    R.ver = uc.schema_version
    R.auto = uc.auto_converted
    R.hook = vim.g.codeart_v2_hook_ran
    R.picker = s.config.picker
    R.colorscheme = s.config.colorscheme
    R.catppuccin = s.disable_plugins.catppuccin
    R.smooth = s.disable_plugins.smooth_scroll
    R.escape = s.disable_plugins.better_escape
    R.langs = s.languages
    uc.notify_v2_auto_convert_once()
    uc.notify_v2_auto_convert_once()
  ]]
  )
  eq(r.ver, 2, "detected v2 file")
  eq(r.auto, true, "marked auto_converted")
  eq(r.hook, true, "hooks.after ran")
  eq(r.colorscheme, nil, "default ui.colorscheme does not clobber legacy hooks.after")
  eq(r.picker, "snacks", "picker converted")
  eq(r.catppuccin, false, "catppuccin enabled")
  eq(r.smooth, false, "smooth_scroll enabled")
  eq(r.escape, true, "better_escape disabled")
  eq(r.langs, { "lua", "python" }, "languages converted")
  eq(count_notes(r, "auto%-converted to schema v3"), 1, "one-time notice shown exactly once")
end)

test("v3.0: :CodeArtMigrateSettings backs up v2 file, rewrites clean v3, and is idempotent", function()
  local box = new_box()
  local orig = [[
return {
  languages = { "lua" },
  disable_plugins = { catppuccin = true, telescope = false },
  config = {
    picker = "snacks",
    lsp = function()
      vim.lsp.config("lua_ls", {})
    end,
    other_configs = function()
      vim.cmd("colorscheme tokyonight")
    end,
  },
}
]]
  write(box.user_file, orig)
  local r = boot(
    box,
    [[
    local uc = require("codeart.user_config")
    local ok, bak = uc.migrate_command()
    R.ok = ok
    R.bak = bak
    local ok2 = uc.migrate_command()
    R.ok2 = ok2
  ]]
  )
  eq(r.ok, true, "first migration succeeds")
  check(r.bak ~= nil and r.bak:find("settings%-v2%-") ~= nil, "timestamped backup created")
  eq(read(r.bak), orig, "backup matches original verbatim")
  local migrated = read(box.user_file)
  check(migrated:find("---@type codeart%.Settings", 1) ~= nil, "adds LuaLS type annotation")
  check(migrated:find('vim%.lsp%.config%("lua_ls", {}%)') ~= nil, "preserves lsp.setup body")
  check(migrated:find('vim%.cmd%("colorscheme tokyonight"%)') ~= nil, "preserves hooks.after body")
  local parsed = assert(loadstring(migrated), "migrated file must be valid Lua")()
  eq(parsed.schema_version, 3, "migrated file has schema_version = 3")
  eq(parsed.plugins.enabled.catppuccin, false, "catppuccin inverted")
  eq(parsed.plugins.enabled.telescope, true, "telescope inverted")
  eq(parsed.ui.picker, "snacks", "picker moved to ui.picker")
  eq(r.ok2, false, "second migration is a no-op")
end)

test("v3.0: startup validation reports unknown keys with typo suggestions and type/enum errors", function()
  local box = new_box()
  write(
    box.user_file,
    [[
return {
  schema_version = 3,
  plugins = { backend = "invalid_backend", enabled = { telecope = true, plenary = "yes" } },
  ui = { picker = "fzf" },
}
]]
  )
  local r = boot(
    box,
    [[
    local uc = require("codeart.user_config")
    R.type_issues = uc.type_issues
    R.health = run_checkhealth()
  ]]
  )
  check(#r.issues >= 1, "unknown key issue reported")
  check(#r.type_issues >= 3, "type/enum issues reported")
  check(has_note(r, "did you mean `plugins%.enabled%.telescope`%?"), "startup notice includes typo suggestion")
  check(has_note(r, "%[type%] `plugins%.backend`", ERROR), "startup notice includes backend enum error")
  check(r.health:find("Schema version: v3", 1, true) ~= nil, "health shows v3")
end)

test("unknown keys: one warning with suggestions and 2.0 renames", function()
  local box = new_box()
  write(
    box.user_file,
    [[return {
  disable_plugin = {},
  disable_plugins = { telscope = true, nvim_tree = true, cmp_buffer = true },
  config = { cmp = {}, resize = { stepH = 2 }, signature_hint = { prefx = ">" }, foo = 1 },
}
]]
  )
  local r = boot(box)
  eq(count_notes(r, "unknown setting"), 1, "number of warnings")
  check(has_note(r, "unknown setting", WARN), "warning level")
  local all = table.concat(r.issues, "\n")
  for _, want in ipairs({
    "`disable_plugin` %(did you mean `disable_plugins`%?%)",
    "`disable_plugins%.telscope` %(did you mean `disable_plugins%.telescope`%?%)",
    "`disable_plugins%.nvim_tree` was renamed to `disable_plugins%.neo_tree`",
    "`disable_plugins%.cmp_buffer` was renamed to `disable_plugins%.blink_cmp`",
    "`config%.cmp` was renamed to `config%.blink`",
    "`config%.resize%.stepH` %(did you mean `config%.resize%.step_h`%?%)",
    "`config%.signature_hint%.prefx` %(did you mean `config%.signature_hint%.prefix`%?%)",
    "unknown setting `config%.foo`",
  }) do
    check(all:find(want), "missing issue: " .. want .. "\ngot:\n" .. all)
  end
  eq(#r.issues, 8, "issue count")
end)

test("unknown keys: free-form tables and old 2.3 names are not reported", function()
  local box = new_box()
  write(
    box.user_file,
    [[return {
  extra_which_keys = { { { "<leader>x", ":echo 1<CR>", desc = "x" } } },
  additional_plugins = { { "Mofiqul/vscode.nvim", colorscheme = "vscode", anything = true } },
  config = {
    telescope = { defaults = { whatever = 1 }, pickers = {} },
    blink = { keymap = { preset = "default" } },
    mason_lspconfig = { automatic_enable = { exclude = { "lua_ls" } } },
    lualine = { options = { theme = "auto" } },
    lsp = function() end,
    user_lualine_style = 2,
    statusline_hide = { "foo" },
  },
}
]]
  )
  local r = boot(box)
  eq(r.issues, {}, "issues")
  eq(count_notes(r, "unknown setting"), 0, "warnings")
end)

test("unknown keys: no warning when the file is fine", function()
  local box = new_box()
  local r = boot(box)
  eq(count_notes(r, "unknown setting"), 0, "warnings")
end)

------------------------------------------------------------------------------
-- config.picker
------------------------------------------------------------------------------

local PICKER_PROBE = [[
local picker = require("codeart.picker")
local lazy_plugins = require("lazy.core.config").plugins
R.backend = picker.backend()
R.available = picker.available()
R.telescope_spec = lazy_plugins["telescope.nvim"] ~= nil
R.telescope_cmd = vim.fn.exists(":Telescope") == 2
R.actions = {}
for name, spec in pairs(picker.actions) do
  local a = { rhs_type = type(picker.rhs(name)), dash_type = type(picker.dashboard_action(name)) }
  if R.backend == "telescope" then
    a.rhs = picker.rhs(name)
  else
    -- Record which snacks pickers the action calls, then check they exist.
    local called = {}
    local proxy = { picker = setmetatable({}, { __index = function(_, k)
      return function() called[#called + 1] = k end
    end }) }
    pcall(spec.snacks, proxy)
    a.called = called
    a.callable = #called > 0
    for _, k in ipairs(called) do
      a.callable = a.callable and vim.is_callable(require("snacks").picker[k])
    end
  end
  R.actions[name] = a
end
R.telescope_loaded = package.loaded["telescope"] ~= nil
R.snacks_picker_enabled = package.loaded["snacks"] ~= nil and require("snacks").config.picker ~= nil
  and require("snacks").config.picker.enabled == true
]]

local PICKER_ACTIONS = {
  "buffers",
  "colorscheme",
  "colorscheme_preview",
  "diagnostics",
  "find_directories",
  "find_files",
  "git_bcommits",
  "git_branches",
  "git_commits",
  "git_status",
  "help_tags",
  "live_grep",
  "marks",
  "oldfiles",
}

test("picker: telescope by default, same :Telescope commands as before", function()
  local box = new_box()
  local r = boot(box, PICKER_PROBE)
  eq(r.backend, "telescope", "backend")
  check(r.available, "telescope not available")
  check(r.telescope_spec and r.telescope_cmd, "telescope not set up")
  eq(#vim.tbl_keys(r.actions), #PICKER_ACTIONS, "action count")
  local expected = {
    find_files = ":Telescope find_files<CR>",
    find_directories = ":Telescope find_directories<CR>",
    oldfiles = ":Telescope oldfiles<CR>",
    live_grep = ":Telescope live_grep<CR>",
    marks = ":Telescope marks<CR>",
    buffers = ":Telescope buffers<CR>",
    help_tags = ":Telescope help_tags<CR>",
    git_bcommits = ":Telescope git_bcommits<CR>",
    git_branches = ":Telescope git_branches<CR>",
    git_commits = ":Telescope git_commits<CR>",
    git_status = ":Telescope git_status<CR>",
    colorscheme = ":Telescope colorscheme<CR>",
    colorscheme_preview = ":Telescope colorscheme enable_preview=true<CR>",
    diagnostics = ":Telescope diagnostics<CR>",
  }
  for _, name in ipairs(PICKER_ACTIONS) do
    eq(r.actions[name].rhs, expected[name], name)
    eq(r.actions[name].dash_type, "string", name .. " dashboard action")
  end
end)

test("picker: snacks resolves every action and does not load Telescope", function()
  local box = new_box()
  write(box.user_file, 'return { config = { picker = "snacks" } }\n')
  local r = boot(box, PICKER_PROBE)
  eq(r.backend, "snacks", "backend")
  check(r.available, "snacks not available")
  check(not r.telescope_spec, "telescope.nvim is still in the Lazy spec")
  check(not r.telescope_cmd, ":Telescope exists")
  check(not r.telescope_loaded, "telescope was loaded")
  check(r.snacks_picker_enabled, "snacks picker not enabled")
  for _, name in ipairs(PICKER_ACTIONS) do
    local a = r.actions[name]
    eq(a.rhs_type, "function", name .. " rhs")
    eq(a.dash_type, "function", name .. " dashboard action")
    check(a.callable, name .. " does not call an existing snacks picker: " .. vim.inspect(a.called))
  end
  eq(r.issues, {}, "issues")
end)

test("picker: an unknown value warns and falls back to telescope", function()
  local box = new_box()
  write(box.user_file, 'return { config = { picker = "fzf" } }\n')
  local r = boot(box, PICKER_PROBE)
  eq(r.backend, "telescope", "backend")
  check(r.telescope_spec, "telescope not set up")
  eq(count_notes(r, "is not a picker CodeArt supports"), 1, "warnings")
  check(has_note(r, "is not a picker", WARN), "warning level")
end)

test("picker: snacks with snacks.nvim disabled falls back to telescope", function()
  local box = new_box()
  write(box.user_file, 'return { disable_plugins = { snacks = true }, config = { picker = "snacks" } }\n')
  local r = boot(box, PICKER_PROBE)
  eq(r.backend, "telescope", "backend")
  check(has_note(r, "needs snacks%.nvim", WARN), "no warning")
end)

local UI_SELECT_PROBE = [[
R.select_source = debug.getinfo(vim.ui.select, "S").source
R.snacks_before = package.loaded["snacks"] ~= nil
vim.fn.inputlist = function() return 0 end -- the built-in menu must not block
local ok = pcall(vim.ui.select, { "a", "b" }, { prompt = "pick" }, function() end)
R.select_ok = ok
vim.wait(800)
R.snacks_after = package.loaded["snacks"] ~= nil
R.select_is_snacks = R.snacks_after and vim.ui.select == require("snacks").picker.select
R.select_window = false
for _, w in ipairs(vim.api.nvim_list_wins()) do
  local ft = vim.bo[vim.api.nvim_win_get_buf(w)].filetype
  if ft == "snacks_picker_list" or ft == "snacks_picker_input" then R.select_window = true end
end
R.select_source_after = debug.getinfo(vim.ui.select, "S").source
]]

test("ui.select: telescope keeps Neovim's built-in menu", function()
  local box = new_box()
  local r = boot(box, UI_SELECT_PROBE)
  check(r.select_source:find("runtime/lua/vim/ui%.lua"), "vim.ui.select replaced: " .. r.select_source)
  check(not r.snacks_after, "snacks loaded")
end)

test("ui.select: snacks loads its picker menu on first use", function()
  local box = new_box()
  write(box.user_file, 'return { config = { picker = "snacks" } }\n')
  local r = boot(box, UI_SELECT_PROBE)
  check(not r.snacks_before, "snacks loaded at startup")
  check(r.select_ok, "vim.ui.select failed")
  check(r.select_is_snacks, "vim.ui.select is not the snacks picker")
  check(r.select_window, "no snacks picker window")
end)

test("ui.select: snacks with ui_select = false keeps the built-in menu", function()
  local box = new_box()
  write(box.user_file, 'return { config = { picker = "snacks", snacks = { picker = { ui_select = false } } } }\n')
  local r = boot(box, UI_SELECT_PROBE)
  check(r.select_ok, "vim.ui.select failed")
  check(r.select_source_after:find("runtime/lua/vim/ui%.lua"), "not the built-in menu: " .. r.select_source_after)
  check(not r.select_window, "snacks picker window opened")
end)

------------------------------------------------------------------------------
-- config.bigfile (snacks.nvim bigfile)
------------------------------------------------------------------------------

-- Fixture files in one folder: a regular file, a file over the default size
-- limit, a minified file (one very long line) and a medium file that only the
-- `size` option turns into a big file. Paths are resolved first: snacks only
-- recognises a file whose path is the same as the buffer name, and macOS temp
-- folders are symlinks.
local bigfile_dir
local function bigfile_fixtures()
  if bigfile_dir then
    return bigfile_dir
  end
  local dir = vim.fs.joinpath(TMP, "bigfile")
  vim.fn.mkdir(dir, "p")
  dir = vim.fs.normalize(assert(uv.fs_realpath(dir)))
  write(vim.fs.joinpath(dir, "small.lua"), "local x = 1\nprint(x)\n")
  local lines = {}
  for i = 1, 60000 do
    lines[i] = string.format("local value_%d = %d -- filler to pass 1.5 MB", i, i)
  end
  write(vim.fs.joinpath(dir, "big.lua"), table.concat(lines, "\n") .. "\n")
  local items = {}
  for i = 1, 3000 do
    items[i] = tostring(i)
  end
  write(vim.fs.joinpath(dir, "min.lua"), "local t = { " .. table.concat(items, ", ") .. " }\n")
  lines = {}
  for i = 1, 1500 do
    lines[i] = string.format("local v%d = %d", i, i)
  end
  write(vim.fs.joinpath(dir, "medium.lua"), table.concat(lines, "\n") .. "\n")
  bigfile_dir = dir
  return dir
end

-- Opens each file in turn and records what is on in its buffer. A stand-in
-- language server for Lua gives the "LSP attaches" check something to attach.
local BIGFILE_PROBE = [[
local dir = vim.env.CODEART_BF_DIR
vim.lsp.config("codeart_bigfile_fake", {
  cmd = function(dispatchers)
    return {
      request = function(method, _, callback)
        if method == "initialize" then
          callback(nil, { capabilities = {} })
        elseif method == "shutdown" then
          callback(nil, nil)
        end
        return true, 1
      end,
      notify = function() return true end,
      is_closing = function() return false end,
      terminate = function() end,
    }
  end,
  filetypes = { "lua" },
  root_dir = function(_, on_dir) on_dir(vim.fn.getcwd()) end,
})
vim.lsp.enable("codeart_bigfile_fake")
R.files = {}
for _, name in ipairs(vim.split(vim.env.CODEART_BF_FILES, ",")) do
  _G.__codeart_notes = {}
  vim.cmd("edit " .. vim.fn.fnameescape(dir .. "/" .. name))
  local buf = vim.api.nvim_get_current_buf()
  -- Regular files get the stand-in server; give it time. For a big file the
  -- wait is short: it must stay without a client.
  vim.wait(name == "small.lua" and 3000 or 400, function()
    return #vim.lsp.get_clients({ bufnr = buf }) > 0
  end, 20)
  vim.wait(300) -- scheduled work: 'syntax', the notice, lazy-loaded plugins
  local f = {
    ft = vim.bo[buf].filetype,
    syntax = vim.bo[buf].syntax,
    treesitter = vim.treesitter.highlighter.active[buf] ~= nil,
    clients = #vim.lsp.get_clients({ bufnr = buf }),
    foldmethod = vim.wo.foldmethod,
    foldenable = vim.wo.foldenable,
    completion = vim.b[buf].completion,
    snacks_indent = vim.b[buf].snacks_indent,
    notes = 0,
  }
  for _, n in ipairs(_G.__codeart_notes) do
    if n.msg:find("Big file detected", 1, true) then
      f.notes = f.notes + 1
      f.note = n.msg
    end
  end
  local ok_ibl, ibl_utils = pcall(require, "ibl.utils")
  local ok_cfg, ibl_config = pcall(require, "ibl.config")
  if ok_ibl and ok_cfg then
    f.ibl_active = ibl_utils.is_buffer_active(buf, ibl_config.get_config(buf))
  end
  R.files[name] = f
end
R.snacks_loaded = package.loaded["snacks"] ~= nil
]]

local function bigfile_boot(settings, files)
  if vim.fn.has("win32") == 1 then
    error("SKIP file paths on Windows are not covered yet", 0)
  end
  local dir = bigfile_fixtures()
  local box = new_box()
  box.env = { CODEART_BF_DIR = dir, CODEART_BF_FILES = table.concat(files, ",") }
  write(box.user_file, settings or "return {}\n")
  return boot(box, BIGFILE_PROBE)
end

test("bigfile: a regular file keeps Tree-sitter, the language server and folds", function()
  local r = bigfile_boot(nil, { "small.lua", "medium.lua" })
  for _, name in ipairs({ "small.lua", "medium.lua" }) do
    local f = r.files[name]
    eq(f.ft, "lua", name .. " filetype")
    check(f.treesitter, name .. ": Tree-sitter highlighting is off")
    eq(f.clients, 1, name .. " language server clients")
    eq(f.foldmethod, "expr", name .. " foldmethod")
    check(f.foldenable, name .. ": folding is off")
    eq(f.notes, 0, name .. " notices")
    check(f.completion ~= false, name .. ": completion is off")
    check(f.ibl_active ~= false, name .. ": indent guides are off")
  end
end)

test("bigfile: a file over the size limit and a minified file turn the heavy features off", function()
  local r = bigfile_boot(nil, { "small.lua", "big.lua", "min.lua" })
  for _, name in ipairs({ "big.lua", "min.lua" }) do
    local f = r.files[name]
    eq(f.ft, "bigfile", name .. " filetype")
    check(not f.treesitter, name .. ": Tree-sitter highlighting is on")
    eq(f.clients, 0, name .. " language server clients")
    eq(f.foldmethod, "manual", name .. " foldmethod")
    check(not f.foldenable, name .. ": folding is on")
    eq(f.completion, false, name .. " completion")
    eq(f.snacks_indent, false, name .. " snacks indent guides")
    eq(f.ibl_active, false, name .. " indent-blankline")
    eq(f.syntax, "lua", name .. " regular syntax highlighting")
    eq(f.notes, 1, name .. " notices")
    check(f.note:find(name, 1, true), name .. " notice does not name the file: " .. tostring(f.note))
  end
  -- The same session still treats a regular file normally.
  local s = r.files["small.lua"]
  eq(s.ft, "lua", "small.lua filetype")
  check(s.treesitter, "small.lua: Tree-sitter highlighting is off")
  eq(s.clients, 1, "small.lua language server clients")
  eq(s.foldmethod, "expr", "small.lua foldmethod")
end)

test("bigfile: enabled = false leaves big files alone and does not load snacks", function()
  local r = bigfile_boot("return { config = { bigfile = { enabled = false } } }\n", { "big.lua", "min.lua" })
  for _, name in ipairs({ "big.lua", "min.lua" }) do
    local f = r.files[name]
    eq(f.ft, "lua", name .. " filetype")
    check(f.treesitter, name .. ": Tree-sitter highlighting is off")
    eq(f.clients, 1, name .. " language server clients")
    eq(f.foldmethod, "expr", name .. " foldmethod")
    eq(f.notes, 0, name .. " notices")
  end
  check(not r.snacks_loaded, "snacks.nvim was loaded for the guard")
end)

test("bigfile: notify = false keeps the guard but hides the notice", function()
  local r = bigfile_boot("return { config = { bigfile = { notify = false } } }\n", { "big.lua" })
  local f = r.files["big.lua"]
  eq(f.ft, "bigfile", "filetype")
  eq(f.foldmethod, "manual", "foldmethod")
  eq(f.clients, 0, "language server clients")
  eq(f.notes, 0, "notices")
end)

test("bigfile: size and line_length set the limits", function()
  -- medium.lua is about 20 KB with short lines: regular by default (first
  -- test), big with a 10 KB limit.
  local r =
    bigfile_boot("return { config = { bigfile = { size = 10000 } } }\n", { "small.lua", "medium.lua", "big.lua" })
  eq(r.files["medium.lua"].ft, "bigfile", "medium.lua with size = 10000")
  eq(r.files["small.lua"].ft, "lua", "small.lua with size = 10000")
  eq(r.files["big.lua"].ft, "bigfile", "big.lua with size = 10000")
  -- A larger size limit lets big.lua through; min.lua still counts as
  -- minified until line_length is raised too.
  r = bigfile_boot("return { config = { bigfile = { size = 100 * 1024 * 1024 } } }\n", { "big.lua", "min.lua" })
  eq(r.files["big.lua"].ft, "lua", "big.lua with size = 100 MB")
  eq(r.files["min.lua"].ft, "bigfile", "min.lua with size = 100 MB")
  r = bigfile_boot(
    "return { config = { bigfile = { size = 100 * 1024 * 1024, line_length = 100000 } } }\n",
    { "big.lua", "min.lua" }
  )
  eq(r.files["big.lua"].ft, "lua", "big.lua with both limits raised")
  eq(r.files["min.lua"].ft, "lua", "min.lua with line_length = 100000")
end)

test("bigfile: a user's indent_blankline exclude list still skips big files", function()
  local r = bigfile_boot(
    'return { config = { indent_blankline = { exclude = { filetypes = { "help" } } } } }\n',
    { "small.lua", "big.lua" }
  )
  eq(r.files["big.lua"].ft, "bigfile", "filetype")
  eq(r.files["big.lua"].ibl_active, false, "indent-blankline in the big file")
  check(r.files["small.lua"].ibl_active ~= false, "indent-blankline is off in a regular file")
end)

test("bigfile: an unknown option is reported", function()
  local box = new_box()
  write(box.user_file, "return { config = { bigfile = { sizee = 1 } } }\n")
  local r = boot(box)
  local all = table.concat(r.issues, "\n")
  check(all:find("`config%.bigfile%.sizee` %(did you mean `config%.bigfile%.size`%?%)"), all)
end)

------------------------------------------------------------------------------
-- Opening a folder: "nvim ." opens neo-tree (not Neovim 0.13's built-in
-- directory browser, runtime/plugin/dir.lua)
------------------------------------------------------------------------------

local OPEN_DIR_PROBE = [[
vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    vim.defer_fn(function()
      local R = { wins = {}, bufs = {} }
      for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        local b = vim.api.nvim_win_get_buf(w)
        R.wins[#R.wins + 1] = { ft = vim.bo[b].filetype, builtin_dir = vim.b[b].nvim_dir ~= nil }
      end
      for _, b in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(b) then
          R.bufs[#R.bufs + 1] = { ft = vim.bo[b].filetype, builtin_dir = vim.b[b].nvim_dir ~= nil }
        end
      end
      vim.fn.writefile({ vim.json.encode(R) }, vim.env.CODEART_TEST_OUT)
      vim.cmd("qa!")
    end, 1500)
  end,
})
]]

---Start CodeArt in "box" from "cwd" with "args" and return the windows and buffers after VimEnter.
local function open_with_args(box, cwd, args)
  local outfile = vim.fs.joinpath(box.dir, "open.json")
  os.remove(outfile)
  local probe = vim.fs.joinpath(box.dir, "open_probe.lua")
  write(probe, OPEN_DIR_PROBE)
  local env = {
    XDG_CONFIG_HOME = box.xdg_config,
    XDG_STATE_HOME = vim.fs.joinpath(box.dir, "state"),
    XDG_CACHE_HOME = vim.fs.joinpath(box.dir, "cache"),
    NVIM_APPNAME = APPNAME,
    CODEART_TEST_OUT = outfile,
  }
  local cmd = { NVIM, "--headless", "--cmd", "luafile " .. probe }
  vim.list_extend(cmd, args)
  local res = vim.system(cmd, { text = true, env = env, cwd = cwd }):wait(120000)
  local json = read(outfile)
  assert(json, "child Neovim wrote no result (exit " .. tostring(res.code) .. "):\n" .. (res.stderr or ""))
  return vim.json.decode(json)
end

local function open_dir_fixture()
  local dir = vim.fs.joinpath(TMP, "opendir")
  vim.fn.mkdir(vim.fs.joinpath(dir, "sub"), "p")
  write(vim.fs.joinpath(dir, "a.txt"), "hi\n")
  return dir
end

local function has_window(r, ft)
  for _, w in ipairs(r.wins) do
    if w.ft == ft then
      return true
    end
  end
  return false
end

local function has_builtin_dir(r)
  for _, list in ipairs({ r.wins, r.bufs }) do
    for _, b in ipairs(list) do
      if b.builtin_dir then
        return true
      end
    end
  end
  return false
end

test("open folder: nvim . opens neo-tree, not Neovim 0.13's built-in directory browser", function()
  local dir = open_dir_fixture()
  for _, args in ipairs({ { "." }, { ".", "a.txt" } }) do
    local r = open_with_args(new_box(), dir, args)
    local label = "nvim " .. table.concat(args, " ")
    check(has_window(r, "neo-tree"), label .. " did not open neo-tree: " .. vim.inspect(r))
    check(not has_builtin_dir(r), label .. " opened the built-in directory browser: " .. vim.inspect(r))
  end
end)

test("open folder: nvim <dir> and :edit <dir> do not open the built-in directory browser", function()
  local dir = open_dir_fixture()
  local r = open_with_args(new_box(), TMP, { dir })
  check(not has_builtin_dir(r), "nvim <dir> opened the built-in directory browser: " .. vim.inspect(r))
  -- :edit on a folder after startup.
  local box = new_box()
  local outfile = vim.fs.joinpath(box.dir, "edit.json")
  local probe = vim.fs.joinpath(box.dir, "edit_probe.lua")
  write(
    probe,
    ([[
vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = function()
  vim.defer_fn(function()
    vim.cmd("edit %s")
    vim.wait(500)
    local b = vim.api.nvim_get_current_buf()
    local R = { ft = vim.bo[b].filetype, builtin_dir = vim.b[b].nvim_dir ~= nil, lines = vim.api.nvim_buf_get_lines(b, 0, -1, false) }
    vim.fn.writefile({ vim.json.encode(R) }, vim.env.CODEART_TEST_OUT)
    vim.cmd("qa!")
  end, 1000)
end })
]]):format(vim.fs.joinpath(dir, "sub"))
  )
  local res = vim
    .system({ NVIM, "--headless", "a.txt", "--cmd", "luafile " .. probe }, {
      text = true,
      cwd = dir,
      env = {
        XDG_CONFIG_HOME = box.xdg_config,
        XDG_STATE_HOME = vim.fs.joinpath(box.dir, "state"),
        XDG_CACHE_HOME = vim.fs.joinpath(box.dir, "cache"),
        NVIM_APPNAME = APPNAME,
        CODEART_TEST_OUT = outfile,
      },
    })
    :wait(120000)
  local json = read(outfile)
  assert(json, "child Neovim wrote no result (exit " .. tostring(res.code) .. ")")
  local e = vim.json.decode(json)
  check(not e.builtin_dir, ":edit <dir> opened the built-in directory browser: " .. vim.inspect(e))
  eq(e.lines, { "" }, ":edit <dir> shows a listing")
end)

------------------------------------------------------------------------------
-- config.multicursor (VS Code style next / all matches, Neovim 0.13 multicursor)
------------------------------------------------------------------------------

local MULTICURSOR_PROBE = [=[
local function keymap(mode, lhs)
  local m = vim.fn.maparg(lhs, mode, false, true)
  return (m.callback or (m.rhs and m.rhs ~= "")) and (m.desc or "") or false
end
R.maps = {
  next_n = keymap("n", "<C-n>"), next_x = keymap("x", "<C-n>"),
  all_n = keymap("n", "<A-n>"), all_x = keymap("x", "<A-n>"),
  alt_n = keymap("n", "<A-m>"), alt_all = keymap("n", "<A-n>"),
  esc_n = keymap("n", "<Esc>"), esc_x = keymap("x", "<Esc>"),
}
R.supported = vim.fn.has("nvim-0.13") == 1
R.health = run_checkhealth()
-- The no-op on Neovim < 0.13: calling the functions directly must not fail.
require("codeart.multicursor").next()
require("codeart.multicursor").all()
-- Cursors set through the API (works on every version) and what the status
-- line says about them: the count and the text, two extra cursors.
do
  local mc = require("codeart.multicursor")
  vim.cmd("silent! enew!")
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { "foo", "bar", "baz" })
  vim.api.nvim_win_set_cursor(0, { 1, 0 })
  local mcns = vim.api.nvim_create_namespace("nvim.multicursor")
  vim.api.nvim_buf_set_extmark(0, mcns, 1, 0, {})
  vim.api.nvim_buf_set_extmark(0, mcns, 2, 0, {})
  R.direct = {
    count = mc.count(),
    status = mc.statusline(),
    component = require("codeart.plugins.lualine.components").multicursor(),
  }
  vim.api.nvim_buf_clear_namespace(0, mcns, 0, -1)
  R.direct.cleared = mc.statusline()
end
if R.supported and vim.env.CODEART_MC_SCENARIOS == "1" then
  vim.o.ignorecase = true
  local ns = vim.api.nvim_create_namespace("nvim.multicursor")
  local function typed(keys)
    vim.api.nvim_feedkeys(vim.keycode(keys), "xt", false)
  end
  local function fresh(lines, pos)
    vim.cmd("silent! enew!")
    vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    vim.api.nvim_win_set_cursor(0, pos)
  end
  local function snap()
    local a, b = vim.fn.getpos("v"), vim.fn.getpos(".")
    local sel
    if vim.fn.mode() == "v" then
      sel = table.concat(vim.fn.getregion(a, b, { type = "v" }), "\n")
    end
    return {
      cursors = #vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, {}),
      count = require("codeart.multicursor").count(),
      status = require("codeart.multicursor").statusline(),
      component = require("codeart.plugins.lualine.components").multicursor(),
      mode = vim.fn.mode(),
      selection = sel,
      lines = vim.api.nvim_buf_get_lines(0, 0, -1, false),
    }
  end
  local L = { "foo bar foo", "baz foo qux", "foo foobar" }
  R.scenarios = {}
  local function scenario(name, fn)
    local ok, res = pcall(fn)
    R.scenarios[name] = ok and res or { error = tostring(res) }
  end
  scenario("word", function()
    fresh(L, { 1, 1 })
    typed("<C-n>")
    return snap()
  end)
  scenario("next", function()
    fresh(L, { 1, 1 })
    typed("<C-n><C-n>")
    local two = snap()
    typed("<C-n><C-n>")
    local four = snap()
    typed("cX<Esc>")
    local edited = snap()
    typed("u")
    return { two = two, four = four, edited = edited, undone = snap() }
  end)
  scenario("wrap", function()
    fresh({ "foo Foo foo", "x foo", "FOO" }, { 2, 3 })
    typed("<C-n><C-n><C-n>")
    local three = snap()
    typed("cY<Esc>")
    return { three = three, edited = snap() }
  end)
  scenario("all_word", function()
    fresh(L, { 2, 5 })
    typed("<A-n>")
    local all = snap()
    typed("cX<Esc>")
    return { all = all, edited = snap() }
  end)
  scenario("all_selection", function()
    fresh({ "foobar foo barfoo", "foo" }, { 1, 0 })
    typed("vll<A-n>")
    local all = snap()
    typed("cQ<Esc>")
    return { all = all, edited = snap() }
  end)
  scenario("next_selection", function()
    fresh({ "foobar foo barfoo", "foo" }, { 1, 0 })
    typed("vll<C-n><C-n>")
    local three = snap()
    typed("cQ<Esc>")
    return { three = three, edited = snap() }
  end)
  scenario("multiline", function()
    fresh({ "a b", "c d", "a b", "c d", "a b" }, { 1, 0 })
    typed("vjl<C-n>")
    local one = snap()
    typed("cZ<Esc>")
    return { one = one, edited = snap() }
  end)
  scenario("single_match", function()
    fresh({ "foo bar" }, { 1, 0 })
    typed("<C-n><C-n>")
    return snap()
  end)
  scenario("linewise_all", function()
    fresh({ "foo", "xfoo", "foo", "foobar", " foo" }, { 1, 1 })
    typed("V<A-n>")
    local all = snap()
    typed("cX<Esc>")
    return { all = all, edited = snap() }
  end)
  scenario("linewise_next", function()
    fresh({ "foo", "xfoo", "foo", "foobar", " foo", "foo" }, { 1, 1 })
    typed("V<C-n>")
    local one = snap()
    typed("<C-n>")
    local two = snap()
    typed("<C-n>")
    local three = snap()
    typed("cX<Esc>")
    return { one = one, two = two, three = three, edited = snap() }
  end)
  scenario("linewise_multi", function()
    fresh({ "a b", "c", "zz", "a b", "c", "a b", "c d" }, { 1, 0 })
    typed("Vj<C-n>")
    local one = snap()
    typed("cX<Esc>")
    local edited = snap()
    fresh({ "a b", "c", "zz", "a b", "c", "a b", "c d" }, { 1, 0 })
    typed("Vj<A-n>")
    local all = snap()
    typed("cX<Esc>")
    return { one = one, edited = edited, all = all, all_edited = snap() }
  end)
  scenario("linewise_blank", function()
    fresh({ "", "a", "" }, { 1, 0 })
    typed("V<A-n>")
    return snap()
  end)
  scenario("block_single", function()
    fresh({ "foobar foo barfoo", "foo" }, { 1, 0 })
    typed("<C-v>ll<C-n><C-n>")
    local three = snap()
    typed("cQ<Esc>")
    local edited = snap()
    fresh({ "foobar foo barfoo", "foo" }, { 1, 0 })
    typed("<C-v>ll<A-n>")
    local all = snap()
    typed("cQ<Esc>")
    return { three = three, edited = edited, all = all, all_edited = snap() }
  end)
  scenario("block_multi", function()
    fresh({ "foobar", "foo" }, { 1, 0 })
    typed("<C-v>j<C-n>")
    local next_ = snap()
    typed("<C-v>j<A-n>")
    return { next = next_, all = snap(), lines = vim.api.nvim_buf_get_lines(0, 0, -1, false) }
  end)
  scenario("q_toggle", function()
    fresh(L, { 1, 0 })
    typed("Q")
    local on_primary = snap()
    typed("j")
    local two = snap()
    typed("Q")
    typed("j")
    local three = snap()
    typed("Q")
    local toggled_off = snap()
    typed("<C-l>")
    return { on_primary = on_primary, two = two, three = three, toggled_off = toggled_off, cleared = snap() }
  end)
  scenario("clear", function()
    fresh(L, { 1, 0 })
    typed("<A-n>")
    typed("<Esc><C-l>")
    return snap()
  end)
  scenario("esc_clear", function()
    fresh(L, { 1, 0 })
    typed("<A-n>")
    local visual = snap()
    typed("<Esc>")
    local left_visual = snap()
    typed("<Esc>")
    local cleared = snap()
    typed("l")
    local moved = snap()
    -- <C-l> still clears.
    fresh(L, { 1, 0 })
    typed("<A-n><Esc>l<C-l>")
    local ctrl_l = snap()
    -- After <C-n> adds a cursor, <Esc> leaves Visual mode, the next <Esc> clears.
    fresh(L, { 1, 0 })
    typed("<C-n><C-n><Esc>")
    local next_visual_esc = snap()
    typed("<Esc>")
    return {
      visual = visual,
      left_visual = left_visual,
      cleared = cleared,
      moved = moved,
      ctrl_l = ctrl_l,
      next_visual_esc = next_visual_esc,
      next_cleared = snap(),
    }
  end)
  scenario("esc_plain", function()
    -- No extra cursors: <Esc> in Normal mode does what it did before (nothing).
    fresh(L, { 2, 5 })
    vim.o.hlsearch = true
    typed("/foo<CR>")
    typed("<Esc>")
    local plain = snap()
    plain.hlsearch = vim.v.hlsearch
    plain.pos = vim.api.nvim_win_get_cursor(0)
    -- A pending operator is cancelled by <Esc>, as before.
    fresh(L, { 1, 0 })
    typed("d<Esc>")
    plain.after_d_esc = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    return plain
  end)
end
]=]

local function multicursor_boot(settings, scenarios)
  local box = new_box()
  box.env = { CODEART_MC_SCENARIOS = scenarios and "1" or "0" }
  write(box.user_file, settings or "return {}\n")
  return boot(box, MULTICURSOR_PROBE)
end

local MULTICURSOR_ON = "return { config = { multicursor = { enabled = true } } }\n"

test("multicursor: off by default, nothing is mapped", function()
  local r = multicursor_boot(nil, false)
  eq(r.maps.next_n, false, "<C-n> in Normal mode")
  eq(r.maps.next_x, false, "<C-n> in Visual mode")
  eq(r.maps.all_n, false, "<A-n> in Normal mode")
  eq(r.maps.all_x, false, "<A-n> in Visual mode")
  check(r.health:find("Multicursor keys are off", 1, true), r.health)
  check(not has_note(r, ".", ERROR), "unexpected error notification")
end)

test("multicursor: enabled maps the keys on Neovim 0.13 or later", function()
  if vim.fn.has("nvim-0.13") == 0 then
    error("SKIP needs Neovim 0.13", 0)
  end
  local r = multicursor_boot(MULTICURSOR_ON, false)
  for _, k in ipairs({ "next_n", "next_x", "all_n", "all_x" }) do
    check(type(r.maps[k]) == "string" and r.maps[k]:find("Multicursor", 1, true), k .. " is not mapped")
  end
  check(r.health:find("Multicursor keys are on", 1, true), r.health)
  check(r.health:find("<C-n> selects the word / adds the next match", 1, true), r.health)
  check(r.health:find("<A-n> adds every match", 1, true), r.health)
  check(not has_note(r, ".", ERROR), "unexpected error notification")
end)

test("multicursor: keys can be changed or turned off", function()
  if vim.fn.has("nvim-0.13") == 0 then
    error("SKIP needs Neovim 0.13", 0)
  end
  local r = multicursor_boot(
    'return { config = { multicursor = { enabled = true, keys = { next = "<A-m>", all = false } } } }\n',
    false
  )
  check(type(r.maps.alt_n) == "string", "<A-m> is not mapped")
  eq(r.maps.next_n, false, "<C-n> still mapped")
  eq(r.maps.all_n, false, "<A-n> still mapped")
  check(r.health:find("<A-m> selects the word / adds the next match", 1, true), r.health)
end)

test("multicursor: enabled on Neovim 0.12 maps nothing and says why in :checkhealth", function()
  if vim.fn.has("nvim-0.13") == 1 then
    error("SKIP only Neovim 0.12 and older have no multicursor", 0)
  end
  local r = multicursor_boot(MULTICURSOR_ON, false)
  eq(r.maps.next_n, false, "<C-n> in Normal mode")
  eq(r.maps.all_x, false, "<A-n> in Visual mode")
  check(r.health:find("Neovim 0.13 or later is needed", 1, true), r.health)
  check(not has_note(r, ".", ERROR), "unexpected error notification")
end)

test("multicursor: next selects the word, then adds the next match; edits and undo cover every cursor", function()
  if vim.fn.has("nvim-0.13") == 0 then
    error("SKIP needs Neovim 0.13", 0)
  end
  local r = multicursor_boot(MULTICURSOR_ON, true)
  local S = r.scenarios
  for name, s in pairs(S) do
    check(not s.error, name .. ": " .. tostring(s.error))
  end
  local L = { "foo bar foo", "baz foo qux", "foo foobar" }
  -- Normal mode: the word under the cursor is selected, no cursor yet.
  eq(S.word.mode, "v", "mode after the first <C-n>")
  eq(S.word.selection, "foo", "selected word")
  eq(S.word.cursors, 0, "cursors after the first <C-n>")
  -- Visual mode: one more match per press (whole words only: "foobar" is skipped).
  eq(S.next.two.cursors, 1, "cursors after two presses")
  eq(S.next.four.cursors, 3, "cursors after four presses")
  eq(S.next.four.selection, "foo", "selection after four presses")
  eq(S.next.edited.lines, { "X bar X", "baz X qux", "X foobar" }, "text after cX")
  eq(S.next.edited.cursors, 3, "cursors after cX")
  eq(S.next.undone.lines, L, "undo restores every edit at once")
  -- It wraps around, ignores 'ignorecase' and skips matches that have a cursor.
  eq(S.wrap.three.cursors, 2, "cursors after wrapping")
  eq(S.wrap.edited.lines, { "Y Foo Y", "x Y", "FOO" }, "text after wrapping")
  -- A match that is the only one: a notice, the selection is kept.
  eq(S.single_match.mode, "v", "mode with a single match")
  eq(S.single_match.cursors, 0, "cursors with a single match")
  check(has_note(r, "no more matches"), "no notice for the last match")
end)

test("multicursor: all puts a cursor on every match of the word or the selection", function()
  if vim.fn.has("nvim-0.13") == 0 then
    error("SKIP needs Neovim 0.13", 0)
  end
  local S = multicursor_boot(MULTICURSOR_ON, true).scenarios
  for name, s in pairs(S) do
    check(not s.error, name .. ": " .. tostring(s.error))
  end
  eq(S.all_word.all.cursors, 3, "extra cursors for the word (the fourth match is the primary cursor)")
  eq(S.all_word.all.mode, "v", "mode")
  eq(S.all_word.edited.lines, { "X bar X", "baz X qux", "X foobar" }, "text after cX on the word")
  -- A selection you make yourself matches anywhere, "foobar" and "barfoo" included.
  eq(S.all_selection.all.cursors, 3, "extra cursors for the selection (four matches)")
  eq(S.all_selection.edited.lines, { "Qbar Q barQ", "Q" }, "text after cQ on the selection")
  eq(S.next_selection.three.cursors, 2, "cursors after next on a selection")
  eq(S.next_selection.edited.lines, { "Qbar Q barQ", "foo" }, "text after next, next and cQ")
  -- A selection over two lines.
  eq(S.multiline.one.cursors, 1, "cursors for a two-line selection")
  eq(S.multiline.edited.lines, { "Zd", "Zd", "a b" }, "text after cZ")
  -- <C-l> clears them.
  eq(S.clear.cursors, 0, "cursors after <C-l>")
end)

test("multicursor: linewise Visual (V) matches whole lines, with next and all", function()
  if vim.fn.has("nvim-0.13") == 0 then
    error("SKIP needs Neovim 0.13", 0)
  end
  local r = multicursor_boot(MULTICURSOR_ON, true)
  local S = r.scenarios
  for name, s in pairs(S) do
    check(not s.error, name .. ": " .. tostring(s.error))
  end
  -- all: only the lines that are exactly "foo" (not "xfoo", "foobar", " foo").
  eq(S.linewise_all.all.cursors, 1, "extra cursors for the linewise all")
  eq(S.linewise_all.edited.lines, { "X", "xfoo", "X", "foobar", " foo" }, "text after linewise all and cX")
  -- next: one more whole line per press, and the later presses stay whole-line.
  eq(S.linewise_next.one.cursors, 1, "extra cursors after V <C-n>")
  eq(S.linewise_next.two.cursors, 2, "extra cursors after the second <C-n>")
  eq(S.linewise_next.three.cursors, 2, "extra cursors after the third <C-n> (no whole-line match left)")
  eq(S.linewise_next.edited.lines, { "X", "xfoo", "X", "foobar", " foo", "X" }, "text after linewise next and cX")
  check(has_note(r, "no more matches"), "no notice for the last linewise match")
  -- two lines selected with Vj.
  eq(S.linewise_multi.one.cursors, 1, "extra cursors after Vj <C-n>")
  eq(S.linewise_multi.edited.lines, { "X", "zz", "X", "a b", "c d" }, "text after Vj next and cX")
  eq(S.linewise_multi.all.cursors, 1, "extra cursors after Vj <A-n>")
  eq(S.linewise_multi.all_edited.lines, { "X", "zz", "X", "a b", "c d" }, "text after Vj all and cX")
  -- a blank line: nothing to match, no error, the selection stays.
  eq(S.linewise_blank.cursors, 0, "cursors for a blank line")
  eq(S.linewise_blank.mode, "V", "mode after a blank line")
end)

test("multicursor: a single-line Visual block (<C-v>) works like v, a multi-line block warns", function()
  if vim.fn.has("nvim-0.13") == 0 then
    error("SKIP needs Neovim 0.13", 0)
  end
  local r = multicursor_boot(MULTICURSOR_ON, true)
  local S = r.scenarios
  for name, s in pairs(S) do
    check(not s.error, name .. ": " .. tostring(s.error))
  end
  eq(S.block_single.three.cursors, 2, "extra cursors after block next, next")
  eq(S.block_single.edited.lines, { "Qbar Q barQ", "foo" }, "text after block next and cQ")
  eq(S.block_single.all.cursors, 3, "extra cursors after block all")
  eq(S.block_single.all_edited.lines, { "Qbar Q barQ", "Q" }, "text after block all and cQ")
  eq(S.block_multi.next.cursors, 0, "cursors after a multi-line block and next")
  eq(S.block_multi.all.cursors, 0, "cursors after a multi-line block and all")
  eq(S.block_multi.lines, { "foobar", "foo" }, "buffer after a multi-line block")
  check(has_note(r, "multi%-line Visual block"), "no warning for a multi-line block")
  check(not has_note(r, ".", ERROR), "unexpected error notification")
end)

test("multicursor: the status line counts the cursors and is empty without extra ones", function()
  if vim.fn.has("nvim-0.13") == 0 then
    error("SKIP needs Neovim 0.13", 0)
  end
  local r = multicursor_boot(MULTICURSOR_ON, true)
  local S = r.scenarios
  for name, s in pairs(S) do
    check(not s.error, name .. ": " .. tostring(s.error))
  end
  local icon = "\u{f05e7}"
  -- The count is the extra cursors (the extmarks) plus the primary cursor.
  eq(S.word.status, "", "status after the first <C-n> (selection only, no cursor)")
  eq(S.word.count, 0, "count after the first <C-n>")
  eq(S.next.two.cursors, 1, "extmarks after two presses")
  eq(S.next.two.count, 2, "count after two presses")
  eq(S.next.two.status, icon .. " 2", "status after two presses")
  eq(S.next.four.count, 4, "count after four presses (three extmarks plus the primary cursor)")
  eq(S.next.four.status, icon .. " 4", "status after four presses")
  eq(S.next.edited.status, icon .. " 4", "status after cX (the cursors stay)")
  eq(S.next.four.component, icon .. " 4", "the lualine component shows the same text")
  eq(S.all_word.all.status, icon .. " 4", "status after <A-n> on a word")
  eq(S.all_selection.all.status, icon .. " 4", "status after <A-n> on a selection")
  eq(S.linewise_all.all.status, icon .. " 2", "status after a linewise <A-n>")
  -- A single match, or a selection only: no extra cursor, nothing shown.
  eq(S.single_match.status, "", "status with a single match")
  eq(S.linewise_blank.status, "", "status for a blank line")
  eq(S.block_multi.all.status, "", "status after a rejected multi-line block")
  -- Q: a cursor at the primary cursor is the same place, so it is one cursor
  -- until the primary cursor moves away.
  eq(S.q_toggle.on_primary.cursors, 1, "extmarks after Q")
  eq(S.q_toggle.on_primary.status, "", "status with Q on the primary cursor")
  eq(S.q_toggle.two.status, icon .. " 2", "status after Q and j")
  eq(S.q_toggle.three.status, icon .. " 3", "status after Q, j, Q, j")
  eq(S.q_toggle.toggled_off.status, icon .. " 3", "status after Q on a cursor of its own (still three places)")
  -- <C-l> clears the cursors and the text with them.
  eq(S.clear.cursors, 0, "extmarks after <C-l>")
  eq(S.clear.status, "", "status after <C-l>")
  eq(S.clear.component, "", "component after <C-l>")
  eq(S.q_toggle.cleared.status, "", "status after <C-l> following Q")
  eq(r.direct.count, 3, "count for two extmarks set through the API")
  eq(r.direct.status, icon .. " 3", "status for cursors set through the API")
  eq(r.direct.cleared, "", "status after the namespace is cleared")
  check(not has_note(r, ".", ERROR), "unexpected error notification")
end)

test("multicursor: statusline = false hides the count, statusline_icon changes the icon", function()
  if vim.fn.has("nvim-0.13") == 0 then
    error("SKIP needs Neovim 0.13", 0)
  end
  local off = multicursor_boot("return { config = { multicursor = { enabled = true, statusline = false } } }\n", true)
  for name, s in pairs(off.scenarios) do
    check(not s.error, name .. ": " .. tostring(s.error))
  end
  -- The cursors themselves are not affected.
  eq(off.scenarios.all_word.all.cursors, 3, "extmarks with statusline = false")
  eq(off.scenarios.all_word.all.status, "", "status with statusline = false")
  eq(off.scenarios.all_word.all.component, "", "component with statusline = false")
  eq(off.direct.status, "", "status for API cursors with statusline = false")
  check(off.health:find("Multicursor keys are on", 1, true), off.health)
  check(not off.health:find("the status line shows", 1, true), off.health)
  local plain =
    multicursor_boot('return { config = { multicursor = { enabled = true, statusline_icon = "MC" } } }\n', true)
  eq(plain.scenarios.all_word.all.status, "MC 4", "status with statusline_icon = MC")
  eq(plain.direct.status, "MC 3", "status for API cursors with statusline_icon = MC")
  check(plain.health:find("the status line shows the number of cursors", 1, true), plain.health)
  local bare =
    multicursor_boot('return { config = { multicursor = { enabled = true, statusline_icon = "" } } }\n', false)
  eq(bare.direct.status, "3", "status with an empty statusline_icon")
  check(not has_note(plain, ".", ERROR) and not has_note(off, ".", ERROR), "unexpected error notification")
end)

test("multicursor: the status line stays empty when config.multicursor is off", function()
  -- Cursors placed through the API on a version that has them (0.13): the
  -- module still says nothing unless config.multicursor.enabled is true.
  local r = multicursor_boot(nil, false)
  eq(r.direct.status, "", "status with multicursor off by default")
  eq(r.direct.component, "", "component with multicursor off by default")
  local explicit = multicursor_boot("return { config = { multicursor = { enabled = false } } }\n", false)
  eq(explicit.direct.status, "", "status with enabled = false")
  check(not has_note(r, ".", ERROR) and not has_note(explicit, ".", ERROR), "unexpected error notification")
end)

test("multicursor: the status line is a quiet no-op on Neovim 0.12", function()
  if vim.fn.has("nvim-0.13") == 1 then
    error("SKIP only Neovim 0.12 and older have no multicursor", 0)
  end
  local r = multicursor_boot(MULTICURSOR_ON, false)
  eq(r.direct.count, 0, "count on Neovim < 0.13")
  eq(r.direct.status, "", "status on Neovim < 0.13")
  eq(r.direct.component, "", "component on Neovim < 0.13")
  check(not has_note(r, ".", ERROR), "unexpected error notification")
end)

test("multicursor: an unknown option is reported", function()
  local box = new_box()
  write(box.user_file, "return { config = { multicursor = { enabld = true, keys = { nxt = '<C-n>' } } } }\n")
  local r = boot(box)
  local all = table.concat(r.issues, "\n")
  check(all:find("config%.multicursor%.enabld", 1), all)
  check(all:find("config%.multicursor%.keys%.nxt", 1), all)
end)

test("multicursor: <Esc> in Normal mode clears the cursors, and only then", function()
  if vim.fn.has("nvim-0.13") == 0 then
    error("SKIP needs Neovim 0.13", 0)
  end
  local r = multicursor_boot(MULTICURSOR_ON, true)
  local S = r.scenarios
  for name, s in pairs(S) do
    check(not s.error, name .. ": " .. tostring(s.error))
  end
  check(
    type(r.maps.esc_n) == "string" and r.maps.esc_n:find("Multicursor", 1, true),
    "<Esc> is not mapped in Normal mode"
  )
  eq(r.maps.esc_x, false, "<Esc> mapped in Visual mode")
  local E = S.esc_clear
  eq(E.visual.mode, "v", "mode after <A-n>")
  eq(E.visual.cursors, 3, "extra cursors after <A-n>")
  -- <Esc> in Visual mode leaves Visual mode and keeps the cursors.
  eq(E.left_visual.mode, "n", "mode after <Esc> in Visual mode")
  eq(E.left_visual.cursors, 3, "extra cursors after <Esc> in Visual mode")
  -- <Esc> in Normal mode clears them, and the status line count with them.
  eq(E.cleared.cursors, 0, "extra cursors after <Esc> in Normal mode")
  eq(E.cleared.status, "", "status after <Esc> in Normal mode")
  eq(E.cleared.component, "", "component after <Esc> in Normal mode")
  eq(E.moved.cursors, 0, "extra cursors stay cleared after moving")
  eq(E.ctrl_l.cursors, 0, "extra cursors after <C-l>")
  eq(E.next_visual_esc.cursors, 1, "extra cursors after <C-n><C-n><Esc>")
  eq(E.next_visual_esc.mode, "n", "mode after <C-n><C-n><Esc>")
  eq(E.next_cleared.cursors, 0, "extra cursors after the next <Esc>")
  -- Without extra cursors, <Esc> is unchanged.
  local P = S.esc_plain
  eq(P.mode, "n", "mode after a plain <Esc>")
  eq(P.hlsearch, 1, "a plain <Esc> does not touch the search highlight")
  eq(P.after_d_esc, { "foo bar foo", "baz foo qux", "foo foobar" }, "d<Esc> still cancels the operator")
  check(not has_note(r, ".", ERROR), "unexpected error notification")
end)

test("multicursor: <Esc> in Normal mode is not mapped when config.multicursor is off", function()
  local r = multicursor_boot(nil, false)
  eq(r.maps.esc_n, false, "<Esc> mapped with multicursor off")
  local explicit = multicursor_boot("return { config = { multicursor = { enabled = false } } }\n", false)
  eq(explicit.maps.esc_n, false, "<Esc> mapped with enabled = false")
end)

test("multicursor: an earlier <Esc> mapping still runs when there is nothing to clear", function()
  if vim.fn.has("nvim-0.13") == 0 then
    error("SKIP needs Neovim 0.13", 0)
  end
  local box = new_box()
  box.env = { CODEART_MC_SCENARIOS = "0" }
  write(box.user_file, MULTICURSOR_ON)
  -- An <Esc> mapping defined before init.lua runs (--cmd), like a mapping
  -- from a plugin loaded before CodeArt's key maps.
  box.cmd = 'lua vim.keymap.set("n", "<Esc>", function() vim.g.esc_before = (vim.g.esc_before or 0) + 1 end)'
  local r = boot(
    box,
    [=[
R.esc_desc = vim.fn.maparg("<Esc>", "n", false, true).desc
local ns = vim.api.nvim_create_namespace("nvim.multicursor")
local function typed(keys) vim.api.nvim_feedkeys(vim.keycode(keys), "xt", false) end
vim.cmd("silent! enew!")
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "foo bar foo", "baz foo qux", "foo foobar" })
vim.api.nvim_win_set_cursor(0, { 1, 0 })
typed("<Esc>")
R.plain = vim.g.esc_before or 0
typed("<A-n><Esc>")
typed("<Esc>")
R.after_clear = { before = vim.g.esc_before or 0, cursors = #vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, {}) }
typed("<Esc>")
R.after_clear_again = vim.g.esc_before or 0
]=]
  )
  eq(r.esc_desc, "Multicursor: clear cursors (otherwise <Esc>)", "<Esc> mapping")
  eq(r.plain, 1, "the earlier mapping runs on a plain <Esc>")
  eq(r.after_clear.cursors, 0, "extra cursors after <Esc> in Normal mode")
  eq(r.after_clear.before, 1, "the earlier mapping does not run on the <Esc> that clears")
  eq(r.after_clear_again, 2, "the earlier mapping runs again once the cursors are cleared")
end)

test("multicursor: <Esc> in Normal mode clears the cursors when <C-l> is mapped to something else", function()
  if vim.fn.has("nvim-0.13") == 0 then
    error("SKIP needs Neovim 0.13", 0)
  end
  local box = new_box()
  write(box.user_file, MULTICURSOR_ON)
  -- A user mapping for window navigation, as in user/keymaps.lua (loaded
  -- after CodeArt's key maps). It replaces Neovim 0.13's built-in <C-l>.
  vim.fn.mkdir(box.user_dir, "p")
  write(vim.fs.joinpath(box.user_dir, "keymaps.lua"), 'vim.keymap.set("n", "<C-l>", "<C-w>l")\n')
  local r = boot(
    box,
    [=[
local ns = vim.api.nvim_create_namespace("nvim.multicursor")
local function typed(keys) vim.api.nvim_feedkeys(vim.keycode(keys), "xt", false) end
local function cursors() return #vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, {}) end
R.ctrl_l = vim.fn.maparg("<C-l>", "n")
-- A split, starting in the left window, so <C-w>l would move to the right one.
vim.cmd("silent! enew!")
vim.cmd("vsplit")
vim.cmd("wincmd h")
local left = vim.api.nvim_get_current_win()
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "foo bar foo", "baz foo qux", "foo foobar" })
vim.api.nvim_win_set_cursor(0, { 1, 0 })
typed("<A-n>")
typed("<Esc>")
R.before = cursors()
typed("<Esc>")
R.after = { cursors = cursors(), moved = vim.api.nvim_get_current_win() ~= left, mode = vim.fn.mode() }
-- The status line count goes away with the cursors.
R.status = require("codeart.multicursor").statusline()
-- Without extra cursors, <Esc> still does what it did before.
typed("<Esc>")
R.plain_moved = vim.api.nvim_get_current_win() ~= left
]=]
  )
  check(r.ctrl_l:lower() == "<c-w>l", "the user <C-l> mapping: " .. tostring(r.ctrl_l))
  eq(r.before, 3, "extra cursors before <Esc> in Normal mode")
  eq(r.after.cursors, 0, "extra cursors after <Esc> in Normal mode with <C-l> mapped to <C-w>l")
  eq(r.after.moved, false, "<Esc> moved to the other window")
  eq(r.after.mode, "n", "mode after <Esc>")
  eq(r.status, "", "status after <Esc>")
  eq(r.plain_moved, false, "a plain <Esc> moved to the other window")
  check(not has_note(r, ".", ERROR), "unexpected error notification")
end)

test("multicursor: <Esc> in Normal mode is not mapped on Neovim 0.12", function()
  if vim.fn.has("nvim-0.13") == 1 then
    error("SKIP only Neovim 0.12 and older have no multicursor", 0)
  end
  local r = multicursor_boot(MULTICURSOR_ON, false)
  eq(r.maps.esc_n, false, "<Esc> mapped on Neovim < 0.13")
  check(not has_note(r, ".", ERROR), "unexpected error notification")
end)

------------------------------------------------------------------------------
-- lspsaga (opt-in since 2.3)
------------------------------------------------------------------------------

local LSP_MAPS_PROBE = [[
R.saga_spec = require("lazy.core.config").plugins["lspsaga.nvim"] ~= nil
R.saga_disabled = require("lazy.core.config").spec.disabled["lspsaga.nvim"] ~= nil
-- which-key creates its key maps from the event loop, so wait outside the probe.
_G.__codeart_async = function(R, done)
  require("lazy").load({ plugins = { "which-key.nvim" } })
  local tries = 0
  local function poll()
    tries = tries + 1
    if vim.fn.maparg(vim.g.mapleader .. "la", "n") == "" and tries < 60 then
      return vim.defer_fn(poll, 50)
    end
    R.maps = {}
    for _, lhs in ipairs({ "la", "lh", "lr", "ld", "lgj", "lgk" }) do
      local m = vim.fn.maparg(vim.g.mapleader .. lhs, "n", false, true)
      R.maps[lhs] = m.rhs or (m.callback and "<callback>") or ""
    end
    -- Run the built-in fallbacks against stubs to see what they call.
    R.called = {}
    local stubs = {
      { vim.lsp.buf, "code_action" },
      { vim.lsp.buf, "hover" },
      { vim.lsp.buf, "rename" },
      { vim.diagnostic, "open_float" },
      { vim.diagnostic, "jump" },
    }
    for _, st in ipairs(stubs) do
      local tbl, key = st[1], st[2]
      tbl[key] = function() table.insert(R.called, key) end
    end
    for _, lhs in ipairs({ "la", "lh", "lr", "ld", "lgj", "lgk" }) do
      local cmd = R.maps[lhs]:match("^:(lua .*)<CR>$")
      if cmd then
        pcall(vim.cmd, cmd)
      end
    end
    done()
  end
  poll()
end
]]

test("lspsaga: off by default, maps use vim.lsp.buf / vim.diagnostic", function()
  local box = new_box()
  local r = boot(box, LSP_MAPS_PROBE)
  eq(r.disable.lspsaga, true, "default flag")
  check(not r.saga_spec and r.saga_disabled, "lspsaga is in the Lazy spec")
  eq(r.maps, {
    la = ":lua vim.lsp.buf.code_action()<CR>",
    lh = ":lua vim.lsp.buf.hover()<CR>",
    lr = ":lua vim.lsp.buf.rename()<CR>",
    ld = ":lua vim.diagnostic.open_float()<CR>",
    lgj = ":lua vim.diagnostic.jump({ count = 1, float = true })<CR>",
    lgk = ":lua vim.diagnostic.jump({ count = -1, float = true })<CR>",
  }, "fallback maps")
  eq(r.called, { "code_action", "hover", "rename", "open_float", "jump", "jump" }, "functions called")
end)

test("lspsaga: disable_plugins.lspsaga = false brings it back", function()
  local box = new_box()
  write(box.user_file, "return { disable_plugins = { lspsaga = false } }\n")
  local r = boot(box, LSP_MAPS_PROBE)
  check(r.saga_spec, "lspsaga is not in the Lazy spec")
  eq(r.maps.la, ":Lspsaga code_action<CR>", "code action map")
  eq(r.maps.lh, ":Lspsaga hover_doc<CR>", "hover map")
end)

------------------------------------------------------------------------------
-- Language packs (`languages`)
------------------------------------------------------------------------------

local LANG_PROBE = [[
local L = require("codeart.languages")
R.languages = vim.deepcopy(require("codeart.settings").languages)
R.lang_names = vim.deepcopy(L.names)
R.lang_mason = vim.tbl_map(function(e) return e.name end, L.get_tools().mason)
R.lang_user = {}
for _, p in ipairs(L.packs) do
  R.lang_user[p.name] = { user = p.user == true, description = p.description }
end
R.lang_errors = vim.tbl_keys(L.errors)
R.lang_cmd = vim.fn.exists(":CodeArtLanguages") == 2
R.mason_loaded = package.loaded["mason-registry"] ~= nil
]]

local function lang_warnings(r)
  local out = {}
  for _, n in ipairs(r.notes or {}) do
    if n.msg:find("language pack", 1, true) or n.msg:find("Language pack", 1, true) or n.msg:find("`languages`") then
      out[#out + 1] = n.msg
    end
  end
  return out
end

test("languages: default is the lua pack, no warning, no install without a UI", function()
  local box = new_box()
  local r = boot(box, LANG_PROBE)
  eq(r.languages, { "lua" }, "languages")
  eq(r.lang_names, { "lua" }, "active packs")
  eq(r.lang_mason, { "lua-language-server", "stylua", "local-lua-debugger-vscode" }, "mason packages")
  check(r.lang_cmd, ":CodeArtLanguages missing")
  eq(lang_warnings(r), {}, "warnings")
  eq(r.mason_loaded, false, "mason-registry loaded at startup (headless must not install)")
end)

test("languages: every built-in pack loads and passes validation", function()
  local L = require("codeart.languages")
  local data = vim.fn.stdpath("data")
  local lazy = vim.fs.joinpath(data, "lazy")
  local function has(path)
    return exists(vim.fs.joinpath(lazy, path))
  end
  local plugins = has("nvim-lspconfig") and has("conform.nvim") and has("nvim-lint") and has("nvim-treesitter")
  local ts_queries = vim.fs.joinpath(lazy, "nvim-treesitter", "runtime", "queries")
  eq(#L.builtin, 29, "number of built-in packs")
  for _, name in ipairs(L.builtin) do
    local ok, pack = pcall(require, "codeart.languages." .. name)
    check(ok, name .. ": failed to load: " .. tostring(pack))
    eq(L.validate(pack, name), {}, name .. ": problems")
    eq(pack.name, name, name .. ": name")
    check(type(pack.description) == "string" and pack.description ~= "", name .. ": description")
    check(#(pack.filetypes or {}) > 0, name .. ": filetypes")
    check(#(pack.lsp or {}) > 0 or next(pack.lsp_managed or {}) ~= nil, name .. ": lsp or lsp_managed")
    -- Every plugin a built-in pack brings is pinned in lazy-lock.json.
    local lock = vim.json.decode(read(vim.fs.joinpath(ROOT, "lazy-lock.json")))
    for _, field in ipairs({ "plugins", "test_plugins" }) do
      for _, spec in ipairs(pack[field] or {}) do
        local plugin = spec.name or spec[1]:match("[^/]+$")
        check(lock[plugin] ~= nil, name .. ": " .. plugin .. " is not in lazy-lock.json")
      end
    end
    check((pack.test_plugins == nil) or type(pack.test) == "function", name .. ": test_plugins without test")
    check(#(pack.mason or {}) > 0 or pack.needs ~= nil, name .. ": mason (or needs, for tools from an SDK)")
    if plugins then
      for _, server in ipairs(vim.list_extend(vim.deepcopy(pack.lsp), vim.tbl_keys(pack.lsp_managed or {}))) do
        check(
          has("nvim-lspconfig/lsp/" .. server .. ".lua") or (pack.lsp_config or {})[server] ~= nil,
          name .. ": unknown server " .. server
        )
      end
      for _, list in pairs(pack.formatters_by_ft or {}) do
        for _, f in ipairs(list) do
          check(has("conform.nvim/lua/conform/formatters/" .. f .. ".lua"), name .. ": unknown formatter " .. f)
        end
      end
      for _, list in pairs(pack.linters_by_ft or {}) do
        for _, l in ipairs(list) do
          check(has("nvim-lint/lua/lint/linters/" .. l .. ".lua"), name .. ": unknown linter " .. l)
        end
      end
      for _, lang in ipairs(pack.treesitter or {}) do
        check(exists(vim.fs.joinpath(ts_queries, lang)), name .. ": unknown parser " .. lang)
      end
    end
  end
  for alias, target in pairs(L.aliases) do
    check(vim.tbl_contains(L.builtin, target), "alias " .. alias .. " -> unknown pack " .. target)
  end
  check(#L.validate({ lsp = "x", mason = { 3 }, linterz = {} }) == 3, "validate misses problems")
  if not plugins then
    error("SKIP plugins not installed; checked pack shapes only", 0)
  end
end)

test("languages: every built-in pack at once boots without errors", function()
  local box = new_box()
  local all = table.concat(
    vim.tbl_map(function(n)
      return string.format("%q", n)
    end, require("codeart.languages").builtin),
    ", "
  )
  write(box.user_file, "return { languages = { " .. all .. " } }\n")
  local r = boot(box, LANG_PROBE)
  eq(#r.lang_names, 29, "active packs")
  eq(lang_warnings(r), {}, "warnings")
  check(not has_note(r, ".", ERROR), "error notification")
end)

test("languages: aliases, duplicates and unknown names", function()
  local box = new_box()
  write(box.user_file, 'return { languages = { "c", "cpp", "TypeScript", "py", "pyhton", "cobol", 3 } }\n')
  local r = boot(box, LANG_PROBE)
  eq(r.lang_names, { "cpp", "web", "python" }, "active packs")
  local w = lang_warnings(r)
  eq(#w, 1, "one warning")
  check(has_note(r, "Unknown language packs", WARN), "warning level")
  check(w[1]:find('"pyhton" %(did you mean "python"%?%)'), "suggestion: " .. w[1])
  check(w[1]:find('"cobol"'), "cobol: " .. w[1])
  check(w[1]:find("3"), "non-string entry: " .. w[1])
end)

test("languages: on musl (Alpine) a system tool counts as installed, elsewhere Mason's is used", function()
  local install = require("codeart.languages.install")
  local orig = install.is_musl
  local ok, err = pcall(function()
    local tools = { mason = { { name = "sh" } }, treesitter = {} }
    install.is_musl = function()
      return false
    end
    eq(install.system_bin("sh"), nil, "system_bin on glibc")
    eq(install.missing(tools).install, { "sh" }, "missing on glibc")
    install.is_musl = function()
      return true
    end
    check(install.system_bin("sh"), "system_bin finds sh on musl")
    eq(install.missing(tools).install, {}, "missing on musl")
    eq(install.system_bin("codeart-no-such-tool"), nil, "a tool that is not on PATH")
  end)
  install.is_musl = orig
  if not ok then
    error(err, 0)
  end
end)

test("languages: {} turns every pack off", function()
  local box = new_box()
  write(box.user_file, "return { languages = {} }\n")
  local r = boot(box, LANG_PROBE)
  eq(r.lang_names, {}, "active packs")
  eq(r.lang_mason, {}, "mason packages")
  eq(lang_warnings(r), {}, "warnings")
end)

test("languages: a value that is not a list warns and uses the default", function()
  local box = new_box()
  write(box.user_file, "return { languages = 5, config = { language_packs = { auto_instal = false } } }\n")
  local r = boot(box, LANG_PROBE)
  eq(r.lang_names, { "lua" }, "active packs")
  check(has_note(r, "`languages` must be a list", WARN), "warning")
  check(
    table.concat(r.issues, "\n"):find("did you mean `config%.language_packs%.auto_install`"),
    "language_packs typo not reported"
  )
end)

test("languages: user packs are added and can replace a built-in pack", function()
  local box = new_box()
  write(
    vim.fs.joinpath(box.user_dir, "languages", "ocaml.lua"),
    'return { description = "OCaml", filetypes = { "ocaml" }, lsp = { "ocamllsp" }, mason = { "ocaml-lsp" } }\n'
  )
  write(
    vim.fs.joinpath(box.user_dir, "languages", "lua.lua"),
    'return { name = "lua", description = "My Lua", lsp = { "lua_ls" }, mason = { "lua-language-server" } }\n'
  )
  write(box.user_file, 'return { languages = { "ocaml", "lua" } }\n')
  local r = boot(box, LANG_PROBE)
  eq(r.lang_names, { "ocaml", "lua" }, "active packs")
  eq(r.lang_user.ocaml, { user = true, description = "OCaml" }, "ocaml")
  eq(r.lang_user.lua, { user = true, description = "My Lua" }, "lua override")
  eq(r.lang_mason, { "ocaml-lsp", "lua-language-server" }, "mason packages")
  eq(lang_warnings(r), {}, "warnings")
end)

test("languages: broken user packs warn; a built-in pack is used instead", function()
  local box = new_box()
  write(vim.fs.joinpath(box.user_dir, "languages", "python.lua"), "return { lsp = 'pyright', linterz = {} }\n")
  write(vim.fs.joinpath(box.user_dir, "languages", "foo.lua"), "return {\n")
  write(box.user_file, 'return { languages = { "python", "foo" } }\n')
  local r = boot(box, LANG_PROBE)
  eq(r.lang_names, { "python" }, "active packs")
  eq(r.lang_user.python.user, false, "built-in python used")
  local all = table.concat(lang_warnings(r), "\n")
  check(all:find("Language pack python"), "python warning: " .. all)
  check(all:find("using the built%-in pack"), "fallback: " .. all)
  check(all:find("`lsp` must be a list of strings"), "lsp problem: " .. all)
  check(all:find("unknown field `linterz`"), "unknown field: " .. all)
  check(all:find("Language pack foo"), "foo warning: " .. all)
  check(all:find("is skipped"), "foo skipped: " .. all)
end)

test("languages: pack formatters reach conform and config.conform wins", function()
  local box = new_box()
  write(
    box.user_file,
    'return { languages = { "python", "lua" }, config = { conform = { formatters_by_ft = { lua = { "my_fmt" } } } } }\n'
  )
  local r = boot(box, LANG_PROBE .. [[
require("lazy").load({ plugins = { "conform.nvim" } })
R.fmt_python = require("conform").formatters_by_ft.python
R.fmt_lua = require("conform").formatters_by_ft.lua
]])
  eq(r.fmt_python, { "ruff_format" }, "python formatters")
  eq(r.fmt_lua, { "my_fmt" }, "lua formatters")
end)

------------------------------------------------------------------------------
-- :CodeArtConfig and :checkhealth codeart
------------------------------------------------------------------------------

test(":CodeArtConfig creates the file from the example and opens it", function()
  local box = new_box()
  local r = boot(
    box,
    [[
os.remove(require("codeart.user_config").user_file)
vim.cmd("CodeArtConfig")
R.buf = vim.fn.expand("%:t")
R.ft = vim.bo.filetype
]]
  )
  eq(r.buf, "settings.lua", "opened buffer")
  eq(r.ft, "lua", "filetype")
  eq(read(box.user_file), read(box.example_file), "created file")
end)

test(":CodeArtConfig opens an existing file without changing it", function()
  local box = new_box()
  write(box.user_file, "return {}\n")
  local r = boot(box, 'vim.cmd("CodeArtConfig"); R.buf = vim.fn.expand("%:t")')
  eq(r.buf, "settings.lua", "opened buffer")
  eq(read(box.user_file), "return {}\n", "file content")
end)

local HEALTH_PROBE = [[
R.health = run_checkhealth()
]]

test(":checkhealth codeart reports version, settings and tools", function()
  local box = new_box()
  write(box.user_file, "return { schema_version = 3, plugins = { enabled = { telscope = true } } }\n")
  local r = boot(box, HEALTH_PROBE)
  local h = r.health
  for _, want in ipairs({
    "OK Neovim %d+%.%d+%.%d+ %(CodeArt needs 0%.12%.0 or newer%)",
    "user/settings%.lua exists and loads",
    "Schema version: v3",
    "unknown setting `plugins%.enabled%.telscope` %(did you mean `plugins%.enabled%.telescope`%?%)",
    "git version",
    "C compiler",
    "Nerd Font",
    "Updates %(:CodeArtUpdate%)",
    'Picker: "telescope" %(telescope%.nvim%)',
  }) do
    check(h:find(want), "missing in health: " .. want .. "\n" .. h)
  end
end)

test("health: install hints per OS and package manager", function()
  local hints = dofile(vim.fs.joinpath(ROOT, "lua", "codeart", "install_hints.lua"))
  local function pm(os, bins)
    return hints.package_manager({
      os = os,
      executable = function(b)
        return vim.tbl_contains(bins or {}, b)
      end,
    })
  end
  eq(pm("Darwin"), "brew", "macOS")
  eq(pm("Windows_NT"), "winget", "Windows")
  eq(pm("Linux", { "apt-get" }), "apt", "Debian")
  eq(pm("Linux", { "pacman" }), "pacman", "Arch")
  eq(pm("Linux", { "dnf" }), "dnf", "Fedora")
  eq(pm("Linux", {}), nil, "unknown Linux")
  eq(hints.command("rg", "brew"), "brew install ripgrep", "brew rg")
  eq(hints.command("fd", "apt"), "sudo apt install fd-find", "apt fd")
  eq(hints.command("cc", "pacman"), "sudo pacman -S base-devel", "pacman cc")
  eq(hints.command("git", "winget"), "winget install --id Git.Git -e", "winget git")
  eq(hints.command("cc", "brew"), "xcode-select --install", "brew cc")
  eq(hints.command("swift", "brew"), "xcode-select --install", "brew swift")
  eq(hints.command("swift", "winget"), "winget install --id Swift.Toolchain -e", "winget swift")
  eq(hints.command("tree-sitter", "apt"), "cargo install --locked tree-sitter-cli", "fallback command")
  eq(hints.command("java", "apt"), "sudo apt install openjdk-25-jdk", "java apt")
  eq(hints.command("java", "brew"), "brew install openjdk@25", "java brew")
  eq(hints.command("java", "pacman"), "sudo pacman -S jdk25-openjdk", "java pacman")
  eq(hints.command("java", "dnf"), "sudo dnf install java-25-openjdk-devel", "java dnf")
  eq(hints.command("java", "zypper"), "sudo zypper install java-25-openjdk-devel", "java zypper")
  eq(hints.command("java", "apk"), "sudo apk add openjdk25", "java apk")
  eq(hints.command("java", "winget"), "winget install --id EclipseAdoptium.Temurin.25.JDK -e", "java winget")
  eq(hints.command("php", "apt"), "sudo apt install php-cli", "php apt")
  eq(hints.command("pwsh", "winget"), "winget install --id Microsoft.PowerShell -e", "pwsh winget")
  check(hints.advice("pwsh", "apt"):match("^Install PowerShell 7"), "pwsh fallback advice")
  eq(hints.runtime_tool.tofu, "terraform", "tofu hint")
  eq(hints.command("nope", "apt"), nil, "unknown tool")
  check(hints.advice("nerd_font", "apt"):match("^Download one from"), "prose advice")
  check(hints.advice("go", "dnf") == "Install: sudo dnf install golang", "command advice")
  for need, tool in pairs(hints.runtime_tool) do
    check(hints.packages[tool], "no install hint for runtime " .. need)
  end
  -- Every program a built-in pack needs has an install hint.
  local languages = dofile(vim.fs.joinpath(ROOT, "lua", "codeart", "languages", "init.lua"))
  for _, name in ipairs(languages.builtin) do
    local pack = dofile(vim.fs.joinpath(ROOT, "lua", "codeart", "languages", name .. ".lua"))
    local entries = vim.list_extend({}, pack.mason or {})
    if pack.needs then
      entries[#entries + 1] = { name, needs = pack.needs }
    end
    for _, entry in ipairs(entries) do
      if type(entry) == "table" and entry.needs then
        for _, prog in ipairs(type(entry.needs) == "string" and { entry.needs } or entry.needs) do
          check(hints.runtime_tool[prog], name .. " pack needs " .. prog .. ", which has no install hint")
        end
      end
    end
  end
end)

------------------------------------------------------------------------------
-- :CodeArtSetup
------------------------------------------------------------------------------

-- Runs the wizard in the child with scripted answers. Each answer is a Lua
-- pattern matched against the shown labels, or false to cancel.
local function wizard_probe(answers)
  return string.format(
    [[
local script = vim.json.decode(%q)
local i = 0
R.prompts = {}
R.colors_before = vim.g.colors_name
local function sel(items, o, cb)
  i = i + 1
  local want = script[i]
  R.prompts[#R.prompts + 1] = o.prompt
  if want == nil or want == vim.NIL or want == false then
    return cb(nil, nil)
  end
  for idx, it in ipairs(items) do
    local label = o.format_item and o.format_item(it) or tostring(it)
    if label:find(want) then
      return cb(it, idx)
    end
  end
  error("no item matches " .. want .. " in: " .. tostring(o.prompt))
end
_G.__codeart_async = function(R, done)
  require("codeart.setup").run({
    select = sel,
    on_done = function(res)
      R.result = { status = res.status, mode = res.mode, backup = res.backup, reason = res.reason }
      R.colors_after = vim.g.colors_name
      R.asked = i
      vim.defer_fn(done, 50)
    end,
  })
end
]],
    vim.json.encode(answers)
  )
end

-- Answers for: languages (+python), theme tokyonight (keep), picker snacks,
-- no file tree, lspsaga on, no format on save, write.
local FULL_ANSWERS = {
  "%[ %] python",
  "^Done",
  "^tokyonight$",
  "^Yes, use",
  "^snacks",
  "^None",
  "%[ %] lspsaga",
  "^Done",
  "^No",
  "^Write",
}

local function load_settings(path)
  return dofile(path)
end

test("setup wizard: writes the answers into the example file in place", function()
  local box = new_box()
  boot(box) -- creates user/settings.lua from the example
  local before = read(box.user_file)
  local r = boot(box, wizard_probe(FULL_ANSWERS))
  eq(r.result.status, "written", "status")
  eq(r.result.mode, "in_place", "mode")
  eq(r.asked, #FULL_ANSWERS, "questions asked")
  eq(read(box.user_file .. ".bak"), before, "backup")
  -- tokyonight names itself tokyonight-<style>.
  check(r.colors_after:find("^tokyonight"), "theme applied: " .. tostring(r.colors_after))
  local after = read(box.user_file)
  -- Everything else in the file is unchanged: the diff only adds lines.
  local s = load_settings(box.user_file)
  eq(s.schema_version, 3, "schema_version stays 3")
  eq(s.languages.enabled, { "lua", "python" }, "languages.enabled")
  eq(s.ui.colorscheme, "tokyonight", "ui.colorscheme")
  eq(s.ui.picker, "snacks", "ui.picker")
  eq(s.plugins.enabled.neo_tree, false, "plugins.enabled.neo_tree")
  eq(s.lsp.lspsaga, true, "lsp.lspsaga")
  eq(s.plugins.opts.conform.format_on_save, false, "plugins.opts.conform.format_on_save")
  -- A restart uses the new settings and the theme.
  local r2 = boot(
    box,
    [[
R.colors = vim.g.colors_name
R.picker = require("codeart.settings").config.picker
R.needs_setup = require("codeart.setup").needs_setup()
]]
  )
  check(r2.colors:find("^tokyonight"), "theme after restart: " .. tostring(r2.colors))
  eq(r2.picker, "snacks", "picker after restart")
  eq(r2.disable.neo_tree, true, "neo_tree after restart")
  eq(r2.issues, {}, "issues")
  eq(r2.needs_setup, false, "needs_setup after writing")
  check(not has_note(r2, ".", ERROR), "error after restart")
end)

test("setup wizard: cancelling at any question changes nothing and restores the theme", function()
  for _, n in ipairs({ 1, 4, 5, 9, 10 }) do
    local box = new_box()
    boot(box)
    local before = read(box.user_file)
    local answers = vim.list_slice(FULL_ANSWERS, 1, n - 1)
    answers[n] = false
    local r = boot(box, wizard_probe(answers))
    eq(r.result.status, "cancelled", "status when cancelling question " .. n)
    eq(read(box.user_file), before, "file changed when cancelling question " .. n)
    check(not exists(box.user_file .. ".bak"), "backup written when cancelling question " .. n)
    eq(r.colors_after, r.colors_before, "theme not restored when cancelling question " .. n)
  end
end)

test("setup wizard: 'choose another theme' previews and goes back", function()
  local box = new_box()
  boot(box)
  local answers = vim.list_slice(FULL_ANSWERS, 1, 2)
  vim.list_extend(answers, { "^onedark$", "^No, choose another", "^tokyonight%-moon$", "^Yes, use" })
  vim.list_extend(answers, vim.list_slice(FULL_ANSWERS, 5))
  local r = boot(box, wizard_probe(answers))
  eq(r.result.status, "written", "status")
  eq(load_settings(box.user_file).ui.colorscheme, "tokyonight-moon", "theme")
end)

test("setup wizard: same answers as now writes nothing", function()
  local box = new_box()
  boot(box)
  local before = read(box.user_file)
  local r = boot(box, wizard_probe({ "^Done", "^enfocado$", "^Yes, use", "^Telescope", "^neo%-tree", "^Done", "^Yes" }))
  eq(r.result.status, "unchanged", "status")
  eq(read(box.user_file), before, "file")
  check(not exists(box.user_file .. ".bak"), "backup written")
end)

test("setup wizard: keeps your own keys and comments and changes only answered keys", function()
  local box = new_box()
  local mine = [[
-- my settings
return {
  languages = { "go", "py" }, -- py is an alias
  additional_plugins = { { "tpope/vim-sleuth" } },
  config = {
    picker = "telescope",
    lsp = function()
      -- my servers
    end,
  },
}
]]
  write(box.user_file, mine)
  local answers =
    { "%[x%] go", "^Done", "^tokyonight$", "^Yes, use", "^Telescope", "^neo%-tree", "^Done", "^Yes", "^Write" }
  local r = boot(box, wizard_probe(answers))
  eq(r.result.status, "written", "status")
  eq(r.result.mode, "in_place", "mode")
  eq(read(box.user_file .. ".bak"), mine, "backup")
  local after = read(box.user_file)
  check(after:find("-- my servers", 1, true) and after:find("vim-sleuth", 1, true), "own content lost\n" .. after)
  check(after:find('languages = { "python" }, -- py is an alias', 1, true), "languages not edited in place\n" .. after)
  check(after:find('picker = "telescope"', 1, true), "unchanged picker rewritten\n" .. after)
  local s = load_settings(box.user_file)
  eq(s.languages, { "python" }, "languages")
  eq(s.config.colorscheme, "tokyonight", "colorscheme")
  eq(s.disable_plugins, nil, "disable_plugins written although unchanged")
end)

test("setup wizard: falls back to a CodeArtSetup block when a key cannot be edited in place", function()
  local box = new_box()
  local mine = [[
local M = {}
M.config = vim.tbl_extend("force", {}, { picker = "telescope" })
return M
]]
  write(box.user_file, mine)
  local answers = { "^Done", "^enfocado$", "^Yes, use", "^snacks", "^neo%-tree", "^Done", "^Yes", "^Write" }
  local r = boot(box, wizard_probe(answers))
  eq(r.result.status, "written", "status")
  eq(r.result.mode, "block", "mode")
  local after = read(box.user_file)
  check(after:find(">>> CodeArtSetup", 1, true), "no block\n" .. after)
  check(after:find('M.config = vim.tbl_extend("force", {}, { picker = "telescope" })', 1, true), "own line changed")
  eq(load_settings(box.user_file).config.picker, "snacks", "picker")
  -- Running it again updates the same block.
  local r2 =
    boot(box, wizard_probe({ "^Done", "^enfocado$", "^Yes, use", "^Telescope", "^None", "^Done", "^Yes", "^Write" }))
  eq(r2.result.status, "written", "second status")
  local again = read(box.user_file)
  local _, blocks = again:gsub(">>> CodeArtSetup", "")
  eq(blocks, 1, "blocks after a second run")
  local s = load_settings(box.user_file)
  eq(s.config.picker, "telescope", "picker after second run")
  eq(s.disable_plugins.neo_tree, true, "neo_tree after second run")
  check(not has_note(boot(box), ".", ERROR), "error after restart")
end)

test("setup wizard: never runs on start; dashboard hint only while the file is the example", function()
  local box = new_box()
  local r = boot(
    box,
    [[
R.cmd = vim.fn.exists(":CodeArtSetup") == 2
R.needs = require("codeart.setup").needs_setup()
R.selects = _G.__codeart_selects
local ok = pcall(vim.cmd, "Dashboard")
vim.wait(200)
local lines = {}
for _, b in ipairs(vim.api.nvim_list_bufs()) do
  if vim.bo[b].filetype == "dashboard" then
    vim.list_extend(lines, vim.api.nvim_buf_get_lines(b, 0, -1, false))
  end
end
R.dashboard = table.concat(lines, "\n")
]]
  )
  check(r.cmd, ":CodeArtSetup missing")
  eq(r.needs, true, "needs_setup with the example file")
  check(r.dashboard:find(":CodeArtSetup", 1, true), "no dashboard hint\n" .. r.dashboard)
  write(box.user_file, "return {}\n")
  local r2 = boot(
    box,
    [[
R.needs = require("codeart.setup").needs_setup()
pcall(vim.cmd, "Dashboard")
vim.wait(200)
local lines = {}
for _, b in ipairs(vim.api.nvim_list_bufs()) do
  if vim.bo[b].filetype == "dashboard" then
    vim.list_extend(lines, vim.api.nvim_buf_get_lines(b, 0, -1, false))
  end
end
R.dashboard = table.concat(lines, "\n")
]]
  )
  eq(r2.needs, false, "needs_setup with an edited file")
  check(r2.dashboard ~= "" and not r2.dashboard:find(":CodeArtSetup", 1, true), "hint shown for an edited file")
end)

test("setup: in-place Lua editing", function()
  local e = dofile(vim.fs.joinpath(ROOT, "lua", "codeart", "setup", "lua_edit.lua"))
  local function set(src, path, value)
    local out, err = e.set(src, path, value)
    assert(out, err)
    return out
  end
  -- return { ... }
  local src = 'return {\n  languages = { "lua" }, -- keep me\n  config = {\n    lsp = function() end,\n  },\n}\n'
  src = set(src, { "languages" }, { "go" })
  src = set(src, { "config", "picker" }, "snacks")
  src = set(src, { "disable_plugins", "neo_tree" }, true)
  src = set(src, { "config", "conform", "format_on_save" }, { timeout_ms = 500, lsp_fallback = true })
  check(src:find("-- keep me", 1, true) and src:find("lsp = function() end", 1, true), src)
  local t = loadstring(src)()
  eq(t.languages, { "go" }, "languages")
  eq(t.config.picker, "snacks", "picker")
  eq(t.disable_plugins.neo_tree, true, "neo_tree")
  eq(t.config.conform.format_on_save, { timeout_ms = 500, lsp_fallback = true }, "format_on_save")
  -- local M = {} ... return M
  local m = 'local M = {}\n\nM.config = {\n  picker = "telescope",\n}\n\nreturn M\n'
  m = set(m, { "config", "picker" }, "snacks")
  m = set(m, { "languages" }, { "rust" })
  m = set(m, { "config", "colorscheme" }, "nordic")
  local tm = loadstring(m)()
  eq(tm.config, { picker = "snacks", colorscheme = "nordic" }, "config")
  eq(tm.languages, { "rust" }, "languages")
  -- One-line tables, ["key"] fields and a value replaced in place.
  local one = set('return { ["languages"] = { "a" }, config = {} }', { "config", "picker" }, "x")
  one = set(one, { "languages" }, { "b" })
  eq(loadstring(one)(), { languages = { "b" }, config = { picker = "x" } }, "one-line")
  -- Unsupported shapes fail instead of guessing.
  check(not e.set('return vim.tbl_extend("force", {}, {})', { "languages" }, { "x" }), "call result")
  check(not e.set("return {", { "languages" }, { "x" }), "syntax error")
  check(not e.set("return { config = make() }", { "config", "picker" }, "x"), "nested call")
  check(not e.set("local x = 1\n", { "languages" }, { "x" }), "no return")
  -- Managed block.
  local b = assert(e.apply_block("local M = {}\nM.config = make()\nreturn M\n", { config = { picker = "snacks" } }))
  check(b:find('return require("codeart.setup").merge(M, codeart_setup)', 1, true), b)
  local b2 = assert(e.apply_block(b, { languages = { "go" } }))
  local _, n = b2:gsub(">>> CodeArtSetup", "")
  eq(n, 1, "one block after two runs")
  eq(e.read_block(b2), { config = { picker = "snacks" }, languages = { "go" } }, "block values merged")
  -- Serializer.
  eq(e.serialize({ "a", "b" }), '{ "a", "b" }', "list")
  eq(e.serialize(false), "false", "boolean")
  eq(
    loadstring("return " .. e.serialize({ x = { y = 1 }, ["a-b"] = "q" }))(),
    { x = { y = 1 }, ["a-b"] = "q" },
    "table"
  )
end)

------------------------------------------------------------------------------
-- :CodeArtUpdate
------------------------------------------------------------------------------

local update = require("codeart.update")

-- remote.git with one commit, a clone of it, and a second working copy that
-- pushes new commits to the remote.
local function new_repos()
  box_id = box_id + 1
  local dir = vim.fs.joinpath(TMP, "repo" .. box_id)
  vim.fn.mkdir(dir, "p")
  git(dir, "init", "-q", "--bare", "-b", "main", "remote.git")
  git(dir, "clone", "-q", "--no-hardlinks", "remote.git", "up")
  local up = vim.fs.joinpath(dir, "up")
  write(vim.fs.joinpath(up, "a.txt"), "1\n2\n3\n")
  write(vim.fs.joinpath(up, "b.txt"), "b\n")
  git(up, "add", ".")
  git(up, "commit", "-qm", "one")
  git(up, "push", "-q", "origin", "HEAD:main")
  git(dir, "clone", "-q", "--no-hardlinks", "remote.git", "local")
  local repos =
    { dir = dir, up = up, local_ = vim.fs.joinpath(dir, "local"), backups = vim.fs.joinpath(dir, "backups") }
  repos.snapshots = vim.fs.joinpath(dir, "snapshots")
  function repos.push_change(file, content)
    write(vim.fs.joinpath(up, file), content)
    git(up, "commit", "-qam", "change " .. file)
    git(up, "push", "-q", "origin", "HEAD:main")
  end
  function repos.run(extra)
    local notes = {}
    local r = update.run(vim.tbl_extend("force", {
      root = repos.local_,
      sync = false,
      backup_dir = repos.backups,
      snapshot_dir = repos.snapshots,
      notify = function(msg, level)
        notes[#notes + 1] = { msg = msg, level = level or 2 }
      end,
    }, extra or {}))
    r.notes = notes
    return r
  end
  function repos.head(which)
    return git(which or repos.local_, "rev-parse", "HEAD")
  end
  function repos.stashes()
    local out = git(repos.local_, "stash", "list")
    return out == "" and 0 or #vim.split(out, "\n")
  end
  return repos
end

test("update: clean tree fast-forwards without a backup", function()
  local repos = new_repos()
  repos.push_change("a.txt", "1\n2\n3\n4\n")
  local r = repos.run()
  eq(r.status, "updated", "status")
  eq(repos.head(), repos.head(repos.up), "HEAD")
  eq(r.patch, nil, "patch")
  check(not exists(repos.backups), "backup dir created")
end)

test("update stash: local changes are backed up and put back", function()
  local repos = new_repos()
  repos.push_change("a.txt", "1\n2\n3\n4\n")
  write(vim.fs.joinpath(repos.local_, "b.txt"), "b edited\n")
  local r = repos.run({ stash = true })
  eq(r.status, "updated", "status")
  eq(r.restored, true, "restored")
  eq(repos.head(), repos.head(repos.up), "HEAD")
  eq(read(vim.fs.joinpath(repos.local_, "b.txt")), "b edited\n", "local edit")
  eq(read(vim.fs.joinpath(repos.local_, "a.txt")), "1\n2\n3\n4\n", "upstream change")
  check(r.patch and read(r.patch):find("%+b edited"), "patch missing the change")
  eq(repos.stashes(), 0, "stash left behind")
  check(r.notes[1].msg:find("put back") and r.notes[1].msg:find(vim.pesc(vim.fn.fnamemodify(r.patch, ":~"))), "message")
end)

test("update stash: conflicting changes stay in the stash and the patch", function()
  local repos = new_repos()
  repos.push_change("b.txt", "b upstream\n")
  write(vim.fs.joinpath(repos.local_, "b.txt"), "b mine\n")
  local r = repos.run({ stash = true })
  eq(r.status, "conflict", "status")
  eq(repos.head(), repos.head(repos.up), "HEAD")
  eq(read(vim.fs.joinpath(repos.local_, "b.txt")), "b upstream\n", "updated file kept")
  eq(git(repos.local_, "status", "--porcelain", "--untracked-files=no"), "", "tree clean")
  eq(repos.stashes(), 1, "stash count")
  eq(git(repos.local_, "rev-parse", "stash@{0}"), r.stash, "stash sha")
  check(read(r.patch):find("%+b mine"), "patch missing the change")
  check(r.notes[1].level == WARN and r.notes[1].msg:find("stash apply " .. r.stash:sub(1, 12)), "restore hint")
  -- The documented restore commands work.
  sh({ "git", "apply", "--3way", r.patch }, repos.local_)
  check(read(vim.fs.joinpath(repos.local_, "b.txt")):find("b mine"), "patch did not restore the change")
end)

test("update: offline stops before touching anything", function()
  local repos = new_repos()
  write(vim.fs.joinpath(repos.local_, "b.txt"), "b edited\n")
  git(repos.local_, "remote", "set-url", "origin", vim.fs.joinpath(repos.dir, "missing.git"))
  local before = repos.head()
  local r = repos.run()
  eq(r.status, "error", "status")
  check(r.reason:find("Could not reach the remote"), "reason: " .. tostring(r.reason))
  eq(repos.head(), before, "HEAD")
  eq(read(vim.fs.joinpath(repos.local_, "b.txt")), "b edited\n", "local edit")
  eq(repos.stashes(), 0, "stash")
  check(not exists(repos.backups), "backup written although nothing changed")
end)

test("update: local commits stop the update with a hint", function()
  local repos = new_repos()
  repos.push_change("a.txt", "1\n2\n3\n4\n")
  write(vim.fs.joinpath(repos.local_, "b.txt"), "b committed\n")
  git(repos.local_, "commit", "-qam", "mine")
  write(vim.fs.joinpath(repos.local_, "b.txt"), "b dirty\n")
  local before = repos.head()
  local r = repos.run()
  eq(r.status, "error", "status")
  check(r.notes[1].msg:find("pull %-%-rebase"), "hint")
  eq(repos.head(), before, "HEAD")
  eq(read(vim.fs.joinpath(repos.local_, "b.txt")), "b dirty\n", "local edit")
end)

test("update: no upstream branch is reported", function()
  local repos = new_repos()
  git(repos.local_, "switch", "-q", "-c", "topic")
  local r = repos.run()
  eq(r.status, "error", "status")
  check(r.reason:find("no upstream"), "reason")
end)

test("update: already up to date leaves local changes alone", function()
  local repos = new_repos()
  write(vim.fs.joinpath(repos.local_, "b.txt"), "b edited\n")
  local r = repos.run()
  eq(r.status, "up_to_date", "status")
  eq(repos.stashes(), 0, "stash")
  check(not exists(repos.backups), "backup written")
  eq(read(vim.fs.joinpath(repos.local_, "b.txt")), "b edited\n", "local edit")
end)

test("update stash: works when git has no user name or email configured", function()
  local repos = new_repos()
  repos.push_change("a.txt", "1\n2\n3\n4\n")
  write(vim.fs.joinpath(repos.local_, "b.txt"), "b edited\n")
  local empty = vim.fs.joinpath(repos.dir, "empty.gitconfig")
  write(empty, "")
  local saved = { vim.env.GIT_CONFIG_GLOBAL, vim.env.GIT_CONFIG_NOSYSTEM, vim.env.EMAIL }
  vim.env.GIT_CONFIG_GLOBAL, vim.env.GIT_CONFIG_NOSYSTEM, vim.env.EMAIL = empty, "1", nil
  local ok, r = pcall(repos.run, { stash = true })
  vim.env.GIT_CONFIG_GLOBAL, vim.env.GIT_CONFIG_NOSYSTEM, vim.env.EMAIL = saved[1], saved[2], saved[3]
  assert(ok, r)
  eq(r.status, "updated", "status")
  eq(r.restored, true, "restored")
  eq(read(vim.fs.joinpath(repos.local_, "b.txt")), "b edited\n", "local edit")
end)

test("update: local changes stop the update and change nothing", function()
  local repos = new_repos()
  repos.push_change("a.txt", "1\n2\n3\n4\n")
  write(vim.fs.joinpath(repos.local_, "b.txt"), "b edited\n")
  local before = repos.head()
  local ran = {}
  local r = repos.run({
    sync = true,
    steps = {
      plugins = function()
        ran[#ran + 1] = "plugins"
        return { ok = true, lines = {} }
      end,
    },
  })
  eq(r.status, "dirty", "status")
  eq(r.changed_files, { "b.txt" }, "changed files")
  eq(repos.head(), before, "HEAD")
  eq(read(vim.fs.joinpath(repos.local_, "b.txt")), "b edited\n", "local edit")
  eq(read(vim.fs.joinpath(repos.local_, "a.txt")), "1\n2\n3\n", "upstream change applied")
  eq(repos.stashes(), 0, "stash")
  check(not exists(repos.backups), "backup written")
  eq(ran, {}, "steps ran after a stop")
  eq(#r.notes, 1, "notes")
  local msg = r.notes[1].msg
  eq(r.notes[1].level, WARN, "level")
  check(msg:find("not updated") and msg:find("  b%.txt") and msg:find(":CodeArtUpdate stash", 1, true), msg)
  check(msg:find("user/settings.lua", 1, true) and msg:find("pull --rebase", 1, true), msg)
  -- Staged changes count too.
  git(repos.local_, "add", "b.txt")
  eq(repos.run().status, "dirty", "status with a staged change")
end)

test("update: a changed lazy-lock.json gets the :Lazy update hint", function()
  local repos = new_repos()
  write(vim.fs.joinpath(repos.up, "lazy-lock.json"), "{}\n")
  git(repos.up, "add", ".")
  git(repos.up, "commit", "-qm", "lock")
  git(repos.up, "push", "-q", "origin", "HEAD:main")
  git(repos.local_, "pull", "-q")
  repos.push_change("a.txt", "1\n2\n3\n4\n")
  write(vim.fs.joinpath(repos.local_, "lazy-lock.json"), '{ "x": 1 }\n')
  local r = repos.run()
  eq(r.status, "dirty", "status")
  check(r.notes[1].msg:find(":Lazy update", 1, true), r.notes[1].msg)
end)

-- A remote whose history has a CHANGELOG: 1.0.0 locally, 2.0.0 upstream.
local CHANGELOG_1 = "# Changelog\n\n## [Unreleased]\n\n## [1.0.0] - 2026-01-01\n\n### Added\n\n- First.\n"
local CHANGELOG_2 = [[# Changelog

## [Unreleased]

## [2.0.0] - 2026-02-01

### BREAKING

- **Modules moved:** `utils` is now `codeart.utils`.

### Added

- **BREAKING:** `foo` was removed.
- A safe change.

## [1.0.0] - 2026-01-01

### Breaking

- An old breaking change that must not be listed.

### Added

- First.
]]

local function changelog_repos()
  local repos = new_repos()
  write(vim.fs.joinpath(repos.up, "CHANGELOG.md"), CHANGELOG_1)
  git(repos.up, "add", "CHANGELOG.md")
  git(repos.up, "commit", "-qm", "add CHANGELOG.md")
  git(repos.up, "push", "-q", "origin", "HEAD:main")
  git(repos.local_, "pull", "-q")
  repos.push_change("a.txt", "1\n2\n3\n4\n")
  repos.push_change("CHANGELOG.md", CHANGELOG_2)
  return repos
end

test("update: CHANGELOG versions and BREAKING lines", function()
  eq(update.changelog_versions(CHANGELOG_2), { "2.0.0", "1.0.0" }, "versions")
  eq(update.breaking_lines(CHANGELOG_2, "1.0.0"), {
    "- **Modules moved:** `utils` is now `codeart.utils`.",
    "- **BREAKING:** `foo` was removed.",
  }, "breaking since 1.0.0")
  eq(#update.breaking_lines(CHANGELOG_2, nil), 3, "breaking without a known old version")
  eq(update.breaking_lines(CHANGELOG_1, "1.0.0"), {}, "nothing new")
end)

test("update check: reports versions, commits and BREAKING lines and changes nothing", function()
  local repos = changelog_repos()
  write(vim.fs.joinpath(repos.local_, "b.txt"), "b edited\n")
  local before = repos.head()
  local r = repos.run({ check = true, sync = true })
  eq(r.status, "available", "status")
  eq(r.old_version, "1.0.0", "old version")
  eq(r.new_version, "2.0.0", "new version")
  eq(#r.commits, 2, "commits")
  check(r.commits[1]:find("change CHANGELOG.md", 1, true), "newest commit first: " .. r.commits[1])
  eq(#r.breaking, 2, "breaking")
  eq(r.steps_run, nil, "steps ran in check mode")
  eq(repos.head(), before, "HEAD")
  eq(read(vim.fs.joinpath(repos.local_, "b.txt")), "b edited\n", "local edit")
  eq(repos.stashes(), 0, "stash")
  local msg = r.notes[1].msg
  for _, want in ipairs({
    "CodeArt 1%.0%.0 %(",
    "Update available: 2%.0%.0 %(",
    "2 new commits",
    "change a%.txt",
    "BREAKING changes",
    "`foo` was removed",
    "would stop :CodeArtUpdate: b%.txt",
    "Nothing was changed",
  }) do
    check(msg:find(want), "missing in check report: " .. want .. "\n" .. msg)
  end
  check(not msg:find("old breaking change", 1, true), "old BREAKING line listed")
  -- Up to date:
  git(repos.local_, "checkout", "-q", "--", "b.txt")
  repos.run()
  local r2 = repos.run({ check = true })
  eq(r2.status, "up_to_date", "status when up to date")
  check(r2.notes[1].msg:find("2%.0%.0 %(.-%) is up to date"), r2.notes[1].msg)
end)

test("update: summary and the plugin, Mason and treesitter steps in order", function()
  local repos = changelog_repos()
  local order = {}
  local function step(name, ok, lines)
    return function()
      order[#order + 1] = name
      return { ok = ok, lines = lines, changed = name == "plugins" and { "foo.nvim aaaaaaa -> bbbbbbb" } or nil }
    end
  end
  local r = repos.run({
    sync = true,
    steps = {
      plugins = step("plugins", true, { "Plugins changed (1):", "  foo.nvim aaaaaaa -> bbbbbbb" }),
      mason = step("mason", false, { "Mason tools that failed to update (see :Mason):", "  x 1 -> 2" }),
      treesitter = step("treesitter", true, { "Treesitter parsers: updated (:TSUpdate)" }),
    },
  })
  eq(r.status, "updated", "status")
  eq(repos.head(), repos.head(repos.up), "HEAD")
  eq(order, { "plugins", "mason", "treesitter" }, "step order")
  eq(r.steps_run, order, "steps_run")
  eq(r.plugins_changed, { "foo.nvim aaaaaaa -> bbbbbbb" }, "plugins changed")
  eq(#r.notes, 1, "one summary notification")
  eq(r.notes[1].level, WARN, "a failed step makes the summary a warning")
  local msg = r.notes[1].msg
  for _, want in ipairs({
    "CodeArt config updated%.",
    "Version: 1%.0%.0 %(%x+%) %-> 2%.0%.0 %(%x+%)",
    "Commits pulled in %(2%):",
    "BREAKING changes",
    "codeart%.utils",
    "foo%.nvim aaaaaaa %-> bbbbbbb",
    "failed to update",
    "Treesitter parsers: updated",
    "Restart Neovim",
  }) do
    check(msg:find(want), "missing in summary: " .. want .. "\n" .. msg)
  end
  -- A step that throws is reported and the next steps still run.
  local repos2 = new_repos()
  repos2.push_change("a.txt", "x\n")
  order = {}
  local r2 = repos2.run({
    sync = true,
    steps = {
      plugins = function()
        order[#order + 1] = "plugins"
        error("boom")
      end,
      mason = step("mason", true, {}),
      treesitter = step("treesitter", true, {}),
    },
  })
  eq(order, { "plugins", "mason", "treesitter" }, "steps after an error")
  check(r2.notes[1].msg:find("plugins: failed: .*boom"), r2.notes[1].msg)
end)

test("update: up to date still syncs plugins, Mason and parsers", function()
  local repos = new_repos()
  local order = {}
  local function step(name)
    return function()
      order[#order + 1] = name
      return { ok = true, lines = { name .. " ok" } }
    end
  end
  local r = repos.run({ sync = true, steps = { plugins = step("p"), mason = step("m"), treesitter = step("t") } })
  eq(r.status, "up_to_date", "status")
  eq(order, { "p", "m", "t" }, "steps")
  check(r.notes[1].msg:find("already up to date") and r.notes[1].msg:find("t ok"), r.notes[1].msg)
end)

test("update: plugin change list", function()
  eq(
    update.plugin_changes(
      { a = "1111111aaa", b = "2222222bbb" },
      { a = "1111111aaa", b = "3333333ccc", c = "4444444ddd" }
    ),
    { "b 2222222 -> 3333333", "c (new) 4444444" },
    "changes"
  )
end)

test(":CodeArtUpdate accepts check, stash and rollback and completes them", function()
  local box = new_box()
  local r = boot(
    box,
    [[
R.complete = vim.fn.getcompletion("CodeArtUpdate ", "cmdline")
local calls = {}
local up = require("codeart.update")
up.run = function(o) calls[#calls + 1] = o or {} end
up.rollback = function() calls[#calls + 1] = { rollback = true } end
vim.cmd("CodeArtUpdate")
vim.cmd("CodeArtUpdate check")
vim.cmd("CodeArtUpdate stash")
vim.cmd("CodeArtUpdate rollback")
vim.cmd("CodeArtUpdate nope")
R.calls = calls
]]
  )
  eq(r.complete, { "check", "stash", "rollback" }, "completion")
  eq(#r.calls, 4, "calls")
  eq(r.calls[4].rollback, true, "rollback")
  eq(r.calls[2].check, true, "check")
  eq(r.calls[3].stash, true, "stash")
  check(has_note(r, "Unknown argument: nope", ERROR), "unknown argument not reported")
end)

test("packs: test, test_plugins, plugins and lsp_managed are validated", function()
  local L = require("codeart.languages")
  eq(
    L.validate({ name = "x", test = function() end, test_plugins = { { "a/b" } }, lsp_managed = { s = "p" } }),
    {},
    "valid"
  )
  local problems = L.validate({ test = "x", test_plugins = { "a/b" }, plugins = {}, lsp_managed = { s = 1 } })
  eq(#problems, 3, "problems: " .. vim.inspect(problems))
  local t = L.merge({
    { name = "a", test = function() end, test_plugins = { { "o/t" } }, lsp_managed = { srv = "plug" } },
    { name = "b", plugins = { { "o/p" } } },
  })
  eq(#t.test, 1, "merged test")
  eq(t.test[1].name, "a", "test pack name")
  eq(t.lsp_managed, { srv = "plug" }, "lsp_managed")
  check(vim.tbl_contains(t.lsp_exclude, "srv"), "a managed server is excluded from mason-lspconfig")
  eq(#t.plugins + #t.test_plugins, 2, "plugin specs")
end)

test("neotest: <leader>T and :CodeArtTest exist, neotest loads only when used", function()
  local box = new_box()
  local r = boot(
    box,
    [[
R.cmd = vim.fn.exists(":CodeArtTest") == 2
R.loaded_before = package.loaded["neotest"] ~= nil
R.map = vim.fn.maparg(" Tn", "n") ~= "" or vim.fn.maparg("<leader>Tn", "n") ~= ""
R.debug_map = vim.fn.maparg(" Td", "n") ~= ""
local specs = require("lazy.core.config").plugins
R.plenary_adapter = specs["neotest-plenary"] ~= nil
R.python_adapter_enabled = specs["neotest-python"] ~= nil
vim.cmd("CodeArtTest summary")
vim.wait(500)
R.loaded_after = package.loaded["neotest"] ~= nil
R.adapters = vim.tbl_map(function(a) return a.name end, require("neotest.config").adapters)
]]
  )
  check(r.cmd, ":CodeArtTest missing")
  eq(r.loaded_before, false, "neotest loaded at startup")
  check(r.map and r.debug_map, "<leader>Tn / <leader>Td missing")
  check(r.plenary_adapter, "the lua pack's neotest-plenary spec is not active")
  eq(r.python_adapter_enabled, false, "neotest-python is on without the python pack")
  check(r.loaded_after, ":CodeArtTest did not load neotest")
  eq(r.adapters, { "neotest-plenary" }, "adapters")
  check(not has_note(r, ".", ERROR), "error notification")
end)

test("neotest: disable_plugins.neotest = true removes the keys, command and adapters", function()
  local box = new_box()
  write(box.user_file, 'return { disable_plugins = { neotest = true }, languages = { "lua", "python" } }\n')
  local r = boot(
    box,
    [[
R.cmd = vim.fn.exists(":CodeArtTest") == 2
R.map = vim.fn.maparg(" Tn", "n") ~= ""
local specs = require("lazy.core.config").plugins
R.adapter = specs["neotest-python"] ~= nil
]]
  )
  eq(r.cmd, false, ":CodeArtTest")
  eq(r.map, false, "<leader>Tn")
  eq(r.adapter, false, "neotest-python enabled")
  eq(r.issues, {}, "issues")
end)

test("neotest: config.neotest.adapter_options reaches a pack's adapter", function()
  local box = new_box()
  write(
    box.user_file,
    'return { languages = { "lua" }, config = { neotest = { adapter_options = { ["neotest-plenary"] = { min_init = "x.lua" } } } } }\n'
  )
  local r = boot(
    box,
    [[
local seen
package.loaded["neotest-plenary"] = setmetatable({ name = "fake" }, {
  __call = function(_, opts) seen = opts; return { name = "fake-called" } end,
})
R.adapter = require("codeart.languages").get_tools().test[1].adapter().name
R.seen = seen
]]
  )
  eq(r.adapter, "fake-called", "adapter called with options")
  eq(r.seen, { min_init = "x.lua" }, "options")
  eq(r.issues, {}, "issues")
end)

test("web: jsonls gets SchemaStore schemas, and the user's own settings win", function()
  local prev_settings = package.loaded["codeart.settings"]
  package.loaded["codeart.settings"] = { disable_plugins = { schemastore = false } }
  package.loaded.schemastore = {
    json = {
      schemas = function()
        return { { name = "package.json" } }
      end,
    },
  }
  local pack = dofile(vim.fs.joinpath(ROOT, "lua", "codeart", "languages", "web.lua"))
  local on_init = pack.lsp_config.jsonls.on_init
  local function client(settings)
    local c = { settings = settings, sent = {} }
    function c:notify(method, params)
      self.sent[#self.sent + 1] = { method, params }
    end
    return c
  end
  local c = client({ json = { format = { enable = false } } })
  on_init(c)
  eq(c.settings.json.schemas, { { name = "package.json" } }, "SchemaStore schemas")
  eq(c.settings.json.validate.enable, true, "validation on")
  eq(c.settings.json.format.enable, false, "user setting kept")
  eq(c.sent[1] and c.sent[1][1], "workspace/didChangeConfiguration", "settings sent to the server")
  local mine = client({ json = { schemas = { { name = "mine" } } } })
  on_init(mine)
  eq(mine.settings.json.schemas, { { name = "mine" } }, "user schemas win")
  package.loaded["codeart.settings"] = { disable_plugins = { schemastore = true } }
  local skipped = client({ json = { format = { enable = false } } })
  on_init(skipped)
  eq(skipped.settings.json.schemas, nil, "disabled: no SchemaStore schemas")
  eq(skipped.sent[1], nil, "disabled: no notify")
  package.loaded["codeart.settings"] = prev_settings
  package.loaded.schemastore = nil
end)

test("web: disable_plugins.schemastore turns SchemaStore off", function()
  eq(require("codeart.schema_v3").defaults_v2().disable_plugins.schemastore, false, "default")
  local box = new_box()
  write(box.user_file, 'return { languages = { "web" } }\n')
  local r = boot(
    box,
    [[
local p = require("lazy.core.config").plugins["SchemaStore.nvim"]
R.enabled = p ~= nil and p.enabled ~= false
]]
  )
  eq(r.enabled, true, "enabled with the web pack")
  eq(r.issues, {}, "issues")
  write(box.user_file, 'return { languages = { "web" }, disable_plugins = { schemastore = true } }\n')
  local r2 = boot(
    box,
    [[
local p = require("lazy.core.config").plugins["SchemaStore.nvim"]
R.enabled = p ~= nil and p.enabled ~= false
R.health = run_checkhealth()
]]
  )
  eq(r2.enabled, false, "plugin disabled")
  check(
    r2.health:find("disable_plugins.schemastore = true", 1, true),
    "health does not report the flag\n" .. tostring(r2.health)
  )
  eq(r2.issues, {}, "issues with the flag set")
end)

test("rust: rustaceanvim owns rust-analyzer; mason-lspconfig and CodeArt leave it alone", function()
  local box = new_box()
  write(box.user_file, 'return { languages = { "rust" } }\n')
  local r = boot(
    box,
    [[
local tools = require("codeart.languages").get_tools()
R.exclude = tools.lsp_exclude
R.lsp = tools.lsp
R.managed = tools.lsp_managed
R.g_type = type(vim.g.rustaceanvim)
local specs = require("lazy.core.config").plugins
R.rustacean = specs["rustaceanvim"] ~= nil
R.adapter_mod = tools.test[1] and tools.test[1].name
local ok, opts = pcall(vim.g.rustaceanvim)
R.opts_ok = ok
R.cmd = ok and type(opts.server.cmd) == "function" and opts.server.cmd()[1] or nil
R.lines = vim.tbl_map(function(l) return l[1] end, require("codeart.languages.install").status_lines())
]]
  )
  check(vim.tbl_contains(r.exclude, "rust_analyzer"), "rust_analyzer not excluded")
  eq(r.lsp, {}, "pack servers CodeArt starts")
  eq(r.managed, { rust_analyzer = "rustaceanvim" }, "lsp_managed")
  eq(r.g_type, "function", "vim.g.rustaceanvim")
  check(r.rustacean, "rustaceanvim spec not active")
  eq(r.adapter_mod, "rust", "test adapter pack")
  check(r.opts_ok and type(r.cmd) == "string" and r.cmd:find("rust%-analyzer"), "server cmd: " .. tostring(r.cmd))
  local found = false
  for _, l in ipairs(r.lines) do
    found = found or l:find("rust_analyzer (started by rustaceanvim)", 1, true) ~= nil
  end
  check(found, ":CodeArtLanguages does not show who starts rust_analyzer")
  eq(r.issues, {}, "issues")
end)

test("rust: config.rustaceanvim is merged over CodeArt's options", function()
  local box = new_box()
  write(
    box.user_file,
    'return { languages = { "rust" }, config = { rustaceanvim = { server = { default_settings = { ["rust-analyzer"] = { cargo = { allFeatures = true } } } } } } }\n'
  )
  local r = boot(
    box,
    [[
local opts = vim.g.rustaceanvim()
R.all = opts.server.default_settings["rust-analyzer"].cargo.allFeatures
R.cmd = type(opts.server.cmd)
]]
  )
  eq(r.all, true, "user option")
  eq(r.cmd, "function", "CodeArt's cmd kept")
  eq(r.issues, {}, "issues")
end)

-- Calls a built-in pack's dap() on a fake nvim-dap, with `bins` as the
-- programs install.bin() finds.
local function pack_dap(name, bins)
  local install = require("codeart.languages.install")
  local orig = install.bin
  install.bin = function(n)
    return bins[n]
  end
  package.loaded["codeart.languages." .. name] = nil
  local dap = { adapters = {}, configurations = {} }
  local ok, err = pcall(function()
    require("codeart.languages." .. name).dap(dap)
  end)
  install.bin = orig
  if not ok then
    error(err, 0)
  end
  return dap
end

local function config_names(list)
  return vim.tbl_map(function(c)
    return c.name
  end, list or {})
end

test("web: js-debug debugs Node.js and Chrome (pwa-chrome), also for .vue files", function()
  local dap = pack_dap("web", { ["js-debug-adapter"] = "/m/js-debug-adapter" })
  for _, name in ipairs({ "pwa-node", "pwa-chrome" }) do
    local a = dap.adapters[name]
    check(type(a) == "table" and a.executable.command == "/m/js-debug-adapter", name .. " adapter: " .. vim.inspect(a))
  end
  check(type(dap.adapters.chrome) == "function", "chrome alias for launch.json")
  local got
  local cfg = { type = "chrome" }
  dap.adapters.chrome(function(a)
    got = a
  end, cfg)
  eq(cfg.type, "pwa-chrome", "chrome alias rewrites the type")
  check(got == dap.adapters["pwa-chrome"], "chrome alias uses the pwa-chrome adapter")
  for _, ft in ipairs({ "javascript", "typescript", "javascriptreact", "typescriptreact" }) do
    eq(config_names(dap.configurations[ft]), {
      "Launch file (Node.js)",
      "Attach to a Node.js process",
      "Launch Chrome against localhost",
      "Attach to Chrome (port 9222)",
    }, ft .. " configurations")
  end
  eq(config_names(dap.configurations.vue), {
    "Launch Chrome against localhost",
    "Attach to Chrome (port 9222)",
  }, "vue configurations")
  local launch, attach = dap.configurations.typescript[3], dap.configurations.typescript[4]
  eq(launch.url(), "http://localhost:5173", "default chrome_url")
  eq({ launch.request, launch.webRoot, attach.request, attach.port }, {
    "launch",
    "${workspaceFolder}",
    "attach",
    9222,
  }, "chrome configuration fields")
  local none = pack_dap("web", {})
  eq(none.adapters["pwa-chrome"], nil, "no adapter without js-debug")
end)

test("web: config.language_packs.web.chrome_url sets the page Chrome opens; typos are reported", function()
  local box = new_box()
  write(
    box.user_file,
    'return { languages = { "web" }, config = { language_packs = { web = { chrome_url = "http://localhost:3000", chrome_ulr = 1 } } } }\n'
  )
  local r = boot(box, [[R.url = require("codeart.languages.util").option("web", "chrome_url")]])
  eq(r.url, "http://localhost:3000", "chrome_url from settings")
  check(
    #r.issues == 1 and r.issues[1]:find("config.language_packs.web.chrome_ulr", 1, true),
    "typo not reported: " .. vim.inspect(r.issues)
  )
end)

local CSHARP_PROBE = [[
local tools = require("codeart.languages").get_tools()
R.lsp = tools.lsp
R.managed = tools.lsp_managed
R.html_fts = tools.lsp_config.html and tools.lsp_config.html.filetypes or nil
R.mason = vim.tbl_map(function(m) return m.name end, tools.mason)
R.treesitter = tools.treesitter
local specs = {}
for _, spec in ipairs(require("codeart.languages").plugin_specs(true)) do
  specs[spec[1]:match("[^/]+$")] = spec
end
R.roslyn = specs["roslyn.nvim"] ~= nil and specs["roslyn.nvim"].enabled ~= false
R.easy = specs["easy-dotnet.nvim"] ~= nil and specs["easy-dotnet.nvim"].enabled ~= false
local easy = specs["easy-dotnet.nvim"]
if easy and type(easy.opts) == "function" then
  R.easy_opts = easy.opts()
end
]]

test("csharp: roslyn_ls by default; razor and easy_dotnet are off", function()
  local box = new_box()
  write(box.user_file, 'return { languages = { "csharp" } }\n')
  local r = boot(box, CSHARP_PROBE)
  eq(r.lsp, { "roslyn_ls" }, "servers")
  eq(r.managed, {}, "lsp_managed")
  eq(r.mason, { "roslyn-language-server", "csharpier", "netcoredbg" }, "mason packages")
  eq(r.treesitter, { "c_sharp", "razor" }, "parsers (razor highlighting either way)")
  eq(r.roslyn, false, "roslyn.nvim")
  eq(r.easy, false, "easy-dotnet.nvim")
  eq(r.issues, {}, "issues")
end)

test("csharp: razor hands Roslyn to roslyn.nvim; easy_dotnet keeps CodeArt's server", function()
  local box = new_box()
  write(
    box.user_file,
    'return { languages = { "csharp" }, config = { picker = "snacks", language_packs = { csharp = { razor = true, easy_dotnet = true } }, easy_dotnet = { test_runner = { viewmode = "split" } } } }\n'
  )
  local r = boot(box, CSHARP_PROBE)
  eq(r.lsp, { "html" }, "servers CodeArt starts")
  eq(r.managed, { roslyn_ls = "roslyn.nvim" }, "lsp_managed")
  eq(r.html_fts, { "html", "templ", "razor" }, "html server filetypes")
  check(vim.tbl_contains(r.mason, "html-lsp"), "html-lsp not installed: " .. vim.inspect(r.mason))
  eq(r.roslyn, true, "roslyn.nvim")
  eq(r.easy, true, "easy-dotnet.nvim")
  local o = r.easy_opts or {}
  eq(vim.tbl_get(o, "lsp", "enabled"), false, "easy-dotnet's own Roslyn is off")
  eq(vim.tbl_get(o, "test_runner", "neotest_integration"), true, "neotest integration")
  eq(vim.tbl_get(o, "test_runner", "viewmode"), "split", "config.easy_dotnet is merged")
  eq(o.picker, "snacks", "easy-dotnet uses CodeArt's picker")
  eq(r.issues, {}, "issues")
end)

-- A roslyn-language-server folder the way `dotnet tool install` leaves it:
-- the launcher next to .store/<package>/<version>.
local function fake_roslyn_tool(dir, version)
  -- `dotnet tool install -g` writes roslyn-language-server.exe on Windows;
  -- codeart.plugins.roslyn.dotnet_tool() looks for that name.
  local name = "roslyn-language-server" .. (vim.fn.has("win32") == 1 and ".exe" or "")
  write(vim.fs.joinpath(dir, name), "")
  vim.fn.mkdir(vim.fs.joinpath(dir, ".store", "roslyn-language-server", version), "p")
  return vim.fs.joinpath(dir, name)
end

test(
  "csharp: the Roslyn server's version is read from its .NET tool folder and compared with Razor's minimum",
  function()
    local roslyn = require("codeart.plugins.roslyn")
    local box = new_box()
    local function outdated(version)
      local launcher = fake_roslyn_tool(vim.fs.joinpath(box.dir, "tool-" .. version), version)
      local old, found = roslyn.outdated(launcher)
      eq(found, version, "version read for " .. version)
      return old
    end
    eq(roslyn.min_version, "5.12.0-1.26453.19", "minimum")
    eq(outdated("5.12.0-1.26426.8"), true, "Mason's current package is too old")
    eq(outdated("5.12.0-1.9.1"), true, "numbers are compared as numbers, not text")
    eq(outdated("5.11.0-1.99999.1"), true, "older minor version")
    eq(outdated("5.12.0-1.26453.19"), false, "the minimum itself")
    eq(outdated("5.12.0-1.26500.2"), false, "newer build")
    eq(outdated("5.13.0"), false, "release")
    -- Unknown: no .store folder, no file. Never a false alarm.
    local bare = vim.fs.joinpath(box.dir, "bare", "roslyn-language-server")
    write(bare, "")
    eq({ roslyn.outdated(bare) }, { false }, "no .store folder")
    eq({ roslyn.outdated(vim.fs.joinpath(box.dir, "nowhere")) }, { false }, "no server")
    -- Mason's layout: bin/<launcher> is a link into packages/<package>/.store/...
    local pkg = vim.fs.joinpath(box.dir, "mason", "packages", "roslyn-language-server")
    local bin = vim.fs.joinpath(pkg, ".store", "roslyn-language-server", "5.12.0-1.26426.8", "tools")
    write(vim.fs.joinpath(bin, "roslyn-language-server"), "")
    vim.fn.mkdir(vim.fs.joinpath(box.dir, "mason", "bin"), "p")
    local link = vim.fs.joinpath(box.dir, "mason", "bin", "roslyn-language-server")
    if uv.fs_symlink(vim.fs.joinpath(bin, "roslyn-language-server"), link) then
      local old, version = roslyn.outdated(link)
      eq({ old, version }, { true, "5.12.0-1.26426.8" }, "Mason's linked launcher")
    end
  end
)

local RAZOR_PROBE = [[
local roslyn_spec
for _, spec in ipairs(require("codeart.languages").plugin_specs(true)) do
  if spec[1]:match("[^/]+$") == "roslyn.nvim" then roslyn_spec = spec end
end
-- lazy.nvim runs `init` of enabled plugins only.
R.has_init = roslyn_spec ~= nil and roslyn_spec.enabled ~= false and type(roslyn_spec.init) == "function"
if R.has_init then roslyn_spec.init() end
for _, f in ipairs(%s) do
  vim.cmd.edit(vim.fn.fnameescape(f))
  vim.wait(100)
end
]]

test("csharp: an error, once, when a Razor file opens and the Roslyn server is too old for Razor", function()
  local function run(version, razor)
    local box = new_box()
    write(
      box.user_file,
      string.format(
        'return { languages = { "csharp" }, config = { language_packs = { csharp = { razor = %s } } } }\n',
        tostring(razor)
      )
    )
    local home = vim.fs.joinpath(box.dir, "dotnet-home")
    fake_roslyn_tool(vim.fs.joinpath(home, ".dotnet", "tools"), version)
    box.env = { DOTNET_CLI_HOME = home, MASON = vim.fs.joinpath(box.dir, "no-mason") }
    local files = {}
    for _, name in ipairs({ "Index.razor", "Page.cshtml", "Other.razor", "Program.cs" }) do
      files[#files + 1] = vim.fs.joinpath(box.dir, "app", name)
      write(files[#files], "")
    end
    return boot(box, string.format(RAZOR_PROBE, vim.inspect(files)))
  end

  local r = run("5.12.0-1.26426.8", true)
  eq(r.has_init, true, "roslyn.nvim registers the check")
  eq(count_notes(r, "Razor and Blazor need roslyn%-language%-server"), 1, "shown once for three Razor buffers")
  check(
    has_note(r, "dotnet tool update %-g roslyn%-language%-server", vim.log.levels.ERROR),
    "an error with the fix: " .. vim.inspect(r.notes)
  )
  check(has_note(r, ":CodeArtRazorSetup", vim.log.levels.ERROR), "the error names :CodeArtRazorSetup")
  check(has_note(r, "5%.12%.0%-1%.26453%.19"), "names the minimum version")
  check(has_note(r, "5%.12%.0%-1%.26426%.8"), "names the installed version")

  r = run("5.12.0-1.26453.19", true)
  eq(count_notes(r, "Razor and Blazor need"), 0, "no error when the server is new enough")

  r = run("5.12.0-1.26426.8", false)
  eq(r.has_init, false, "no check without csharp.razor")
  eq(count_notes(r, "Razor and Blazor need"), 0, "no error without csharp.razor")
end)

test("csharp: :CodeArtRazorSetup installs or updates the server as a .NET tool and checks its version", function()
  if vim.fn.has("win32") == 1 then
    error("SKIP the stand-in dotnet is a shell script", 0)
  end
  local function run(opts)
    local box = new_box()
    write(
      box.user_file,
      'return { languages = { "csharp" }, config = { language_packs = { csharp = { razor = true } } } }\n'
    )
    local home = vim.fs.joinpath(box.dir, "dotnet-home")
    local tools = vim.fs.joinpath(home, ".dotnet", "tools")
    if opts.installed then
      fake_roslyn_tool(tools, opts.installed)
    end
    local bin = vim.fs.joinpath(box.dir, "bin")
    local log = vim.fs.joinpath(box.dir, "dotnet.log")
    write(
      vim.fs.joinpath(bin, "dotnet"),
      string.format(
        [[#!/bin/sh
echo "$@" >> %q
echo "Restoring roslyn-language-server..."
if [ %q != fail ]; then
  mkdir -p %q/.store/roslyn-language-server/%s
  : > %q/roslyn-language-server
  echo "Tool 'roslyn-language-server' was successfully installed."
  exit 0
fi
echo "error NU1101: Unable to find package" >&2
exit 1
]],
        log,
        opts.result,
        tools,
        opts.result,
        tools
      )
    )
    vim.uv.fs_chmod(vim.fs.joinpath(bin, "dotnet"), 493)
    box.env =
      { DOTNET_CLI_HOME = home, MASON = vim.fs.joinpath(box.dir, "no-mason"), PATH = bin .. ":" .. vim.env.PATH }
    local r = boot(box, RAZOR_PROBE:format("{}") .. [[
R.has_cmd = vim.fn.exists(":CodeArtRazorSetup") == 2
local result
require("codeart.plugins.roslyn").setup_tool({ on_done = function(res) result = res end })
vim.wait(10000, function() return result ~= nil end, 50)
R.result = result
]])
    r.args = read(log)
    return r
  end

  local r = run({ result = "5.12.0-1.26460.1" })
  eq(r.has_cmd, true, ":CodeArtRazorSetup with csharp.razor")
  check(
    r.args:find("^tool install %-g roslyn%-language%-server %-%-prerelease %-%-source https://") ~= nil,
    "install: " .. r.args
  )
  eq(r.result.ok, true, "installed")
  eq(r.result.version, "5.12.0-1.26460.1", "version checked again")
  check(has_note(r, "Installing roslyn%-language%-server"), "progress shown")
  check(has_note(r, "is installed .*Restart Neovim", vim.log.levels.INFO), "result shown: " .. vim.inspect(r.notes))

  r = run({ installed = "5.12.0-1.26426.8", result = "5.12.0-1.26460.1" })
  check(r.args:find("^tool update %-g") ~= nil, "update when the tool is there: " .. r.args)
  eq(r.result.ok, true, "updated")

  r = run({ installed = "5.12.0-1.26426.8", result = "5.12.0-1.26426.9" })
  eq(r.result.ok, false, "still too old")
  check(has_note(r, "still older than 5%.12%.0%-1%.26453%.19", vim.log.levels.WARN), "warns: " .. vim.inspect(r.notes))

  r = run({ result = "fail" })
  eq(r.result.ok, false, "dotnet failed")
  check(
    has_note(r, "failed %(exit 1%).*NU1101", vim.log.levels.ERROR),
    "error with dotnet's output: " .. vim.inspect(r.notes)
  )
end)

test("csharp: Apple silicon gets the arm64 netcoredbg from CodeArt's Mason registry", function()
  local util = require("codeart.languages.util")
  eq(util.use_arm64_netcoredbg({ sysname = "Darwin", machine = "arm64" }), true, "Apple silicon")
  eq(util.use_arm64_netcoredbg({ sysname = "Darwin", machine = "x86_64" }), false, "Intel Mac")
  eq(util.use_arm64_netcoredbg({ sysname = "Linux", machine = "arm64" }), false, "Linux")

  local u0 = vim.uv.os_uname()
  local index = dofile(vim.fs.joinpath(ROOT, "lua", "codeart", "mason_registry", "init.lua"))
  local apple = u0.sysname == "Darwin" and u0.machine == "arm64"
  eq(index, {
    jdtls = "codeart.mason_registry.jdtls",
    netcoredbg = apple and "codeart.mason_registry.netcoredbg" or nil,
  }, "registry index")
  local spec = dofile(vim.fs.joinpath(ROOT, "lua", "codeart", "mason_registry", "netcoredbg.lua"))
  eq(spec.name, "netcoredbg", "name")
  check(spec.source.id:find("^pkg:github/Samsung/netcoredbg@") ~= nil, "source")
  local targets = {}
  for _, a in ipairs(spec.source.asset) do
    for _, t in ipairs(type(a.target) == "table" and a.target or { a.target }) do
      targets[t] = a
    end
  end
  eq(targets.darwin_arm64.file, "netcoredbg-osx-arm64.zip:libexec/", "arm64 build on Apple silicon")
  eq(targets.darwin_arm64.bin, "exec:libexec/netcoredbg/netcoredbg", "started through a wrapper")
  for _, t in ipairs({ "darwin_x64", "linux_x64_gnu", "linux_arm64_gnu", "win_x64" }) do
    check(targets[t] ~= nil, "keeps mason-org's " .. t)
  end

  -- Mach-O headers: arm64, x86_64, a fat binary, and not Mach-O at all.
  local box = new_box()
  local function macho(name, bytes)
    local path = vim.fs.joinpath(box.dir, name)
    vim.fn.mkdir(box.dir, "p")
    local fd = assert(io.open(path, "wb"))
    fd:write(bytes .. string.rep("\0", 24))
    fd:close()
    return util.macho_arch(path)
  end
  eq(macho("arm", "\207\250\237\254\12\0\0\1"), "arm64", "arm64")
  eq(macho("intel", "\207\250\237\254\7\0\0\1"), "x86_64", "x86_64")
  eq(macho("fat", "\202\254\186\190\0\0\0\2"), "universal", "universal")
  eq(macho("script", "#!/usr/bin/env bash\n"), nil, "a script")

  write(box.user_file, 'return { languages = { "csharp" } }\n')
  local probe = [[
require("lazy").load({ plugins = { "mason.nvim" } })
R.registries = require("mason.settings").current.registries
local u = vim.uv.os_uname()
R.apple_silicon = u.sysname == "Darwin" and u.machine == "arm64"
]]
  local r = boot(box, probe)
  eq(r.registries, { "lua:codeart.mason_registry", "github:mason-org/mason-registry" }, "CodeArt's registry first")
  write(box.user_file, 'return { config = { mason = { registries = { "github:me/my-registry" } } } }\n')
  eq(boot(box, probe).registries, { "github:me/my-registry" }, "config.mason.registries wins")
end)

test("java: CodeArt's Mason registry has a jdtls whose download URLs exist", function()
  local spec = dofile(vim.fs.joinpath(ROOT, "lua", "codeart", "mason_registry", "jdtls.lua"))
  eq(spec.name, "jdtls", "name")
  eq(spec.neovim.lspconfig, "jdtls", "lspconfig name")
  eq(spec.bin.jdtls, "python:bin/jdtls", "launcher")
  local version = spec.source.id:match("@v([%d%.]+)$")
  local seen = {}
  for _, d in ipairs(spec.source.download) do
    check(d.config:find("^config_%a+/$") ~= nil, "config folder: " .. tostring(d.config))
    local url = d.files["jdtls.tar.gz"]
    -- A milestone build of the same version, not a snapshot (snapshots of
    -- other versions are what broke mason-org's package).
    check(
      url:find(
        "^https://download%.eclipse%.org/jdtls/milestones/"
          .. version:gsub("%.", "%%.")
          .. "/jdt%-language%-server%-"
          .. version:gsub("%.", "%%.")
          .. "%-%d+%.tar%.gz$"
      ) ~= nil,
      "url: " .. url
    )
    seen[url] = true
  end
  eq(vim.tbl_count(seen), 1, "one download for every platform")
  check(
    spec.share["jdtls/plugins/org.eclipse.equinox.launcher.jar"]:find("^plugins/org%.eclipse%.equinox%.launcher_"),
    "launcher jar"
  )
end)

test("csharp: DOTNET_ROOT is taken from `dotnet --list-sdks` when unset, and left alone when set", function()
  local dotnet = require("codeart.dotnet")
  eq(dotnet.root_from_list_sdks(""), nil, "empty")
  eq(dotnet.root_from_list_sdks("not a listing\n"), nil, "no path")
  eq(dotnet.root_from_list_sdks("11.0.100 [/usr/local/share/dotnet/sdk]\n"), "/usr/local/share/dotnet", "one SDK")
  eq(
    dotnet.root_from_list_sdks("8.0.400 [/opt/dotnet/sdk]\n11.0.100 [/usr/local/share/dotnet/sdk]\n"),
    "/usr/local/share/dotnet",
    "the last (newest) SDK wins"
  )
  -- Restore DOTNET_ROOT even if a later check fails.
  local prev_root, prev_path = vim.env.DOTNET_ROOT, vim.env.PATH
  local function restore()
    vim.env.DOTNET_ROOT, vim.env.PATH = prev_root, prev_path
  end
  local ok, err = pcall(function()
    vim.env.DOTNET_ROOT = "/already/set"
    eq(dotnet.ensure_root(), "/already/set", "does not override a set value")
    eq(vim.env.DOTNET_ROOT, "/already/set", "env unchanged")

    local box = new_box()
    local root = vim.fs.joinpath(box.dir, "dotnet-root")
    local muxer = vim.fs.joinpath(root, vim.fn.has("win32") == 1 and "dotnet.exe" or "dotnet")
    write(muxer, "")
    local bin = vim.fs.joinpath(box.dir, "bin")
    local sep = vim.fn.has("win32") == 1 and ";" or ":"
    if vim.fn.has("win32") == 1 then
      write(vim.fs.joinpath(bin, "dotnet.cmd"), string.format("@echo 11.0.100 [%s\\sdk]\r\n", root:gsub("/", "\\")))
    else
      local script = vim.fs.joinpath(bin, "dotnet")
      write(script, string.format("#!/bin/sh\necho '11.0.100 [%s/sdk]'\n", root))
      vim.uv.fs_chmod(script, 493)
    end
    vim.env.DOTNET_ROOT = nil
    vim.env.PATH = bin .. sep .. (prev_path or "")
    eq(dotnet.ensure_root(), root, "sets DOTNET_ROOT from list-sdks")
    eq(vim.env.DOTNET_ROOT, root, "env")

    -- No muxer at the listed path: leave DOTNET_ROOT unset.
    vim.env.DOTNET_ROOT = nil
    write(
      vim.fs.joinpath(bin, vim.fn.has("win32") == 1 and "dotnet.cmd" or "dotnet"),
      "#!/bin/sh\necho '1.0.0 [/no/such/dotnet/sdk]'\n"
    )
    if vim.fn.has("win32") ~= 1 then
      vim.uv.fs_chmod(vim.fs.joinpath(bin, "dotnet"), 493)
    end
    eq(dotnet.ensure_root(), nil, "missing muxer")
    eq(vim.env.DOTNET_ROOT, nil, "env stays unset")
  end)
  restore()
  if not ok then
    error(err, 0)
  end
end)

test("csharp: a wrong type or a typo in config.language_packs.csharp is reported", function()
  local box = new_box()
  write(box.user_file, "return { config = { language_packs = { csharp = { razr = true } } } }\n")
  local r = boot(box, "")
  check(
    #r.issues == 1 and r.issues[1]:find("did you mean `config.language_packs.csharp.razor`", 1, true),
    vim.inspect(r.issues)
  )
  local schema = require("codeart.schema")
  local issues = schema.types({ config = { language_packs = { csharp = { easy_dotnet = "yes" } } } })
  check(
    #issues == 1 and issues[1].path == "config.language_packs.csharp.easy_dotnet",
    "type issue: " .. vim.inspect(issues)
  )
end)

test(
  'csharp: debugger = "sharpdbg" installs sharpdbg and registers it as the coreclr adapter; the default is unchanged',
  function()
    local probe = CSHARP_PROBE
      .. [[
R.dap_packs = {}
local setups = {}
for _, d in ipairs(tools.dap) do
  R.dap_packs[#R.dap_packs + 1] = d.name
  setups[d.name] = d.setup
end
R.needs = {}
for _, m in ipairs(tools.mason) do
  R.needs[m.name] = m.needs
end
local install = require("codeart.languages.install")
local bin = install.bin
install.bin = function(name)
  return name == "sharpdbg" and "/mason/bin/sharpdbg" or bin(name)
end
local dap = { adapters = {}, configurations = {} }
if setups.csharp then
  setups.csharp(dap)
end
install.bin = bin
R.adapter = dap.adapters.coreclr
R.config_names = vim.tbl_map(function(c)
  return c.name
end, dap.configurations.cs or {})
R.config_type = dap.configurations.cs and dap.configurations.cs[1].type
-- A coreclr adapter and cs configurations that are already there stay.
local keep = { adapters = {}, configurations = { cs = { { name = "mine", type = "coreclr" } } } }
if setups.csharp then
  setups.csharp(keep)
end
R.kept_configs = vim.tbl_map(function(c)
  return c.name
end, keep.configurations.cs)
]]
    local box = new_box()
    write(box.user_file, 'return { languages = { "csharp" } }\n')
    local r = boot(box, probe)
    eq(r.mason, { "roslyn-language-server", "csharpier", "netcoredbg" }, "netcoredbg by default")
    eq(r.dap_packs, {}, "mason-nvim-dap sets netcoredbg up")
    eq(r.adapter, nil, "no adapter from the pack")
    eq(r.issues, {}, "issues")

    write(
      box.user_file,
      'return { languages = { "csharp" }, config = { language_packs = { csharp = { debugger = "netcoredbg" } } } }\n'
    )
    r = boot(box, probe)
    eq(r.mason, { "roslyn-language-server", "csharpier", "netcoredbg" }, "netcoredbg when asked for")

    write(
      box.user_file,
      'return { languages = { "csharp" }, config = { language_packs = { csharp = { debugger = "sharpdbg" } } } }\n'
    )
    r = boot(box, probe)
    eq(r.mason, { "roslyn-language-server", "csharpier", "sharpdbg" }, "sharpdbg instead of netcoredbg")
    eq(r.needs.sharpdbg, { "dotnet" }, "Mason installs it with dotnet tool install")
    eq(r.dap_packs, { "csharp" }, "the pack sets the adapter up")
    eq(
      r.adapter,
      { type = "executable", command = "/mason/bin/sharpdbg", args = { "--interpreter=vscode" } },
      "adapter"
    )
    eq(r.config_names, { "SharpDbg: Launch" }, "launch configuration")
    eq(r.config_type, "coreclr", "launch configuration type")
    eq(r.kept_configs, { "mine" }, "configurations of yours are kept")
    eq(r.issues, {}, "issues")

    -- easy-dotnet: its debugger engine (bin_path is left to you).
    write(
      box.user_file,
      'return { languages = { "csharp" }, config = { language_packs = { csharp = { debugger = "sharpdbg", easy_dotnet = true } } } }\n'
    )
    r = boot(box, probe)
    if vim.fn.has("mac") == 1 then
      -- easy-dotnet's bundled sharpdbg cannot attach on macOS: :Dotnet debug
      -- keeps its netcoredbg there.
      eq(r.easy_opts.debugger, nil, "no easy-dotnet engine on macOS")
    else
      eq(r.easy_opts.debugger, { engine = "sharpdbg" }, "easy-dotnet engine")
      check(r.easy_opts.debugger.bin_path == nil, "no bin_path")
    end
    write(
      box.user_file,
      'return { languages = { "csharp" }, config = { easy_dotnet = { debugger = { engine = "dncdbg" } }, language_packs = { csharp = { debugger = "sharpdbg", easy_dotnet = true } } } }\n'
    )
    r = boot(box, probe)
    eq(r.easy_opts.debugger.engine, "dncdbg", "your easy_dotnet.debugger.engine wins")
    write(
      box.user_file,
      'return { languages = { "csharp" }, config = { language_packs = { csharp = { easy_dotnet = true } } } }\n'
    )
    r = boot(box, probe)
    eq(r.easy_opts.debugger, nil, "easy-dotnet keeps its own default with netcoredbg")

    -- A value that is neither: netcoredbg stays, and :checkhealth codeart
    -- reports it (as it does wrong types).
    write(
      box.user_file,
      'return { languages = { "csharp" }, config = { language_packs = { csharp = { debugger = "vsdbg" } } } }\n'
    )
    r = boot(box, probe)
    eq(r.mason, { "roslyn-language-server", "csharpier", "netcoredbg" }, "netcoredbg for an unknown debugger")
    local wrong = require("codeart.schema").types({ config = { language_packs = { csharp = { debugger = "vsdbg" } } } })
    check(
      #wrong == 1
        and wrong[1].message
          == '`config.language_packs.csharp.debugger` should be "netcoredbg" or "sharpdbg" (got "vsdbg")',
      vim.inspect(wrong)
    )
    local issues = require("codeart.schema").types({ config = { language_packs = { csharp = { debugger = 1 } } } })
    check(#issues == 1 and issues[1].message:find("should be a string", 1, true), "type issue: " .. vim.inspect(issues))
  end
)

test("csharp: xaml = true detects .xaml / .axaml as XML with the xml parser and lemminx; off by default", function()
  local box = new_box()
  local probe = [[
local tools = require("codeart.languages").get_tools()
R.lsp = tools.lsp
R.mason = vim.tbl_map(function(m) return m.name end, tools.mason)
R.treesitter = tools.treesitter
R.lemminx = tools.lsp_config.lemminx
R.xaml = vim.filetype.match({ filename = "MainWindow.xaml" }) or "none"
R.axaml = vim.filetype.match({ filename = "App.axaml" }) or "none"
]]
  write(box.user_file, 'return { languages = { "csharp" } }\n')
  local r = boot(box, probe)
  check(not vim.tbl_contains(r.lsp, "lemminx"), "no lemminx by default")
  check(not vim.tbl_contains(r.mason, "lemminx"), "lemminx not installed by default")
  eq(r.xaml, "none", ".xaml not detected by default")

  write(
    box.user_file,
    'return { languages = { "csharp" }, config = { language_packs = { csharp = { xaml = true } } } }\n'
  )
  local r2 = boot(box, probe)
  eq(r2.issues, {}, "no settings issues")
  check(vim.tbl_contains(r2.lsp, "roslyn_ls") and vim.tbl_contains(r2.lsp, "lemminx"), vim.inspect(r2.lsp))
  check(vim.tbl_contains(r2.mason, "lemminx"), "lemminx from Mason")
  check(vim.tbl_contains(r2.treesitter, "xml"), "xml parser")
  eq(r2.xaml, "xml", ".xaml")
  eq(r2.axaml, "xml", ".axaml")
  eq(r2.lemminx.settings.xml.validation.noGrammar, "ignore", "no grammar hint")

  -- With razor on too, Roslyn moves to roslyn.nvim and lemminx stays.
  write(
    box.user_file,
    'return { languages = { "csharp" }, config = { language_packs = { csharp = { xaml = true, razor = true } } } }\n'
  )
  local r3 = boot(box, probe)
  check(vim.tbl_contains(r3.lsp, "html") and vim.tbl_contains(r3.lsp, "lemminx"), vim.inspect(r3.lsp))
end)

test("yaml: Helm chart templates get the helm filetype and helm_ls while the pack is on", function()
  local box = new_box()
  local chart = vim.fs.joinpath(box.dir, "chart")
  for _, f in ipairs({ "Chart.yaml", "values.yaml", "templates/d.yaml", "templates/_h.tpl", "templates/NOTES.txt" }) do
    write(vim.fs.joinpath(chart, f), "")
  end
  write(vim.fs.joinpath(box.dir, "plain/templates/x.yaml"), "")
  local probe = string.format(
    [[
local dir = %q
local function ft(f)
  return vim.filetype.match({ filename = vim.fs.joinpath(dir, f) }) or ""
end
R.fts = {}
for _, f in ipairs({ "chart/Chart.yaml", "chart/values.yaml", "chart/templates/d.yaml", "chart/templates/_h.tpl", "chart/templates/NOTES.txt", "plain/templates/x.yaml" }) do
  R.fts[f] = ft(f)
end
local tools = require("codeart.languages").get_tools()
R.lsp = tools.lsp
R.treesitter = tools.treesitter
]],
    box.dir
  )
  write(box.user_file, 'return { languages = { "yaml" } }\n')
  local r = boot(box, probe)
  eq(r.fts, {
    ["chart/Chart.yaml"] = "yaml",
    ["chart/values.yaml"] = "yaml",
    ["chart/templates/d.yaml"] = "helm",
    ["chart/templates/_h.tpl"] = "helm",
    ["chart/templates/NOTES.txt"] = "helm",
    ["plain/templates/x.yaml"] = "yaml",
  }, "filetypes with the yaml pack")
  eq(r.lsp, { "yamlls", "helm_ls" }, "servers")
  eq(r.treesitter, { "yaml", "helm" }, "parsers")
  eq(r.issues, {}, "issues")
  write(box.user_file, 'return { languages = { "lua" } }\n')
  r = boot(box, probe)
  eq(r.fts["chart/templates/d.yaml"], "yaml", "no helm detection without the yaml pack")
end)

test("python: extra_roots go to basedpyright as extraPaths and workspace folders; off by default", function()
  local box = new_box()
  local work = vim.fs.joinpath(box.dir, "work")
  vim.fn.mkdir(vim.fs.joinpath(work, "app"), "p")
  vim.fn.mkdir(vim.fs.joinpath(work, "shared"), "p")
  local probe = string.format(
    [[
vim.cmd.cd(%q)
package.loaded["codeart.languages.python"] = nil
local pack = require("codeart.languages.python")
local cfg = pack.lsp_config.basedpyright
R.extra = cfg.settings.basedpyright.analysis.extraPaths
R.mode = cfg.settings.basedpyright.analysis.typeCheckingMode
R.has_before_init = cfg.before_init ~= nil
if cfg.before_init then
  local params = { workspaceFolders = { { uri = vim.uri_from_fname(vim.fn.getcwd()), name = "app" } } }
  cfg.before_init(params, {})
  R.folders = vim.tbl_map(function(f) return vim.uri_to_fname(f.uri) end, params.workspaceFolders)
end
R.roots = require("codeart.languages.util").python_roots(true)
]],
    vim.fs.joinpath(work, "app")
  )
  write(box.user_file, 'return { languages = { "python" } }\n')
  local r = boot(box, probe)
  eq(r.extra, nil, "no extraPaths by default")
  eq(r.has_before_init, false, "no extra workspace folders by default")
  eq(r.mode, "standard", "typeCheckingMode kept")

  write(
    box.user_file,
    'return { languages = { "python" }, config = { language_packs = { python = { extra_roots = { "../shared", "../missing" } } } } }\n'
  )
  local r2 = boot(box, probe)
  eq(r2.issues, {}, "no settings issues")
  local shared = vim.fs.normalize(vim.uv.fs_realpath(vim.fs.joinpath(work, "shared")))
  local function real(list)
    return vim.tbl_map(function(p)
      return vim.fs.normalize(vim.uv.fs_realpath(p) or p)
    end, list or {})
  end
  eq(real(r2.extra), { shared }, "extraPaths: the existing extra folder, absolute")
  eq(r2.mode, "standard", "typeCheckingMode kept")
  eq(#r2.folders, 2, "workspace folders: the project and the extra folder")
  eq(real(r2.folders)[2], shared, "the extra folder")
  eq(#r2.roots, 2, "python_roots(true): the working directory first")

  local issues = require("codeart.schema").types({ config = { language_packs = { python = { extra_roots = "x" } } } })
  check(#issues == 1 and issues[1].path == "config.language_packs.python.extra_roots", vim.inspect(issues))
end)

test("kotlin: neotest-kotlin runs Kotlin tests (Gradle or Maven), neotest-java keeps Java ones", function()
  local box = new_box()
  local probe = [[
-- Stand-ins for the adapters. neotest-kotlin is callable like the real one
-- and claims *Test/*Tests/*Spec/*IT .kt files; neotest-java claims *Test files.
local got
local kotlin = { name = "neotest-kotlin" }
kotlin.is_test_file = function(f)
  local n = vim.fs.basename(f)
  return f:match("%.kt$") ~= nil and (n:match("Tests?%.kt$") or n:match("Spec%.kt$") or n:match("IT%.kt$")) ~= nil
end
setmetatable(kotlin, { __call = function(self, opts) got = opts; return self end })
package.loaded["neotest-kotlin"] = kotlin
package.loaded["neotest-java"] = {
  name = "neotest-java",
  is_test_file = function(f) return vim.fs.basename(f):match("Test%.%w+$") ~= nil and f:match("%.java$") ~= nil end,
}
local plugins = require("lazy.core.config").spec.plugins
local spec = plugins["neotest-kotlin"]
R.spec = spec ~= nil and spec.enabled ~= false
R.url = spec and spec[1]
R.gradle = plugins["neotest-gradle"] ~= nil
-- What lua/codeart/plugins/neotest.lua hands the packs when neotest loads.
require("codeart.settings").config.neotest = { adapter_options = { ["neotest-kotlin"] = { gradle = { args = { "--offline" } } } } }
local L = require("codeart.languages")
local kt = L.get("kotlin").test()
local java = L.get("java").test()
R.name = kt.name
R.opts = got
R.kt = {
  kt.is_test_file("/p/src/test/kotlin/MathTest.kt"),
  kt.is_test_file("/p/src/test/kotlin/MathSpec.kt"),
  kt.is_test_file("/p/src/test/java/MathTest.java"),
}
R.java = { java.is_test_file("/p/src/test/kotlin/MathTest.kt"), java.is_test_file("/p/src/test/java/MathTest.java") }
R.runners = require("codeart.health").test_runners.kotlin
]]
  write(
    box.user_file,
    'return { languages = { "java", "kotlin" }, neotest = { adapter_options = { ["neotest-kotlin"] = { gradle = { args = { "--offline" } } } } } }\n'
  )
  local r = boot(box, probe)
  eq(r.spec, true, "neotest-kotlin is a test plugin of the kotlin pack")
  eq(r.url, "ajmal-amirzad/neotest-kotlin", "the adapter's repository")
  eq(r.gradle, false, "neotest-gradle is no longer installed")
  eq(r.name, "neotest-kotlin", "the adapter is used as is, without a wrapper")
  eq(r.opts, { gradle = { args = { "--offline" } } }, "config.neotest.adapter_options reach the adapter")
  eq(r.kt, { true, true, false }, "the Kotlin adapter takes .kt tests and Kotest specs, not .java files")
  eq(r.java, { false, true }, "neotest-java leaves .kt files alone")
  eq(r.runners, { "gradle", "mvn" }, "health accepts gradle or mvn")
end)

test("kotlin: neotest-kotlin is not installed without the kotlin pack", function()
  local box = new_box()
  write(box.user_file, 'return { languages = { "java" } }\n')
  local r = boot(box, [[R.spec = require("lazy.core.config").spec.plugins["neotest-kotlin"] ~= nil]])
  eq(r.spec, false, "no Kotlin adapter without the kotlin pack")
end)

test("lua: lua_ls by default, emmylua_ls by setting; only the picked server is installed and started", function()
  local box = new_box()
  local probe = [[
local tools = require("codeart.languages").get_tools()
R.lsp = tools.lsp
R.mason = vim.tbl_map(function(m) return m.name end, tools.mason)
R.exclude = tools.lsp_exclude
R.lua_ls_hints = tools.lsp_config.lua_ls ~= nil
    and tools.lsp_config.lua_ls.settings.Lua.hint.enable
R.formatters = tools.formatters_by_ft.lua
R.auto_exclude = nil
local ok, ms = pcall(require, "mason-lspconfig.settings")
if ok and type(ms.current) == "table" and type(ms.current.automatic_enable) == "table" then
  R.auto_exclude = ms.current.automatic_enable.exclude
end
R.health = run_checkhealth()
]]
  local function sorted(t)
    t = vim.deepcopy(t or {})
    table.sort(t)
    return t
  end

  -- Default: unchanged, lua_ls.
  local r = boot(box, probe)
  eq(r.lsp, { "lua_ls" }, "default servers")
  eq(r.mason, { "lua-language-server", "stylua", "local-lua-debugger-vscode" }, "default mason packages")
  eq(sorted(r.exclude), { "emmylua_ls", "stylua" }, "emmylua_ls is never started next to lua_ls")
  eq(r.lua_ls_hints, true, "lua_ls inlay hints asked for")
  check(r.health:find("lua: language server lua_ls", 1, true), "health names lua_ls")
  eq(r.issues, {}, "issues by default")

  write(box.user_file, 'return { config = { language_packs = { lua = { lsp = "lua_ls" } } } }\n')
  r = boot(box, probe)
  eq(r.lsp, { "lua_ls" }, "explicit lua_ls")
  eq(r.mason, { "lua-language-server", "stylua", "local-lua-debugger-vscode" }, "explicit lua_ls mason packages")
  eq(r.issues, {}, "issues with explicit lua_ls")

  -- Opt-in emmylua_ls.
  write(box.user_file, 'return { config = { language_packs = { lua = { lsp = "emmylua_ls" } } } }\n')
  r = boot(box, probe)
  eq(r.lsp, { "emmylua_ls" }, "servers with emmylua_ls")
  eq(
    r.mason,
    { "emmylua_ls", "stylua", "local-lua-debugger-vscode" },
    "Mason installs emmylua_ls, not lua-language-server"
  )
  eq(sorted(r.exclude), { "lua_ls", "stylua" }, "lua_ls is never started next to emmylua_ls")
  eq(r.lua_ls_hints, false, "no lua_ls config with emmylua_ls")
  eq(r.formatters, { "stylua" }, "stylua unchanged")
  check(r.health:find("lua: language server emmylua_ls", 1, true), "health names emmylua_ls")
  eq(r.issues, {}, "issues with emmylua_ls")
  if r.auto_exclude then
    check(
      vim.tbl_contains(r.auto_exclude, "lua_ls"),
      "mason-lspconfig excludes lua_ls: " .. vim.inspect(r.auto_exclude)
    )
    check(not vim.tbl_contains(r.auto_exclude, "emmylua_ls"), "mason-lspconfig does not exclude emmylua_ls")
  end

  -- Unknown values fall back to lua_ls and are reported.
  write(box.user_file, 'return { config = { language_packs = { lua = { lsp = "emmylua" } } } }\n')
  r = boot(box, probe)
  eq(r.lsp, { "lua_ls" }, "an unknown value falls back to lua_ls")
  eq(r.mason, { "lua-language-server", "stylua", "local-lua-debugger-vscode" }, "unknown value mason packages")
  check(r.health:find("language server lua_ls", 1, true) ~= nil, "unknown value falls back to lua_ls in health")
  local wrong = require("codeart.schema").types({ config = { language_packs = { lua = { lsp = "emmylua" } } } })
  check(
    #wrong == 1
      and wrong[1].message == '`config.language_packs.lua.lsp` should be "lua_ls" or "emmylua_ls" (got "emmylua")',
    vim.inspect(wrong)
  )
  local typ = require("codeart.schema").types({ config = { language_packs = { lua = { lsp = 1 } } } })
  check(#typ == 1 and typ[1].message:find("should be a string", 1, true), "type issue: " .. vim.inspect(typ))
  eq(require("codeart.schema_v3").defaults_v2().config.language_packs.lua.lsp, "lua_ls", "default lua.lsp")

  -- Without the lua pack, the option changes nothing.
  write(
    box.user_file,
    'return { languages = { "python" }, config = { language_packs = { lua = { lsp = "emmylua_ls" } } } }\n'
  )
  r = boot(box, probe)
  check(not vim.tbl_contains(r.lsp, "emmylua_ls"), "no emmylua_ls without the lua pack")
  check(not r.health:find("lua: language server", 1, true), "no lua health line without the lua pack")
end)

test("erlang: elp by default, erlangls by setting; only the picked server is installed and started", function()
  local box = new_box()
  local proj = vim.fs.joinpath(box.dir, "erl")
  write(vim.fs.joinpath(proj, "app", "rebar.config"), "{erl_opts, [debug_info]}.\n")
  write(vim.fs.joinpath(proj, "app", "src", "a.erl"), "-module(a).\n")
  write(vim.fs.joinpath(proj, "loose", "b.erl"), "-module(b).\n-export([main/0]).\nmain() -> ok.\n")
  write(vim.fs.joinpath(proj, "loose", "s.escript"), "#!/usr/bin/env escript\nmain(_) -> ok.\n")
  local probe = [=[
local L = require("codeart.languages")
local tools = L.get_tools()
R.lsp = tools.lsp
R.mason = vim.tbl_map(function(m) return m.name .. ":" .. table.concat(m.needs, ",") end, tools.mason)
R.exclude = tools.lsp_exclude
R.treesitter = tools.treesitter
R.formatters = tools.formatters_by_ft.erlang
R.aliases = { L.aliases.erl, L.aliases.otp, L.aliases.rebar3 }
local cfg = tools.lsp_config.erlangls
R.erlangls_cmd = cfg and cfg.cmd and cfg.cmd[1] or nil
local rt = require("codeart.run_templates")
-- Run templates are only offered when their program is on PATH; the test
-- does not need Erlang installed.
local executable = vim.fn.executable
vim.fn.executable = function(name)
  return vim.tbl_contains({ "rebar3", "erl", "erlc", "escript" }, name) and 1 or executable(name)
end
local function names(file)
  vim.cmd.edit(vim.fn.fnameescape(file))
  local out = {}
  for _, t in ipairs(rt.generate({ dir = vim.fs.dirname(file), filetype = vim.bo.filetype, codeart_file = file })) do
    out[#out + 1] = t.name
  end
  table.sort(out)
  return out
end
local proj = PROJ
R.app = names(proj .. "/app/src/a.erl")
R.loose = names(proj .. "/loose/b.erl")
R.script = names(proj .. "/loose/s.escript")
R.health = run_checkhealth()
]=]
  probe = probe:gsub("PROJ", string.format("%q", proj))
  write(box.user_file, 'return { languages = { "erl" } }\n')
  local r = boot(box, probe)
  eq(r.lsp, { "elp" }, "servers")
  eq(r.mason, { "elp:erl" }, "mason packages")
  eq(r.exclude, { "erlangls" }, "Erlang LS is never started next to ELP")
  eq(r.treesitter, { "erlang" }, "parsers")
  eq(r.formatters, { "erlfmt" }, "erlfmt when installed")
  eq(r.aliases, { "erlang", "erlang", "erlang" }, "aliases")
  eq(r.app, { "rebar3 compile", "rebar3 ct", "rebar3 dialyzer", "rebar3 eunit", "rebar3 shell" }, "rebar3 project")
  eq(r.loose, { "erl b.erl" }, "a module outside a project")
  eq(r.script, { "escript s.escript" }, "an escript")
  check(r.health:find("language server ELP", 1, true), "health names ELP")
  eq(r.issues, {}, "issues")

  write(
    box.user_file,
    'return { languages = { "erlang" }, config = { language_packs = { erlang = { server = "erlangls" } } } }\n'
  )
  r = boot(box, probe)
  eq(r.lsp, { "erlangls" }, "servers with erlangls")
  eq(r.mason, { "erlang-ls:rebar3" }, "Mason builds Erlang LS with rebar3")
  eq(r.exclude, { "elp" }, "ELP is never started next to Erlang LS")
  eq(r.erlangls_cmd, "erlang_ls", "CodeArt's erlangls config (nvim-lspconfig dropped it)")
  check(r.health:find("language server Erlang LS", 1, true), "health names Erlang LS")
  eq(r.issues, {}, "issues with erlangls")

  write(
    box.user_file,
    'return { languages = { "erlang" }, config = { language_packs = { erlang = { server = "erls" } } } }\n'
  )
  r = boot(box, probe)
  eq(r.lsp, { "elp" }, "an unknown value falls back to elp")
  local wrong = require("codeart.schema").types({ config = { language_packs = { erlang = { server = "erls" } } } })
  check(
    #wrong == 1
      and wrong[1].message == '`config.language_packs.erlang.server` should be "elp" or "erlangls" (got "erls")',
    vim.inspect(wrong)
  )
end)

test("java: spring is off by default; java.spring adds spring-boot.nvim, the server and its jdtls bundles", function()
  local box = new_box()
  -- A stand-in Mason root with the Spring Boot tools' files.
  local mason = vim.fs.joinpath(box.dir, "mason")
  local pkg = vim.fs.joinpath(mason, "packages", "vscode-spring-boot-tools", "extension")
  for _, jar in ipairs({
    "jdt-ls-commons.jar",
    "jdt-ls-extension.jar",
    "sts-gradle-tooling.jar",
    "xml-ls-extension.jar",
  }) do
    write(vim.fs.joinpath(pkg, "jars", jar), "")
  end
  write(vim.fs.joinpath(pkg, "language-server", "spring-boot-language-server-2.2.0-SNAPSHOT-exec.jar"), "")
  local probe = [[
local tools = require("codeart.languages").get_tools()
R.mason = vim.tbl_map(function(m) return m.name end, tools.mason)
R.bundles = vim.tbl_map(function(b) return vim.fs.basename(b) end, tools.lsp_config.jdtls.init_options.bundles)
local spec = require("lazy.core.config").spec.plugins["spring-boot.nvim"]
R.spec = spec ~= nil and spec.enabled ~= false
if R.spec then
  local opts = require("lazy.core.plugin").values(spec, "opts", false)
  R.filter = type(opts.project_filter) == "function"
  R.log_level = opts.log_level
end
local names = {}
local rt = require("codeart.run_templates")
for _, t in ipairs(rt.generate({ dir = %q, filetype = "java", codeart_file = %q })) do
  names[#names + 1] = t.name
end
R.templates = names
R.health = run_checkhealth()
]]
  local proj = vim.fs.joinpath(box.dir, "boot")
  write(
    vim.fs.joinpath(proj, "pom.xml"),
    "<project><parent><artifactId>spring-boot-starter-parent</artifactId></parent></project>\n"
  )
  local file = vim.fs.joinpath(proj, "src", "main", "java", "App.java")
  write(file, "class App {}\n")
  probe = string.format(probe, vim.fs.dirname(file), file)
  -- The Spring run templates are only offered when mvn (or the project's
  -- mvnw) is there, so give the project a stand-in mvnw.
  write(vim.fs.joinpath(proj, vim.fn.has("win32") == 1 and "mvnw.cmd" or "mvnw"), "")
  local base = string.format("install_root_dir = %q", mason)

  write(box.user_file, 'return { languages = { "java" }, config = { mason = { ' .. base .. " } } }\n")
  local r = boot(box, probe)
  eq(r.spec, false, "spring-boot.nvim off by default")
  check(not vim.tbl_contains(r.mason, "vscode-spring-boot-tools"), "no Spring Boot tools by default")
  check(not vim.tbl_contains(r.bundles, "jdt-ls-commons.jar"), "no Spring jars in jdtls' bundles by default")
  check(not r.health:find("Spring Boot language server"), "no Spring health line by default")
  -- The run templates come from the pom.xml, whatever the option says.
  check(vim.tbl_contains(r.templates, "mvn spring-boot:run"), "mvn spring-boot:run: " .. vim.inspect(r.templates))

  write(
    box.user_file,
    'return { languages = { "java" }, config = { mason = { '
      .. base
      .. ' }, spring_boot = { log_level = "debug" }, language_packs = { java = { spring = true } } } }\n'
  )
  local r2 = boot(box, probe)
  eq(r2.issues, {}, "no settings issues")
  eq(r2.spec, true, "spring-boot.nvim on")
  eq(r2.filter, true, "only in Spring Boot projects")
  eq(r2.log_level, "debug", "config.spring_boot is merged")
  check(vim.tbl_contains(r2.mason, "vscode-spring-boot-tools"), "Mason's vscode-spring-boot-tools")
  for _, jar in ipairs({ "jdt-ls-commons.jar", "jdt-ls-extension.jar", "sts-gradle-tooling.jar" }) do
    check(vim.tbl_contains(r2.bundles, jar), jar .. " in jdtls' bundles: " .. vim.inspect(r2.bundles))
  end
  check(not vim.tbl_contains(r2.bundles, "xml-ls-extension.jar"), "only the jdtls extension jars")
  check(r2.health:find("Spring Boot language server is installed"), "health: server found\n" .. r2.health)

  -- Without the server, health says what to install.
  vim.fn.delete(vim.fs.joinpath(mason, "packages"), "rf")
  local r3 = boot(box, probe)
  check(r3.health:find("vscode%-spring%-boot%-tools%) is not installed"), "health: server missing\n" .. r3.health)

  local issues = require("codeart.schema").types({ config = { language_packs = { java = { spring = "yes" } } } })
  check(#issues == 1 and issues[1].path == "config.language_packs.java.spring", vim.inspect(issues))
end)

test(
  "java/kotlin: intellij-lsp.nvim is opt-in; it replaces jdtls / kotlin_lsp and never accepts the EULA itself",
  function()
    local d = require("codeart.schema_v3").defaults_v2()
    eq(d.config.language_packs.java.lsp, "jdtls", "default java.lsp")
    eq(d.config.language_packs.kotlin.lsp, "kotlin_lsp", "default kotlin.lsp")
    eq(d.config.language_packs.java.intellij_accept_eula, false, "default java.intellij_accept_eula")
    eq(d.config.language_packs.kotlin.intellij_accept_eula, false, "default kotlin.intellij_accept_eula")

    local probe = [[
local plugins = require("lazy.core.config").plugins
local spec = require("lazy.core.config").spec.plugins["intellij-lsp.nvim"]
R.spec = spec ~= nil
R.spec_enabled = spec ~= nil and spec.enabled ~= false
local jdtls_spec = require("lazy.core.config").spec.plugins["nvim-jdtls"]
R.jdtls_plugin = jdtls_spec ~= nil and jdtls_spec.enabled ~= false
local tools = require("codeart.languages").get_tools()
R.lsp = tools.lsp
R.exclude = tools.lsp_exclude
R.mason = vim.tbl_map(function(m) return m.name end, tools.mason)
R.dap_packs = vim.tbl_map(function(x) return x.name end, tools.dap)
local ij = require("codeart.languages.intellij")
R.packs = ij.packs()
R.filetypes = ij.filetypes()
R.opts = #R.packs > 0 and ij.opts() or nil
R.enabled_jdtls = vim.lsp.is_enabled("jdtls")
R.enabled_kotlin = vim.lsp.is_enabled("kotlin_lsp")
R.loaded = package.loaded["intellij-lsp"] ~= nil
R.health = run_checkhealth()
]]
    -- Defaults: nothing about the plugin.
    local box0 = new_box()
    write(box0.user_file, 'return { languages = { "java", "kotlin" } }\n')
    local r = boot(box0, probe)
    eq(r.spec_enabled, false, "intellij-lsp.nvim off by default")
    check(vim.tbl_contains(r.lsp, "jdtls") and vim.tbl_contains(r.lsp, "kotlin_lsp"), "jdtls and kotlin_lsp by default")
    eq(r.jdtls_plugin, true, "nvim-jdtls by default")
    check(not r.health:find("intellij", 1, true), "no intellij health line by default\n" .. r.health)

    -- Java only.
    local box = new_box()
    write(
      box.user_file,
      'return { languages = { "java", "kotlin" }, config = { language_packs = { java = { lsp = "intellij" } },'
        .. ' intellij_lsp = { default_sdk = "/opt/jdk", accept_eula = true, server_download = false } } }\n'
    )
    local r2 = boot(box, probe)
    eq(r2.issues, {}, "no settings issues")
    eq(r2.spec_enabled, true, "intellij-lsp.nvim on")
    eq(r2.packs, { "java" }, "packs using it")
    eq(r2.filetypes, { "java" }, "only java is served")
    eq(r2.opts.filetypes, { "java" }, "opts.filetypes")
    check(not vim.tbl_contains(r2.lsp, "jdtls"), "jdtls not started: " .. vim.inspect(r2.lsp))
    check(vim.tbl_contains(r2.lsp, "kotlin_lsp"), "kotlin_lsp stays for kotlin")
    check(vim.tbl_contains(r2.exclude, "jdtls"), "jdtls excluded from mason-lspconfig: " .. vim.inspect(r2.exclude))
    eq(r2.enabled_jdtls, false, "jdtls enabled")
    eq(r2.jdtls_plugin, false, "nvim-jdtls off")
    check(not vim.tbl_contains(r2.mason, "jdtls"), "jdtls not installed: " .. vim.inspect(r2.mason))
    check(not vim.tbl_contains(r2.mason, "java-debug-adapter"), "java-debug-adapter not installed")
    check(vim.tbl_contains(r2.mason, "kotlin-lsp"), "kotlin-lsp still installed")
    check(not vim.tbl_contains(r2.dap_packs, "java"), "java pack's jdtls debug setup skipped")
    eq(r2.opts.accept_eula, nil, "accept_eula in config.intellij_lsp is ignored")
    eq(r2.opts.default_sdk, "/opt/jdk", "config.intellij_lsp is merged")
    eq(r2.opts.keymaps, false, "plugin keymaps off")
    eq(r2.opts.colorscheme, false, "plugin colorscheme off")
    check(r2.health:find("intellij_accept_eula is not true", 1, true), "health warns about the EULA\n" .. r2.health)

    -- Both packs, EULA accepted by the user for kotlin.
    local box3 = new_box()
    write(
      box3.user_file,
      'return { languages = { "java", "kotlin" }, config = { intellij_lsp = { server_download = false }, language_packs = { java = { lsp = "intellij" },'
        .. ' kotlin = { lsp = "intellij", intellij_accept_eula = true } } } }\n'
    )
    local r3 = boot(box3, probe)
    eq(r3.filetypes, { "java", "kotlin" }, "java and kotlin are served")
    check(not vim.tbl_contains(r3.lsp, "kotlin_lsp"), "kotlin_lsp not started")
    check(vim.tbl_contains(r3.exclude, "kotlin_lsp"), "kotlin_lsp excluded: " .. vim.inspect(r3.exclude))
    check(not vim.tbl_contains(r3.mason, "kotlin-lsp"), "kotlin-lsp not installed")
    eq(r3.opts.accept_eula, true, "kotlin.intellij_accept_eula = true")
    check(r3.health:find("intellij_accept_eula = true", 1, true), "health: EULA opt-in\n" .. r3.health)

    -- Kotlin only, with the EULA accepted only in java (which does not use it).
    local box4 = new_box()
    write(
      box4.user_file,
      'return { languages = { "java", "kotlin" }, config = { intellij_lsp = { server_download = false }, language_packs = { kotlin = { lsp = "intellij" },'
        .. " java = { intellij_accept_eula = true } } } }\n"
    )
    local r4 = boot(box4, probe)
    eq(r4.filetypes, { "kotlin" }, "only kotlin is served")
    check(vim.tbl_contains(r4.lsp, "jdtls"), "jdtls stays for java")
    eq(r4.opts.accept_eula, nil, "java's EULA flag does not count when java does not use the plugin")

    for _, case in ipairs({
      { pack = "java", value = "jdt" },
      { pack = "kotlin", value = "intellij_lsp" },
    }) do
      local issues = require("codeart.schema").types({
        config = { language_packs = { [case.pack] = { lsp = case.value } } },
      })
      check(
        #issues == 1 and issues[1].path == "config.language_packs." .. case.pack .. ".lsp",
        "bad lsp value reported: " .. vim.inspect(issues)
      )
    end
    local issues = require("codeart.schema").types({
      config = { language_packs = { java = { intellij_accept_eula = "yes" } } },
    })
    check(#issues == 1, "intellij_accept_eula must be a boolean: " .. vim.inspect(issues))
  end
)

test("swift: sourcekit-lsp only for Swift, through xcrun when it is not on PATH", function()
  local box = new_box()
  write(box.user_file, 'return { languages = { "swift" } }\n')
  local r = boot(
    box,
    [[
local tools = require("codeart.languages").get_tools()
R.lsp = tools.lsp
R.sourcekit = tools.lsp_config.sourcekit
R.fmt = tools.formatters_by_ft.swift
R.mason = vim.tbl_map(function(m) return m.name end, tools.mason)
R.treesitter = tools.treesitter
local executable = vim.fn.executable
vim.fn.executable = function(name)
  if name == "sourcekit-lsp" then return 0 end
  if name == "xcrun" then return 1 end
  return executable(name)
end
package.loaded["codeart.languages.swift"] = nil
R.xcrun_cmd = require("codeart.languages.swift").lsp_config.sourcekit.cmd
vim.fn.executable = executable
local swift = require("codeart.languages.swift")
local fake = { adapters = { ["lldb-dap"] = { type = "executable", command = "lldb-dap" } }, configurations = { swift = { { type = "codelldb", name = "from mason-nvim-dap" } } } }
swift.dap(fake)
swift.dap(fake)
R.dap_types = vim.tbl_map(function(c) return c.type end, fake.configurations.swift)
]]
  )
  eq(r.lsp, { "sourcekit" }, "servers")
  eq(r.sourcekit.filetypes, { "swift" }, "sourcekit-lsp leaves C and C++ to clangd")
  eq(r.xcrun_cmd, { "xcrun", "sourcekit-lsp" }, "xcrun fallback")
  eq(r.dap_types, { "lldb-dap", "codelldb" }, "the lldb-dap launch configuration comes first, once")
  eq(r.fmt, { "swift" }, "formatters (swift format)")
  eq(r.mason, { "codelldb" }, "only codelldb from Mason")
  eq(r.treesitter, { "swift" }, "parsers")
  eq(r.issues, {}, "issues")
end)

test("cpp: neocmakelsp, the cmake parser, and cmake-tools.nvim only in CMake projects", function()
  local box = new_box()
  write(box.user_file, 'return { languages = { "cpp" } }\n')
  -- A stand-in cmake on PATH: cmake-tools only loads when there is one.
  local bin = vim.fs.joinpath(box.dir, "bin")
  if vim.fn.has("win32") == 1 then
    write(vim.fs.joinpath(bin, "cmake.cmd"), "@echo off\r\nexit /b 0\r\n")
  else
    write(vim.fs.joinpath(bin, "cmake"), "#!/bin/sh\nexit 0\n")
    vim.uv.fs_chmod(vim.fs.joinpath(bin, "cmake"), 493)
  end
  local sep = vim.fn.has("win32") == 1 and ";" or ":"
  box.env = { PATH = bin .. sep .. vim.env.PATH }
  local proj = vim.fs.joinpath(box.dir, "proj")
  write(
    vim.fs.joinpath(proj, "CMakeLists.txt"),
    "cmake_minimum_required(VERSION 3.20)\nproject(p C)\nadd_executable(p main.c)\n"
  )
  write(vim.fs.joinpath(proj, "main.c"), "int main(void) { return 0; }\n")
  local plain = vim.fs.joinpath(box.dir, "plain")
  write(vim.fs.joinpath(plain, "a.c"), "int main(void) { return 0; }\n")
  local probe = string.format(
    [[
local pack = require("codeart.languages").get("cpp")
R.lsp = pack.lsp
R.treesitter = pack.treesitter
R.mason = vim.tbl_map(function(m) return type(m) == "table" and m[1] or m end, pack.mason)
local spec = require("lazy.core.config").spec.plugins["cmake-tools.nvim"]
R.spec = spec ~= nil and spec.enabled ~= false
vim.cmd.cd(%q)
vim.cmd.edit("a.c")
vim.wait(300)
R.plain_loaded = package.loaded["cmake-tools"] ~= nil
R.has_cmd = vim.fn.exists(":CMakeBuild") == 2
vim.cmd.cd(%q)
vim.cmd.edit("main.c")
vim.wait(1000, function() return package.loaded["cmake-tools"] ~= nil end)
R.loaded = package.loaded["cmake-tools"] ~= nil
R.map = vim.fn.maparg("<leader>mb", "n")
if R.loaded then
  local const = require("cmake-tools.const")
  R.executor = const.cmake_executor.name
  R.runner = const.cmake_runner.name
  R.dir = const.cmake_build_directory
  R.dap = const.cmake_dap_configuration.type
end
]],
    plain,
    proj
  )
  local r = boot(box, probe)
  eq(r.lsp, { "clangd", "neocmake" }, "servers")
  check(vim.tbl_contains(r.treesitter, "cmake"), "cmake parser")
  check(vim.tbl_contains(r.mason, "neocmakelsp"), "neocmakelsp from Mason")
  eq(r.spec, true, "cmake-tools.nvim spec on")
  eq(r.plain_loaded, false, "not loaded outside a CMake project")
  eq(r.has_cmd, true, ":CMakeBuild loads it from anywhere")
  eq(r.loaded, true, "loaded for a C file in a CMake project")
  eq(r.map, "<Cmd>CMakeBuild<CR>", "<leader>mb")
  eq(r.executor, "overseer", "builds run through overseer")
  eq(r.runner, "terminal", "programs run in a terminal")
  eq(r.dir, "build", "build/ like the cmake templates")
  eq(r.dap, "codelldb", "debugs with codelldb")

  write(
    box.user_file,
    'return { languages = { "cpp" }, config = { language_packs = { cpp = { cmake = false } }, cmake_tools = { cmake_build_directory = "x" } } }\n'
  )
  local r2 = boot(box, probe)
  eq(r2.spec, false, "cpp.cmake = false turns cmake-tools.nvim off")
  eq(r2.loaded, false, "not loaded")
  eq(r2.issues, {}, "no settings issues")
end)

test("cpp: :CodeArtCompileCommands runs the build under bear or compiledb and reports compile_commands.json", function()
  if vim.fn.has("win32") == 1 then
    error("SKIP the stand-in bear is a shell script", 0)
  end
  local box = new_box()
  write(box.user_file, 'return { languages = { "cpp" } }\n')
  -- A stand-in bear: writes a database with one entry, then runs the build.
  local bin = vim.fs.joinpath(box.dir, "bin")
  write(
    vim.fs.joinpath(bin, "bear"),
    '#!/bin/sh\nshift\necho \'[{"directory":".","file":"a.c","arguments":["cc","-c","a.c"]}]\' > compile_commands.json\nexec "$@"\n'
  )
  vim.uv.fs_chmod(vim.fs.joinpath(bin, "bear"), 493)
  box.env = { PATH = bin .. ":" .. vim.env.PATH }
  local proj = vim.fs.joinpath(box.dir, "proj")
  write(vim.fs.joinpath(proj, "Makefile"), "all:\n\t@true\n")
  write(vim.fs.joinpath(proj, "src", "a.c"), "int main(void) { return 0; }\n")
  local probe = string.format(
    [[
local cc = require("codeart.compile_commands")
R.cmd = vim.fn.exists(":CodeArtCompileCommands") == 2
R.tool = cc.tool()
R.bear = cc.command("bear", "make -j4")
R.compiledb_make = cc.command("compiledb", "make -j4")
R.compiledb_pipe = cc.command("compiledb", "ninja -v")
vim.cmd.edit(%q)
R.root = cc.root()
_G.__codeart_async = function(R, done)
  cc.run("true", { on_done = function(ok, count)
    R.ok, R.count = ok, count
    done()
  end })
end
]],
    vim.fs.joinpath(proj, "src", "a.c")
  )
  local r = boot(box, probe)
  eq(r.cmd, true, ":CodeArtCompileCommands with the cpp pack")
  eq(r.tool, "bear", "bear first")
  eq(r.bear, { "bear", "--", "make", "-j4" }, "bear -- <build>")
  eq(r.compiledb_make, { "compiledb", "make", "-j4" }, "compiledb make")
  eq(r.compiledb_pipe, { "sh", "-c", "ninja -v 2>&1 | compiledb" }, "other builds pipe into compiledb")
  eq(vim.uv.fs_realpath(r.root), vim.uv.fs_realpath(proj), "the folder with the Makefile")
  eq(r.ok, true, "the build ran")
  eq(r.count, 1, "one entry")
  check(has_note(r, "Wrote .*compile_commands%.json %(1 entry%)"), vim.inspect(r.notes))

  -- Without the pack there is no command.
  write(box.user_file, 'return { languages = { "lua" } }\n')
  local r2 = boot(box, "R.cmd = vim.fn.exists(':CodeArtCompileCommands') == 2")
  eq(r2.cmd, false, "no command without the cpp pack")

  -- The `commands` pack field is validated.
  local L = require("codeart.languages")
  eq(#L.validate({ name = "x", commands = { Good = { function() end } } }, "x"), 0, "a good commands table")
  check(#L.validate({ name = "x", commands = { bad = { function() end } } }, "x") == 1, "lower-case name")
  check(#L.validate({ name = "x", commands = { Bad = "nope" } }, "x") == 1, "not a table")
end)

test("r: the R languageserver, air in air.toml projects, R.nvim for the console", function()
  local box = new_box()
  local probe = [[
local tools = require("codeart.languages").get_tools()
R.lsp = tools.lsp
R.lsp_exclude = tools.lsp_exclude
R.fmt = tools.formatters_by_ft.r
R.air_require_cwd = tools.formatters.air and tools.formatters.air.require_cwd
R.mason = vim.tbl_map(function(m) return m.name end, tools.mason)
R.treesitter = tools.treesitter
local spec
for _, s in ipairs(require("codeart.languages").plugin_specs(false)) do
  if s[1] == "R-nvim/R.nvim" then spec = s end
end
R.rnvim_enabled = spec and spec.enabled
-- No R on PATH: the server is not started (no error on every R file).
local cfg = tools.lsp_config.r_language_server
local executable = vim.fn.executable
local started = {}
vim.fn.executable = function(name) if name == "R" then return 0 end return executable(name) end
cfg.root_dir(0, function(dir) started[#started + 1] = dir end)
R.started_without_r = #started
vim.fn.executable = function(name) if name == "R" then return 1 end return executable(name) end
cfg.root_dir(0, function(dir) started[#started + 1] = dir end)
R.started_with_r = #started
vim.fn.executable = executable
R.cmd_is_function = type(cfg.cmd) == "function"
]]
  write(box.user_file, 'return { languages = { "r" } }\n')
  local r = boot(box, probe)
  eq(r.lsp, { "r_language_server" }, "servers")
  check(
    vim.tbl_contains(r.lsp_exclude, "air"),
    "air is not started as a language server: " .. vim.inspect(r.lsp_exclude)
  )
  eq(r.fmt, { "air" }, "formatters")
  eq(r.air_require_cwd, true, "air only in projects with an air.toml")
  eq(r.mason, { "r-languageserver", "air" }, "mason packages")
  eq(r.treesitter, { "r", "rnoweb" }, "parsers")
  eq(r.rnvim_enabled, true, "R.nvim on by default")
  eq(r.started_without_r, 0, "no server without R")
  eq(r.started_with_r, 1, "server with R")
  eq(r.cmd_is_function, true, "Mason's launcher or R from PATH")
  eq(r.issues, {}, "issues")
  write(box.user_file, 'return { languages = { "r" }, config = { language_packs = { r = { r_nvim = false } } } }\n')
  r = boot(box, probe)
  eq(r.rnvim_enabled, false, "r_nvim = false turns R.nvim off")
  eq(r.issues, {}, "issues with r_nvim = false")
  write(box.user_file, "return { config = { language_packs = { r = { rnvim = false } } } }\n")
  r = boot(box, "")
  check(
    #r.issues == 1 and r.issues[1]:find("did you mean `config.language_packs.r.r_nvim`", 1, true),
    vim.inspect(r.issues)
  )
end)

test("clojure: clojure-lsp, Conjure for the Lisps only, nvim-paredit, lein and deps.edn templates", function()
  local box = new_box()
  local proj = vim.fs.joinpath(box.dir, "clj")
  write(vim.fs.joinpath(proj, "deps", "deps.edn"), '{:paths ["src"]}\n')
  write(vim.fs.joinpath(proj, "deps", "src", "a.clj"), "(ns a)\n")
  write(vim.fs.joinpath(proj, "lein", "project.clj"), '(defproject x "0.1")\n')
  write(vim.fs.joinpath(proj, "lein", "src", "b.clj"), "(ns b)\n")
  write(vim.fs.joinpath(proj, "loose", "c.clj"), "(+ 1 2)\n")
  local probe = [=[
local L = require("codeart.languages")
local tools = L.get_tools()
R.lsp = tools.lsp
R.mason = vim.tbl_map(function(m) return m.name end, tools.mason)
R.treesitter = tools.treesitter
R.aliases = { L.aliases.clj, L.aliases.fennel, L.aliases.lisp, L.aliases.edn }
local specs = {}
for _, s in ipairs(L.plugin_specs(false)) do specs[s[1]] = s end
local conj, par = specs["Olical/conjure"], specs["julienvincent/nvim-paredit"]
R.conjure_enabled = conj and conj.enabled
R.paredit_enabled = par and par.enabled
R.conjure_ft = conj and conj.ft
if conj and conj.init then conj.init() end
R.g_filetypes = vim.g["conjure#filetypes"]
R.g_doc_word = vim.g["conjure#mapping#doc_word"]
R.g_fennel = vim.g["conjure#filetype#fennel"]
R.g_user = vim.g["conjure#log#hud#enabled"]
local rt = require("codeart.run_templates")
-- Do not edit the file: clojure-lsp would start and, with a stubbed
-- lein, prompt to retry a classpath command (that hung this test).
local function names(file)
  local executable = vim.fn.executable
  vim.fn.executable = function(name)
    if vim.tbl_contains({ "clojure", "lein", "bb", "fennel", "sbcl" }, name) then
      return 1
    end
    return executable(name)
  end
  local out = {}
  for _, t in ipairs(rt.generate({ dir = vim.fs.dirname(file), filetype = "clojure", codeart_file = file })) do
    out[#out + 1] = t.name
  end
  vim.fn.executable = executable
  table.sort(out)
  return out
end
local proj = PROJ
R.deps = names(proj .. "/deps/src/a.clj")
R.lein = names(proj .. "/lein/src/b.clj")
R.loose = names(proj .. "/loose/c.clj")
]=]
  probe = probe:gsub("PROJ", string.format("%q", proj))
  write(box.user_file, 'return { languages = { "clj" }, config = { conjure = { ["log#hud#enabled"] = false } } }\n')
  local r = boot(box, probe)
  eq(r.lsp, { "clojure_lsp" }, "servers")
  eq(r.mason, { "clojure-lsp" }, "mason packages")
  eq(r.treesitter, { "clojure", "commonlisp", "fennel" }, "parsers")
  eq(r.aliases, { "clojure", "clojure", "clojure", "clojure" }, "aliases")
  eq(r.conjure_enabled, true, "Conjure on by default")
  eq(r.paredit_enabled, true, "nvim-paredit on by default")
  eq(r.conjure_ft, { "clojure", "fennel", "lisp" }, "Conjure filetypes")
  eq(r.g_filetypes, { "clojure", "fennel", "lisp" }, "Conjure only takes the Lisps")
  eq(r.g_doc_word, false, "K stays the language server's hover")
  eq(r.g_fennel, "conjure.client.fennel.stdio", "Fennel through a fennel process")
  eq(r.g_user, false, "config.conjure becomes conjure# globals")
  eq(r.deps, { "clojure -M a.clj", "clojure nREPL" }, "deps.edn templates")
  eq(r.lein, { "lein repl", "lein run", "lein test", "lein uberjar" }, "Leiningen templates (no clojure -M)")
  eq(r.loose, { "clojure -M c.clj" }, "a loose file")
  eq(r.issues, {}, "issues")
  write(
    box.user_file,
    'return { languages = { "clojure" }, config = { language_packs = { clojure = { conjure = false, paredit = false } } } }\n'
  )
  r = boot(box, probe)
  eq(r.conjure_enabled, false, "conjure = false")
  eq(r.paredit_enabled, false, "paredit = false")
  eq(r.issues, {}, "issues with the options off")
end)

test("java: jdtls runs Lombok as a javaagent when Mason's jdtls has lombok.jar", function()
  local install = require("codeart.languages.install")
  local orig_path, orig_start = install.package_path, vim.lsp.rpc.start
  local root = vim.fs.joinpath(TMP, "mason-jdtls")
  write(vim.fs.joinpath(root, "lombok.jar"), "")
  local cmds = {}
  local ok, err = pcall(function()
    install.package_path = function(name)
      return name == "jdtls" and root or nil
    end
    vim.lsp.rpc.start = function(cmd)
      cmds[#cmds + 1] = cmd
      return {}
    end
    package.loaded["codeart.languages.java"] = nil
    local cfg = require("codeart.languages.java").lsp_config.jdtls
    check(type(cfg.cmd) == "function", "cmd is a function")
    cfg.cmd({}, { root_dir = "/x/proj" })
    check(
      vim.tbl_contains(cmds[1], "--jvm-arg=-javaagent:" .. vim.fs.joinpath(root, "lombok.jar")),
      vim.inspect(cmds[1])
    )
    eq(cmds[1][1], "jdtls", "program")
    check(cmds[1][3]:find("jdtls/workspace/proj$"), "a workspace per project: " .. tostring(cmds[1][3]))
    os.remove(vim.fs.joinpath(root, "lombok.jar"))
    cfg.cmd({}, {})
    for _, a in ipairs(cmds[2]) do
      check(not a:find("javaagent", 1, true), "javaagent without lombok.jar: " .. vim.inspect(cmds[2]))
    end
  end)
  install.package_path, vim.lsp.rpc.start = orig_path, orig_start
  package.loaded["codeart.languages.java"] = nil
  if not ok then
    error(err, 0)
  end
end)

test("java: <leader>lj maps for code generation and refactors in jdtls buffers", function()
  local cfg = require("codeart.languages.java").lsp_config.jdtls
  local buf = vim.api.nvim_create_buf(false, true)
  cfg.on_attach({ name = "jdtls" }, buf)
  cfg.on_attach({ name = "jdtls" }, buf) -- a second attach adds nothing
  local maps = {}
  for _, mode in ipairs({ "n", "x" }) do
    for _, m in ipairs(vim.api.nvim_buf_get_keymap(buf, mode)) do
      maps[#maps + 1] = mode .. " " .. m.lhs:gsub("^ ", "<leader>"):gsub("^\\", "<leader>")
    end
  end
  table.sort(maps)
  for _, want in ipairs({
    "n <leader>ljo",
    "n <leader>ljg",
    "n <leader>ljr",
    "n <leader>ljv",
    "x <leader>ljv",
    "n <leader>ljc",
    "x <leader>ljc",
    "n <leader>ljm",
    "x <leader>ljm",
  }) do
    check(vim.tbl_contains(maps, want), want .. " missing: " .. vim.inspect(maps))
  end
  eq(#maps, 12, "number of maps")
  vim.api.nvim_buf_delete(buf, { force = true })
  check(type(cfg.before_init) == "function", "before_init")
  local params = {
    capabilities = {
      textDocument = { codeAction = { codeActionLiteralSupport = { codeActionKind = { valueSet = { "source" } } } } },
    },
  }
  local lazy = vim.fs.joinpath(vim.fn.stdpath("data"), "lazy", "nvim-jdtls")
  if not exists(lazy) then
    error("SKIP nvim-jdtls not installed; checked the maps only", 0)
  end
  vim.opt.rtp:append(lazy)
  cfg.before_init(params, {})
  check(
    vim.tbl_get(params, "initializationOptions", "extendedClientCapabilities", "generateToStringPromptSupport"),
    "extended capabilities: " .. vim.inspect(params.initializationOptions)
  )
  local kinds = params.capabilities.textDocument.codeAction.codeActionLiteralSupport.codeActionKind.valueSet
  check(vim.tbl_contains(kinds, "source.generate.toString"), "code action kinds: " .. vim.inspect(kinds))
  check(vim.lsp.commands["java.action.generateToStringPrompt"] ~= nil, "nvim-jdtls client commands")
end)

-- A fake LSP client for the inlay hint / code lens attach code.
local HINTS_PROBE = [[
local hints = require("codeart.plugins.lsp.hints")
local buf = vim.api.nvim_get_current_buf()
local calls = {}
local orig_ih, orig_cl = vim.lsp.inlay_hint.enable, hints.enable_codelens
vim.lsp.inlay_hint.enable = function(on, f) calls.inlay = on end
hints.enable_codelens = function(on, b) calls.lens = on end
local client = { supports_method = function(_, m) return m == "textDocument/inlayHint" or m == "textDocument/codeLens" end }
hints.attach(client, buf)
R.calls = calls
vim.lsp.inlay_hint.enable, hints.enable_codelens = orig_ih, orig_cl
R.lH = vim.fn.maparg(" lH", "n") ~= ""
]]

test("lsp: inlay hints and code lens are on by default and turned on at attach", function()
  local box = new_box()
  local r = boot(box, HINTS_PROBE)
  eq(r.calls, { inlay = true, lens = true }, "attach")
  eq(r.issues, {}, "issues")
end)

test("lsp: config.inlay_hints / config.code_lens enabled = false turn them off", function()
  local box = new_box()
  write(box.user_file, "return { config = { inlay_hints = { enabled = false }, code_lens = { enabled = false } } }\n")
  local r = boot(box, HINTS_PROBE)
  eq(r.calls, {}, "attach")
  eq(r.issues, {}, "issues")
end)

test("lsp: a misspelled inlay_hints key is reported", function()
  local box = new_box()
  write(box.user_file, "return { config = { inlay_hints = { enable = false } } }\n")
  local r = boot(box)
  check(#r.issues == 1 and r.issues[1]:find("inlay_hints.enable", 1, true), vim.inspect(r.issues))
end)

test("lsp: the client offers workspace file operations (nvim-lsp-file-operations)", function()
  local box = new_box()
  local r = boot(
    box,
    [[
require("codeart.plugins.lsp.lsp")
local caps = vim.lsp.config["*"].capabilities
R.rename = caps.workspace and caps.workspace.fileOperations and caps.workspace.fileOperations.willRename
]]
  )
  eq(r.rename, true, "willRename capability")
end)

-- Session probes run in their own working directory; the session file is in
-- the shared data dir, so each test deletes it again.
local function session_box(enabled)
  local box = new_box()
  write(
    box.user_file,
    string.format("return { config = { sessions = { enabled = %s } } }\n", enabled and "true" or "false")
  )
  box.work = vim.fs.joinpath(box.dir, "work")
  write(vim.fs.joinpath(box.work, "a.txt"), "a\n")
  -- The session is named after getcwd(), which resolves symlinks (on macOS
  -- the temp folder /var/folders is /private/var/folders).
  box.work = vim.uv.fs_realpath(box.work) or box.work
  return box
end

local function session_file(work)
  return vim.fs.joinpath(vim.fn.stdpath("data"), "dirsession", (work:gsub("[/\\:]", "_")) .. ".json")
end

test("sessions: off by default; no :CodeArtSession and resession.nvim is not used", function()
  local box = new_box()
  local r = boot(
    box,
    [[
R.cmd = vim.fn.exists(":CodeArtSession") == 2
R.spec = require("lazy.core.config").plugins["resession.nvim"] ~= nil
]]
  )
  eq(r.cmd, false, ":CodeArtSession")
  eq(r.spec, false, "resession.nvim enabled")
end)

test("sessions: saved on quit, never loaded on start, :CodeArtSession load restores", function()
  local box = session_box(true)
  local file = session_file(box.work)
  os.remove(file)
  local ok, err = pcall(function()
    local r1 = boot(
      box,
      string.format(
        [[
vim.cmd.cd(%q)
vim.cmd.edit("a.txt")
R.loaded = package.loaded["resession"] ~= nil
R.cmd = vim.fn.exists(":CodeArtSession") == 2
]],
        box.work
      )
    )
    check(r1.cmd, ":CodeArtSession missing")
    eq(r1.loaded, false, "resession loaded at startup")
    check(exists(file), "no session saved on quit: " .. file)
    local r2 = boot(
      box,
      string.format(
        [[
vim.cmd.cd(%q)
R.ft = vim.bo.filetype
R.before = vim.fn.bufexists(vim.fs.joinpath(%q, "a.txt")) == 1
vim.cmd("CodeArtSession load")
vim.wait(200)
R.after = vim.fn.expand("%%:t")
]],
        box.work,
        box.work
      )
    )
    eq(r2.before, false, "the session was loaded on start")
    eq(r2.after, "a.txt", "file after :CodeArtSession load")
    check(not has_note(r2, ".", ERROR), "error notification")
  end)
  os.remove(file)
  assert(ok, err)
end)

test("sessions: quitting with no file open saves nothing", function()
  local box = session_box(true)
  local file = session_file(box.work)
  os.remove(file)
  boot(box, string.format("vim.cmd.cd(%q)", box.work))
  local saved = exists(file)
  os.remove(file)
  eq(saved, false, "session saved without files")
end)

test("dap: loading nvim-dap hooks overseer for preLaunchTask, unless overseer is off", function()
  local probe = [[
R.before = package.loaded["overseer"] ~= nil
local dap = require("dap")
R.overseer = package.loaded["overseer"] ~= nil
R.hook = dap.listeners.on_config.overseer ~= nil
]]
  local r = boot(new_box(), probe)
  eq(r.before, false, "overseer loaded at startup")
  eq(r.overseer, true, "overseer loaded with nvim-dap")
  eq(r.hook, true, "overseer's preLaunchTask hook")
  local box = new_box()
  write(box.user_file, "return { disable_plugins = { overseer = true } }\n")
  local r2 = boot(box, probe)
  eq(r2.overseer, false, "overseer off")
  eq(r2.hook, false, "no hook")
end)

test("debug: launch.json above the working directory, VS Code types, the file's configurations", function()
  local box = new_box()
  local proj = vim.fs.joinpath(box.dir, "work", "proj")
  write(vim.fs.joinpath(proj, "main.c"), "int main(void) {\n  int x = 1;\n  return x;\n}\n")
  write(vim.fs.joinpath(proj, "app.py"), "print(1)\n")
  write(
    vim.fs.joinpath(proj, ".vscode", "launch.json"),
    [[{
  // VS Code allows comments
  "version": "0.2.0",
  "configurations": [
    { "type": "cppdbg", "request": "launch", "name": "C", "program": "${workspaceFolder}/main",
      "environment": [{ "name": "A", "value": "1" }], "stopAtEntry": true },
    { "type": "debugpy", "request": "launch", "name": "Py", "program": "${workspaceFolder}/app.py" },
    { "type": "lldb", "request": "launch", "name": "Native", "program": "${workspaceFolderBasename}" }
  ]
}]]
  )
  write(vim.fs.joinpath(box.dir, "work", "README.md"), "# x\n")
  local probe = string.format(
    [[
vim.cmd.cd(%q)
local dap = require("dap")
local debug = require("codeart.debug")
R.ours = dap.providers.configs["dap.launch.json"] == debug.launch_configs
local function names(file)
  vim.cmd.edit(file)
  return vim.tbl_map(function(c) return c.name end, dap.providers.configs["dap.launch.json"](0))
end
R.c = names("proj/main.c")
R.open_ui = dap.listeners.after.event_initialized.codeart_dapui ~= nil
if not R.ours then
  return -- nvim-dap's own reader only looks in the working directory
end
local c = dap.providers.configs["dap.launch.json"](0)[1]
R.program = c.program
R.basename = dap.providers.configs["dap.launch.json"](0)[2].program
R.py = names("proj/app.py")
R.readme = names("README.md")
R.alias = type(dap.adapters.cppdbg) == "function" and type(dap.adapters.lldb) == "function"
R.type_ft = require("dap.ext.vscode").type_to_filetypes.lldb
-- The cppdbg alias hands codelldb the configuration in its own names.
dap.adapters.codelldb = { type = "executable", command = "true" }
local got
dap.adapters.cppdbg(function(a) got = a end, c)
R.got_codelldb = got == dap.adapters.codelldb
R.c_type, R.c_env, R.c_stop = c.type, c.env, c.stopOnEntry
R.rejected_sign = vim.fn.sign_getdefined("DapBreakpointRejected")[1].text
R.stopped_hl = vim.fn.sign_getdefined("DapStopped")[1].linehl
R.terminal = type(dap.defaults.fallback.terminal_win_cmd)
]],
    vim.fs.joinpath(box.dir, "work")
  )
  local r = boot(box, probe)
  eq(r.ours, true, "CodeArt's launch.json provider")
  eq(r.c, { "C", "Native" }, "configurations for a C file")
  check(r.program:find("proj/main$") ~= nil, "${workspaceFolder} is the folder of .vscode: " .. tostring(r.program))
  eq(r.basename, "proj", "${workspaceFolderBasename}")
  eq(r.py, { "Py" }, "configurations for a Python file")
  eq(r.readme, {}, "no launch.json above README.md (outside proj)")
  eq(r.alias, true, "cppdbg and lldb run with codelldb")
  check(type(r.type_ft) == "table" and vim.tbl_contains(r.type_ft, "cpp"), "type_to_filetypes")
  eq(r.got_codelldb, true, "cppdbg alias passes codelldb")
  eq(r.c_type, "codelldb", "type rewritten")
  eq(r.c_env, { A = "1" }, "environment list becomes env")
  eq(r.c_stop, true, "stopAtEntry becomes stopOnEntry")
  eq(r.open_ui, true, "the DAP UI opens with a session")
  eq(r.rejected_sign, "● ", "rejected breakpoint sign")
  eq(r.stopped_hl, "DapStoppedLine", "stopped line highlight")
  eq(r.terminal, "function", "programs run in the DAP UI console (not ToggleTerm)")

  write(box.user_file, "return { config = { debug = { launch_json = false, auto_open_ui = false } } }\n")
  local r2 = boot(box, probe)
  eq(r2.ours, false, "launch_json = false keeps nvim-dap's reader")
  eq(r2.c, {}, "nvim-dap's reader: no launch.json in the working directory")
  eq(r2.open_ui, false, "auto_open_ui = false")
end)

------------------------------------------------------------------------------
-- config.debug.ui: nvim-dap-ui (default) or nvim-dap-view (2.14)
------------------------------------------------------------------------------

local DEBUG_UI_PROBE = [[
local plugins = require("lazy.core.config").plugins
local data = vim.fn.stdpath("data") .. "/lazy/"
R.ui = require("codeart.debug").ui()
R.spec_ui = plugins["nvim-dap-ui"] ~= nil
R.spec_view = plugins["nvim-dap-view"] ~= nil
R.has_ui = vim.uv.fs_stat(data .. "nvim-dap-ui") ~= nil
R.has_view = vim.uv.fs_stat(data .. "nvim-dap-view") ~= nil
R.dap_deps = vim.tbl_map(function(d) return type(d) == "table" and d.name or d end, plugins["nvim-dap"] and plugins["nvim-dap"].dependencies or {})
R.loaded_at_start = { dapui = package.loaded["dapui"] ~= nil, view = package.loaded["dap-view"] ~= nil }
-- which-key creates its key maps from the event loop, so wait outside the probe.
_G.__codeart_async = function(R, done)
  require("lazy").load({ plugins = { "which-key.nvim" } })
  local tries = 0
  local function poll()
    tries = tries + 1
    if vim.fn.maparg(vim.g.mapleader .. "dsi", "n") == "" and tries < 60 then
      return vim.defer_fn(poll, 50)
    end
    local function rhs(lhs, mode)
      local m = vim.fn.maparg(vim.g.mapleader .. lhs, mode, false, true)
      return m.rhs or ""
    end
    R.du, R.de_n, R.de_x = rhs("du", "n"), rhs("de", "n"), rhs("de", "x")
    local function count(prefix)
      local n = 0
      for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if vim.bo[vim.api.nvim_win_get_buf(w)].filetype:find("^" .. prefix) then
          n = n + 1
        end
      end
      return n
    end
    local prefix = R.ui == "dap-view" and "dap%-view" or "dapui"
    if (R.ui == "dap-view" and R.has_view) or (R.ui == "dap-ui" and R.has_ui) then
      -- Loading the plugin removes lazy.nvim's own stub of this key.
      local toggle = (R.du:gsub("<CR>$", ""):gsub("^:", ""))
      local dap = require("dap")
      -- What happens when a session starts, then the <leader>du key twice.
      dap.listeners.after.event_initialized.codeart_dapui()
      vim.wait(300) -- nvim-dap-ui works in nvim-nio tasks
      R.opened = count(prefix)
      vim.cmd(toggle)
      vim.wait(300)
      R.toggled_off = count(prefix)
      vim.cmd(toggle)
      vim.wait(300)
      R.toggled_on = count(prefix)
      R.loaded = { dapui = package.loaded["dapui"] ~= nil, view = package.loaded["dap-view"] ~= nil }
    end
    done()
  end
  poll()
end
]]

test('debug.ui: nvim-dap-ui by default; "dap-view" swaps the plugin and nothing else loads', function()
  local r = boot(new_box(), DEBUG_UI_PROBE)
  eq(r.ui, "dap-ui", "default UI")
  eq(r.spec_ui, true, "nvim-dap-ui on the plugin list")
  eq(r.spec_view, false, "nvim-dap-view is not on the plugin list")
  check(
    vim.tbl_contains(r.dap_deps, "nvim-dap-ui") and not vim.tbl_contains(r.dap_deps, "nvim-dap-view"),
    "nvim-dap deps"
  )
  eq(r.loaded_at_start, { dapui = false, view = false }, "no UI loaded at startup")

  local box = new_box()
  write(box.user_file, 'return { config = { debug = { ui = "dap-view" } } }\n')
  local v = boot(box, DEBUG_UI_PROBE)
  eq(v.issues, {}, "no settings issues")
  eq(v.ui, "dap-view", "UI")
  eq(v.spec_ui, false, "nvim-dap-ui is not on the plugin list")
  eq(v.spec_view, true, "nvim-dap-view on the plugin list")
  check(
    vim.tbl_contains(v.dap_deps, "nvim-dap-view") and not vim.tbl_contains(v.dap_deps, "nvim-dap-ui"),
    "nvim-dap deps"
  )
  eq(v.loaded_at_start, { dapui = false, view = false }, "no UI loaded at startup")

  -- disable_plugins.nvim_dap_ui turns off whichever UI is chosen.
  write(
    box.user_file,
    'return { config = { debug = { ui = "dap-view" } }, disable_plugins = { nvim_dap_ui = true } }\n'
  )
  local off = boot(box)
  eq({ off.disable.nvim_dap_ui }, { true }, "disable_plugins.nvim_dap_ui")
  local spec = boot(box, 'R.view = require("lazy.core.config").plugins["nvim-dap-view"] ~= nil')
  eq(spec.view, false, "nvim-dap-view is off with disable_plugins.nvim_dap_ui")

  -- config.dapview is plugin options; they pass the settings check.
  write(box.user_file, 'return { config = { debug = { ui = "dap-view" }, dapview = { winbar = { show = false } } } }\n')
  eq(boot(box).issues, {}, "config.dapview is known")
end)

test('debug.ui: only "dap-ui" and "dap-view" are accepted; anything else means nvim-dap-ui and is reported', function()
  local schema = require("codeart.schema")
  eq(schema.types({ config = { debug = { ui = "dap-view" } } }), {}, "dap-view")
  eq(schema.types({ config = { debug = { ui = "dap-ui" } } }), {}, "dap-ui")
  local wrong = schema.types({ config = { debug = { ui = "dapui" } } })
  eq(#wrong, 1, "one issue")
  eq(wrong[1].message, '`config.debug.ui` should be "dap-ui" or "dap-view" (got "dapui")', "message")
  local num = schema.types({ config = { debug = { ui = 1 } } })
  eq(num[1].message, "`config.debug.ui` should be a string (got number)", "type")

  local box = new_box()
  write(box.user_file, 'return { config = { debug = { ui = "dapui" } } }\n')
  local r = boot(box, 'R.ui = require("codeart.debug").ui()\n' .. HEALTH_PROBE)
  eq(r.ui, "dap-ui", "an unknown value means nvim-dap-ui")
  check(
    r.health:find('`config.debug.ui` should be "dap-ui" or "dap-view" (got "dapui")', 1, true),
    "settings section\n" .. r.health
  )
  check(r.health:find("is not a debug UI, so nvim-dap-ui is used", 1, true), "debugging section\n" .. r.health)

  write(box.user_file, 'return { config = { debug = { ui = "dap-view" } } }\n')
  local h = boot(box, HEALTH_PROBE).health
  check(h:find("Debugging (nvim-dap)", 1, true), "debugging section\n" .. h)
  check(h:find("nvim-dap-view", 1, true), "the active UI is reported\n" .. h)
  local d = boot(new_box(), HEALTH_PROBE).health
  check(d:find("nvim-dap-ui", 1, true), "the default UI is reported\n" .. d)
end)

test("debug.ui: <leader>du, the session auto-open and nvim-dap-ui / nvim-dap-view", function()
  local r = boot(new_box(), DEBUG_UI_PROBE)
  if not r.has_ui then
    error("SKIP nvim-dap-ui is not installed", 0)
  end
  eq(r.du, ':lua require("dapui").toggle()<CR>', "<leader>du")
  eq(r.de_n, '<Cmd>lua require("dapui").eval()<CR>', "<leader>de")
  eq(r.de_x, '<Cmd>lua require("dapui").eval()<CR>', "<leader>de in visual mode")
  check(r.opened > 0, "the UI opens when a session starts")
  eq(r.toggled_off, 0, "<leader>du closes it")
  eq(r.toggled_on, r.opened, "<leader>du opens it again")
  eq(r.loaded, { dapui = true, view = false }, "nvim-dap-view is not loaded")

  local box = new_box()
  write(box.user_file, 'return { config = { debug = { ui = "dap-view" } } }\n')
  local v = boot(box, DEBUG_UI_PROBE)
  if not v.has_view then
    error('SKIP nvim-dap-view is not installed (config.debug.ui = "dap-view")', 0)
  end
  eq(v.du, ':lua require("dap-view").toggle()<CR>', "<leader>du")
  eq(v.de_n, '<Cmd>lua require("dap-view").hover()<CR>', "<leader>de")
  eq(v.de_x, '<Cmd>lua require("dap-view").hover()<CR>', "<leader>de in visual mode")
  check(v.opened > 0, "nvim-dap-view opens when a session starts")
  eq(v.toggled_off, 0, "<leader>du closes it")
  eq(v.toggled_on, v.opened, "<leader>du opens it again")
  eq(v.loaded, { dapui = false, view = true }, "nvim-dap-ui is not loaded")

  write(box.user_file, 'return { config = { debug = { ui = "dap-view", auto_open_ui = false } } }\n')
  local off = boot(box, 'R.listener = require("dap").listeners.after.event_initialized.codeart_dapui ~= nil')
  eq(off.listener, false, "auto_open_ui = false")
end)

test("debug: breakpoints are saved per file and come back when it opens", function()
  local box = new_box()
  local file = vim.fs.joinpath(box.dir, "work", "a.lua")
  write(file, "local a = 1\nlocal b = 2\nlocal c = 3\nreturn a + b + c\n")
  local store = vim.fs.joinpath(box.state, "breakpoints.json")
  local set = string.format(
    [[
vim.cmd.edit(%q)
local dap = require("dap")
vim.api.nvim_win_set_cursor(0, { 2, 0 })
dap.toggle_breakpoint()
vim.api.nvim_win_set_cursor(0, { 3, 0 })
dap.set_breakpoint("c > 2")
]],
    file
  )
  local r = boot(box, set)
  eq(r.probe_error, nil, "probe")
  local saved = vim.json.decode(read(store))
  local key = next(saved)
  check(key and key:find("a%.lua$"), "saved by file: " .. vim.inspect(saved))
  eq(saved[key], { { line = 2 }, { line = 3, condition = "c > 2" } }, "saved breakpoints")

  local get = string.format(
    [[
R.dap_at_start = package.loaded.dap ~= nil
vim.cmd.edit(%q)
vim.wait(3000, function() return package.loaded.dap ~= nil and next(require("dap.breakpoints").get()) ~= nil end)
local b = vim.api.nvim_get_current_buf()
R.lines = vim.tbl_map(function(x) return { x.line, x.condition } end, (require("dap.breakpoints").get(b)[b] or {}))
table.sort(R.lines, function(x, y) return x[1] < y[1] end)
vim.api.nvim_buf_set_lines(b, 0, 0, false, { "-- moved" })
vim.cmd("silent write")
]],
    file
  )
  local r2 = boot(box, get)
  eq(r2.dap_at_start, false, "nvim-dap is not loaded at startup")
  eq(r2.lines, { { 2 }, { 3, "c > 2" } }, "restored")
  eq(vim.json.decode(read(store))[key], { { line = 3 }, { line = 4, condition = "c > 2" } }, "lines follow edits")

  local r3 = boot(box, string.format('vim.cmd.edit(%q)\nrequire("dap").clear_breakpoints()', file))
  eq(r3.probe_error, nil, "clear")
  eq(vim.json.decode(read(store)), vim.empty_dict(), "clear forgets every saved breakpoint")

  write(box.user_file, "return { config = { debug = { persistent_breakpoints = false } } }\n")
  os.remove(store)
  boot(box, set)
  eq(vim.uv.fs_stat(store), nil, "persistent_breakpoints = false saves nothing")
end)

test("projects: git roots of recent files and session folders; picking one loads its session", function()
  local box = session_box(true)
  local root = vim.uv.fs_realpath(box.dir) or box.dir
  for _, p in ipairs({ "p1", "p2" }) do
    vim.fn.mkdir(vim.fs.joinpath(root, p, ".git"), "p")
    write(vim.fs.joinpath(root, p, "src", "f.txt"), "x\n")
  end
  local file = session_file(box.work)
  os.remove(file)
  local ok, err = pcall(function()
    boot(box, string.format('vim.cmd.cd(%q)\nvim.cmd.edit("a.txt")', box.work))
    check(exists(file), "no session saved on quit")
    local r = boot(
      box,
      string.format(
        [[
R.cmd = vim.fn.exists(":CodeArtProjects") == 2
R.loaded = package.loaded["codeart.projects"] ~= nil
local P = require("codeart.projects")
local items = P.list({ oldfiles = { %q, %q, %q, "/no/such/file.txt", "term://x" } })
R.names, R.session = {}, {}
for _, p in ipairs(items) do
  R.names[#R.names + 1] = p.name
  R.session[#R.session + 1] = p.session
end
P.open(items[#items])
vim.wait(200)
R.cwd = vim.fn.getcwd()
R.file = vim.fn.expand("%%:t")
]],
        vim.fs.joinpath(root, "p2", "src", "f.txt"),
        vim.fs.joinpath(root, "p1", "src", "f.txt"),
        vim.fs.joinpath(root, "p2", "src", "f.txt")
      )
    )
    eq(r.cmd, true, ":CodeArtProjects")
    eq(r.loaded, false, "codeart.projects loaded at startup")
    eq(r.names, { "p2", "p1", "work" }, "projects, most recent first")
    eq(r.session, { false, false, true }, "which have a session")
    -- getcwd() follows 'shellslash' (on in Neovim 0.13 on Windows with a
    -- PowerShell 'shell'); vim.uv.fs_realpath() always returns "\\".
    eq(vim.fs.normalize(r.cwd), vim.fs.normalize(box.work), "cd into the project")
    eq(r.file, "a.txt", "its session is loaded")
  end)
  os.remove(file)
  assert(ok, err)
end)

test("setup wizard: picking sessions writes config.sessions.enabled", function()
  local box = new_box()
  boot(box)
  local answers =
    { "^Done", "^enfocado$", "^Yes, use", "^Telescope", "^neo%-tree", "%[ %] sessions", "^Done", "^Yes", "^Write" }
  local r = boot(box, wizard_probe(answers))
  eq(r.result.status, "written", "status")
  local s = load_settings(box.user_file)
  eq(s.editor.sessions.enabled, true, "editor.sessions.enabled")
  eq(boot(box).issues, {}, "issues after writing")
end)

------------------------------------------------------------------------------
-- 2.8: run and build (overseer), opt-in extras, update rollback
------------------------------------------------------------------------------

test("2.8 defaults: extras off, overseer on", function()
  local d = require("codeart.schema_v3").defaults_v2()
  eq(d.config.extras, {
    editing = false,
    git = false,
    ai = false,
    sidekick = false,
    notebooks = false,
    minimap = false,
    android = false,
    vimtex = false,
    herald = false,
  }, "config.extras")
  eq(d.config.notebooks, { format = "percent", markdown = true, python = "" }, "config.notebooks")
  for _, k in ipairs({
    "overseer",
    "flash",
    "treesitter_textobjects",
    "grug_far",
    "diffview",
    "codecompanion",
    "jupytext",
    "molten",
    "quarto",
    "xmap",
  }) do
    eq(d.disable_plugins[k], false, "disable_plugins." .. k)
  end
end)

test("2.8 schema: a misspelled extras key and plugin flag are reported", function()
  local box = new_box()
  write(box.user_file, "return { disable_plugins = { oversear = true }, config = { extras = { edting = true } } }\n")
  local r = boot(box)
  eq(#r.issues, 2, "issues: " .. vim.inspect(r.issues))
  local all = table.concat(r.issues, "\n")
  check(all:find("extras.edting", 1, true) and all:find("editing", 1, true), all)
  check(all:find("oversear", 1, true) and all:find("overseer", 1, true), all)
end)

local RUN_PROBE = [[
R.cmd_run = vim.fn.exists(":CodeArtRun") == 2
R.cmd_build = vim.fn.exists(":CodeArtBuild") == 2
R.map = vim.fn.maparg("<leader>Rr", "n") ~= ""
R.map_pick = vim.fn.maparg("<leader>Rp", "n") ~= ""
R.loaded = package.loaded["overseer"] ~= nil
R.spec = require("lazy.core.config").plugins["overseer.nvim"] ~= nil
R.complete = vim.fn.getcompletion("CodeArtRun ", "cmdline")
]]

test("run: :CodeArtRun, :CodeArtBuild and <leader>R exist; overseer is not loaded at startup", function()
  local r = boot(new_box(), RUN_PROBE)
  eq(r.spec, true, "overseer.nvim on the plugin list")
  eq(r.cmd_run, true, ":CodeArtRun")
  eq(r.cmd_build, true, ":CodeArtBuild")
  eq(r.map, true, "<leader>Rr")
  eq(r.map_pick, true, "<leader>Rp")
  eq(r.loaded, false, "overseer loaded at startup")
  eq(r.complete, { "last", "pick", "build", "list", "quickfix", "stop" }, "completion")
end)

test("run: disable_plugins.overseer = true drops the commands and keys", function()
  local box = new_box()
  write(box.user_file, "return { disable_plugins = { overseer = true } }\n")
  local r = boot(box, RUN_PROBE)
  eq(r.spec, false, "overseer.nvim on the plugin list")
  eq(r.cmd_run, false, ":CodeArtRun")
  eq(r.cmd_build, false, ":CodeArtBuild")
  eq(r.map, false, "<leader>Rr")
  eq(r.issues, {}, "issues")
end)

test("run: build candidates prefer BUILD tags, then build-like names", function()
  local run = dofile(vim.fs.joinpath(ROOT, "lua", "codeart", "run.lua"))
  local function names(list)
    return vim.tbl_map(function(t)
      return t.name
    end, list)
  end
  eq(
    names(
      run.build_candidates({ { name = "cargo run", tags = { "RUN" } }, { name = "cargo build", tags = { "BUILD" } } })
    ),
    { "cargo build" },
    "tagged"
  )
  eq(
    names(run.build_candidates({ { name = "make hello" }, { name = "make all" }, { name = "make build" } })),
    { "make all" },
    "make all"
  )
  eq(
    names(run.build_candidates({ { name = "npm run start" }, { name = "npm run build" } })),
    { "npm run build" },
    "npm"
  )
  eq(names(run.build_candidates({ { name = "make hello" } })), {}, "none")
end)

-- On Windows the terminal (ConPTY) loses the output of a program that exits
-- at once, so a task's terminal buffer is empty there. The tests still check
-- that the tasks run and succeed; only the text of the output is skipped.
local WIN_PTY_LOSES_OUTPUT = vim.fn.has("win32") == 1

-- Runs :CodeArtBuild in a copy of a fixture under scripts/ci/fixtures/,
-- waits for the task, then reruns it with :CodeArtRun.
local function run_fixture(name, needs)
  if vim.fn.executable(needs) == 0 then
    if vim.env.CODEART_RUN_FIXTURES_STRICT == "1" then
      error(needs .. " is not installed")
    end
    error("SKIP " .. needs .. " is not installed", 0)
  end
  local box = new_box()
  local work = vim.fs.joinpath(box.dir, name)
  local src = vim.fs.joinpath(ROOT, "scripts", "ci", "fixtures", name)
  for file, kind in vim.fs.dir(src) do
    if kind == "file" then
      write(vim.fs.joinpath(work, file), read(vim.fs.joinpath(src, file)))
    end
  end
  return boot(
    box,
    string.format(
      [[
vim.cmd.cd(%q)
local run = require("codeart.run")
R.statuses = {}
_G.__codeart_async = function(R, done)
  local finished = false
  local function finish()
    if not finished then
      finished = true
      done()
    end
  end
  local function grab(t, cb)
    local tries = 0
    local function try()
      tries = tries + 1
      local lines = vim.api.nvim_buf_get_lines(t:get_bufnr(), 0, -1, false)
      local seen = false
      for _, l in ipairs(lines) do
        if l:match("%%S") and not l:match("^%%[Process exited") then
          seen = true
        end
      end
      if seen or tries > 40 then
        return cb(table.concat(lines, "\n"))
      end
      vim.defer_fn(try, 100)
    end
    try()
  end
  local function wait(task, then_)
    local fired = false
    task:subscribe("on_complete", function(t, status)
      if fired then
        return
      end
      fired = true
      R.statuses[#R.statuses + 1] = status
      -- The terminal buffer can fill after the exit on Windows (ConPTY).
      grab(t, function(text)
        R.output = text
        then_()
      end)
      return false
    end)
  end
  run.build(function(task)
    R.first = task.name
    wait(task, function()
      vim.cmd("CodeArtRun")
      local t = run.last and run.last.task
      R.second = t and t.name
      if not t then
        return finish()
      end
      wait(t, finish)
    end)
  end)
  vim.defer_fn(function()
    R.timeout = not finished
    finish()
  end, 20000)
end
]],
      work
    )
  )
end

test("run: :CodeArtBuild runs the Makefile build and :CodeArtRun reruns it", function()
  local r = run_fixture("run-make", "make")
  check(not r.timeout, "timed out: " .. vim.inspect(r))
  eq(r.first, "make all", "build task")
  eq(r.second, "make all", "rerun task")
  eq(r.statuses, { "SUCCESS", "SUCCESS" }, "statuses")
  if not WIN_PTY_LOSES_OUTPUT then
    check(r.output and r.output:find("codeart build ok", 1, true), "output: " .. tostring(r.output))
  end
end)

test("run: :CodeArtBuild runs the npm build script and :CodeArtRun reruns it", function()
  local r = run_fixture("run-npm", "npm")
  check(not r.timeout, "timed out: " .. vim.inspect(r))
  eq(r.first, "npm run build", "build task")
  eq(r.second, "npm run build", "rerun task")
  eq(r.statuses, { "SUCCESS", "SUCCESS" }, "statuses")
end)

test("run: a folder with nothing to run says so", function()
  local box = new_box()
  local empty = vim.fs.joinpath(box.dir, "empty")
  vim.fn.mkdir(empty, "p")
  local r = boot(
    box,
    string.format(
      [[
vim.cmd.cd(%q)
_G.__codeart_async = function(R, done)
  vim.cmd("CodeArtRun")
  vim.defer_fn(done, 1500)
end
]],
      empty
    )
  )
  check(has_note(r, "No tasks to run in", WARN), vim.inspect(r.notes))
end)

test("run templates: every built-in pack has run templates and they validate", function()
  local r = boot(
    new_box(),
    [[
local languages = require("codeart.languages")
R.packs = {}
for _, name in ipairs(languages.builtin) do
  local pack = languages.get(name)
  R.packs[name] = { count = pack.run and #pack.run or 0, problems = languages.validate(pack, name) }
end
]]
  )
  for name, p in pairs(r.packs) do
    check(p.count > 0, name .. " has no run templates")
    eq(p.problems, {}, name .. " problems")
  end
end)

test("run templates: each kind of project gets its tasks", function()
  local box = new_box()
  local base = vim.fs.joinpath(box.dir, "projects")
  local files = {
    "cmake/CMakeLists.txt",
    "cmake/src/CMakeLists.txt",
    "cmake/src/a.cpp",
    "make/Makefile",
    "make/a.c",
    "lone/a.c",
    "lone/b.lua",
    "lone/c.sh",
    "lone/d.js",
    "lone/e.rs",
    "lone/F.java",
    "lone/g.toml",
    "lone/h.yaml",
    "lone/main.go",
    "uv/uv.lock",
    "uv/pyproject.toml",
    "uv/m.py",
    "pip/pyproject.toml",
    "pip/requirements.txt",
    "pip/m.py",
    "django/manage.py",
    "dotnet/app.csproj",
    "dotnet/Program.cs",
    "sln/all.sln",
    "maven/pom.xml",
    "maven/mvnw",
    "maven/mvnw.cmd",
    "maven/A.java",
    "gradle/settings.gradle",
    "gradle/gradlew",
    "gradle/gradlew.bat",
    "gradle/app/build.gradle",
    "gradle/app/App.java",
    "docker/Dockerfile",
    "docker/compose.yaml",
    "gomod/go.mod",
    "gomod/main.go",
    "cargo/Cargo.toml",
    "cargo/main.rs",
    "gh/.github/workflows/ci.yml",
    "docs/mkdocs.yml",
    "docs/r.md",
    "zdocs/zensical.toml",
    "zdocs/z.md",
    "sqlp/q.sql",
    "phpproj/composer.json",
    "phpproj/phpunit.xml",
    "phpproj/vendor/bin/phpunit",
    "phpproj/artisan",
    "phpproj/src/a.php",
    "zigb/build.zig",
    "zigb/src/main.zig",
    "lone/j.zig",
    "rbproj/Gemfile",
    "rbproj/.rspec",
    "rbproj/bin/rails",
    "rbproj/lib/a.rb",
    "lone/i.kt",
    "ktgradle/settings.gradle.kts",
    "ktgradle/app/src/main/kotlin/App.kt",
    "tf/main.tf",
    "lone/k.ps1",
    "lone/k.Tests.ps1",
    "vueproj/package.json",
    "vueproj/node_modules/.bin/vue-tsc",
    "vueproj/src/App.vue",
    "dartp/pubspec.yaml",
    "dartp/bin/main.dart",
    "flutterp/lib/main.dart",
    "lone/l.dart",
    "lone/m.tex",
    "lone/n.typ",
    "flk/flake.nix",
    "flk/default.nix",
    "lone/o.nix",
    "lone/p.exs",
    "mixp/mix.exs",
    "mixp/lib/q.ex",
    "swiftp/Package.swift",
    "swiftp/Sources/App/main.swift",
    "lone/r.swift",
    "helmc/Chart.yaml",
    "helmc/templates/d.yaml",
    "rpkg/DESCRIPTION",
    "rpkg/R/a.R",
    "rpkg/tests/testthat/test-a.R",
    "lone/s.R",
    "lone/t.Rmd",
  }
  for _, f in ipairs(files) do
    write(vim.fs.joinpath(base, f), "")
  end
  write(vim.fs.joinpath(base, "flutterp/pubspec.yaml"), "dependencies:\n  flutter:\n    sdk: flutter\n")
  local r = boot(
    box,
    string.format(
      [[
local base = %q
local rt = require("codeart.run_templates")
local executable = vim.fn.executable
vim.fn.executable = function() return 1 end
local function gen(file, ft)
  local path = vim.fs.joinpath(base, file)
  local dir = vim.fs.dirname(path)
  local out = {}
  for _, t in ipairs(rt.generate({ dir = dir, filetype = ft, codeart_file = path })) do
    local def = t.builder()
    out[t.name] = { cmd = def.cmd, cwd = def.cwd and vim.fs.relpath(base, def.cwd) or def.cwd, tags = t.tags }
  end
  return out
end
R.cases = {
  cmake = gen("cmake/src/a.cpp", "cpp"),
  make = gen("make/a.c", "c"),
  c = gen("lone/a.c", "c"),
  lua = gen("lone/b.lua", "lua"),
  sh = gen("lone/c.sh", "sh"),
  js = gen("lone/d.js", "javascript"),
  rs = gen("lone/e.rs", "rust"),
  java = gen("lone/F.java", "java"),
  toml = gen("lone/g.toml", "toml"),
  yaml = gen("lone/h.yaml", "yaml"),
  go = gen("lone/main.go", "go"),
  uv = gen("uv/m.py", "python"),
  pip = gen("pip/m.py", "python"),
  django = gen("django/manage.py", "python"),
  dotnet = gen("dotnet/Program.cs", "cs"),
  sln = gen("sln/all.sln", "xml"),
  maven = gen("maven/A.java", "java"),
  gradle = gen("gradle/app/App.java", "java"),
  docker = gen("docker/Dockerfile", "dockerfile"),
  gomod = gen("gomod/main.go", "go"),
  cargo = gen("cargo/main.rs", "rust"),
  gh = gen("gh/.github/workflows/ci.yml", "yaml"),
  docs = gen("docs/r.md", "markdown"),
  zdocs = gen("zdocs/z.md", "markdown"),
  sql = gen("sqlp/q.sql", "sql"),
  php = gen("phpproj/src/a.php", "php"),
  zigb = gen("zigb/src/main.zig", "zig"),
  zig = gen("lone/j.zig", "zig"),
  ruby = gen("rbproj/lib/a.rb", "ruby"),
  kotlin = gen("lone/i.kt", "kotlin"),
  ktgradle = gen("ktgradle/app/src/main/kotlin/App.kt", "kotlin"),
  terraform = gen("tf/main.tf", "terraform"),
  ps1 = gen("lone/k.ps1", "ps1"),
  pester = gen("lone/k.Tests.ps1", "ps1"),
  vue = gen("vueproj/src/App.vue", "vue"),
  dartp = gen("dartp/bin/main.dart", "dart"),
  flutterp = gen("flutterp/lib/main.dart", "dart"),
  dart = gen("lone/l.dart", "dart"),
  tex = gen("lone/m.tex", "tex"),
  typst = gen("lone/n.typ", "typst"),
  flake = gen("flk/flake.nix", "nix"),
  nix = gen("lone/o.nix", "nix"),
  exs = gen("lone/p.exs", "elixir"),
  mix = gen("mixp/lib/q.ex", "elixir"),
  helm = gen("helmc/templates/d.yaml", "helm"),
  swiftp = gen("swiftp/Sources/App/main.swift", "swift"),
  swift = gen("lone/r.swift", "swift"),
  rpkg = gen("rpkg/R/a.R", "r"),
  rfile = gen("lone/s.R", "r"),
  rmd = gen("lone/t.Rmd", "rmd"),
}
local cmake = {}
for _, t in ipairs(rt.generate({ dir = vim.fs.joinpath(base, "cmake/src"), filetype = "cpp", codeart_file = vim.fs.joinpath(base, "cmake/src/a.cpp") })) do
  cmake[#cmake + 1] = t
end
R.cmake_build = vim.tbl_map(function(t) return t.name end, require("codeart.run").build_candidates(cmake))
vim.fn.executable = function() return 0 end
R.none = vim.tbl_count(gen("cmake/src/a.cpp", "cpp"))
vim.fn.executable = executable
]],
      base
    )
  )
  local function names(case)
    local n = vim.tbl_keys(r.cases[case] or {})
    table.sort(n)
    return n
  end
  local function sorted(t)
    table.sort(t)
    return t
  end
  eq(names("cmake"), sorted({ "cmake build", "cmake clean", "cmake configure", "ctest" }), "cmake")
  eq(r.cases.cmake["cmake build"].cwd, "cmake", "cmake uses the outermost CMakeLists.txt")
  eq(r.cases.cmake["cmake build"].tags, { "BUILD" }, "cmake build tag")
  eq(r.cmake_build, { "cmake build" }, ":CodeArtBuild picks cmake build")
  eq(names("make"), {}, "Makefile project: overseer's make templates only")
  eq(names("c"), { "build and run a.c" }, "single C file")
  eq(names("lua"), { "lua b.lua", "nvim -l b.lua" }, "lua")
  eq(names("sh"), { "bash c.sh", "shellcheck c.sh" }, "bash")
  eq(names("js"), { "node d.js" }, "js")
  eq(names("rs"), { "build and run e.rs" }, "single Rust file")
  eq(names("cargo"), {}, "Cargo project: overseer's cargo templates only")
  eq(names("java"), { "java F.java" }, "single Java file")
  eq(names("toml"), { "taplo check g.toml" }, "toml")
  eq(names("yaml"), { "yamllint h.yaml" }, "yaml")
  eq(names("gh"), { "actionlint", "yamllint ci.yml" }, "workflow folder")
  eq(names("helm"), { "helm lint", "helm template" }, "Helm chart template")
  eq(r.cases.helm["helm lint"].cwd, "helmc", "helm lint runs in the chart")
  eq(names("swiftp"), { "swift build", "swift run", "swift test" }, "Swift package")
  eq(r.cases.swiftp["swift build"].cwd, "swiftp", "swift build runs in the package")
  eq(names("swift"), { "swift r.swift" }, "single Swift file")
  eq(names("rpkg"), sorted({ "R CMD INSTALL .", "R CMD build .", "Rscript a.R", "testthat" }), "R package")
  eq(r.cases.rpkg["testthat"].cwd, "rpkg", "testthat runs in the package")
  eq(names("rfile"), { "Rscript s.R" }, "single R file")
  eq(names("rmd"), { "render t.Rmd" }, "R Markdown file")
  eq(names("go"), { "go run main.go" }, "single Go file")
  eq(names("gomod"), sorted({ "go build ./...", "go run .", "go test ./...", "go vet ./..." }), "go.mod")
  eq(names("uv"), { "python m.py", "uv sync" }, "uv project")
  eq(r.cases.uv["python m.py"].cmd[1], "uv", "uv run")
  eq(names("pip"), sorted({ "pip install -e .", "pip install -r requirements.txt", "python m.py" }), "pip project")
  eq(r.cases.pip["python m.py"].cwd, "pip", "python runs in the project folder")
  check(r.cases.django["manage.py runserver"], "django: " .. vim.inspect(names("django")))
  eq(names("dotnet"), sorted({ "dotnet build", "dotnet clean", "dotnet run", "dotnet test", "dotnet watch" }), "csproj")
  eq(names("sln"), sorted({ "dotnet build", "dotnet clean", "dotnet test" }), "sln without a project")
  eq(names("maven"), sorted({ "mvn clean", "mvn compile", "mvn package", "mvn test" }), "maven")
  check(r.cases.maven["mvn compile"].cmd[1]:find("mvnw%.?c?m?d?$"), "maven wrapper: " .. vim.inspect(r.cases.maven))
  eq(names("gradle"), sorted({ "gradle build", "gradle clean", "gradle run", "gradle test" }), "gradle")
  eq(r.cases.gradle["gradle build"].cwd, "gradle", "gradle runs at the wrapper")
  eq(
    names("docker"),
    sorted({ "docker build", "docker compose down", "docker compose up", "hadolint Dockerfile" }),
    "docker"
  )
  eq(
    names("docs"),
    sorted({ "mkdocs build", "mkdocs serve", "pandoc r.md to HTML", "zensical build", "zensical serve" }),
    "mkdocs.yml: MkDocs and Zensical"
  )
  eq(names("zdocs"), sorted({ "pandoc z.md to HTML", "zensical build", "zensical serve" }), "zensical.toml")
  eq(
    names("sql"),
    sorted({ "sqlite3 :memory: < q.sql", "sqruff lint q.sql" }),
    "sql file (psql only with $DATABASE_URL or $PGDATABASE)"
  )
  eq(names("php"), sorted({ "composer install", "php a.php", "php artisan serve", "phpunit" }), "php project")
  eq(r.cases.php["phpunit"].cmd[2]:sub(-#"vendor/bin/phpunit"), "vendor/bin/phpunit", "the project's phpunit")
  eq(
    names("zigb"),
    sorted({ "zig build", "zig build run", "zig build test", "zig test main.zig" }),
    "build.zig project"
  )
  eq(names("zig"), sorted({ "zig run j.zig", "zig test j.zig" }), "single Zig file")
  eq(names("ruby"), sorted({ "bundle install", "rails server", "rspec", "ruby a.rb" }), "ruby project")
  eq(r.cases.ruby["rspec"].cmd[1], "bundle", "rspec through bundle exec")
  eq(names("kotlin"), { "kotlinc i.kt" }, "single Kotlin file")
  eq(
    names("ktgradle"),
    sorted({ "gradle build", "gradle clean", "gradle run", "gradle test" }),
    "Kotlin Gradle project: the java pack's tasks"
  )
  eq(
    names("terraform"),
    sorted({ "terraform fmt -check -recursive", "terraform init", "terraform plan", "terraform validate" }),
    "terraform folder"
  )
  eq(names("ps1"), { "pwsh k.ps1" }, "PowerShell script")
  eq(names("pester"), sorted({ "Invoke-Pester", "pwsh k.Tests.ps1" }), "Pester test file")
  eq(names("vue"), { "vue-tsc --noEmit" }, "vue project with vue-tsc")
  eq(names("dartp"), sorted({ "dart analyze", "dart pub get", "dart run", "dart test" }), "Dart project")
  eq(
    names("flutterp"),
    sorted({ "flutter analyze", "flutter pub get", "flutter run", "flutter test" }),
    "Flutter project"
  )
  eq(names("dart"), { "dart run l.dart" }, "single Dart file")
  eq(names("tex"), sorted({ "latexmk -c", "latexmk -pdf m.tex" }), "LaTeX file (tectonic only without latexmk)")
  eq(names("typst"), sorted({ "typst compile n.typ", "typst watch n.typ" }), "Typst file")
  eq(
    names("flake"),
    sorted({ "nix build", "nix eval flake.nix", "nix flake check", "nix flake update", "nix run" }),
    "flake (nix-build only without flake.nix)"
  )
  eq(names("nix"), { "nix eval o.nix" }, "single Nix file")
  eq(names("exs"), { "elixir p.exs" }, "Elixir script")
  eq(names("mix"), {}, "Mix project: overseer's mix tasks only")
  eq(r.none, 0, "templates whose program is missing are hidden")
end)

-- Opens a copy of fixture `name`'s `file`, runs the template `task` and
-- waits for it; then reruns it (:CodeArtRun) from another buffer.
local function run_file_fixture(name, file, task, needs)
  if vim.fn.executable(needs) == 0 then
    if vim.env.CODEART_RUN_FIXTURES_STRICT == "1" then
      error(needs .. " is not installed")
    end
    error("SKIP " .. needs .. " is not installed", 0)
  end
  local box = new_box()
  local work = vim.fs.joinpath(box.dir, name)
  local src = vim.fs.joinpath(ROOT, "scripts", "ci", "fixtures", name)
  for f, kind in vim.fs.dir(src) do
    if kind == "file" then
      write(vim.fs.joinpath(work, f), read(vim.fs.joinpath(src, f)))
    end
  end
  return boot(
    box,
    string.format(
      [[
vim.cmd.cd(%q)
local file = %q
local run = require("codeart.run")
R.statuses = {}
_G.__codeart_async = function(R, done)
  vim.cmd.edit(file)
  local finished = false
  local function finish()
    if not finished then
      finished = true
      done()
    end
  end
  local function grab(t, cb)
    local tries = 0
    local function try()
      tries = tries + 1
      local lines = vim.api.nvim_buf_get_lines(t:get_bufnr(), 0, -1, false)
      local seen = false
      for _, l in ipairs(lines) do
        if l:match("%%S") and not l:match("^%%[Process exited") then
          seen = true
        end
      end
      if seen or tries > 40 then
        return cb(table.concat(lines, "\n"))
      end
      vim.defer_fn(try, 100)
    end
    try()
  end
  local function wait(task, then_)
    local fired = false
    task:subscribe("on_complete", function(t, status)
      if fired then
        return
      end
      fired = true
      R.statuses[#R.statuses + 1] = status
      grab(t, function(text)
        R.output = (R.output or "") .. text
        then_()
      end)
      return false
    end)
  end
  require("lazy").load({ plugins = { "overseer.nvim" } })
  run.start({ name = %q }, run.search_dir(), function(task)
    R.first = task.name
    wait(task, function()
      vim.cmd("enew")
      -- Let overseer dispose of the task, so the rerun finds the template again.
      task:dispose(true)
      -- What :CodeArtRun calls, with a hook to wait for the task.
      run.run(function(t)
        R.second = t.name
        wait(t, finish)
      end)
    end)
  end)
  vim.defer_fn(function()
    R.timeout = not finished
    finish()
  end, 60000)
end
]],
      work,
      vim.fs.joinpath(work, file),
      task
    )
  )
end

test("run: chained commands fit the shell (sh, cmd, pwsh, Windows PowerShell)", function()
  local util = dofile(vim.fs.joinpath(ROOT, "lua", "codeart", "languages", "util.lua"))
  local cmds = { { "kotlinc", "my app.kt", "-d", "app.jar" }, { "java", "-jar", "it's.jar" } }
  eq(util.shell_kind("/bin/zsh"), "sh", "zsh")
  eq(util.shell_kind("C:\\Program Files\\PowerShell\\7\\pwsh.exe"), "pwsh", "pwsh.exe")
  eq(util.shell_kind("powershell"), "powershell", "powershell")
  eq(util.shell_kind("cmd.exe"), "cmd", "cmd.exe")
  eq(util.chain(cmds, "pwsh"), "& 'kotlinc' 'my app.kt' '-d' 'app.jar' && & 'java' '-jar' 'it''s.jar'", "pwsh")
  eq(
    util.chain(cmds, "powershell"),
    "& 'kotlinc' 'my app.kt' '-d' 'app.jar'; if ($?) { & 'java' '-jar' 'it''s.jar' }",
    "Windows PowerShell has no &&"
  )
  eq(util.chain(cmds, "cmd.exe"), 'kotlinc "my app.kt" -d app.jar && java -jar it\'s.jar', "cmd")
  eq(
    util.chain({ { "a" }, { "b" }, { "c" } }, "powershell"),
    "& 'a'; if ($?) { & 'b'; if ($?) { & 'c' } }",
    "three commands"
  )
  if vim.fn.has("win32") == 0 then
    eq(util.chain(cmds, "/bin/sh"), "'kotlinc' 'my app.kt' '-d' 'app.jar' && 'java' '-jar' 'it'\\''s.jar'", "sh")
  end
end)

test("run: a Lua file runs with nvim -l and reruns from another buffer", function()
  local r = run_file_fixture("run-file", "hello.lua", "nvim -l hello.lua", "nvim")
  check(not r.timeout, "timed out: " .. vim.inspect(r))
  eq(r.first, "nvim -l hello.lua", "task")
  eq(r.second, "nvim -l hello.lua", "rerun task")
  eq(r.statuses, { "SUCCESS", "SUCCESS" }, "statuses")
  if not WIN_PTY_LOSES_OUTPUT then
    check(r.output and select(2, r.output:gsub("codeart run file ok", "")) == 2, "output: " .. tostring(r.output))
  end
end)

test("run: a Python file runs with the project's Python", function()
  local py = vim.fn.executable("python3") == 1 and "python3" or "python"
  local r = run_file_fixture("run-file", "hello.py", "python hello.py", py)
  check(not r.timeout, "timed out: " .. vim.inspect(r))
  eq(r.statuses, { "SUCCESS", "SUCCESS" }, "statuses")
  if not WIN_PTY_LOSES_OUTPUT then
    check(r.output and r.output:find("codeart python ok", 1, true), "output: " .. tostring(r.output))
  end
end)

test("run: :CodeArtBuild configures and builds a CMake project", function()
  local r = run_file_fixture("run-cmake", "main.c", "cmake build", "cmake")
  check(not r.timeout, "timed out: " .. vim.inspect(r))
  eq(r.first, "cmake build", "task")
  eq(r.statuses, { "SUCCESS", "SUCCESS" }, "statuses (configure + build, then build again)")
end)

local EXTRAS_PROBE = [[
local plugins = require("lazy.core.config").plugins
R.specs = {}
for _, name in ipairs({
  "flash.nvim", "nvim-treesitter-textobjects", "grug-far.nvim", "diffview-plus.nvim", "codecompanion.nvim",
  "jupytext.nvim", "molten-nvim", "quarto-nvim", "otter.nvim", "xmap.nvim", "sidekick.nvim", "vimtex", "herald.nvim",
}) do
  R.specs[name] = plugins[name] ~= nil
end
local function has(lhs, mode) return vim.fn.maparg(lhs, mode) ~= "" end
R.maps = {
  s_n = has("s", "n"), s_x = has("s", "x"), s_o = has("s", "o"), S_n = has("S", "n"),
  f = has("f", "n"), t = has("t", "n"), slash = has("/", "n"),
  af = has("af", "o"), ic_x = has("ic", "x"), next_f = has("]f", "n"),
  fr = has("<leader>fr", "n"),
  gD = has("<leader>gD", "n"), gH = has("<leader>gH", "n"), gX = has("<leader>gX", "n"),
  aa = has("<leader>aa", "n"), aa_x = has("<leader>aa", "x"), ai = has("<leader>ai", "n"), ai_x = has("<leader>ai", "x"),
  ji = has("<leader>ji", "n"), jr = has("<leader>jr", "n"), jr_x = has("<leader>jr", "x"), jl = has("<leader>jl", "n"),
  ja = has("<leader>ja", "n"), jR = has("<leader>jR", "n"), jo = has("<leader>jo", "n"), jh = has("<leader>jh", "n"),
  jn = has("<leader>jn", "n"), jp = has("<leader>jp", "n"),
  aA = has("<leader>aA", "n"), as = has("<leader>as", "n"), ad = has("<leader>ad", "n"),
  at = has("<leader>at", "n"), sk_af = has("<leader>af", "n"), ap = has("<leader>ap", "n"),
  Mm = has("<leader>Mm", "n"), Mf = has("<leader>Mf", "n"), Ms = has("<leader>Ms", "n"), Mr = has("<leader>Mr", "n"),
}
R.flash_loaded = package.loaded["flash"] ~= nil
R.diffview_loaded = package.loaded["diffview"] ~= nil
R.codecompanion_loaded = package.loaded["codecompanion"] ~= nil
R.ai_cmd = vim.fn.exists(":CodeCompanionChat") == 2
R.ai_adapter = require("codeart.extras").ai_adapter()
R.jupytext_loaded = package.loaded["jupytext"] ~= nil
R.quarto_loaded = package.loaded["quarto"] ~= nil
R.otter_loaded = package.loaded["otter"] ~= nil
R.molten_loaded = require("lazy.core.config").plugins["molten-nvim"] ~= nil
  and require("lazy.core.config").plugins["molten-nvim"]._.loaded ~= nil
R.ipynb_read = #vim.api.nvim_get_autocmds({ event = "BufReadCmd", pattern = "*.ipynb" }) > 0
R.xmap_loaded = package.loaded["xmap"] ~= nil
R.sidekick_loaded = package.loaded["sidekick"] ~= nil
R.xmap_cmd = vim.fn.exists(":XmapToggle") == 2
]]

test("extras: off by default; no extra plugins and s is not remapped", function()
  local r = boot(new_box(), EXTRAS_PROBE)
  for name, on in pairs(r.specs) do
    eq(on, false, name .. " on the plugin list")
  end
  for lhs, on in pairs(r.maps) do
    eq(on, false, "map " .. lhs)
  end
end)

test("extras: editing adds flash on s / S, text objects and grug-far; f, t and / stay", function()
  local box = new_box()
  write(box.user_file, "return { config = { extras = { editing = true } } }\n")
  local r = boot(box, EXTRAS_PROBE)
  eq(r.specs["flash.nvim"], true, "flash")
  eq(r.specs["nvim-treesitter-textobjects"], true, "textobjects")
  eq(r.specs["grug-far.nvim"], true, "grug-far")
  eq(r.specs["diffview-plus.nvim"], false, "diffview")
  for _, k in ipairs({ "s_n", "s_x", "s_o", "S_n", "af", "ic_x", "next_f", "fr" }) do
    eq(r.maps[k], true, "map " .. k)
  end
  eq(r.maps.f, false, "f remapped")
  eq(r.maps.t, false, "t remapped")
  eq(r.maps.slash, false, "/ remapped")
  eq(r.flash_loaded, false, "flash loaded at startup")
  eq(r.issues, {}, "issues")
end)

test("extras: flash keeps f, t and / even after it loads", function()
  if not exists(vim.fs.joinpath(vim.fn.stdpath("data"), "lazy", "flash.nvim")) then
    error("SKIP flash.nvim is not installed (sync once with config.extras.editing = true)", 0)
  end
  local box = new_box()
  write(box.user_file, "return { config = { extras = { editing = true } } }\n")
  local r = boot(
    box,
    [[
require("lazy").load({ plugins = { "flash.nvim" } })
R.char = require("flash.config").modes.char.enabled
R.search = require("flash.config").modes.search.enabled
R.f = vim.fn.maparg("f", "n")
]]
  )
  eq(r.char, false, "flash char mode")
  eq(r.search, false, "flash search mode")
  eq(r.f, "", "f map")
end)

test("extras: disable_plugins.flash drops flash from the editing extra", function()
  local box = new_box()
  write(box.user_file, "return { disable_plugins = { flash = true }, config = { extras = { editing = true } } }\n")
  local r = boot(box, EXTRAS_PROBE)
  eq(r.specs["flash.nvim"], false, "flash")
  eq(r.maps.s_n, false, "s")
  eq(r.specs["grug-far.nvim"], true, "grug-far")
end)

test("extras: git adds diffview-plus on <leader>gD, <leader>gH and <leader>gX", function()
  local box = new_box()
  write(box.user_file, "return { config = { extras = { git = true } } }\n")
  local r = boot(box, EXTRAS_PROBE)
  eq(r.specs["diffview-plus.nvim"], true, "diffview-plus")
  eq(r.specs["flash.nvim"], false, "flash")
  eq(r.maps.gD and r.maps.gH and r.maps.gX, true, "diffview maps")
  eq(r.maps.s_n, false, "s")
  eq(r.diffview_loaded, false, "diffview loaded at startup")
end)

test("extras: ai adds codecompanion on <leader>aa and <leader>ai, loaded only when used", function()
  local box = new_box()
  write(box.user_file, "return { config = { extras = { ai = true } } }\n")
  local r = boot(box, EXTRAS_PROBE)
  eq(r.specs["codecompanion.nvim"], true, "codecompanion")
  eq(r.specs["diffview-plus.nvim"], false, "diffview")
  eq(r.maps.aa and r.maps.aa_x and r.maps.ai and r.maps.ai_x, true, "AI maps")
  eq(r.ai_cmd, true, ":CodeCompanionChat (lazy stub)")
  eq(r.codecompanion_loaded, false, "codecompanion loaded at startup")
  eq(r.ai_adapter, nil, "no adapter set")
  local box2 = new_box()
  write(
    box2.user_file,
    'return { config = { extras = { ai = true }, codecompanion = { interactions = { chat = { adapter = { name = "ollama", model = "qwen3:8b" } } } } } }\n'
  )
  local r2 = boot(box2, EXTRAS_PROBE)
  eq(r2.ai_adapter, "ollama", "adapter from config.codecompanion")
  local box3 = new_box()
  write(box3.user_file, "return { config = { extras = { ai = true } }, disable_plugins = { codecompanion = true } }\n")
  local r3 = boot(box3, EXTRAS_PROBE)
  eq(r3.specs["codecompanion.nvim"], false, "disable_plugins.codecompanion")
  eq(r3.maps.aa, false, "no <leader>aa")
end)

test("extras: sidekick is off by default and separate from the ai extra", function()
  local d = require("codeart.schema_v3").defaults_v2()
  eq(d.config.extras.sidekick, false, "config.extras.sidekick")
  eq(d.disable_plugins.sidekick, false, "disable_plugins.sidekick")
  local r = boot(new_box(), EXTRAS_PROBE)
  eq(r.specs["sidekick.nvim"], false, "sidekick.nvim on the plugin list")
  eq(r.maps.aA, false, "<leader>aA")
  local box2 = new_box()
  write(box2.user_file, "return { config = { extras = { ai = true } } }\n")
  local r2 = boot(box2, EXTRAS_PROBE)
  eq(r2.specs["codecompanion.nvim"], true, "ai extra: codecompanion")
  eq(r2.specs["sidekick.nvim"], false, "ai extra does not add sidekick")
  eq(r2.maps.aA, false, "ai extra: no <leader>aA")
end)

test(
  "extras: sidekick adds sidekick.nvim on its keys, keeps CodeCompanion's <leader>aa, loaded only when used",
  function()
    local box = new_box()
    write(box.user_file, "return { config = { extras = { sidekick = true } } }\n")
    local r = boot(box, EXTRAS_PROBE)
    eq(r.issues, {}, "issues")
    eq(r.specs["sidekick.nvim"], true, "sidekick.nvim")
    eq(r.specs["codecompanion.nvim"], false, "codecompanion stays off")
    for _, k in ipairs({ "aA", "as", "ad", "at", "sk_af", "ap" }) do
      eq(r.maps[k], true, "map " .. k)
    end
    eq(r.maps.aa, false, "no <leader>aa without the ai extra")
    eq(r.sidekick_loaded, false, "sidekick loaded at startup")

    local box2 = new_box()
    write(box2.user_file, "return { config = { extras = { sidekick = true, ai = true } } }\n")
    local r2 = boot(box2, EXTRAS_PROBE)
    eq(r2.maps.aa and r2.maps.ai and r2.maps.aA, true, "both extras: <leader>aa, <leader>ai and <leader>aA")

    local box3 = new_box()
    write(
      box3.user_file,
      "return { config = { extras = { sidekick = true } }, disable_plugins = { sidekick = true } }\n"
    )
    local r3 = boot(box3, EXTRAS_PROBE)
    eq(r3.specs["sidekick.nvim"], false, "disable_plugins.sidekick")
    eq(r3.maps.aA, false, "no <leader>aA")
  end
)

test("extras: sidekick leaves normal <Tab> to bufferline, and blink's insert <Tab> asks sidekick", function()
  if not exists(vim.fs.joinpath(vim.fn.stdpath("data"), "lazy", "sidekick.nvim")) then
    error("SKIP sidekick.nvim is not installed (sync once with config.extras.sidekick = true)", 0)
  end
  local box = new_box()
  write(box.user_file, "return { config = { extras = { sidekick = true } } }\n")
  local r = boot(
    box,
    [[
R.tab = vim.fn.maparg("<Tab>", "n")
R.blink_tab = vim.tbl_map(function(x) return type(x) end, require("blink.cmp.config").keymap["<Tab>"])
require("lazy").load({ plugins = { "sidekick.nvim" } })
R.loaded = package.loaded["sidekick"] ~= nil
R.cmd = vim.fn.exists(":Sidekick") == 2
]]
  )
  check(r.tab:find("BufferLineCycleNext", 1, true) ~= nil, "normal <Tab> stays bufferline: " .. tostring(r.tab))
  eq(r.blink_tab, { "string", "function", "string", "string" }, "blink <Tab> actions")
  eq(r.loaded, true, "sidekick loads")
  eq(r.cmd, true, ":Sidekick")
end)

test("extras: minimap adds xmap.nvim on <leader>M, loaded only when used; cpp's <leader>m stays", function()
  local box = new_box()
  write(box.user_file, "return { config = { extras = { minimap = true } } }\n")
  local r = boot(box, EXTRAS_PROBE)
  eq(r.specs["xmap.nvim"], true, "xmap.nvim")
  eq(r.specs["flash.nvim"], false, "flash")
  eq(r.maps.Mm and r.maps.Mf and r.maps.Ms and r.maps.Mr, true, "minimap maps")
  eq(r.xmap_cmd, true, ":XmapToggle (lazy stub)")
  eq(r.xmap_loaded, false, "xmap loaded at startup")
  eq(r.issues, {}, "issues")
  local box2 = new_box()
  write(box2.user_file, "return { config = { extras = { minimap = true } }, disable_plugins = { xmap = true } }\n")
  local r2 = boot(box2, EXTRAS_PROBE)
  eq(r2.specs["xmap.nvim"], false, "disable_plugins.xmap")
  eq(r2.maps.Mm, false, "no <leader>Mm")
end)

test("extras: the minimap opens on <leader>Mm without xmap's own <leader>m maps", function()
  if not exists(vim.fs.joinpath(vim.fn.stdpath("data"), "lazy", "xmap.nvim")) then
    error("SKIP xmap.nvim is not installed (sync once with config.extras.minimap = true)", 0)
  end
  local box = new_box()
  write(box.user_file, "return { config = { extras = { minimap = true }, xmap = { width = 30 } } }\n")
  local file = vim.fs.joinpath(box.dir, "m.lua")
  write(file, "local function a()\n  return 1\nend\n\nlocal function b()\n  return a()\nend\n")
  local r = boot(
    box,
    string.format(
      [[
vim.cmd.edit(%q)
vim.api.nvim_feedkeys(vim.keycode("<leader>Mm"), "mx", false)
vim.wait(1000, function() return #vim.api.nvim_tabpage_list_wins(0) > 1 end)
local wins = vim.api.nvim_tabpage_list_wins(0)
R.wins = #wins
for _, w in ipairs(wins) do
  local b = vim.api.nvim_win_get_buf(w)
  if b ~= vim.api.nvim_get_current_buf() then
    R.width = vim.api.nvim_win_get_width(w)
    R.ft = vim.bo[b].filetype
  end
end
R.mm = vim.fn.maparg("<leader>mm", "n")
R.ms = vim.fn.maparg("<leader>ms", "n")
vim.cmd("XmapClose")
R.after = #vim.api.nvim_tabpage_list_wins(0)
]],
      file
    )
  )
  eq(r.wins, 2, "a minimap window next to the file")
  eq(r.width, 30, "config.xmap.width")
  eq(r.mm, "", "xmap's <leader>mm is off")
  eq(r.ms, "", "xmap's <leader>ms is off")
  eq(r.after, 1, ":XmapClose")
end)

-- Android extra (lua/codeart/android.lua). No real SDK is needed: the
-- cases below use plain functions, or a stand-in SDK whose adb and
-- emulator are shell scripts.

local ANDROID_KEYS = { "Ag", "Ab", "Ai", "Ar", "At", "Ad", "Ae", "Al", "Ac", "AI" }

test("extras: android adds the <leader>A keys and :CodeArtAndroid; off by default it adds neither", function()
  local probe = EXTRAS_PROBE
    .. [[
R.android_cmd = vim.fn.exists(":CodeArtAndroid") == 2
R.android_loaded = package.loaded["codeart.android"] ~= nil
R.android_maps = {}
for _, k in ipairs({ "Ag", "Ab", "Ai", "Ar", "At", "Ad", "Ae", "Al", "Ac", "AI" }) do
  R.android_maps[k] = vim.fn.maparg("<leader>" .. k, "n") ~= ""
end
]]
  local box = new_box()
  write(box.user_file, "return { config = { extras = { android = true } } }\n")
  local r = boot(box, probe)
  eq(r.android_cmd, true, ":CodeArtAndroid")
  for _, k in ipairs(ANDROID_KEYS) do
    eq(r.android_maps[k], true, "map <leader>" .. k)
  end
  eq(r.specs["xmap.nvim"], false, "no plugins of other extras")
  eq(r.maps.Mm, false, "no minimap keys")
  eq(r.issues, {}, "issues")
  local r2 = boot(new_box(), probe)
  eq(r2.android_cmd, false, ":CodeArtAndroid when the extra is off")
  eq(r2.android_loaded, false, "lua/codeart/android.lua loaded when the extra is off")
  for _, k in ipairs(ANDROID_KEYS) do
    eq(r2.android_maps[k], false, "map <leader>" .. k .. " when the extra is off")
  end
  -- A misspelled config.android key and a wrong type are reported.
  local box3 = new_box()
  write(box3.user_file, 'return { config = { extras = { android = true }, android = { varaint = "release" } } }\n')
  local r3 = boot(box3, probe)
  local all = table.concat(r3.issues, "\n")
  check(all:find("config.android.varaint", 1, true) and all:find("config.android.variant", 1, true), all)
end)

-- VimTeX extra (config.extras.vimtex): VimTeX next to texlab, off by default.
local VIMTEX_PROBE = EXTRAS_PROBE
  .. [[
R.vimtex_loaded = vim.g.loaded_vimtex == 1
R.inverse_cmd = vim.fn.exists(":VimtexInverseSearch") == 2
R.view_method = vim.g.vimtex_view_method
R.complete_enabled = vim.g.vimtex_complete_enabled
R.chosen_method = require("codeart.extras").vimtex_view_method()
]]

test("extras: vimtex is off by default; VimTeX is not on the plugin list", function()
  local d = require("codeart.schema_v3").defaults_v2()
  eq(d.config.extras.vimtex, false, "config.extras.vimtex")
  eq(d.disable_plugins.vimtex, false, "disable_plugins.vimtex")
  local r = boot(new_box(), VIMTEX_PROBE)
  eq(r.specs["vimtex"], false, "vimtex on the plugin list")
  eq(r.vimtex_loaded, false, "VimTeX loaded")
  eq(r.inverse_cmd, false, ":VimtexInverseSearch")
end)

test("extras: vimtex adds VimTeX, loaded at startup so inverse search works; texlab stays", function()
  if not exists(vim.fs.joinpath(vim.fn.stdpath("data"), "lazy", "vimtex")) then
    error("SKIP vimtex is not installed (sync once with config.extras.vimtex = true)", 0)
  end
  local box = new_box()
  write(box.user_file, "return { schema_version = 3, extras = { vimtex = true } }\n")
  local r = boot(box, VIMTEX_PROBE)
  eq(r.specs["vimtex"], true, "vimtex")
  eq(r.specs["xmap.nvim"], false, "no plugins of other extras")
  eq(r.vimtex_loaded, true, "VimTeX loaded at startup")
  eq(r.inverse_cmd, true, ":VimtexInverseSearch (global, for inverse search)")
  eq(r.complete_enabled, 0, "VimTeX completion off, texlab completes")
  eq(r.view_method, r.chosen_method, "viewer method from the OS default")
  eq(r.issues, {}, "issues")

  local box2 = new_box()
  write(
    box2.user_file,
    'return { schema_version = 3, extras = { vimtex = { enabled = true, view_method = "sioyek" } } }\n'
  )
  local r2 = boot(box2, VIMTEX_PROBE)
  eq(r2.view_method, "sioyek", "extras.vimtex.view_method")
  eq(r2.issues, {}, "issues")

  local box3 = new_box()
  write(box3.user_file, "return { config = { extras = { vimtex = true } }, disable_plugins = { vimtex = true } }\n")
  local r3 = boot(box3, VIMTEX_PROBE)
  eq(r3.specs["vimtex"], false, "disable_plugins.vimtex")
  eq(r3.vimtex_loaded, false, "VimTeX loaded with disable_plugins.vimtex")

  local box4 = new_box()
  write(
    box4.user_file,
    'return { schema_version = 3, extras = { vimtex = { enabled = true, view_metod = "skim" } } }\n'
  )
  local r4 = boot(box4, VIMTEX_PROBE)
  local all = table.concat(r4.issues, "\n")
  check(all:find("extras.vimtex.view_metod", 1, true) and all:find("view_method", 1, true), all)
end)

test("extras: vimtex loads VimTeX in a .tex buffer and leaves texlab as the LSP", function()
  if not exists(vim.fs.joinpath(vim.fn.stdpath("data"), "lazy", "vimtex")) then
    error("SKIP vimtex is not installed (sync once with config.extras.vimtex = true)", 0)
  end
  local tex = vim.fs.joinpath(TMP, "vimtex-extra.tex")
  write(tex, "\\documentclass{article}\n\\begin{document}\nHello\n\\end{document}\n")
  local probe = [[
R.ft = vim.bo.filetype
R.b_vimtex = vim.b.vimtex ~= nil
R.omnifunc = vim.bo.omnifunc
R.inverse_cmd = vim.fn.exists(":VimtexInverseSearch") == 2
R.maps = vim.fn.maparg("<localleader>ll", "n") ~= ""
]]
  local box = new_box()
  write(
    box.user_file,
    'return { schema_version = 3, languages = { enabled = { "lua", "tex" } }, extras = { vimtex = true } }\n'
  )
  local r = boot(box, "vim.cmd.edit(" .. string.format("%q", tex) .. ")\n" .. probe)
  eq(r.ft, "tex", "filetype")
  eq(r.b_vimtex, true, "b:vimtex in the tex buffer")
  eq(r.inverse_cmd, true, ":VimtexInverseSearch")
  eq(r.maps, true, "VimTeX <localleader>ll (compile)")
  check(not tostring(r.omnifunc):find("vimtex", 1, true), "omnifunc is not VimTeX's: " .. tostring(r.omnifunc))

  local box2 = new_box()
  write(box2.user_file, 'return { schema_version = 3, languages = { enabled = { "lua", "tex" } } }\n')
  local r2 = boot(box2, "vim.cmd.edit(" .. string.format("%q", tex) .. ")\n" .. probe)
  eq(r2.ft, "tex", "filetype with the extra off")
  eq(r2.b_vimtex, false, "no b:vimtex with the extra off")
  eq(r2.inverse_cmd, false, "no :VimtexInverseSearch with the extra off")
end)

-- herald.nvim extra (config.extras.herald): file name labels, off by default.
local HERALD_PROBE = EXTRAS_PROBE
  .. [[
local first = vim.env.CODEART_HERALD_FIRST
local second = vim.env.CODEART_HERALD_SECOND
vim.o.columns = 160
vim.o.lines = 45
local function settle()
  vim.wait(100)
  if package.loaded["herald"] then
    package.loaded["herald"].refresh()
  end
  vim.wait(50)
end
local function labels()
  local out = {}
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.w[w].is_herald_label then
      out[#out + 1] = table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(w), 0, -1, false), " ")
    end
  end
  table.sort(out)
  return out
end
vim.cmd.edit(first)
vim.wait(300)
-- In a UI, lazy.nvim fires VeryLazy after UIEnter; headless runs trigger it here.
R.herald_before_very_lazy = package.loaded["herald"] ~= nil
vim.api.nvim_exec_autocmds("User", { pattern = "VeryLazy", modeline = false })
vim.wait(100)
local hp = require("lazy.core.config").plugins["herald.nvim"]
R.herald_lazy = hp and hp.lazy or false
R.herald_event = hp and hp.event or nil
R.herald_loaded = package.loaded["herald"] ~= nil
vim.cmd("vsplit " .. second)
local split = vim.api.nvim_get_current_win()
local split_buf = vim.api.nvim_get_current_buf()
vim.b[split_buf].gitsigns_head = "herald-test-branch"
vim.diagnostic.set(vim.api.nvim_create_namespace("CodeArtHeraldTest"), split_buf, {
  { lnum = 0, col = 0, message = "test", severity = vim.diagnostic.severity.ERROR },
})
settle()
R.herald_labels = labels()
R.herald_position = package.loaded["herald"] and package.loaded["herald"].get_config().position or nil
if package.loaded["herald"] then
  local c = package.loaded["herald"].get_config()
  R.herald_branch = c.show_git_branch
  R.herald_diagnostics = c.show_diagnostics
end
R.herald_winbar = vim.wo[split].winbar
R.herald_laststatus = vim.o.laststatus
R.herald_lualine = package.loaded["lualine"] ~= nil

if package.loaded["herald"] then
  vim.wo[split].winbar = "test winbar"
  settle()
  R.herald_with_winbar = labels()
  vim.wo[split].winbar = ""
  settle()
  R.herald_without_winbar = labels()
  vim.cmd("Herald hide")
  settle()
  R.herald_hidden = labels()
  vim.cmd("Herald show")
  settle()
  R.herald_shown = labels()
end

-- An unnamed scratch buffer gets no [No Name] label.
vim.cmd("enew")
settle()
R.herald_unnamed = labels()
]]

local function herald_boot(content)
  local box = new_box()
  if content then
    write(box.user_file, content .. "\n")
  end
  local first = vim.fs.joinpath(TMP, "herald-first.txt")
  local second = vim.fs.joinpath(TMP, "herald-second.txt")
  write(first, "first\n")
  write(second, "second\n")
  box.env = { CODEART_HERALD_FIRST = first, CODEART_HERALD_SECOND = second }
  box.cmd =
    [[lua vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = function() _G.__codeart_herald_at_vim_enter = package.loaded["herald"] ~= nil end })]]
  return boot(box, HERALD_PROBE)
end

test("extras: herald is off by default; herald.nvim is not on the plugin list", function()
  local d = require("codeart.schema_v3").defaults_v2()
  eq(d.config.extras.herald, false, "config.extras.herald")
  eq(d.disable_plugins.herald, false, "disable_plugins.herald")
  for _, content in ipairs({ false, "return { schema_version = 3, extras = { herald = false } }" }) do
    local r = herald_boot(content or nil)
    eq(r.specs["herald.nvim"], false, "herald.nvim on the plugin list")
    eq(r.herald_loaded, false, "herald loaded")
    eq(r.herald_labels, {}, "no herald labels")
  end
end)

test("extras: herald converts settings and rejects invalid options", function()
  local v3 = require("codeart.schema_v3")
  local schema = require("codeart.schema")
  local user = {
    schema_version = 3,
    extras = { herald = { enabled = true, position = "bottom_right", show_diagnostics = true } },
  }
  local v2 = v3.v3_to_v2(user)
  eq(v2.config.extras.herald, true, "v2 extras.herald")
  eq(v2.config.herald, { position = "bottom_right", show_diagnostics = true }, "v2 config.herald")
  local back = v3.v2_to_v3(v2)
  eq(back.extras.herald.enabled, true, "round trip enabled")
  eq(back.extras.herald.position, "bottom_right", "round trip position")
  eq(back.extras.herald.show_diagnostics, true, "round trip diagnostics")
  eq(schema.check_v3(user), {}, "valid keys")

  local bad = {
    schema_version = 3,
    extras = { herald = { enabled = true, position = "middle", filename_mode = "full", show_icons = "yes" } },
  }
  local paths = {}
  for _, issue in ipairs(schema.types_v3(bad)) do
    paths[#paths + 1] = issue.path
  end
  table.sort(paths)
  eq(
    paths,
    { "extras.herald.filename_mode", "extras.herald.position", "extras.herald.show_icons" },
    "invalid types and values"
  )
  local unknown =
    schema.check_v3({ schema_version = 3, extras = { herald = { enabled = true, positon = "top_left" } } })
  eq(#unknown, 1, "unknown herald option")
end)

test("extras: herald loads on VeryLazy and labels each window with its file name", function()
  if not exists(vim.fs.joinpath(vim.fn.stdpath("data"), "lazy", "herald.nvim")) then
    error("SKIP herald.nvim is not installed (sync once with config.extras.herald = true)", 0)
  end
  local r = herald_boot("return { schema_version = 3, extras = { herald = true } }")
  eq(r.specs["herald.nvim"], true, "herald.nvim")
  eq(r.specs["xmap.nvim"], false, "no plugins of other extras")
  eq(r.herald_lazy, true, "herald is lazy-loaded")
  eq(r.herald_event, "VeryLazy", "herald loads on VeryLazy")
  eq(r.herald_before_very_lazy, false, "herald not loaded before VeryLazy")
  eq(r.herald_loaded, true, "herald loaded after startup")
  eq(r.issues, {}, "issues")
  eq(#r.herald_labels, 2, "one label per window: " .. vim.inspect(r.herald_labels))
  for i, label in ipairs(r.herald_labels) do
    local name = i == 1 and "herald-first.txt" or "herald-second.txt"
    check(label:find(name, 1, true) ~= nil, "label contains " .. name .. ": " .. label)
    check(not label:find("herald-test-branch", 1, true), "branch stays in the status line: " .. label)
    check(not label:find("E:", 1, true), "diagnostics stay in the status line: " .. label)
  end
  eq(r.herald_position, "top_right", "default position")
  eq(r.herald_branch, false, "no branch by default")
  eq(r.herald_diagnostics, false, "no diagnostics by default")
  eq(r.herald_laststatus, 3, "global status line")
  eq(r.herald_lualine, true, "lualine stays the status line")
  eq(r.herald_winbar, "", "no winbar added")
  eq(#r.herald_with_winbar, 1, "window with a winbar has no label")
  eq(r.herald_without_winbar, r.herald_labels, "label returns when the winbar is cleared")
  eq(r.herald_hidden, {}, ":Herald hide")
  eq(r.herald_shown, r.herald_labels, ":Herald show")
  eq(#r.herald_unnamed, 1, "no label for an unnamed buffer")

  local r2 = herald_boot(
    'return { schema_version = 3, extras = { herald = { enabled = true, position = "bottom_right", show_icons = false, show_git_branch = true, show_diagnostics = true, skip_winbar = false } } }'
  )
  eq(r2.issues, {}, "issues with custom options")
  eq(r2.herald_position, "bottom_right", "extras.herald.position")
  eq(
    r2.herald_labels,
    { "herald-first.txt", "herald-second.txt (herald-test-branch) E:1" },
    "custom branch and diagnostics"
  )
  eq(r2.herald_with_winbar, r2.herald_labels, "skip_winbar = false keeps labels with a winbar")

  local r3 = herald_boot("return { config = { extras = { herald = true } }, disable_plugins = { herald = true } }")
  eq(r3.specs["herald.nvim"], false, "disable_plugins.herald")
  eq(r3.herald_loaded, false, "herald loaded with disable_plugins.herald")

  local r4 =
    herald_boot("return { schema_version = 3, extras = { herald = { enabled = true, positon = 'top_left' } } }")
  local all = table.concat(r4.issues, "\n")
  check(all:find("extras.herald.positon", 1, true) and all:find("position", 1, true), all)
end)

---Call `fn(android)` with `config` as config.android, the given environment
---variables (nil clears one) and no default SDK folders; restores them after.
local function with_android(config, env, fn)
  local android = require("codeart.android")
  local saved_settings = package.loaded["codeart.settings"]
  local saved_dirs = android.default_sdk_dirs
  local saved_env = {}
  for _, k in ipairs({ "ANDROID_HOME", "ANDROID_SDK_ROOT" }) do
    saved_env[k] = vim.env[k]
    vim.env[k] = env[k]
  end
  package.loaded["codeart.settings"] = {
    config = { android = config, extras = { android = true } },
    disable_plugins = {},
  }
  android.default_sdk_dirs = function()
    return env.default_dirs or {}
  end
  local ok, err = pcall(fn, android)
  package.loaded["codeart.settings"] = saved_settings
  android.default_sdk_dirs = saved_dirs
  for k, v in pairs(saved_env) do
    vim.env[k] = v
  end
  if not ok then
    error(err, 0)
  end
end

---A stand-in Android SDK folder with platform-tools/adb and emulator/emulator.
local function fake_sdk(dir, adb_script, emulator_script)
  local win = vim.fn.has("win32") == 1
  local adb = vim.fs.joinpath(dir, "platform-tools", win and "adb.exe" or "adb")
  local emulator = vim.fs.joinpath(dir, "emulator", win and "emulator.exe" or "emulator")
  write(adb, adb_script or "#!/bin/sh\nexit 0\n")
  write(emulator, emulator_script or "#!/bin/sh\nexit 0\n")
  vim.uv.fs_chmod(adb, 493)
  vim.uv.fs_chmod(emulator, 493)
  return adb, emulator
end

---An Android project: a root that only declares the plugins, an app module
---(version catalog alias, applicationId) and a library module (Groovy).
local function android_project(dir)
  write(vim.fs.joinpath(dir, "settings.gradle.kts"), 'rootProject.name = "sample"\ninclude(":app", ":lib")\n')
  write(
    vim.fs.joinpath(dir, "build.gradle.kts"),
    "plugins {\n  alias(libs.plugins.android.application) apply false\n  alias(libs.plugins.android.library) apply false\n}\n"
  )
  write(
    vim.fs.joinpath(dir, "app", "build.gradle.kts"),
    'plugins {\n  alias(libs.plugins.android.application)\n}\n\nandroid {\n  namespace = "dev.codeart.sample.ns"\n'
      .. '  defaultConfig {\n    applicationId = "dev.codeart.sample"\n    minSdk = 24\n  }\n}\n'
  )
  write(
    vim.fs.joinpath(dir, "app", "src", "main", "java", "dev", "codeart", "sample", "Main.java"),
    "package dev.codeart.sample;\nclass Main {}\n"
  )
  write(
    vim.fs.joinpath(dir, "lib", "build.gradle"),
    "apply plugin: 'com.android.library'\n\nandroid {\n  namespace 'dev.codeart.lib'\n}\n"
  )
  return dir
end

test(
  "android: the SDK comes from config.android.sdk, ANDROID_HOME, ANDROID_SDK_ROOT, local.properties, then the usual folder",
  function()
    local base = vim.fs.joinpath(TMP, "android-sdk-order")
    local dirs = {}
    for _, name in ipairs({ "configured", "home", "root", "props", "default" }) do
      dirs[name] = vim.fs.joinpath(base, name)
      vim.fn.mkdir(dirs[name], "p")
    end
    local proj = vim.fs.joinpath(base, "proj")
    -- Android Studio escapes the value (C\:\\Users\\... on Windows).
    write(
      vim.fs.joinpath(proj, "local.properties"),
      "# comment\nsdk.dir=" .. dirs.props:gsub("([:\\])", "\\%1") .. "\n"
    )
    -- vim.fn.expand() (used for config.android.sdk) writes backslashes on
    -- Windows; compare paths with forward slashes.
    local function slash(path)
      return type(path) == "string" and (path:gsub("\\", "/")) or path
    end
    local function sdk(config, env)
      local dir, source
      with_android(config, env, function(a)
        dir, source = a.sdk(proj)
      end)
      return slash(dir), source
    end
    local all = { ANDROID_HOME = dirs.home, ANDROID_SDK_ROOT = dirs.root, default_dirs = { dirs.default } }
    eq(
      { sdk({ sdk = dirs.configured }, all) },
      { slash(dirs.configured), "config.android.sdk" },
      "config.android.sdk first"
    )
    eq({ sdk({}, all) }, { slash(dirs.home), "ANDROID_HOME" }, "then ANDROID_HOME")
    eq(
      { sdk({}, { ANDROID_SDK_ROOT = dirs.root, default_dirs = { dirs.default } }) },
      { slash(dirs.root), "ANDROID_SDK_ROOT" },
      "then ANDROID_SDK_ROOT"
    )
    eq(
      { sdk({}, { default_dirs = { dirs.default } }) },
      { slash(dirs.props), "local.properties" },
      "then local.properties"
    )
    eq(
      { sdk({}, { ANDROID_HOME = vim.fs.joinpath(base, "missing"), default_dirs = { dirs.default } }) },
      { slash(dirs.props), "local.properties" },
      "an ANDROID_HOME that is not a folder is skipped"
    )
    os.remove(vim.fs.joinpath(proj, "local.properties"))
    eq(
      { sdk({}, { default_dirs = { dirs.default } }) },
      { slash(dirs.default), "default location" },
      "then the usual folder"
    )
    eq(sdk({}, {}), nil, "no SDK")

    -- adb and emulator come from the SDK; without one the warning says what to set.
    local adb, emulator = fake_sdk(dirs.home)
    with_android({}, { ANDROID_HOME = dirs.home }, function(a)
      eq(slash(a.tool("adb", proj)), slash(adb), "adb from platform-tools")
      eq(slash(a.tool("emulator", proj)), slash(emulator), "emulator from emulator/")
      eq(a.env(proj), {}, "Gradle finds the SDK through ANDROID_HOME itself")
    end)
    with_android({ sdk = dirs.home }, {}, function(a)
      eq(
        slash(a.env(proj).ANDROID_HOME),
        slash(dirs.home),
        "ANDROID_HOME for Gradle when the SDK comes from config.android.sdk"
      )
    end)
    with_android({}, {}, function(a)
      local hint = a.missing_hint("adb", proj)
      check(hint:find("ANDROID_HOME", 1, true) and hint:find("config.android.sdk", 1, true), hint)
    end)
    with_android({}, { ANDROID_HOME = dirs.root }, function(a)
      local hint = a.missing_hint("emulator", proj)
      check(hint:find('sdkmanager "emulator"', 1, true), hint)
    end)
  end
)

test("android: modules, the app module and the application id come from the build files", function()
  local proj = android_project(vim.fs.joinpath(TMP, "android-project"))
  local src = vim.fs.joinpath(proj, "app", "src", "main", "java", "dev", "codeart", "sample")
  with_android({}, {}, function(a)
    local mods = vim.tbl_map(function(m)
      return { m.name, m.kind }
    end, a.modules(proj))
    eq(mods, { { "app", "application" }, { "lib", "library" } }, "modules (the root only declares the plugins)")
    eq(vim.uv.fs_realpath(a.root(src)), vim.uv.fs_realpath(proj), "the project folder from a source file")
    eq(a.app_module(proj).name, "app", "app module")
    eq(a.package(proj), "dev.codeart.sample", "applicationId")
    eq(a.module_kind('// id("com.android.application")\n'), nil, "a comment does not count")
    eq(a.module_kind("plugins {\n  id 'com.android.application' version '9.0.0' apply false\n}\n"), nil, "apply false")
    eq(a.module_kind('plugins { id("com.android.dynamic-feature") }\n'), "dynamic-feature", "dynamic feature")
  end)
  with_android({ package = "dev.other" }, {}, function(a)
    eq(a.package(proj), "dev.other", "config.android.package wins")
  end)
  with_android({ module = "lib" }, {}, function(a)
    eq(a.package(proj), "dev.codeart.lib", "config.android.module; the namespace when there is no applicationId")
    eq(a.variant_task("install"), ":lib:installDebug", "the module's own task")
  end)
  -- The package attribute of the manifest when the build file has neither.
  local old = vim.fs.joinpath(TMP, "android-old")
  write(vim.fs.joinpath(old, "settings.gradle"), "include ':app'\n")
  write(vim.fs.joinpath(old, "app", "build.gradle"), "apply plugin: 'com.android.application'\n")
  write(
    vim.fs.joinpath(old, "app", "src", "main", "AndroidManifest.xml"),
    '<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="dev.codeart.manifest" />\n'
  )
  with_android({}, {}, function(a)
    eq(a.package(old), "dev.codeart.manifest", "manifest package")
  end)
  -- A plain Gradle (JVM) project is not an Android project.
  local jvm = vim.fs.joinpath(TMP, "android-jvm")
  write(vim.fs.joinpath(jvm, "settings.gradle.kts"), 'rootProject.name = "jvm"\n')
  write(vim.fs.joinpath(jvm, "build.gradle.kts"), "plugins {\n  application\n}\n")
  with_android({}, {}, function(a)
    eq(a.root(jvm), nil, "no Android root in a JVM project")
    eq(a.is_android(jvm), false, "is_android")
  end)

  -- The java pack's `gradle run` is not offered in an Android project
  -- (there is no run task); gradle build and test still are.
  for _, dir in ipairs({ proj, jvm }) do
    write(vim.fs.joinpath(dir, "gradlew"), "#!/bin/sh\nexit 0\n")
  end
  with_android({}, {}, function()
    local rt = require("codeart.run_templates")
    local entries = {}
    for _, e in ipairs(dofile(vim.fs.joinpath(ROOT, "lua", "codeart", "languages", "java.lua")).run) do
      entries[e.name] = e
    end
    local function offered(name, dir)
      return rt.template(entries[name], { file = "", filetype = "", dir = dir }) ~= nil
    end
    eq(offered("gradle run", proj), false, "gradle run in the Android project")
    eq(offered("gradle build", proj), true, "gradle build in the Android project")
    eq(offered("gradle test", proj), true, "gradle test in the Android project")
    eq(offered("gradle run", jvm), true, "gradle run in a JVM project")
  end)
end)

test("android: variant tasks, the task list, overseer tags and the tasks that need a device", function()
  with_android({}, {}, function(a)
    eq(a.variant_task("assemble"), "assembleDebug", "assemble")
    eq(a.task_list(), {
      "assembleDebug",
      "installDebug",
      "test",
      "connectedAndroidTest",
      "lint",
      "clean",
      "bundleRelease",
    }, "default list")
    eq(a.task_tag("assembleDebug"), "BUILD", "assemble tag")
    eq(a.task_tag(":app:installDebug"), "RUN", "install tag")
    eq(a.task_tag("testDebugUnitTest"), "TEST", "test tag")
    eq(a.task_tag("connectedAndroidTest"), "TEST", "connected tag")
    eq(a.task_tag("clean"), "CLEAN", "clean tag")
    eq(a.task_tag("lint"), nil, "lint has no tag")
    eq(a.needs_device("installDebug"), true, "install needs a device")
    eq(a.needs_device(":app:connectedDebugAndroidTest"), true, "connected tests need a device")
    eq(a.needs_device("uninstallAll"), true, "uninstall needs a device")
    eq(a.needs_device("assembleDebug"), false, "assemble does not")
  end)
  with_android({ variant = "freeRelease", module = "app", gradle_tasks = { "lint", "dependencies" } }, {}, function(a)
    eq(a.variant_task("assemble"), ":app:assembleFreeRelease", "variant and module")
    local list = a.task_list()
    eq(list[1], ":app:assembleFreeRelease", "first task")
    eq(list[2], ":app:installFreeRelease", "second task")
    eq(list[#list], "dependencies", "config.android.gradle_tasks at the end, without duplicates")
    eq(#list, 8, "one more task")
  end)
end)

test(
  "android: adb devices, emulator -list-avds and logcat lines are parsed; logcat follows the app's processes",
  function()
    local a = require("codeart.android")
    eq(
      a.parse_devices(table.concat({
        "* daemon not running; starting now at tcp:5037",
        "* daemon started successfully",
        "List of devices attached",
        "emulator-5554          device product:sdk_gphone64_arm64 model:sdk_gphone64_arm64 device:emu64a transport_id:1",
        "R58N12ABCDE            unauthorized usb:1-1 transport_id:2",
        "192.168.1.20:5555      offline",
        "",
      }, "\n")),
      {
        { serial = "emulator-5554", state = "device", model = "sdk_gphone64_arm64", emulator = true },
        { serial = "R58N12ABCDE", state = "unauthorized", emulator = false },
        { serial = "192.168.1.20:5555", state = "offline", emulator = false },
      },
      "adb devices -l"
    )
    eq(
      a.parse_avds("INFO    | Storing crashdata in: /tmp/android/emu-crash.db\nPixel_8_API_35\r\nSmall_Phone\n\n"),
      { "Pixel_8_API_35", "Small_Phone" },
      "emulator -list-avds"
    )
    eq(
      { a.parse_logcat_line("12-08 21:00:00.123  4242  4250 W Hello   : a: b") },
      { "4242", "4250", "W", "Hello", "a: b" },
      "threadtime line"
    )
    eq(a.parse_logcat_line("--------- beginning of main"), nil, "separator")
    local f = { package = "dev.codeart.sample", pids = { ["4242"] = true } }
    eq(a.logcat_keep(f, "12-08 21:00:00.000  4242  4242 W Hello   : app"), true, "the app's pid")
    eq(a.logcat_keep(f, "12-08 21:00:00.000   999   999 W Other   : other"), false, "another app")
    eq(a.logcat_keep(f, "--------- beginning of main"), false, "separators when following one app")
    eq(
      a.logcat_keep(
        f,
        "12-08 21:00:01.000  1000  1100 I ActivityManager: Start proc 5151:dev.codeart.sample/u0a123 for top-activity {dev.codeart.sample/.Main}"
      ),
      false,
      "the ActivityManager line itself"
    )
    eq(
      a.logcat_keep(f, "12-08 21:00:01.100  5151  5151 E Hello   : restarted"),
      true,
      "the new process after a restart"
    )
    a.logcat_keep(
      f,
      "12-08 21:00:02.000  1000  1100 I ActivityManager: Start proc 6161:dev.codeart.sample:remote/u0a123"
    )
    eq(f.pids["6161"], true, "a :remote process of the app")
    a.logcat_keep(f, "12-08 21:00:02.000  1000  1100 I ActivityManager: Start proc 7171:dev.codeart.samplex/u0a124")
    eq(f.pids["7171"], nil, "another app whose id starts the same")
    local all = { package = nil, pids = {} }
    eq(a.logcat_keep(all, "12-08 21:00:00.000   999   999 W Other   : other"), true, "every app without a package")
    eq(a.logcat_cmd("adb", "S", "W", true), {
      "adb",
      "-s",
      "S",
      "logcat",
      "-v",
      "threadtime",
      "-T",
      "1000",
      "ActivityManager:I",
      "*:W",
    }, "logcat at W keeps ActivityManager's Start proc lines")
    eq(a.logcat_cmd("adb", "S", "D", true)[9], "*:D", "no ActivityManager filter at D")
    eq(a.logcat_cmd("adb", "S", "E", false)[9], "*:E", "no ActivityManager filter without a package")
  end
)

---A stand-in SDK whose adb answers devices, pidof, logcat, monkey and
---version, and whose emulator lists two AVDs; both log their arguments.
local function android_box(extra_settings)
  local box = new_box()
  local sdk = vim.fs.joinpath(box.dir, "sdk")
  local log = vim.fs.joinpath(box.dir, "android.log")
  local adb_script = [[#!/bin/sh
echo "adb $*" >> "$CODEART_ANDROID_LOG"
if [ "$1" = "-s" ]; then serial="$2"; shift 2; fi
case "$1" in
  version) echo "Android Debug Bridge version 1.0.41" ;;
  devices)
    echo "List of devices attached"
    case "$CODEART_ADB_DEVICE_SET" in
      two)
        echo "emulator-5554          device product:sdk_gphone64 model:sdk_gphone64 transport_id:1"
        echo "emulator-5556          device product:sdk_gphone64 model:Pixel_Tablet transport_id:2"
        ;;
      none) ;;
      *)
        echo "emulator-5554          device product:sdk_gphone64 model:sdk_gphone64 transport_id:1"
        echo "R58N12ABCDE            unauthorized usb:1-1 transport_id:2"
        ;;
    esac
    ;;
  shell)
    case "$2" in
      pidof) echo "4242" ;;
      monkey) echo "Events injected: 1" ;;
      getprop) echo "1" ;;
    esac
    ;;
  logcat)
    echo "--------- beginning of main"
    echo "12-08 21:00:00.000  4242  4242 W Hello   : from the app"
    echo "12-08 21:00:00.100   999   999 W Other   : from another app"
    echo "12-08 21:00:01.000  1000  1100 I ActivityManager: Start proc 5151:dev.codeart.sample/u0a123 for activity"
    echo "12-08 21:00:01.100  5151  5151 E Hello   : from the restarted app"
    ;;
esac
exit 0
]]
  local emulator_script = [[#!/bin/sh
echo "emulator $*" >> "$CODEART_ANDROID_LOG"
if [ "$1" = "-list-avds" ]; then
  echo "INFO    | Storing crashdata in: /tmp/emu-crash.db"
  echo "Pixel_Test"
  echo "Small_Phone"
fi
exit 0
]]
  fake_sdk(sdk, adb_script, emulator_script)
  local proj = android_project(vim.fs.joinpath(box.dir, "proj"))
  -- gradlew: logs its arguments and the device it was given.
  write(
    vim.fs.joinpath(proj, "gradlew"),
    '#!/bin/sh\necho "gradlew $* serial=$ANDROID_SERIAL" >> "$CODEART_ANDROID_LOG"\nexit 0\n'
  )
  vim.uv.fs_chmod(vim.fs.joinpath(proj, "gradlew"), 493)
  write(
    box.user_file,
    'return { languages = { "lua" }, config = { extras = { android = true }, android = { logcat_level = "W", emulator_args = { "-no-window" } } }'
      .. (extra_settings or "")
      .. " }\n"
  )
  box.env = { ANDROID_HOME = sdk, ANDROID_SDK_ROOT = "", CODEART_ANDROID_LOG = log }
  return box, proj, sdk, log
end

test("android: with a stand-in SDK, devices, the emulator, logcat, run and the Gradle tasks work", function()
  if vim.fn.has("win32") == 1 then
    error("SKIP the stand-in adb, emulator and gradlew are shell scripts", 0)
  end
  local box, proj, sdk, log = android_box()
  local file = vim.fs.joinpath(proj, "app", "src", "main", "java", "dev", "codeart", "sample", "Main.java")
  local r = boot(
    box,
    string.format(
      [[
vim.cmd.edit(%q)
local a = require("codeart.android")
R.sdk = a.sdk(a.root())
R.adb = a.tool("adb", a.root())
R.root = a.root()
R.package = a.package()
R.avds = a.avds(a.tool("emulator"))
a.device(function(serial) R.auto_serial = serial end)
R.env_serial = a.env(a.root()).ANDROID_SERIAL
a.emulator("Pixel_Test")
vim.cmd("CodeArtAndroid info")
vim.cmd("CodeArtAndroid bogus")
R.complete = vim.fn.getcompletion("CodeArtAndroid lo", "cmdline")
R.complete_levels = vim.fn.getcompletion("CodeArtAndroid logcat ", "cmdline")
_G.__codeart_async = function(R, done)
  -- The dashboard may have taken the window since; the file again.
  vim.cmd.edit(%q)
  local function finish()
    local buf = a.logcat_buf()
    R.logcat = buf and vim.api.nvim_buf_get_lines(buf, 0, -1, false) or {}
    R.logcat_running = a.logcat_running()
    done()
  end
  -- logcat (the stand-in prints five lines and exits).
  a.logcat_start()
  vim.wait(10000, function()
    local buf = a.logcat_buf()
    if not buf then return false end
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    return lines[#lines]:find("logcat ended", 1, true) ~= nil
  end)
  -- Templates in <leader>Rp.
  require("codeart.run").templates(R.root, function(templates)
    R.templates = vim.tbl_map(function(t) return t.name end, templates)
    -- Run: installDebug through overseer, then the app is started.
    a.run()
    vim.wait(20000, function()
      local text = table.concat(vim.fn.readfile(vim.env.CODEART_ANDROID_LOG), "\n")
      return text:find("monkey", 1, true) ~= nil
    end)
    a.gradle("assembleDebug", function(ok)
      R.gradle_ok = ok
      finish()
    end)
  end)
end
]],
      file,
      file
    )
  )
  eq(r.sdk, sdk, "SDK from ANDROID_HOME")
  eq(r.adb, vim.fs.joinpath(sdk, "platform-tools", "adb"), "adb")
  eq(vim.uv.fs_realpath(r.root), vim.uv.fs_realpath(proj), "project")
  eq(r.package, "dev.codeart.sample", "application id")
  eq(r.avds, { "Pixel_Test", "Small_Phone" }, "AVDs")
  eq(r.auto_serial, "emulator-5554", "the only ready device is used without asking")
  eq(r.env_serial, "emulator-5554", "Gradle gets ANDROID_SERIAL")
  check(has_note(r, "Starting the Pixel_Test emulator"), vim.inspect(r.notes))
  check(has_note(r, "Application id: dev%.codeart%.sample"), vim.inspect(r.notes))
  check(has_note(r, 'Unknown :CodeArtAndroid action "bogus"', vim.log.levels.WARN), vim.inspect(r.notes))
  eq(r.complete, { "logcat" }, "action completion")
  eq(r.complete_levels, { "V", "D", "I", "W", "E", "F" }, "level completion")
  -- logcat: only the app's lines, the restarted process included.
  local body = table.concat(r.logcat, "\n")
  check(body:find("from the app", 1, true), body)
  check(body:find("from the restarted app", 1, true), body)
  check(not body:find("from another app", 1, true), body)
  check(body:find("logcat dev.codeart.sample on emulator-5554, W and up", 1, true), body)
  eq(r.logcat_running, false, "logcat ended with adb")
  local text = read(log)
  check(text:find("emulator -avd Pixel_Test -no-window", 1, true), text)
  check(text:find("adb -s emulator-5554 shell pidof dev.codeart.sample", 1, true), text)
  check(text:find("adb -s emulator-5554 logcat -v threadtime -T 1000 ActivityManager:I *:W", 1, true), text)
  -- Templates: the Android tasks, the java pack's gradle build but not its gradle run.
  for _, name in ipairs({ "android: assembleDebug", "android: installDebug", "android: lint", "gradle build" }) do
    check(vim.tbl_contains(r.templates, name), name .. " in " .. vim.inspect(r.templates))
  end
  check(not vim.tbl_contains(r.templates, "gradle run"), vim.inspect(r.templates))
  -- run: installDebug on the device, then monkey starts the launcher activity.
  check(text:find("gradlew installDebug serial=emulator-5554", 1, true), text)
  check(
    text:find("adb -s emulator-5554 shell monkey -p dev.codeart.sample -c android.intent.category.LAUNCHER 1", 1, true),
    text
  )
  check(has_note(r, "Started dev%.codeart%.sample on emulator%-5554"), vim.inspect(r.notes))
  eq(r.gradle_ok, true, "assembleDebug through overseer")
  check(text:find("gradlew assembleDebug serial=emulator-5554", 1, true), text)
end)

test("android: overseer android: templates pick the device before Gradle starts", function()
  if vim.fn.has("win32") == 1 then
    error("SKIP the stand-in adb and gradlew are shell scripts", 0)
  end
  local box, proj, _, log = android_box()
  local r = boot(
    box,
    string.format(
      [[
_G.__codeart_async = function(R, done)
  local file = %q
  vim.cmd.edit(file)
  local a = require("codeart.android")
  local overseer = require("overseer")
  local root = a.root()
  -- vim.ui.select answers with the item whose serial is `answer`, or
  -- cancels when answer is nil; prompts records each prompt.
  local answer, prompts = nil, {}
  vim.ui.select = function(items, opts, cb)
    prompts[#prompts + 1] = opts.prompt
    for _, item in ipairs(items) do
      if answer ~= nil and type(item) == "table" and item.serial == answer then
        return cb(item)
      end
    end
    cb(nil)
  end
  local function gradle_runs()
    local runs = {}
    for _, line in ipairs(vim.fn.filereadable(vim.env.CODEART_ANDROID_LOG) == 1 and vim.fn.readfile(vim.env.CODEART_ANDROID_LOG) or {}) do
      if line:find("^gradlew ") then
        runs[#runs + 1] = line
      end
    end
    return runs
  end
  local function wait_runs(n)
    vim.wait(15000, function()
      return #gradle_runs() >= n
    end)
    vim.wait(300)
  end
  -- Run an "android: <task>" template the way <leader>Rp does, then rerun it.
  local done_step
  local function run_template(key, name, rerun)
    local run = require("codeart.run")
    run.templates(root, function(templates)
      for _, t in ipairs(templates) do
        if t.name == name then
          run.start(t, root, function()
            wait_runs(1)
            if rerun then
              run.rerun()
              wait_runs(2)
            end
            R[key] = { runs = gradle_runs(), prompts = vim.deepcopy(prompts) }
            os.remove(vim.env.CODEART_ANDROID_LOG)
            prompts = {}
            done_step()
          end)
          return
        end
      end
      R.missing = name
      done_step()
    end)
  end
  local steps = {}
  local index = 0
  done_step = function()
    index = index + 1
    steps[index]()
  end
  steps = {
    -- 1. Two devices, none picked: the picker asks; the second is chosen.
    function()
      vim.env.CODEART_ADB_DEVICE_SET = "two"
      a.state.serial = nil
      answer = "emulator-5556"
      run_template("two_none_picked", "android: installDebug")
    end,
    -- 2. Two devices, the picked one disconnected: ask again, do not reuse it.
    function()
      vim.env.CODEART_ADB_DEVICE_SET = "two"
      a.state.serial = "R58N12ABCDE"
      answer = "emulator-5554"
      run_template("two_stale", "android: connectedAndroidTest")
    end,
    -- 3. The picker is cancelled: Gradle does not start.
    function()
      vim.env.CODEART_ADB_DEVICE_SET = "two"
      a.state.serial = nil
      answer = nil
      run_template("two_cancelled", "android: installDebug")
    end,
    -- 4. Two devices, none picked, a task that needs no device: no prompt.
    function()
      vim.env.CODEART_ADB_DEVICE_SET = "two"
      a.state.serial = nil
      answer = nil
      run_template("no_device_needed", "android: assembleDebug")
    end,
    -- 5. One ready device, and a rerun: used without asking, both times.
    function()
      vim.env.CODEART_ADB_DEVICE_SET = ""
      a.state.serial = nil
      answer = nil
      run_template("one_device_rerun", "android: installDebug", true)
    end,
    function()
      done()
    end,
  }
  done_step()
end
]],
      vim.fs.joinpath(proj, "app", "src", "main", "java", "dev", "codeart", "sample", "Main.java")
    )
  )
  local function case(key)
    local c = r[key]
    check(c ~= nil, key .. " ran: " .. vim.inspect(r.missing))
    return c or { runs = {}, prompts = {} }
  end
  local c = case("two_none_picked")
  eq(c.prompts, { "Android device:" }, "two devices, none picked: the picker asks")
  eq(c.runs, { "gradlew installDebug serial=emulator-5556" }, "installDebug gets the picked device")
  c = case("two_stale")
  eq(c.prompts, { "Android device:" }, "the picked device disconnected: the picker asks again")
  eq(c.runs, { "gradlew connectedAndroidTest serial=emulator-5554" }, "not the disconnected serial")
  c = case("two_cancelled")
  eq(c.prompts, { "Android device:" }, "cancelled: the picker asked once")
  eq(c.runs, {}, "cancelled: Gradle did not start")
  check(
    has_note(r, "android: installDebug was not started: no Android device was picked", vim.log.levels.WARN),
    vim.inspect(r.notes)
  )
  c = case("no_device_needed")
  eq(c.prompts, {}, "assembleDebug does not ask for a device")
  eq(#c.runs, 1, "assembleDebug ran")
  check(c.runs[1]:find("^gradlew assembleDebug serial=$") ~= nil, vim.inspect(c.runs))
  c = case("one_device_rerun")
  eq(c.prompts, {}, "one ready device: no prompt, also on a rerun")
  eq(
    c.runs,
    { "gradlew installDebug serial=emulator-5554", "gradlew installDebug serial=emulator-5554" },
    "both runs on it"
  )
end)

test("android: without overseer, Gradle runs in a terminal split", function()
  if vim.fn.has("win32") == 1 then
    error("SKIP the stand-in gradlew is a shell script", 0)
  end
  local box, proj, _, log = android_box(", disable_plugins = { overseer = true }")
  local r = boot(
    box,
    string.format(
      [[
_G.__codeart_async = function(R, done)
  vim.cmd.edit(%q)
  require("codeart.android").gradle("lint", function(ok)
    R.ok = ok
    R.terminals = #vim.tbl_filter(function(b) return vim.bo[b].buftype == "terminal" end, vim.api.nvim_list_bufs())
    R.overseer = package.loaded["overseer"] ~= nil
    done()
  end)
end
]],
      vim.fs.joinpath(proj, "app", "build.gradle.kts")
    )
  )
  eq(r.ok, true, "lint ran")
  eq(r.terminals, 1, "a terminal buffer")
  eq(r.overseer, false, "overseer not loaded")
  check(read(log):find("gradlew lint", 1, true), read(log))
end)

test("android: without an SDK the keys warn with what to set", function()
  local box = new_box()
  write(box.user_file, "return { config = { extras = { android = true } } }\n")
  local win = vim.fn.has("win32") == 1
  box.env = {
    ANDROID_HOME = "",
    ANDROID_SDK_ROOT = "",
    -- No SDK in the usual folders either; the plugins stay where they are.
    XDG_DATA_HOME = vim.fs.dirname(vim.fn.stdpath("data")),
    HOME = box.dir,
    LOCALAPPDATA = box.dir,
    PATH = win and ((vim.env.SystemRoot or "C:\\Windows") .. "\\System32") or "/usr/bin:/bin",
  }
  local r = boot(
    box,
    [[
local a = require("codeart.android")
R.sdk = a.sdk(nil)
a.pick_device()
a.emulator()
vim.cmd("CodeArtAndroid gradle")
]]
  )
  eq(r.sdk, nil, "no SDK")
  check(has_note(r, "adb was not found: no Android SDK%. Set ANDROID_HOME", vim.log.levels.WARN), vim.inspect(r.notes))
  check(has_note(r, "emulator was not found", vim.log.levels.WARN), vim.inspect(r.notes))
  check(has_note(r, "Not in an Android project", vim.log.levels.WARN), vim.inspect(r.notes))
end)

test("android: :checkhealth codeart has an Android extra section", function()
  if vim.fn.has("win32") == 1 then
    error("SKIP the stand-in adb is a shell script", 0)
  end
  local box, proj = android_box()
  local r = boot(
    box,
    string.format(
      [[
vim.cmd.cd(%q)
R.health = run_checkhealth()
]],
      proj
    )
  )
  check(r.health:find("Android extra", 1, true), r.health)
  check(r.health:find("android: on", 1, true), r.health)
  check(r.health:find("Android SDK: ", 1, true), r.health)
  check(r.health:find("Android Debug Bridge version 1.0.41", 1, true), r.health)
  check(r.health:find("virtual devices: Pixel_Test, Small_Phone", 1, true), r.health)
  check(r.health:find("application id dev.codeart.sample", 1, true), r.health)
  check(r.health:find('Add "kotlin"', 1, true), r.health)
end)

test("extras: notebooks adds jupytext, molten and quarto with keys on <leader>j, loaded only when used", function()
  local box = new_box()
  write(box.user_file, "return { config = { extras = { notebooks = true } } }\n")
  local r = boot(box, EXTRAS_PROBE)
  for _, name in ipairs({ "jupytext.nvim", "molten-nvim", "quarto-nvim", "otter.nvim" }) do
    eq(r.specs[name], true, name)
  end
  eq(r.specs["codecompanion.nvim"], false, "codecompanion")
  eq(r.specs["flash.nvim"], false, "flash")
  for _, k in ipairs({ "ji", "jr", "jr_x", "jl", "ja", "jR", "jo", "jh", "jn", "jp" }) do
    eq(r.maps[k], true, "map " .. k)
  end
  eq(r.ipynb_read, true, "BufReadCmd for *.ipynb")
  eq(r.jupytext_loaded, false, "jupytext loaded at startup")
  eq(r.quarto_loaded, false, "quarto loaded at startup")
  eq(r.otter_loaded, false, "otter loaded at startup")
  eq(r.molten_loaded, false, "molten loaded at startup")
  eq(r.issues, {}, "issues")
end)

test("extras: notebooks off adds none of its plugins, maps or *.ipynb handler", function()
  local r = boot(new_box(), EXTRAS_PROBE)
  eq(r.ipynb_read, false, "BufReadCmd for *.ipynb")
  eq(r.molten_loaded, false, "molten loaded")
  for _, k in ipairs({ "ji", "jr", "jr_x", "jl", "ja", "jR", "jo", "jh", "jn", "jp" }) do
    eq(r.maps[k], false, "map " .. k)
  end
end)

test("extras: disable_plugins drops one notebooks plugin; a misspelled config.notebooks key is reported", function()
  local box = new_box()
  write(
    box.user_file,
    "return { disable_plugins = { molten = true, quarto = true }, config = { extras = { notebooks = true } } }\n"
  )
  local r = boot(box, EXTRAS_PROBE)
  eq(r.specs["molten-nvim"], false, "molten")
  eq(r.specs["quarto-nvim"], false, "quarto")
  eq(r.specs["jupytext.nvim"], true, "jupytext")
  eq(r.maps.jr, false, "no <leader>jr without molten")
  local box2 = new_box()
  write(box2.user_file, 'return { config = { notebooks = { fromat = "markdown" } } }\n')
  local all = table.concat(boot(box2).issues, "\n")
  check(all:find("notebooks.fromat", 1, true) and all:find("format", 1, true), all)
end)

test("notebooks: config.notebooks.format picks the jupytext style, config.jupytext wins", function()
  local nb = require("codeart.notebooks")
  local function opts(config)
    local saved = package.loaded["codeart.settings"]
    package.loaded["codeart.settings"] = { config = config, disable_plugins = {} }
    local ok, res = pcall(nb.jupytext_opts)
    package.loaded["codeart.settings"] = saved
    assert(ok, res)
    return res
  end
  eq(opts({ notebooks = {} }), { style = "percent", output_extension = "auto" }, "default")
  eq(
    opts({ notebooks = { format = "markdown" } }),
    { style = "markdown", output_extension = "md", force_ft = "markdown" },
    "markdown"
  )
  eq(
    opts({ notebooks = { format = "quarto" } }),
    { style = "quarto", output_extension = "qmd", force_ft = "quarto" },
    "quarto"
  )
  eq(opts({ notebooks = { format = "markdown" }, jupytext = { style = "light" } }).style, "light", "config.jupytext")
end)

test("notebooks: cells in `# %%` scripts", function()
  local nb = require("codeart.notebooks")
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].filetype = "python"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
    "# %% [markdown]", -- 1
    "# # Title", -- 2
    "", -- 3
    "# %%", -- 4
    "import math", -- 5
    "x = 1", -- 6
    "", -- 7
    "# %% second cell", -- 8
    "", -- 9
    "print(x)", -- 10
    "", -- 11
    "", -- 12
    "# %% [raw]", -- 13
    "# raw", -- 14
    "#%%", -- 15
    "y = 2", -- 16
  })
  local cells = nb.cells(buf)
  eq(#cells, 5, "cells")
  local function span(c)
    return { c.start, c.first, c.last, c.code }
  end
  eq(span(cells[1]), { 1, 2, 2, false }, "markdown cell")
  eq(span(cells[2]), { 4, 5, 6, true }, "first code cell")
  eq(span(cells[3]), { 8, 10, 10, true }, "blank lines around the code are left out")
  eq(span(cells[4]), { 13, 14, 14, false }, "raw cell")
  eq(span(cells[5]), { 15, 16, 16, true }, "#%% without a space")
  eq(nb.cell_at(cells, 7).start, 4, "a blank line after the code belongs to its cell")
  eq(nb.cell_at(cells, 8).start, 8, "the marker line belongs to its own cell")
  vim.api.nvim_buf_delete(buf, { force = true })
  -- A script without markers is one cell; one with only code before the first marker keeps it.
  local plain = vim.api.nvim_create_buf(false, true)
  vim.bo[plain].filetype = "lua"
  vim.api.nvim_buf_set_lines(plain, 0, -1, false, { "local a = 1", "-- %%", "print(a)" })
  local pc = nb.cells(plain)
  eq(
    { pc[1].first, pc[1].last, pc[1].code, pc[2].first, pc[2].last },
    { 1, 1, true, 3, 3 },
    "code before the first marker"
  )
  vim.api.nvim_buf_set_lines(plain, 0, -1, false, { "print(1)", "print(2)" })
  eq({ nb.cells(plain)[1].first, nb.cells(plain)[1].last }, { 1, 2 }, "no markers: the whole file")
  vim.api.nvim_buf_delete(plain, { force = true })
end)

test("notebooks: cells in Markdown and Quarto files are the fenced code blocks", function()
  local nb = require("codeart.notebooks")
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].filetype = "quarto"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
    "---", -- 1
    "title: t", -- 2
    "---", -- 3
    "", -- 4
    "```{python}", -- 5
    "#| echo: false", -- 6
    "x = 1", -- 7
    "```", -- 8
    "", -- 9
    "````markdown", -- 10
    "```python", -- 11
    "not a cell", -- 12
    "```", -- 13
    "````", -- 14
    "~~~r", -- 15
    "y <- 2", -- 16
    "~~~", -- 17
    "```", -- 18
    "no language", -- 19
    "```", -- 20
  })
  local cells = nb.cells(buf)
  eq(#cells, 4, "fenced blocks: " .. vim.inspect(cells))
  eq({ cells[1].start, cells[1].first, cells[1].last, cells[1].lang }, { 5, 6, 7, "python" }, "{python}")
  eq(cells[2].lang, "markdown", "a block that holds fences")
  eq({ cells[3].start, cells[3].first, cells[3].last, cells[3].lang }, { 15, 16, 16, "r" }, "~~~r")
  eq(cells[4].code, false, "a fence without a language is not code")
  eq(nb.cell_at(cells, 8).start, 5, "the closing fence belongs to its block")
  eq(nb.cell_at(cells, 9), nil, "text between blocks")
  vim.api.nvim_buf_delete(buf, { force = true })
end)

test("notebooks: Markdown with python code is picked up, other Markdown is not", function()
  local nb = require("codeart.notebooks")
  local function has(lines)
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    local res = nb.markdown_has_code(buf)
    vim.api.nvim_buf_delete(buf, { force = true })
    return res
  end
  eq(has({ "# a", "```python", "x = 1", "```" }), true, "python")
  eq(has({ "```{r}", "1", "```" }), true, "{r}")
  eq(has({ "```julia", "1", "```" }), true, "julia")
  eq(has({ "```bash", "ls", "```", "```json", "{}", "```" }), false, "bash and json")
  eq(has({ "no code here" }), false, "no code")
end)

local function notebook_json(path)
  write(
    path,
    vim.json.encode({
      nbformat = 4,
      nbformat_minor = 5,
      metadata = {
        kernelspec = { name = "python3", display_name = "Python 3", language = "python" },
        language_info = { name = "python" },
      },
      cells = {
        { cell_type = "markdown", metadata = vim.empty_dict(), source = { "# Title" } },
        {
          cell_type = "code",
          metadata = vim.empty_dict(),
          execution_count = vim.NIL,
          outputs = {},
          source = { "x = 21\n", "print(x * 2)" },
        },
      },
    })
  )
end

local NOTEBOOK_PROBE = [[
vim.cmd.edit(vim.env.CODEART_TEST_NB)
vim.cmd("sleep 1500m")
R.ft = vim.bo.filetype
R.buftype = vim.bo.buftype
R.modifiable = vim.bo.modifiable
R.lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
R.cells = #vim.tbl_filter(function(c)
  return c.code
end, require("codeart.notebooks").cells(0))
]]

---Open `nb` in a fresh box with the notebooks extra and return the probe.
local function open_notebook(extra_settings, env)
  local box = new_box()
  write(box.user_file, "return { config = { extras = { notebooks = true }" .. (extra_settings or "") .. " } }\n")
  local nb = vim.fs.joinpath(box.dir, "work", "nb.ipynb")
  notebook_json(nb)
  box.env = vim.tbl_extend("force", { CODEART_TEST_NB = nb }, env or {})
  local r = boot(box, NOTEBOOK_PROBE)
  r.path = nb
  return r
end

local function need_notebook_plugins()
  if not exists(vim.fs.joinpath(vim.fn.stdpath("data"), "lazy", "jupytext.nvim")) then
    error("SKIP jupytext.nvim is not installed (sync once with config.extras.notebooks = true)", 0)
  end
end

test("notebooks: without the jupytext command a notebook opens as read-only JSON and cannot be overwritten", function()
  need_notebook_plugins()
  if vim.fn.has("win32") == 1 then
    error("SKIP the PATH used here is a Unix one", 0)
  end
  local r = open_notebook(nil, { PATH = "/usr/bin:/bin" })
  eq(r.ft, "json", "filetype")
  eq(r.buftype, "nowrite", "buftype")
  eq(r.modifiable, false, "modifiable")
  check(table.concat(r.lines, "\n"):find('"cell_type"', 1, true), "the JSON is shown: " .. vim.inspect(r.lines))
  check(has_note(r, "jupytext command is not installed", WARN), "no warning: " .. vim.inspect(r.notes))
end)

test("notebooks: with jupytext a notebook opens as a `# %%` script and :w writes it back", function()
  need_notebook_plugins()
  if vim.fn.executable("jupytext") ~= 1 then
    error("SKIP the jupytext command is not installed", 0)
  end
  local r = open_notebook()
  eq(r.ft, "python", "filetype")
  check(vim.tbl_contains(r.lines, "# %% [markdown]"), "markdown cell: " .. vim.inspect(r.lines))
  eq(r.cells, 1, "code cells (jupytext's header comments are not one)")
  check(vim.tbl_contains(r.lines, "x = 21"), "code line: " .. vim.inspect(r.lines))
  -- Edit and save in a second Neovim, then read the notebook.
  local box = new_box()
  write(box.user_file, "return { config = { extras = { notebooks = true } } }\n")
  local nb = vim.fs.joinpath(box.dir, "work", "nb.ipynb")
  notebook_json(nb)
  box.env = { CODEART_TEST_NB = nb }
  boot(
    box,
    [[
vim.cmd.edit(vim.env.CODEART_TEST_NB)
vim.cmd("sleep 1500m")
vim.cmd("%s/x = 21/x = 22/")
vim.cmd("write")
vim.cmd("sleep 500m")
]]
  )
  local saved = vim.json.decode(read(nb))
  eq(#saved.cells, 2, "cells after saving")
  eq(table.concat(saved.cells[2].source), "x = 22\nprint(x * 2)", "edited code")
end)

test("notebooks: a markdown-format notebook opens as Markdown with the code in fences", function()
  need_notebook_plugins()
  if vim.fn.executable("jupytext") ~= 1 then
    error("SKIP the jupytext command is not installed", 0)
  end
  local r = open_notebook(', notebooks = { format = "markdown" }')
  eq(r.ft, "markdown", "filetype")
  check(vim.tbl_contains(r.lines, "```python"), "fenced code: " .. vim.inspect(r.lines))
  eq(r.cells, 1, "code cells")
end)

test("notebooks: the jupytext patch reads a notebook without a kernelspec", function()
  need_notebook_plugins()
  local nb = require("codeart.notebooks")
  vim.opt.rtp:append(vim.fs.joinpath(vim.fn.stdpath("data"), "lazy", "jupytext.nvim"))
  nb.patch_jupytext()
  local utils = require("jupytext.utils")
  local path = vim.fs.joinpath(TMP, "meta.ipynb")
  write(path, '{"cells": [], "metadata": {}, "nbformat": 4, "nbformat_minor": 5}')
  eq(utils.get_ipynb_metadata(path), { language = "python", extension = "py" }, "no metadata")
  write(path, '{"cells": [], "metadata": {"language_info": {"name": "R", "file_extension": ".r"}}}')
  eq(utils.get_ipynb_metadata(path), { language = "r", extension = "r" }, "language_info")
  write(path, '{"cells": [], "metadata": {"kernelspec": {"name": "deno", "language": "typescript"}}}')
  eq(utils.get_ipynb_metadata(path), { language = "typescript", extension = "ts" }, "kernelspec")
  write(path, "not json")
  eq(utils.get_ipynb_metadata(path).extension, "py", "unreadable file")
end)

local MOLTEN_PROBE = [[
vim.cmd.edit(vim.env.CODEART_TEST_NB)
local nb = require("codeart.notebooks")
R.ready = nb.ready()
if R.ready then
  nb.init_kernel()
  vim.cmd("sleep 6000m")
  R.kernels = vim.fn.MoltenRunningKernels(true)
  vim.api.nvim_win_set_cursor(0, { 2, 0 })
  nb.run_cell()
  vim.cmd("sleep 2500m")
  R.virt = {}
  for _, m in ipairs(vim.api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true })) do
    for _, l in ipairs(m[4].virt_lines or {}) do R.virt[#R.virt + 1] = l[1][1] end
  end
  R.provider = vim.g.molten_image_provider
end
]]

test("notebooks: molten starts a kernel and runs the cell under the cursor", function()
  need_notebook_plugins()
  local data = vim.fn.stdpath("data")
  if not exists(vim.fs.joinpath(data, "lazy", "molten-nvim")) then
    error("SKIP molten-nvim is not installed", 0)
  end
  local py = vim.fn.exepath("python3")
  if py == "" then
    error("SKIP no python3", 0)
  end
  local have = vim
    .system({
      py,
      "-c",
      "import importlib.util as u,sys;sys.exit(0 if all(u.find_spec(m) for m in ('pynvim','jupyter_client','ipykernel')) else 1)",
    })
    :wait(20000)
  if have.code ~= 0 then
    error("SKIP python3 has no pynvim, jupyter_client and ipykernel", 0)
  end
  local manifest = read(vim.fs.joinpath(data, "rplugin.vim")) or ""
  if not manifest:find("MoltenInit", 1, true) then
    error("SKIP molten-nvim is not registered (:UpdateRemotePlugins)", 0)
  end
  local box = new_box()
  write(box.user_file, "return { config = { extras = { notebooks = true } } }\n")
  local nb = vim.fs.joinpath(box.dir, "work", "demo.py")
  write(nb, "# %%\nx = 21\nprint(x * 2)\n\n# %%\nprint('second')\n")
  box.env = { CODEART_TEST_NB = nb }
  local r = boot(box, MOLTEN_PROBE)
  eq(r.ready, true, "ready")
  eq(r.kernels, { "python3" }, "running kernels")
  check(vim.tbl_contains(r.virt, "42"), "output below the cell: " .. vim.inspect(r.virt))
  eq(r.provider, "none", "no image backend in a headless Neovim")
end)

test("notebooks: molten is not started, with a warning that says what to install, when Python cannot run it", function()
  need_notebook_plugins()
  if vim.fn.has("win32") == 1 then
    error("SKIP the fake Python here is a shell script", 0)
  end
  local function ready_with(python_script)
    local box = new_box()
    local fake = vim.fs.joinpath(box.dir, "fakepython")
    write(fake, python_script)
    vim.fn.setfperm(fake, "rwxr-xr-x")
    write(
      box.user_file,
      'return { config = { extras = { notebooks = true }, notebooks = { python = "' .. fake .. '" } } }\n'
    )
    return boot(box, "R.ready = require('codeart.notebooks').ready()\n")
  end
  local r = ready_with("#!/bin/sh\nexit 1\n")
  eq(r.ready, false, "ready with a Python that cannot run")
  check(has_note(r, "Could not run", WARN), "warning: " .. vim.inspect(r.notes))
  check(has_note(r, "pip install pynvim jupyter_client", WARN), "install command: " .. vim.inspect(r.notes))
  local r2 = ready_with(
    '#!/bin/sh\necho \'{"version":[3,12,0],"have":{"pynvim":false,"jupyter_client":true,"ipykernel":true}}\'\n'
  )
  eq(r2.ready, false, "ready without pynvim")
  check(has_note(r2, "needs pynvim", WARN), "warning: " .. vim.inspect(r2.notes))
  eq(#vim.tbl_filter(function(n)
    return n.level == ERROR
  end, r2.notes), 0, "no error notifications")
end)

test("setup wizard: picking the extras and unticking overseer", function()
  local box = new_box()
  boot(box)
  local answers = {
    "^Done",
    "^enfocado$",
    "^Yes, use",
    "^Telescope",
    "^neo%-tree",
    "%[ %] editing extra",
    "%[ %] git extra",
    "%[x%] overseer",
    "^Done",
    "^Yes",
    "^Write",
  }
  local r = boot(box, wizard_probe(answers))
  eq(r.result.status, "written", "status")
  local s = load_settings(box.user_file)
  eq(s.extras.editing, true, "extras.editing")
  eq(s.extras.git, true, "extras.git")
  eq(s.plugins.enabled.overseer, false, "plugins.enabled.overseer")
  eq(boot(box).issues, {}, "issues after writing")
end)

test(":checkhealth codeart: run, extras and rollback sections", function()
  local box = new_box()
  write(box.user_file, "return { disable_plugins = { grug_far = true }, config = { extras = { editing = true } } }\n")
  local h = boot(box, HEALTH_PROBE).health
  for _, want in ipairs({
    "Running and building %(overseer%)",
    ":CodeArtRun, :CodeArtBuild and <leader>R are ready",
    "Extras %(config%.extras%)",
    "editing: on: flash%.nvim, nvim%-treesitter%-textobjects, grug%-far%.nvim %(off: disable_plugins%.grug_far%)",
    "git: off %(config%.extras%.git = true turns it on%)",
  }) do
    check(h:find(want), "missing in health: " .. want .. "\n" .. h)
  end
  local box2 = new_box()
  write(box2.user_file, "return { disable_plugins = { overseer = true } }\n")
  local h2 = boot(box2, HEALTH_PROBE).health
  check(h2:find("Run and build are off %(disable_plugins%.overseer = true%)"), h2)
end)

-- Rollback: repos from new_repos() with a lazy-lock.json.
local function rollback_repos()
  local repos = new_repos()
  write(vim.fs.joinpath(repos.up, "lazy-lock.json"), '{ "a": 1 }\n')
  git(repos.up, "add", "lazy-lock.json")
  git(repos.up, "commit", "-qm", "lock")
  git(repos.up, "push", "-q", "origin", "HEAD:main")
  git(repos.local_, "pull", "-q", "--ff-only")
  function repos.rollback(extra)
    local notes, result = {}, nil
    update.rollback(vim.tbl_extend("force", {
      root = repos.local_,
      sync = false,
      snapshot_dir = repos.snapshots,
      confirm = true,
      index = 1,
      notify = function(msg, level)
        notes[#notes + 1] = { msg = msg, level = level or 2 }
      end,
      on_done = function(res)
        result = res
      end,
    }, extra or {}))
    result = result or {}
    result.notes = notes
    return result
  end
  return repos
end

test("update: a snapshot is saved before a fast-forward; only the last three are kept", function()
  local repos = rollback_repos()
  local before = repos.head()
  repos.push_change("lazy-lock.json", '{ "a": 2 }\n')
  eq(repos.run().status, "updated", "status")
  local snaps = update.snapshots(repos.snapshots)
  eq(#snaps, 1, "snapshots")
  eq(snaps[1].commit, before, "snapshot commit")
  eq(snaps[1].lock, '{ "a": 1 }\n', "snapshot lock")
  check(
    update.describe_snapshot(snaps[1]):find("^CodeArt %(" .. before:sub(1, 7) .. "%), saved %d+%-%d+%-%d+ %d+:%d+$"),
    update.describe_snapshot(snaps[1])
  )
  for i = 3, 6 do
    repos.push_change("a.txt", tostring(i) .. "\n")
    repos.run()
  end
  eq(#update.snapshots(repos.snapshots), 3, "snapshots kept")
  -- Up to date: no new snapshot.
  local newest = update.snapshots(repos.snapshots)[1].file
  repos.run()
  eq(update.snapshots(repos.snapshots)[1].file, newest, "snapshot on an up-to-date run")
end)

test("update rollback: restores the commit and lazy-lock.json on a clean tree", function()
  local repos = rollback_repos()
  local before = repos.head()
  repos.push_change("lazy-lock.json", '{ "a": 2 }\n')
  repos.run()
  check(repos.head() ~= before, "not updated")
  local r = repos.rollback()
  eq(r.status, "rolled_back", "status: " .. vim.inspect(r.notes))
  eq(repos.head(), before, "HEAD")
  eq(read(vim.fs.joinpath(repos.local_, "lazy-lock.json")), '{ "a": 1 }\n', "lazy-lock.json")
  eq(git(repos.local_, "status", "--porcelain", "--untracked-files=no"), "", "tree clean")
  check(r.notes[1].msg:find("rolled back", 1, true), r.notes[1].msg)
  -- :CodeArtUpdate brings it forward again.
  eq(repos.run().status, "updated", "update after rollback")
  eq(repos.head(), repos.head(repos.up), "HEAD after update")
end)

test("update rollback: refuses on a dirty tree and changes nothing", function()
  local repos = rollback_repos()
  repos.push_change("a.txt", "new\n")
  repos.run()
  local head = repos.head()
  write(vim.fs.joinpath(repos.local_, "b.txt"), "mine\n")
  local r = repos.rollback()
  eq(r.status, "refused", "status")
  check(r.reason:find("b.txt", 1, true), r.reason)
  eq(repos.head(), head, "HEAD")
  eq(read(vim.fs.joinpath(repos.local_, "b.txt")), "mine\n", "local change")
end)

test("update rollback: refuses with local commits; untracked files do not count", function()
  local repos = rollback_repos()
  repos.push_change("a.txt", "new\n")
  repos.run()
  write(vim.fs.joinpath(repos.local_, "untracked.lua"), "return {}\n")
  write(vim.fs.joinpath(repos.local_, "b.txt"), "committed\n")
  git(repos.local_, "commit", "-qam", "mine")
  local r = repos.rollback()
  eq(r.status, "refused", "status")
  check(r.reason:find("local commit", 1, true), r.reason)
  git(repos.local_, "reset", "-q", "--hard", "HEAD~1")
  local r2 = repos.rollback()
  eq(r2.status, "rolled_back", "status with only an untracked file")
  eq(read(vim.fs.joinpath(repos.local_, "untracked.lua")), "return {}\n", "untracked file kept")
end)

test("update rollback: no snapshot yet, or a cancelled confirmation, changes nothing", function()
  local repos = rollback_repos()
  eq(repos.rollback().status, "no_snapshot", "status")
  repos.push_change("a.txt", "new\n")
  repos.run()
  local head = repos.head()
  local r = repos.rollback({
    confirm = function(_, cb)
      cb(false)
    end,
  })
  eq(r.status, "cancelled", "status")
  eq(repos.head(), head, "HEAD")
end)

------------------------------------------------------------------------------
-- 2.8: the user/ folder
------------------------------------------------------------------------------

-- Every file under `dir`, relative, sorted.
local function tree(dir)
  local out = {}
  if not uv.fs_lstat(dir) then
    return out
  end
  for name, kind in vim.fs.dir(dir, { depth = 10 }) do
    if kind ~= "directory" then
      out[#out + 1] = name
    end
  end
  table.sort(out)
  return out
end

local USER_PROBE = [[
local uc = require("codeart.user_config")
R.migration = uc.migration
R.migration_error = uc.migration_error
R.source_path = uc.source
R.langs = vim.deepcopy(require("codeart.languages").names)
R.step_h = require("codeart.settings").config.resize.step_h
]]

test("user/plugins: specs add plugins and change built-in ones; broken files are reported", function()
  local box = new_box()
  local plug = vim.fs.joinpath(box.dir, "localplug")
  write(vim.fs.joinpath(plug, "lua", "codeart_localplug.lua"), "return { ok = true }\n")
  write(
    vim.fs.joinpath(box.user_dir, "plugins", "a.lua"),
    string.format('return { dir = %q, name = "codeart-localplug" }\n', plug)
  )
  write(vim.fs.joinpath(box.user_dir, "plugins", "b.lua"), 'return { { "folke/tokyonight.nvim", enabled = false } }\n')
  write(vim.fs.joinpath(box.user_dir, "plugins", "c.lua"), "error('broken plugin file')\n")
  write(vim.fs.joinpath(box.user_dir, "plugins", "d.lua"), "return 42\n")
  write(vim.fs.joinpath(box.user_dir, "plugins", "notes.txt"), "ignored\n")
  local r = boot(
    box,
    [[
local cfg = require("lazy.core.config")
R.local_plugin = cfg.plugins["codeart-localplug"] ~= nil
R.tokyonight_active = cfg.plugins["tokyonight.nvim"] ~= nil
R.tokyonight_disabled = cfg.spec.disabled["tokyonight.nvim"] ~= nil
R.loaded_files = #require("codeart.user_config").plugin_files
R.enfocado = cfg.plugins["nvim-enfocado"] ~= nil
]]
  )
  check(r.local_plugin, "the new plugin is not in lazy.nvim")
  check(not r.tokyonight_active and r.tokyonight_disabled, "tokyonight was not turned off")
  check(r.enfocado, "built-in plugins are still there")
  eq(r.loaded_files, 2, "loaded files")
  check(has_note(r, "Error in .*c%.lua.*broken plugin file", ERROR), vim.inspect(r.notes))
  check(has_note(r, "d%.lua must return a lazy.nvim spec", ERROR), vim.inspect(r.notes))
end)

test("user/keymaps.lua and user/autocmds.lua run after CodeArt's", function()
  local box = new_box()
  write(
    vim.fs.joinpath(box.user_dir, "keymaps.lua"),
    'vim.g.codeart_order = { "keymaps" }\nvim.keymap.set("n", "<leader>/", "<Cmd>echo \'mine\'<CR>")\n'
  )
  write(
    vim.fs.joinpath(box.user_dir, "autocmds.lua"),
    'local o = vim.g.codeart_order\no[#o + 1] = "autocmds"\nvim.g.codeart_order = o\nvim.api.nvim_create_augroup("MyCodeArtGroup", {})\n'
  )
  local r = boot(
    box,
    [[
R.order = vim.g.codeart_order
R.map = vim.fn.maparg("<leader>/", "n")
R.group = pcall(vim.api.nvim_get_autocmds, { group = "MyCodeArtGroup" })
]]
  )
  eq(r.order, { "keymaps", "autocmds" }, "order")
  check(r.map:find("mine", 1, true), "CodeArt's <leader>/ was not replaced: " .. tostring(r.map))
  check(r.group, "augroup missing")

  local box2 = new_box()
  write(vim.fs.joinpath(box2.user_dir, "keymaps.lua"), "error('bad keymaps')\n")
  local r2 = boot(box2, [[R.health = run_checkhealth()]])
  check(has_note(r2, "Error in .*keymaps%.lua.*bad keymaps", ERROR), vim.inspect(r2.notes))
  check(r2.health:find("Your files %(user/%)"), r2.health)
  check(r2.health:find("user/keymaps%.lua: .*bad keymaps"), r2.health)
end)

test(".gitignore ignores user/ and the 2.7 file names", function()
  local dir = vim.fs.joinpath(TMP, "ignore-check")
  vim.fn.mkdir(dir, "p")
  git(dir, "init", "-q")
  write(vim.fs.joinpath(dir, ".gitignore"), read(vim.fs.joinpath(ROOT, ".gitignore")))
  for _, f in ipairs({
    "user/settings.lua",
    "user/plugins/x.lua",
    "user/backup/codeart_settings.lua",
    "codeart_settings.lua",
    "codeart_settings.lua.bak",
    "languages/x.lua",
  }) do
    local code = sh({ "git", "check-ignore", "-q", f }, dir)
    eq(code, 0, f .. " ignored")
  end
  local code = sh({ "git", "check-ignore", "-q", "lua/codeart/user_config.lua" }, dir)
  eq(code, 1, "lua/ is not ignored")
end)

test("update rollback: to a version before 2.8, user/ files are copied where it reads them", function()
  local repos = rollback_repos()
  repos.push_change("a.txt", "new\n")
  repos.run()
  local user = vim.fs.joinpath(repos.local_, "user")
  write(vim.fs.joinpath(user, "settings.lua"), "return { mine = true }\n")
  write(vim.fs.joinpath(user, "languages", "zig.lua"), "return {}\n")
  write(vim.fs.joinpath(user, "keymaps.lua"), "\n")
  local r = repos.rollback()
  eq(r.status, "rolled_back", "status")
  eq(read(vim.fs.joinpath(repos.local_, "codeart_settings.lua")), "return { mine = true }\n", "settings copied")
  eq(read(vim.fs.joinpath(repos.local_, "languages", "zig.lua")), "return {}\n", "pack copied")
  eq(read(vim.fs.joinpath(user, "settings.lua")), "return { mine = true }\n", "user/ kept")
  check(r.summary:find("does not read user/keymaps.lua", 1, true), r.summary)

  -- A target that knows user/ (its .gitignore has /user/): nothing is copied.
  local repos2 = rollback_repos()
  write(vim.fs.joinpath(repos2.up, ".gitignore"), "/user/\n")
  git(repos2.up, "add", ".gitignore")
  git(repos2.up, "commit", "-qm", "ignore user")
  git(repos2.up, "push", "-q", "origin", "HEAD:main")
  repos2.run()
  repos2.push_change("a.txt", "new\n")
  repos2.run()
  write(vim.fs.joinpath(repos2.local_, "user", "settings.lua"), "return {}\n")
  local r2 = repos2.rollback()
  eq(r2.status, "rolled_back", "status (2.8 target)")
  check(not uv.fs_lstat(vim.fs.joinpath(repos2.local_, "codeart_settings.lua")), "settings copied for a 2.8 target")
end)

test("4.0 removals: v2 auto-conversion deprecation notice and health", function()
  local box = new_box()
  write(box.user_file, "return { disable_plugins = { catppuccin = false } }\n")
  local r = boot(
    box,
    [[
    local dep = require("codeart.deprecations")
    dep.notify_once()
    dep.notify_once()
    R.version = dep.REMOVAL
    R.health = run_checkhealth()
  ]]
  )
  eq(r.version, "4.0", "targets 4.0")
  eq(count_notes(r, "CodeArt 4%.0 will remove"), 1, "one-time notice shown once")
  check(r.health:find("v2", 1, true) ~= nil, "health reports v2 auto-conversion")
end)

test("remote: CODEART_REMOTE quits when the last UI leaves", function()
  local prev = vim.env.CODEART_REMOTE
  package.loaded["codeart.remote"] = nil
  vim.env.CODEART_REMOTE = nil
  local off = require("codeart.remote")
  check(not off.active(), "inactive without the env")
  off.setup()
  check(vim.fn.exists("#codeart_remote") == 0, "no autocmd when off")

  package.loaded["codeart.remote"] = nil
  vim.env.CODEART_REMOTE = "1"
  local on = require("codeart.remote")
  check(on.active(), "active when CODEART_REMOTE=1")
  on.setup()
  check(vim.fn.exists("#codeart_remote#UILeave") == 1, "UILeave autocmd")

  package.loaded["codeart.remote"] = nil
  vim.env.CODEART_REMOTE = "0"
  check(not require("codeart.remote").active(), "inactive when CODEART_REMOTE=0")
  vim.env.CODEART_REMOTE = prev
  package.loaded["codeart.remote"] = nil
end)

test("remote tuning: low-latency defaults only in remote sessions", function()
  local probe = [[
    R.ttimeoutlen = vim.o.ttimeoutlen
    R.timeoutlen = vim.o.timeoutlen
    R.animate = vim.g.snacks_animate
    R.detected = require("codeart.remote").detected()
    local lazy = require("lazy.core.config").plugins
    local be = lazy["better-escape.nvim"]
    R.better_escape = be ~= nil and be._.enabled ~= false
    local snacks = lazy["snacks.nvim"]
    R.snacks_verylazy = false
    for _, e in ipairs((snacks and snacks.event) or {}) do
      if tostring(e):find("VeryLazy", 1, true) then
        R.snacks_verylazy = true
      end
    end
    -- Load snacks as VeryLazy would and read its scroll setting.
    require("lazy").load({ plugins = { "snacks.nvim" } })
    local ok, Snacks = pcall(require, "snacks")
    R.scroll = ok and Snacks.config.scroll.enabled == true
  ]]
  local function run(env, settings)
    local box = new_box()
    box.env = vim.tbl_extend("force", { SSH_TTY = "", SSH_CONNECTION = "", CODEART_REMOTE = "" }, env or {})
    if settings then
      write(box.user_file, settings)
    end
    return boot(box, probe)
  end
  local smooth_on = "return { schema_version = 3, ui = { smooth_scroll = true }, editor = { better_escape = true } }\n"

  local local_ = run({}, smooth_on)
  eq(local_.detected, false, "not remote without SSH variables")
  local plain = run({})
  eq(plain.ttimeoutlen, local_.ttimeoutlen, "baseline ttimeoutlen")

  for _, env in ipairs({
    { SSH_TTY = "/dev/pts/0" },
    { SSH_CONNECTION = "10.0.0.1 5 10.0.0.2 22" },
    { CODEART_REMOTE = "1" },
  }) do
    local r = run(env, smooth_on)
    local label = vim.inspect(env)
    eq(r.detected, true, "remote detected " .. label)
    eq(r.ttimeoutlen, 10, "ttimeoutlen lowered " .. label)
    eq(r.timeoutlen, local_.timeoutlen, "timeoutlen unchanged " .. label)
    eq(r.better_escape, false, "better-escape skipped " .. label)
    eq(r.scroll, false, "smooth scroll off " .. label)
    eq(r.animate, false, "snacks animations off " .. label)
    eq(r.snacks_verylazy, false, "snacks not pulled in on VeryLazy " .. label)
  end

  -- Nothing changes when not remote, even with smooth scroll and better-escape on.
  eq(local_.better_escape, true, "better-escape on locally")
  eq(local_.scroll, true, "smooth scroll on locally")
  check(local_.animate ~= false, "snacks animations untouched locally")
  eq(local_.snacks_verylazy, true, "snacks loads on VeryLazy locally")

  -- Opt out entirely.
  local off = run(
    { SSH_TTY = "/dev/pts/0" },
    "return { schema_version = 3, ui = { smooth_scroll = true }, editor = { better_escape = true, remote_tuning = false } }\n"
  )
  eq(off.ttimeoutlen, local_.ttimeoutlen, "opt-out keeps ttimeoutlen")
  eq(off.better_escape, true, "opt-out keeps better-escape")
  eq(off.scroll, true, "opt-out keeps smooth scroll")
  check(off.animate ~= false, "opt-out keeps snacks animations")
  eq(#(off.issues or {}), 0, "remote_tuning = false is a known setting")

  -- Per-part overrides.
  local part = run(
    { SSH_TTY = "/dev/pts/0" },
    "return { schema_version = 3, ui = { smooth_scroll = true }, editor = { better_escape = true, remote_tuning = { better_escape = true, smooth_scroll = true, ttimeoutlen = 25 } } }\n"
  )
  eq(part.ttimeoutlen, 25, "custom ttimeoutlen")
  eq(part.better_escape, true, "better_escape = true keeps the chord")
  eq(part.scroll, true, "smooth_scroll = true keeps smooth scroll")
  eq(#(part.issues or {}), 0, "remote_tuning table is a known setting")

  local keep_ttl = run(
    { SSH_TTY = "/dev/pts/0" },
    "return { schema_version = 3, editor = { remote_tuning = { ttimeoutlen = false } } }\n"
  )
  eq(keep_ttl.ttimeoutlen, local_.ttimeoutlen, "ttimeoutlen = false leaves it alone")

  local disabled =
    run({ SSH_TTY = "/dev/pts/0" }, "return { schema_version = 3, editor = { remote_tuning = { enabled = false } } }\n")
  eq(disabled.ttimeoutlen, local_.ttimeoutlen, "enabled = false keeps ttimeoutlen")

  -- A v2 settings file works the same way.
  local v2 = run({ SSH_TTY = "/dev/pts/0" }, "return { disable_plugins = { better_escape = false } }\n")
  eq(v2.ttimeoutlen, 10, "v2 file: ttimeoutlen lowered")
  eq(v2.better_escape, false, "v2 file: better-escape skipped")
end)

test("folding: native foldtext and Tree-sitter fallback defaults", function()
  local box = new_box()
  write(box.user_file, "return {}\n")
  local r = boot(
    box,
    [[
    R.foldtext = vim.o.foldtext
    R.foldmethod = vim.o.foldmethod
    R.foldexpr = vim.o.foldexpr
    R.foldlevel = vim.o.foldlevel
  ]]
  )
  eq(r.foldtext, "", "foldtext")
  eq(r.foldmethod, "expr", "foldmethod")
  eq(r.foldexpr, "v:lua.vim.treesitter.foldexpr()", "foldexpr")
  eq(r.foldlevel, 99, "foldlevel")
end)

test("folding: LspAttach upgrades to vim.lsp.foldexpr() when supported and LspDetach falls back", function()
  local dir = bigfile_fixtures()
  local box = new_box()
  box.env = { CODEART_BF_DIR = dir }
  write(box.user_file, "return {}\n")
  local r = boot(
    box,
    [[
    local dir = vim.env.CODEART_BF_DIR
    vim.lsp.config("codeart_fold_lsp", {
      cmd = function()
        return {
          request = function(method, _, callback)
            if method == "initialize" then
              callback(nil, { capabilities = { foldingRangeProvider = true } })
            elseif method == "shutdown" then
              callback(nil, nil)
            end
            return true, 1
          end,
          notify = function() return true end,
          is_closing = function() return false end,
          terminate = function() end,
        }
      end,
      filetypes = { "lua" },
      root_dir = function(_, on_dir) on_dir(vim.fn.getcwd()) end,
    })
    vim.lsp.enable("codeart_fold_lsp")
    vim.cmd("edit " .. vim.fn.fnameescape(dir .. "/small.lua"))
    local buf = vim.api.nvim_get_current_buf()
    vim.wait(3000, function()
      return #vim.lsp.get_clients({ bufnr = buf }) > 0 and vim.wo.foldexpr == "v:lua.vim.lsp.foldexpr()"
    end, 20)
    R.attached_clients = #vim.lsp.get_clients({ bufnr = buf })
    R.attached_method = vim.wo.foldmethod
    R.attached_expr = vim.wo.foldexpr
    R.global_expr = vim.go.foldexpr
    for _, c in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
      vim.lsp.buf_detach_client(buf, c.id)
    end
    vim.wait(2000, function()
      return vim.wo.foldexpr == "v:lua.vim.treesitter.foldexpr()"
    end, 20)
    R.detached_method = vim.wo.foldmethod
    R.detached_expr = vim.wo.foldexpr
  ]]
  )
  eq(r.attached_clients, 1, "client attached")
  eq(r.attached_method, "expr", "foldmethod on LspAttach")
  eq(r.attached_expr, "v:lua.vim.lsp.foldexpr()", "foldexpr on LspAttach")
  eq(r.global_expr, "v:lua.vim.treesitter.foldexpr()", "global foldexpr stays Tree-sitter")
  eq(r.detached_method, "expr", "foldmethod on LspDetach")
  eq(r.detached_expr, "v:lua.vim.treesitter.foldexpr()", "foldexpr falls back on LspDetach")
end)

test("folding: LspAttach without foldingRangeProvider keeps Tree-sitter folding", function()
  local dir = bigfile_fixtures()
  local box = new_box()
  box.env = { CODEART_BF_DIR = dir }
  write(box.user_file, "return {}\n")
  local r = boot(
    box,
    [[
    local dir = vim.env.CODEART_BF_DIR
    vim.lsp.config("codeart_nofold_lsp", {
      cmd = function()
        return {
          request = function(method, _, callback)
            if method == "initialize" then
              callback(nil, { capabilities = {} })
            elseif method == "shutdown" then
              callback(nil, nil)
            end
            return true, 1
          end,
          notify = function() return true end,
          is_closing = function() return false end,
          terminate = function() end,
        }
      end,
      filetypes = { "lua" },
      root_dir = function(_, on_dir) on_dir(vim.fn.getcwd()) end,
    })
    vim.lsp.enable("codeart_nofold_lsp")
    vim.cmd("edit " .. vim.fn.fnameescape(dir .. "/small.lua"))
    local buf = vim.api.nvim_get_current_buf()
    vim.wait(3000, function()
      return #vim.lsp.get_clients({ bufnr = buf }) > 0
    end, 20)
    vim.wait(100)
    R.clients = #vim.lsp.get_clients({ bufnr = buf })
    R.foldmethod = vim.wo.foldmethod
    R.foldexpr = vim.wo.foldexpr
  ]]
  )
  eq(r.clients, 1, "client attached")
  eq(r.foldmethod, "expr", "foldmethod")
  eq(r.foldexpr, "v:lua.vim.treesitter.foldexpr()", "foldexpr stays Tree-sitter")
end)

test("folding: bigfile keeps folds off even if a folding-capable LSP attaches", function()
  if vim.fn.has("win32") == 1 then
    error("SKIP file paths on Windows are not covered yet", 0)
  end
  local dir = bigfile_fixtures()
  local box = new_box()
  box.env = { CODEART_BF_DIR = dir }
  write(box.user_file, "return {}\n")
  local r = boot(
    box,
    [[
    local dir = vim.env.CODEART_BF_DIR
    vim.cmd("edit " .. vim.fn.fnameescape(dir .. "/big.lua"))
    local buf = vim.api.nvim_get_current_buf()
    vim.wait(300)
    R.ft = vim.bo[buf].filetype
    R.flag = vim.b[buf].codeart_bigfile
    -- Simulate a folding-capable client attaching (even after filetype override).
    local fake_client = {
      supports_method = function(_, method) return method == "textDocument/foldingRange" end,
    }
    vim.bo[buf].filetype = "lua"
    require("codeart.plugins.lsp.folding").attach(fake_client, buf)
    R.foldmethod = vim.wo.foldmethod
    R.foldenable = vim.wo.foldenable
    R.foldexpr = vim.wo.foldexpr
  ]]
  )
  eq(r.ft, "bigfile", "bigfile filetype")
  eq(r.flag, true, "bigfile buffer flag")
  eq(r.foldmethod, "manual", "foldmethod stays manual")
  check(not r.foldenable, "foldenable stays false")
  check(r.foldexpr ~= "v:lua.vim.lsp.foldexpr()", "foldexpr not switched to LSP")
end)
test("packs-macos.yml: bounded max-parallel, dynamic matrix, no Windows-only steps", function()
  local wf = read(ROOT .. "/.github/workflows/packs-macos.yml")
  check(wf ~= nil, "packs-macos.yml readable")
  if not wf then
    return
  end
  local mp = tonumber(wf:match("\n%s+max%-parallel:%s*(%d+)"))
  check(mp ~= nil and mp >= 1 and mp <= 3, "max-parallel set to 1..3 (got " .. tostring(mp) .. ")")
  local jobs = wf:match("\njobs:(.*)$") or ""
  for _, bad in ipairs({ "Windows", "cygpath", "pwsh", "choco", "Ensure unzip", "RUNNER_OS" }) do
    check(not jobs:find(bad, 1, true), "no Windows-only '" .. bad .. "' in packs-macos.yml jobs")
  end
  check(
    jobs:find("pack: ${{ fromJSON(needs.select.outputs.matrix) }}", 1, true) ~= nil,
    "pack matrix comes from fromJSON(needs.select.outputs.matrix)"
  )
  check(jobs:find("has_packs: ${{ steps.select.outputs.has_packs }}", 1, true) ~= nil, "select outputs has_packs")
  check(
    jobs:find("needs: select%s+if: needs%.select%.outputs%.has_packs == 'true'") ~= nil,
    "pack job skipped on an empty selection (has_packs guard)"
  )
  check(not jobs:find("env.SELECTED", 1, true), "no dead env.SELECTED checks")
  check(not jobs:find("SELECTED:", 1, true), "no SELECTED env")
end)

test("v2.18 autoread: default on, opt-out disables option and augroup", function()
  local box = new_box()
  write(box.user_file, "return {}\n")
  local r = boot(
    box,
    [[
    R.ar = vim.o.autoread
    R.has_group = vim.fn.exists("#CodeArtAutoread") == 1
  ]]
  )
  eq(r.ar, true, "autoread enabled by default")
  eq(r.has_group, true, "CodeArtAutoread augroup created")

  local box2 = new_box()
  write(box2.user_file, "return { config = { autoread = false } }\n")
  local r2 = boot(
    box2,
    [[
    R.ar = vim.o.autoread
    R.has_group = vim.fn.exists("#CodeArtAutoread") == 1
  ]]
  )
  eq(r2.ar, false, "autoread disabled when config.autoread = false")
  eq(r2.has_group, false, "no CodeArtAutoread augroup when off")
end)

test("v2.18 lsp organize_imports: no client, advertised kind, invalid buf", function()
  local box = new_box()
  write(box.user_file, "return {}\n")
  local r = boot(
    box,
    [[
    local actions = require("codeart.plugins.lsp.actions")
    R.invalid = actions.organize_imports(999999)
    local orig_clients = vim.lsp.get_clients
    local orig_ca = vim.lsp.buf.code_action
    vim.lsp.get_clients = function() return {} end
    R.none = actions.organize_imports(vim.api.nvim_get_current_buf())
    local captured
    vim.lsp.get_clients = function()
      return {
        {
          supports_method = function(_, m) return m == "textDocument/codeAction" end,
          server_capabilities = {
            codeActionProvider = { codeActionKinds = { "source.organizeImports.ruff" } },
          },
        },
      }
    end
    vim.lsp.buf.code_action = function(opts) captured = opts end
    R.ok = actions.organize_imports(vim.api.nvim_get_current_buf())
    R.only = captured and captured.context and captured.context.only
    R.apply = captured and captured.apply
    vim.lsp.get_clients = orig_clients
    vim.lsp.buf.code_action = orig_ca
  ]]
  )
  eq(r.invalid, false, "invalid buffer returns false")
  eq(r.none, false, "no eligible client returns false")
  eq(r.ok, true, "eligible client triggers request")
  eq(r.only, { "source.organizeImports.ruff" }, "uses advertised organize-imports kind")
  eq(r.apply, true, "applies directly")
end)

test("v2.18 treesitter guards: source checks validity, buftype and bigfile", function()
  local src = read(ROOT .. "/lua/codeart/plugins/treesitter.lua")
  check(src ~= nil, "treesitter.lua readable")
  check(src:find("nvim_buf_is_valid", 1, true) ~= nil, "checks nvim_buf_is_valid")
  check(src:find('buftype ~= ""', 1, true) ~= nil, "skips non-empty buftype")
  check(src:find('ft == "bigfile"', 1, true) ~= nil, "skips bigfile filetype")
  check(src:find("codeart_bigfile", 1, true) ~= nil, "checks codeart_bigfile flag")
  check(src:find("clear = true", 1, true) ~= nil, "augroup uses clear = true for :restart safety")
end)

test("v3.0: :TZ* compatibility commands removed", function()
  local box = new_box()
  local r = boot(
    box,
    [[
    R.focus = vim.fn.exists(":TZFocus")
    R.ataraxis = vim.fn.exists(":TZAtaraxis")
    R.narrow = vim.fn.exists(":TZNarrow")
    R.minimalist = vim.fn.exists(":TZMinimalist")
  ]]
  )
  eq(r.focus, 0, ":TZFocus removed")
  eq(r.ataraxis, 0, ":TZAtaraxis removed")
  eq(r.narrow, 0, ":TZNarrow removed")
  eq(r.minimalist, 0, ":TZMinimalist removed")
end)

test("v2.18 schema_v3: full defaults round-trip, idempotency, dual-read and validation", function()
  local v3 = require("codeart.schema_v3")
  local defaults = v3.defaults_v2()
  local schema = require("codeart.schema")

  local as_v3 = v3.v2_to_v3(defaults)
  local back = v3.v3_to_v2(as_v3)
  eq(as_v3.schema_version, 3, "schema_version = 3")
  for k, v in pairs(defaults.disable_plugins) do
    eq(back.disable_plugins[k], v, "disable_plugins." .. k .. " round-trips")
  end
  for k, v in pairs(defaults.config) do
    if type(v) ~= "function" then
      eq(back.config[k], v, "config." .. k .. " round-trips")
    else
      eq(type(back.config[k]), "function", "config." .. k .. " function preserved")
    end
  end
  eq(back.languages, defaults.languages, "languages round-trips")
  eq(back.additional_plugins, defaults.additional_plugins, "additional_plugins round-trips")
  eq(back.extra_which_keys, defaults.extra_which_keys, "extra_which_keys round-trips")

  local as_v3_again = v3.v2_to_v3(back)
  as_v3.lsp.setup = nil
  as_v3.hooks.after = nil
  as_v3_again.lsp.setup = nil
  as_v3_again.hooks.after = nil
  eq(as_v3_again, as_v3, "v2_to_v3(v3_to_v2(v3)) is idempotent")

  local box = new_box()
  write(
    box.user_file,
    [[
return {
  schema_version = 3,
  plugins = {
    backend = "vim_pack",
    enabled = { catppuccin = true, telescope = false },
  },
  ui = { colorscheme = "tokyonight", picker = "snacks", smooth_scroll = true },
  editor = { autoread = false, better_escape = true },
  lsp = { lspsaga = true },
  extras = {
    editing = true,
    notebooks = { enabled = true, format = "markdown", jupytext = false },
    android = { enabled = true, variant = "release" },
  },
  languages = { enabled = { "lua", "python" }, auto_install = false },
}
]]
  )
  local r = boot(
    box,
    [[
    local s = require("codeart.settings")
    local uc = require("codeart.user_config")
    R.ver = uc.schema_version
    R.backend = s.config.plugins_backend
    R.catppuccin = s.disable_plugins.catppuccin
    R.telescope = s.disable_plugins.telescope
    R.smooth_scroll = s.disable_plugins.smooth_scroll
    R.better_escape = s.disable_plugins.better_escape
    R.lspsaga = s.disable_plugins.lspsaga
    R.jupytext = s.disable_plugins.jupytext
    R.autoread = s.config.autoread
    R.picker = s.config.picker
    R.colorscheme = s.config.colorscheme
    R.editing = s.config.extras.editing
    R.notebooks = s.config.extras.notebooks
    R.nb_format = s.config.notebooks.format
    R.android_variant = s.config.android.variant
    R.langs = s.languages
    R.auto_install = s.config.language_packs.auto_install
    R.issues = uc.issues
    R.health = run_checkhealth()
  ]]
  )
  eq(r.ver, 3, "detected schema_version = 3")
  eq(r.backend, "vim_pack", "plugins.backend mapped")
  eq(r.catppuccin, false, "catppuccin inverted to false")
  eq(r.telescope, true, "telescope inverted to true")
  eq(r.smooth_scroll, false, "smooth_scroll inverted to false")
  eq(r.better_escape, false, "better_escape inverted to false")
  eq(r.lspsaga, false, "lspsaga inverted to false")
  eq(r.jupytext, true, "jupytext inverted to true")
  eq(r.autoread, false, "editor.autoread mapped")
  eq(r.picker, "snacks", "ui.picker mapped")
  eq(r.colorscheme, "tokyonight", "ui.colorscheme mapped")
  eq(r.editing, true, "extras.editing boolean shorthand mapped")
  eq(r.notebooks, true, "extras.notebooks.enabled mapped")
  eq(r.nb_format, "markdown", "extras.notebooks.format mapped")
  eq(r.android_variant, "release", "extras.android.variant mapped")
  eq(r.langs, { "lua", "python" }, "languages.enabled mapped")
  eq(r.auto_install, false, "languages.auto_install mapped")
  eq(#r.issues, 0, "valid v3 file produces zero warnings")
  check(r.health:find("Schema version: v3", 1, true) ~= nil, "health reports v3 schema")
  check(r.health:find("Plugin backend", 1, true) ~= nil, "health includes Plugin backend section")

  local bad_v3 = {
    schema_version = 3,
    disable_plugins = {},
    plugins = { backend = "bogus", enabled = { telecope = true, plenary = "yes" } },
    ui = { picker = "fzf" },
    editor = { autoread = "nope" },
    extras = { notebooks = { enabled = true, format = "html" } },
  }
  local k_issues = schema.check(bad_v3)
  local k_msgs = {}
  for _, i in ipairs(k_issues) do
    k_msgs[#k_msgs + 1] = i.message
  end
  local k_all = table.concat(k_msgs, "\n")
  check(k_all:find("v2 key", 1, true) ~= nil, "reports v2 key in v3 table")
  check(k_all:find("did you mean `plugins.enabled.telescope`?", 1, true) ~= nil, "suggests typo fix")

  local t_issues = schema.types(bad_v3)
  local t_msgs = {}
  for _, i in ipairs(t_issues) do
    t_msgs[#t_msgs + 1] = i.message
  end
  local t_all = table.concat(t_msgs, "\n")
  check(t_all:find("`plugins.backend` should be", 1, true) ~= nil, "checks plugins.backend enum")
  check(t_all:find("`plugins.enabled.plenary` should be a boolean", 1, true) ~= nil, "checks enabled boolean type")
  check(t_all:find("`ui.picker` should be", 1, true) ~= nil, "checks ui.picker enum")
  check(t_all:find("`editor.autoread` should be a boolean", 1, true) ~= nil, "checks editor.autoread type")
  check(t_all:find("`extras.notebooks.format` should be", 1, true) ~= nil, "checks notebooks.format enum")
end)

test("v2.18 pkg adapter & experimental vim.pack prototype", function()
  local pkg = require("codeart.pkg")
  local vp = require("codeart.pkg.vim_pack")

  local prev_env = vim.env.CODEART_PLUGINS_BACKEND
  vim.env.CODEART_PLUGINS_BACKEND = nil
  eq(pkg.backend({ config = {} }), "lazy", "default backend is lazy")
  eq(pkg.backend({ config = { plugins_backend = "vim_pack" } }), "vim_pack", "settings selects vim_pack")
  eq(pkg.backend({ config = { plugins_backend = "unknown" } }), "lazy", "invalid backend falls back to lazy")
  vim.env.CODEART_PLUGINS_BACKEND = "vim_pack"
  eq(pkg.backend({ config = { plugins_backend = "lazy" } }), "vim_pack", "env overrides settings")
  vim.env.CODEART_PLUGINS_BACKEND = prev_env

  local flat, skipped = vp.flatten_specs({
    { "owner/disabled", enabled = false },
    {
      "owner/fn-disabled",
      enabled = function()
        return false
      end,
    },
    {
      "owner/parent",
      cond = function()
        return true
      end,
      priority = 100,
      dependencies = { "owner/dep-a", { "owner/dep-b", version = "^1.0" } },
    },
    "owner/dep-a",
  })
  eq(#flat, 3, "disabled and duplicate specs excluded")
  eq(flat[1].src, "https://github.com/owner/dep-a", "dep-a ordered before parent")
  eq(flat[2].src, "https://github.com/owner/dep-b", "dep-b ordered before parent")
  eq(flat[3].src, "https://github.com/owner/parent", "parent ordered after deps")
  check(vim.tbl_contains(skipped, "parent.cond"), "records skipped cond")
  check(vim.tbl_contains(skipped, "parent.priority"), "records skipped priority")
  check(vim.tbl_contains(skipped, "dep-b.version"), "records skipped version")

  local prev_pack = vim.pack
  local called_specs, called_opts
  vim.pack = {
    add = function(specs, opts)
      called_specs = specs
      called_opts = opts
    end,
  }
  local state = {}
  local ok = vp.setup({ { "owner/alpha", lazy = true, cmd = "AlphaCmd" } }, state)
  vim.pack = prev_pack
  eq(ok, true, "vim_pack.setup succeeds with stub")
  eq(#called_specs, 1, "one spec passed to vim.pack.add")
  eq(called_specs[1].src, "https://github.com/owner/alpha", "normalized URL")
  eq(called_opts.confirm, false, "confirm = false passed")
end)

test("migrate_v3: :CodeArtMigrateV3 dry-run preview for v2 and v3 settings", function()
  local mig = require("codeart.migrate_v3")
  local v2_src = [[
return {
  languages = { "lua", "python" },
  disable_plugins = {
    catppuccin = true,
    smooth_scroll = false,
    better_escape = true,
    lspsaga = false,
    telescope = false,
    nord = false,
    nonexistent_plugin = true,
  },
  config = {
    picker = "snacks",
    true_zen = { window = { width = 100 } },
    bogus_option = 42,
    lsp = function()
      vim.lsp.config("lua_ls", {})
    end,
    other_configs = function()
      vim.cmd("colorscheme tokyonight")
    end,
  },
  mystery_top = true,
}
]]
  local v2_tbl = assert(loadstring(v2_src))()
  local text, analysis = mig.render_preview(v2_tbl, "/tmp/user/settings.lua", v2_src)
  check(not analysis.already_v3, "v2 detected as non-v3")
  check(text:find("dry run %- no files written", 1) ~= nil, "header mentions dry run")
  check(text:find("disable_plugins%.nord %-> use plugins%.enabled%.nordic", 1) ~= nil, "lists removed nord compat key")
  check(text:find("config%.true_zen %-> use plugins%.opts%.snacks", 1) ~= nil, "lists removed true_zen compat key")
  check(text:find("mystery_top", 1, true) ~= nil, "lists unmapped top key")
  check(text:find("disable_plugins.nonexistent_plugin", 1, true) ~= nil, "lists unmapped disable_plugins key")
  check(text:find("config.bogus_option", 1, true) ~= nil, "lists unmapped config key")
  check(text:find("%[inverted default%]") ~= nil, "tags inverted defaults")
  check(
    text:find("disable_plugins%.catppuccin = true %-> plugins%.enabled%.catppuccin = false %[inverted default%]") ~= nil,
    "catppuccin inverted"
  )
  check(
    text:find("disable_plugins%.smooth_scroll = false %-> ui%.smooth_scroll = true %[inverted default%]") ~= nil,
    "smooth_scroll inverted"
  )
  check(
    text:find("disable_plugins%.better_escape = true %-> editor%.better_escape = false %[inverted default%]") ~= nil,
    "better_escape inverted"
  )
  check(
    text:find("disable_plugins%.lspsaga = false %-> lsp%.lspsaga = true %[inverted default%]") ~= nil,
    "lspsaga inverted"
  )
  check(text:find('vim%.lsp%.config%("lua_ls", {}%)') ~= nil, "preserves lsp.setup body verbatim")
  check(text:find('vim%.cmd%("colorscheme tokyonight"%)') ~= nil, "preserves hooks.after body verbatim")

  local parsed = assert(loadstring(text), "preview output must be valid Lua")()
  eq(parsed.schema_version, 3, "preview sets schema_version = 3")
  eq(parsed.plugins.enabled.catppuccin, false, "parsed catppuccin")
  eq(parsed.plugins.enabled.telescope, true, "parsed telescope")
  eq(parsed.ui.smooth_scroll, true, "parsed smooth_scroll")
  eq(parsed.ui.picker, "snacks", "parsed picker")
  eq(parsed.editor.better_escape, false, "parsed better_escape")
  eq(parsed.lsp.lspsaga, true, "parsed lspsaga")
  eq(parsed.languages.enabled, { "lua", "python" }, "parsed languages")

  local v3_text, v3_analysis = mig.render_preview({
    schema_version = 3,
    ui = { picker = "snacks" },
    plugins = { backend = "lazy", enabled = { telescope = true } },
  }, "/tmp/user/settings.lua")
  check(v3_analysis.already_v3, "detects already v3")
  check(v3_text:find("Already on schema_version = 3", 1, true) ~= nil, "header reports already v3")
  local v3_parsed = assert(loadstring(v3_text), "v3 normalized preview must be valid Lua")()
  eq(v3_parsed.schema_version, 3, "v3 normalized keeps schema_version = 3")
  eq(v3_parsed.ui.picker, "snacks", "v3 normalized keeps ui.picker")

  local box = new_box()
  write(box.user_file, "return { disable_plugins = { catppuccin = true }, config = { picker = 'snacks' } }\n")
  local before = read(box.user_file)
  local r = boot(
    box,
    [[
    vim.cmd("CodeArtMigrateV3")
    local buf = vim.api.nvim_get_current_buf()
    R.buftype = vim.bo[buf].buftype
    R.filetype = vim.bo[buf].filetype
    R.modifiable = vim.bo[buf].modifiable
    R.text = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
  ]]
  )
  eq(r.buftype, "nofile", "scratch buffer is nofile")
  eq(r.filetype, "lua", "scratch buffer filetype is lua")
  eq(r.modifiable, false, "scratch buffer is read-only")
  check(r.text:find("schema_version = 3", 1, true) ~= nil, "scratch buffer shows schema_version = 3")
  eq(read(box.user_file), before, "settings file untouched")
  eq(uv.fs_stat(box.user_dir .. "/backup"), nil, "no backup dir created")
end)

test("vim.pack: short-name dependencies resolve to the declared plugin (nvim-dap-ui, nvim-dap-view)", function()
  local vp = require("codeart.pkg.vim_pack")

  local function by_name(flat)
    local names, srcs = {}, {}
    for _, spec in ipairs(flat) do
      names[spec.name] = (names[spec.name] or 0) + 1
      srcs[#srcs + 1] = spec.src
    end
    return names, srcs
  end

  -- Unit: a short-name dependency listed before the declared plugin.
  local flat = vp.flatten_specs({
    { "mfussenegger/nvim-dap", dependencies = { "jay-babu/mason-nvim-dap.nvim", "nvim-dap-ui" } },
    {
      "rcarriga/nvim-dap-ui",
      dependencies = { "nvim-neotest/nvim-nio" },
      keys = { { "<leader>du" } },
      config = function() end,
    },
  })
  local names = by_name(flat)
  eq(names["nvim-dap-ui"], 1, "nvim-dap-ui appears once")
  local dapui
  for _, spec in ipairs(flat) do
    check(not spec.src:match("^https://github%.com/[^/]+$"), "no single-segment GitHub URL: " .. spec.src)
    if spec.name == "nvim-dap-ui" then
      dapui = spec
    end
  end
  check(dapui ~= nil, "nvim-dap-ui present")
  eq(dapui.src, "https://github.com/rcarriga/nvim-dap-ui", "short name resolved to rcarriga/nvim-dap-ui")
  eq(type(dapui.raw.config), "function", "declared nvim-dap-ui spec (with config) kept")
  check(names["nvim-nio"] == 1, "dependencies of the declared spec are followed")

  -- Unit: an unknown short name is dropped instead of becoming https://github.com/<name>.
  local unknown = vp.flatten_specs({ { "owner/parent", dependencies = { "no-such-plugin" } } })
  eq(#unknown, 1, "unknown short-name dependency dropped")

  -- Unit: a disabled declared plugin is not pulled in by a short-name dependency.
  local off = vp.flatten_specs({
    { "owner/parent", dependencies = { "nvim-dap-ui" } },
    { "rcarriga/nvim-dap-ui", enabled = false },
  })
  eq(#off, 1, "disabled declared plugin not installed through its short name")

  -- The real CodeArt spec tree, booted with the vim.pack backend, with every
  -- language pack and extra enabled. vim.pack.add is stubbed so nothing is
  -- downloaded; the specs it receives are recorded.
  local langs = {}
  for name, kind in vim.fs.dir(vim.fs.joinpath(ROOT, "lua", "codeart", "languages")) do
    local base = name:gsub("%.lua$", "")
    if kind == "file" and not vim.tbl_contains({ "init", "install", "util", "intellij" }, base) then
      langs[#langs + 1] = base
    end
  end
  table.sort(langs)
  check(#langs >= 25, "found the built-in language packs")
  local lang_list = '"' .. table.concat(langs, '", "') .. '"'

  for _, ui in ipairs({ "dap-ui", "dap-view" }) do
    local box = new_box()
    box.env = { CODEART_PLUGINS_BACKEND = "vim_pack" }
    box.cmd = "lua _G.__pack_specs = {}; vim.pack.add = function(specs) _G.__pack_specs = specs end"
    write(
      box.user_file,
      "return { schema_version = 3, debug = { ui = "
        .. string.format("%q", ui)
        .. " }, languages = { enabled = { "
        .. lang_list
        .. " } }, extras = { editing = true, git = true, ai = true, sidekick = true, minimap = true, notebooks = true } }\n"
    )
    local r = boot(
      box,
      [[
      R.backend = require("codeart.pkg").state.backend
      R.specs = {}
      for _, s in ipairs(_G.__pack_specs or {}) do
        R.specs[#R.specs + 1] = { name = s.name, src = s.src }
      end
    ]]
    )
    eq(r.backend, "vim_pack", ui .. ": vim_pack backend active")
    check(#r.specs > 60, ui .. ": recorded vim.pack specs, got " .. #r.specs)
    local seen_names, found = {}, {}
    for _, s in ipairs(r.specs) do
      check(
        type(s.src) == "string" and not s.src:match("^https://github%.com/[^/]+$"),
        ui .. ": single-segment GitHub URL for " .. tostring(s.name) .. ": " .. tostring(s.src)
      )
      check(not seen_names[s.name], ui .. ": duplicate plugin name " .. tostring(s.name))
      seen_names[s.name] = true
      found[s.name] = s.src
    end
    if ui == "dap-ui" then
      eq(found["nvim-dap-ui"], "https://github.com/rcarriga/nvim-dap-ui", "nvim-dap-ui source")
    else
      eq(found["nvim-dap-view"], "https://github.com/igorlfs/nvim-dap-view", "nvim-dap-view source")
    end
    check(not has_note(r, "Conflicting"), ui .. ": no conflicting src error")
    check(not has_note(r, "Error in .*init%.lua"), ui .. ": init.lua starts without error")
  end
end)

------------------------------------------------------------------------------
-- colors/nord.lua alias
------------------------------------------------------------------------------

test("colorscheme nord alias loads nordic without codeart.compat", function()
  local src = read(vim.fs.joinpath(ROOT, "colors", "nord.lua"))
  check(src ~= nil, "colors/nord.lua exists")
  check(
    not src:find("codeart.compat", 1, true) and not src:find("codeart/compat", 1, true),
    "colors/nord.lua does not reference codeart.compat"
  )

  local box = new_box()
  local r = boot(
    box,
    [[
    R.before = vim.g.colors_name
    local ok, err = pcall(vim.cmd, "colorscheme nord")
    R.ok = ok
    R.err = not ok and tostring(err) or nil
    R.after = vim.g.colors_name
    R.nordic_loaded = package.loaded["nordic"] ~= nil
    vim.wait(100)
    -- Running it again must not fail either (notice already remembered).
    R.ok_again = pcall(vim.cmd, "colorscheme nord")
    R.after_again = vim.g.colors_name
  ]]
  )
  check(r.ok, "colorscheme nord failed: " .. tostring(r.err))
  eq(r.after, "nordic", "colorscheme nord loads nordic")
  check(r.nordic_loaded, "nordic module loaded")
  check(r.ok_again, "second colorscheme nord succeeds")
  eq(r.after_again, "nordic", "second colorscheme nord keeps nordic")
  check(not has_note(r, "codeart%.compat"), "no missing codeart.compat error notice")
end)

------------------------------------------------------------------------------
-- migrate_v3: function bodies vs. same-named keys elsewhere in the file
------------------------------------------------------------------------------

local MIGRATE_COLLISION_V2 = [==[
-- realistic v2 user/settings.lua
local M = {}

-- decoys: lsp = function() DECOY_COMMENT() end
M.languages = { "lua", "python" }

M.config = {
  picker = "telescope",
  language_packs = {
    auto_install = false,
    lua = { lsp = "lua_ls" },
    python = { other_configs = "unused" },
  },
  note = "lsp = function() DECOY_STRING() end",
  long_note = [=[ other_configs = function() DECOY_LONG() end ]=],
  lsp = function(client)
    if client then
      vim.g.migrate_lsp_body = "lsp-kept"
    end
  end,
  other_configs = function()
    vim.g.migrate_hook_body = "hook-kept"
  end,
}

return M
]==]

test("migrate_v3: lsp.setup and hooks.after survive same-named keys in language packs, comments and strings", function()
  local mig = require("codeart.migrate_v3")
  local tbl = assert(loadstring(MIGRATE_COLLISION_V2))()

  local preview = mig.render_preview(tbl, "/tmp/user/settings.lua", MIGRATE_COLLISION_V2)
  check(preview:find('vim.g.migrate_lsp_body = "lsp-kept"', 1, true) ~= nil, "preview keeps lsp.setup body")
  check(preview:find('vim.g.migrate_hook_body = "hook-kept"', 1, true) ~= nil, "preview keeps hooks.after body")
  check(preview:find("TODO: copy body", 1, true) == nil, "preview has no manual-copy placeholder")
  check(preview:find("DECOY_", 1, true) == nil, "preview ignores decoys in comments and strings")

  local text = mig.render_migration_file(tbl, "/tmp/user/settings.lua", MIGRATE_COLLISION_V2, "/tmp/backup.lua")
  check(text:find('vim.g.migrate_lsp_body = "lsp-kept"', 1, true) ~= nil, "migration keeps lsp.setup body")
  check(text:find('vim.g.migrate_hook_body = "hook-kept"', 1, true) ~= nil, "migration keeps hooks.after body")
  check(text:find("TODO: copy body", 1, true) == nil, "migration has no manual-copy placeholder")
  check(text:find("DECOY_", 1, true) == nil, "migration ignores decoys in comments and strings")
  local parsed = assert(loadstring(text), "migrated file must be valid Lua")()
  eq(parsed.schema_version, 3, "migrated file has schema_version = 3")
  eq(parsed.languages.packs.lua.lsp, "lua_ls", "language pack lsp option kept")
  eq(type(parsed.lsp.setup), "function", "lsp.setup is a function")
  eq(type(parsed.hooks.after), "function", "hooks.after is a function")

  -- A nested `lsp = function()` that appears before config.lsp must not win.
  local nested_src = [==[
return {
  config = {
    language_packs = { lua = { lsp = function() PACK_LSP_FN() end } },
    lsp = function()
      REAL_CONFIG_LSP()
    end,
  },
}
]==]
  local nested = mig.render_migration_file(assert(loadstring(nested_src))(), nil, nested_src, nil)
  check(nested:find("REAL_CONFIG_LSP()", 1, true) ~= nil, "config.lsp body chosen over nested lsp function")
  local nested_lsp = nested:match("setup = (function.-\n    end)")
  check(
    nested_lsp ~= nil and nested_lsp:find("PACK_LSP_FN", 1, true) == nil,
    "nested pack function not copied into lsp.setup"
  )

  -- Bracket keys and dotted assignments.
  local bracket_src = [==[
local M = {}
M["config"] = {
  language_packs = { lua = { lsp = "lua_ls" } },
}
M.config["lsp"] = function()
  BRACKET_LSP()
end
M["config"].other_configs = function()
  DOTTED_HOOK()
end
return M
]==]
  local bracket = mig.render_migration_file(assert(loadstring(bracket_src))(), nil, bracket_src, nil)
  check(bracket:find("BRACKET_LSP()", 1, true) ~= nil, "bracket-key config.lsp body kept")
  check(bracket:find("DOTTED_HOOK()", 1, true) ~= nil, "dotted bracket-key other_configs body kept")

  -- config built in a local table: fall back to the only `lsp = function()`.
  local alias_src = [==[
local M = {}
local cfg = {
  lsp = function()
    ALIAS_LSP()
  end,
}
M.config = cfg
return M
]==]
  local alias = mig.render_migration_file(assert(loadstring(alias_src))(), nil, alias_src, nil)
  check(alias:find("ALIAS_LSP()", 1, true) ~= nil, "aliased config table lsp body kept")
end)

test("migrate_v3: already-v3 preview keeps lsp.setup when a plugin spec also defines setup", function()
  local mig = require("codeart.migrate_v3")
  local src = [==[
return {
  schema_version = 3,
  plugins = {
    extra = {
      { "owner/plugin", setup = function() PLUGIN_SETUP() end },
    },
  },
  lsp = {
    setup = function()
      V3_LSP_SETUP()
    end,
  },
  hooks = {
    after = function()
      V3_HOOK_AFTER()
    end,
  },
}
]==]
  local text, analysis = mig.render_preview(assert(loadstring(src))(), nil, src)
  check(analysis.already_v3, "detected v3")
  check(text:find("setup = function()\n      V3_LSP_SETUP()", 1, true) ~= nil, "lsp.setup body kept")
  check(text:find("PLUGIN_SETUP", 1, true) == nil, "plugin setup not copied into lsp.setup")
  check(text:find("V3_HOOK_AFTER()", 1, true) ~= nil, "hooks.after body kept")
  assert(loadstring(text), "v3 preview must be valid Lua")
end)

test("migrate_v3: :CodeArtMigrateV3 and :CodeArtMigrateSettings keep lsp.setup next to language pack lsp", function()
  local box = new_box()
  write(box.user_file, MIGRATE_COLLISION_V2)
  local r = boot(
    box,
    [[
    vim.cmd("CodeArtMigrateV3")
    local buf = vim.api.nvim_get_current_buf()
    R.preview = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
    R.untouched = nil
    local uc = require("codeart.user_config")
    R.ok, R.bak = uc.migrate_command()
  ]]
  )
  check(
    r.preview:find('vim.g.migrate_lsp_body = "lsp-kept"', 1, true) ~= nil,
    ":CodeArtMigrateV3 preview keeps lsp.setup body"
  )
  check(
    r.preview:find('vim.g.migrate_hook_body = "hook-kept"', 1, true) ~= nil,
    ":CodeArtMigrateV3 preview keeps hooks.after body"
  )
  eq(r.ok, true, ":CodeArtMigrateSettings succeeds")
  eq(read(r.bak), MIGRATE_COLLISION_V2, "backup matches original")
  local migrated = read(box.user_file)
  check(
    migrated:find('vim.g.migrate_lsp_body = "lsp-kept"', 1, true) ~= nil,
    ":CodeArtMigrateSettings keeps lsp.setup body"
  )
  check(
    migrated:find('vim.g.migrate_hook_body = "hook-kept"', 1, true) ~= nil,
    ":CodeArtMigrateSettings keeps hooks.after body"
  )
  check(migrated:find("TODO: copy body", 1, true) == nil, "rewritten file has no manual-copy placeholder")
  local parsed = assert(loadstring(migrated), "rewritten file must be valid Lua")()
  eq(parsed.languages.packs.lua.lsp, "lua_ls", "rewritten file keeps languages.packs.lua.lsp")

  local box2 = new_box()
  write(box2.user_file, migrated)
  local r2 = boot(
    box2,
    [[
    local setup = require("codeart.user_config").user_v3.lsp.setup
    if type(setup) == "function" then
      pcall(setup, true)
    end
    R.lsp = vim.g.migrate_lsp_body
    R.hook = vim.g.migrate_hook_body
    R.pack_lsp = require("codeart.user_config").user_v3.languages.packs.lua.lsp
  ]]
  )
  eq(r2.lsp, "lsp-kept", "migrated lsp.setup runs on boot")
  eq(r2.hook, "hook-kept", "migrated hooks.after runs on boot")
  eq(r2.pack_lsp, "lua_ls", "language pack lsp loaded on boot")
  check(not has_note(r2, "[Ee]rror"), "migrated file boots without error notices")
end)

------------------------------------------------------------------------------

vim.fn.delete(TMP, "rf")
print(string.format("\n%d passed, %d failed, %d skipped", passed, failed, skipped))
if failed > 0 then
  print("Failed: " .. table.concat(failures, "; "))
  os.exit(1)
end
os.exit(0)
