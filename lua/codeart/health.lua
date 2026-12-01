-- :checkhealth codeart
local M = {}

local health = vim.health
local fn = vim.fn

local function short(path)
  return fn.fnamemodify(path, ":~")
end

local function first_executable(names)
  for _, name in ipairs(names) do
    if fn.executable(name) == 1 then
      return name
    end
  end
  return nil
end

local function first_line(cmd)
  local ok, res = pcall(function()
    return vim.system(cmd, { text = true }):wait(5000)
  end)
  if not ok or not res or res.code ~= 0 then
    return nil
  end
  return vim.split(vim.trim(res.stdout or ""), "\n")[1]
end

local function check_neovim()
  health.start("Neovim")
  local utils = require("codeart.utils")
  local v = vim.version()
  local have = string.format("%d.%d.%d", v.major, v.minor, v.patch)
  local need = utils.minimum_version_needed:gsub("^nvim%-", "")
  if utils.has_minimum_version() then
    health.ok(string.format("Neovim %s (CodeArt needs %s or newer)", have, need))
  else
    health.error(
      string.format("Neovim %s is too old (CodeArt needs %s or newer)", have, need),
      { "Upgrade Neovim with your OS package manager or from https://github.com/neovim/neovim/releases" }
    )
  end
end

---Load a settings file again without notifications.
---@return table|nil settings, string|nil error
local function try_load(path)
  local chunk, err = loadfile(path)
  if not chunk then
    return nil, err
  end
  local ok, result = pcall(chunk)
  if not ok then
    return nil, tostring(result)
  end
  if result == nil then
    return {}, nil
  end
  if type(result) ~= "table" then
    return nil, "must return a table (got " .. type(result) .. ")"
  end
  return result, nil
end

local function check_settings()
  health.start("Settings")
  local uc = require("codeart.user_config")
  local exists = function(p)
    return vim.uv.fs_stat(p) ~= nil
  end

  if not exists(uc.example_file) then
    health.warn(
      short(uc.example_file) .. " is missing; codeart_settings.lua cannot be created from it",
      { "Restore it with `git checkout -- user_settings.example.lua` in the config folder" }
    )
  end

  local user
  if exists(uc.user_file) then
    local loaded, err = try_load(uc.user_file)
    if loaded then
      user = loaded
      health.ok(short(uc.user_file) .. " exists and loads")
      if uc.load_error and uc.source == uc.user_file then
        health.info("It failed to load at startup and has been fixed since; restart Neovim to use it")
      end
    else
      health.error(short(uc.user_file) .. " does not load, so CodeArt uses its defaults: " .. err, {
        "Fix the error, or move the file away and restart to get a fresh copy of the example",
      })
    end
  elseif uc.source == uc.legacy_file then
    health.info("codeart_settings.lua does not exist yet; the edited lua/user_settings.lua is used for now")
  else
    health.warn(short(uc.user_file) .. " does not exist; CodeArt uses its defaults", {
      "Run :CodeArtConfig to create it from user_settings.example.lua",
    })
  end

  local legacy = uc.legacy_status()
  local declined = exists(uc.declined_marker)
  if legacy == "modified" then
    if not exists(uc.user_file) and not declined then
      health.warn("lua/user_settings.lua has edits and the move to codeart_settings.lua is pending", {
        "Run :CodeArtMigrateSettings (or :CodeArtConfig) to copy your edits into codeart_settings.lua",
        "Then restore the tracked file: git -C " .. short(uc.root) .. " checkout -- lua/user_settings.lua",
      })
      local loaded = try_load(uc.legacy_file)
      user = user or loaded
    else
      health.info(
        "lua/user_settings.lua has edits that CodeArt no longer reads"
          .. (declined and " (you chose to start from the example)" or "")
          .. ". Restore it with `git -C "
          .. short(uc.root)
          .. " checkout -- lua/user_settings.lua` so updates fast-forward, "
          .. "or run :CodeArtMigrateSettings to copy the edits first"
      )
    end
  elseif legacy == "unchanged" then
    health.ok("lua/user_settings.lua is unchanged (nothing to migrate)")
  else
    health.warn("lua/user_settings.lua is missing", {
      "It stays in the repo until v3.0 so `git pull` works; restore it with `git checkout -- lua/user_settings.lua`",
    })
  end

  if user then
    local schema = require("codeart.schema")
    local issues = schema.check(user)
    if #issues == 0 then
      health.ok("No unknown settings")
    else
      for _, issue in ipairs(issues) do
        health.warn(issue.message)
      end
    end
    local old_names = {}
    for section, names in pairs(schema.compat) do
      local tbl = user[section]
      if type(tbl) == "table" then
        for old, new in pairs(names) do
          if tbl[old] ~= nil then
            old_names[#old_names + 1] = new and string.format("%s.%s → %s", section, old, new)
              or string.format("%s.%s (no longer used)", section, old)
          end
        end
      end
    end
    if #old_names > 0 then
      table.sort(old_names)
      health.info("Old setting names CodeArt still reads (one-time notice each): " .. table.concat(old_names, ", "))
    end
  end
end

local function check_picker()
  local picker = require("codeart.picker")
  if picker.invalid then
    health.warn(picker.invalid)
  end
  local backend, plugin = picker.backend(), picker.plugin_name()
  if picker.available() then
    health.ok(string.format('Picker: "%s" (%s)', backend, plugin))
  else
    health.warn(
      string.format('Picker: "%s", but %s is disabled or not installed, so the find maps are off', backend, plugin),
      {
        "Run :Lazy sync, enable the plugin in disable_plugins, or set config.picker to the other picker",
      }
    )
  end
end

local function check_tools()
  health.start("External tools")

  local git = first_line({ "git", "--version" })
  if git then
    health.ok(git)
  else
    health.error("git not found", { "lazy.nvim, :CodeArtUpdate and gitsigns/fugitive need git on PATH" })
  end

  if fn.executable("rg") == 1 then
    health.ok("ripgrep (rg) found")
  else
    health.warn("ripgrep (rg) not found", { "Telescope live grep and TODO search need it: install ripgrep" })
  end

  local fd = first_executable({ "fd", "fdfind" })
  if fd then
    health.ok(fd .. " found")
  else
    health.warn("fd not found", { "Telescope find_files falls back to a slower finder: install fd (fd-find)" })
  end

  local cc = first_executable({ "cc", "gcc", "clang", "zig", "cl" })
  if cc then
    health.ok("C compiler found (" .. cc .. ")")
  else
    health.warn("No C compiler found (cc, gcc, clang, zig)", {
      "Treesitter parsers and telescope-fzf-native are compiled: install a C toolchain",
    })
  end

  local ts = first_line({ "tree-sitter", "--version" })
  if ts then
    local version = ts:match("(%d+%.%d+%.%d+)")
    local parsed = version and vim.version.parse(version)
    if parsed and vim.version.lt(parsed, { 0, 26, 1 }) then
      health.warn(ts .. " is older than 0.26.1", { "nvim-treesitter (main) needs tree-sitter-cli 0.26.1 or newer" })
    else
      health.ok(ts)
    end
  else
    health.warn("tree-sitter CLI not found", {
      "nvim-treesitter (main) builds parsers with tree-sitter-cli 0.26.1+ (OS package manager or cargo, not npm)",
    })
  end

  local node = first_line({ "node", "--version" })
  if node then
    health.ok("Node.js " .. node .. " (optional)")
  else
    health.info("Node.js not found (optional: some Mason language servers and tools need it)")
  end

  health.info(
    "Icons need a Nerd Font in your terminal (https://www.nerdfonts.com/); "
      .. "if you see boxes or question marks, select one in the terminal's settings"
  )
end

local function check_update()
  health.start("Updates (:CodeArtUpdate)")
  local root = fn.stdpath("config")
  if fn.executable("git") ~= 1 then
    return health.warn("git not found, so :CodeArtUpdate cannot run")
  end
  local inside = first_line({ "git", "-C", root, "rev-parse", "--is-inside-work-tree" })
  if inside ~= "true" then
    return health.warn(short(root) .. " is not a git clone, so :CodeArtUpdate cannot update it", {
      "Reinstall CodeArt with git clone (see the installation docs)",
    })
  end
  local upstream = first_line({ "git", "-C", root, "rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}" })
  if upstream then
    health.ok("Git clone tracking " .. upstream)
  else
    health.warn(
      "The current branch has no upstream branch",
      { "Switch back to main: git -C " .. short(root) .. " switch main" }
    )
  end
  local res = vim
    .system({ "git", "-C", root, "status", "--porcelain", "--untracked-files=no" }, { text = true })
    :wait(5000)
  local dirty = res.code == 0 and vim.trim(res.stdout or "") or ""
  if dirty ~= "" then
    local files = {}
    for line in dirty:gmatch("[^\n]+") do
      files[#files + 1] = line:sub(4)
    end
    health.info(
      "Local changes to tracked files ("
        .. table.concat(files, ", ")
        .. "). :CodeArtUpdate backs them up to "
        .. short(require("codeart.update").backup_dir)
        .. " and puts them back after updating"
    )
  end
end

local function check_languages()
  health.start("Language packs")
  local languages = require("codeart.languages")
  local install = require("codeart.languages.install")
  local msg = languages.message(languages.unknown, languages.invalid)
  if msg then
    health.warn(msg)
  end
  for name, err in pairs(languages.errors or {}) do
    health.warn(err, { "Fix the file, or remove `" .. name .. "` from `languages`" })
  end
  if #languages.names == 0 then
    health.info("No language packs (`languages = {}`)")
    return
  end
  local m = install.missing()
  health.ok("Active: " .. table.concat(languages.names, ", "))
  if #m.install > 0 or #m.parsers > 0 then
    health.warn(
      "Not installed yet: " .. table.concat(vim.list_extend(vim.deepcopy(m.install), m.parsers), ", "),
      { "Run :CodeArtLanguages install (or wait for the background install after startup)" }
    )
  end
  for _, e in ipairs(m.skipped) do
    health.warn(
      string.format("%s needs %s, which is not on PATH", e.name, table.concat(e.needs, " or ")),
      { "Install it, then run :CodeArtLanguages install" }
    )
  end
  if #m.install == 0 and #m.parsers == 0 and #m.skipped == 0 then
    health.ok("Every pack tool and parser is installed")
  end
end

function M.check()
  check_neovim()
  check_settings()
  check_picker()
  check_languages()
  check_tools()
  check_update()
end

return M
