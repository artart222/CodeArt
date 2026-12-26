-- Loads the user's CodeArt settings and exposes them as `require("codeart.settings")`.
--
-- Everything of the user's lives in <config>/user/ (git-ignored, never
-- touched by updates); lua/ is CodeArt's own code:
--   user/settings.lua    the settings, deep-merged over lua/codeart/defaults.lua
--   user/plugins/*.lua   lazy.nvim specs (new plugins, or changes to built-in ones)
--   user/languages/*.lua language packs (replace a built-in pack or add one)
--   user/keymaps.lua     run after CodeArt's own key maps and plugins
--   user/autocmds.lua    run after user/keymaps.lua
--
-- Settings lookup (first match wins):
--   1. <config>/user/settings.lua
--   2. <config>/codeart_settings.lua   (2.2 - 2.7, only if moving it failed)
--   3. <config>/lua/user_settings.lua  (legacy 2.1 file, only while a migration
--                                      prompt is pending for edited copies)
--   4. created from <config>/user_settings.example.lua on first start
--
-- 2.2 - 2.7 kept the settings in <config>/codeart_settings.lua (with .bak
-- copies) and packs in <config>/languages/. On startup they are moved into
-- user/ once (see M.migrate_layout): copies are checked before anything is
-- moved, nothing is overwritten, and the originals go to user/backup/.
--
-- The legacy lua/user_settings.lua stays tracked and UNCHANGED until v3.0:
-- touching it upstream would make `git pull --ff-only` fail for users who
-- edited it. LEGACY_SHA256 below must match that committed file.

local M = {}

local uv = vim.uv

-- sha256 of the shipped lua/user_settings.lua (CodeArt 2.1), LF line endings.
M.LEGACY_SHA256 = "2cbc0b4b3f1a1b61a0397eea5d871477a7050642033d1ad5e7ca8c2f84879283"

M.root = vim.fn.stdpath("config")
M.user_dir = vim.fs.joinpath(M.root, "user")
M.user_file = vim.fs.joinpath(M.user_dir, "settings.lua")
M.plugins_dir = vim.fs.joinpath(M.user_dir, "plugins")
M.languages_dir = vim.fs.joinpath(M.user_dir, "languages")
M.keymaps_file = vim.fs.joinpath(M.user_dir, "keymaps.lua")
M.autocmds_file = vim.fs.joinpath(M.user_dir, "autocmds.lua")
M.backup_dir = vim.fs.joinpath(M.user_dir, "backup")
-- Where 2.2 - 2.7 kept them (moved into user/ by M.migrate_layout).
M.old_user_file = vim.fs.joinpath(M.root, "codeart_settings.lua")
M.old_languages_dir = vim.fs.joinpath(M.root, "languages")
M.example_file = vim.fs.joinpath(M.root, "user_settings.example.lua")
M.legacy_file = vim.fs.joinpath(M.root, "lua", "user_settings.lua")
M.state_dir = vim.fs.joinpath(vim.fn.stdpath("state"), "codeart")
M.declined_marker = vim.fs.joinpath(M.state_dir, "settings_migration_declined")

-- Filled by setup().
M.values = nil
M.source = nil
M.pending_migration = false
M.load_error = nil -- error message when the settings file failed to load
M.issues = {} -- unknown or renamed keys (lua/codeart/schema.lua)
M.schema_version = 2
M.migration = nil -- what M.migrate_layout did at startup (nil: nothing to do)
M.plugin_files = {} -- user/plugins/*.lua that were loaded
M.file_errors = {} -- path -> error, for user/ files that failed to load

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "CodeArt" })
end

local function exists(path)
  return uv.fs_stat(path) ~= nil
end

local function read_file(path)
  local fd = io.open(path, "rb")
  if not fd then
    return nil
  end
  local content = fd:read("*a")
  fd:close()
  return content
end

local function write_file(path, content)
  local fd, err = io.open(path, "wb")
  if not fd then
    return false, err
  end
  fd:write(content)
  fd:close()
  return true
end

local function copy_file(src, dst)
  local content = read_file(src)
  if not content then
    return false, "cannot read " .. src
  end
  return write_file(dst, content)
end

local function lstat(path)
  return uv.fs_lstat(path)
end

local function short(path)
  return vim.fn.fnamemodify(path, ":~")
end

---A free name in `dir` for `name` (name, name.1, name.2, ...).
local function free_path(dir, name)
  local path = vim.fs.joinpath(dir, name)
  local i = 0
  while lstat(path) do
    i = i + 1
    path = vim.fs.joinpath(dir, name .. "." .. i)
  end
  return path
end

---Move `path` into `dir` (created when missing) without overwriting.
local function move_into(path, dir)
  vim.fn.mkdir(dir, "p")
  local dst = free_path(dir, vim.fs.basename(path))
  local ok, err = uv.fs_rename(path, dst)
  if not ok then
    error(string.format("could not move %s to %s: %s", path, dst, tostring(err)))
  end
  return dst
end

---The absolute target of the symlink `link`.
local function link_target(link)
  local target = uv.fs_readlink(link)
  if target and not target:match("^/") and not target:match("^%a:[/\\]") then
    target = vim.fs.joinpath(vim.fs.dirname(link), target)
  end
  return target and vim.fs.normalize(target)
end

---Put the content (or, for a symlink, the link) of `src` at `dst`, which must
---not exist, and check it before returning.
local function copy_or_link(src, dst)
  local st = lstat(src)
  if st.type == "link" then
    local target = link_target(src)
    local ok, err = uv.fs_symlink(target, dst)
    if not ok then
      error(string.format("could not create the link %s: %s", dst, tostring(err)))
    end
  elseif st.type == "directory" then
    error(src .. " is a folder")
  else
    local content = read_file(src)
    if not content then
      error("cannot read " .. src)
    end
    local tmp = dst .. ".codeart-tmp"
    local ok, err = write_file(tmp, content)
    if not ok then
      os.remove(tmp)
      error(string.format("could not write %s: %s", tmp, tostring(err)))
    end
    local renamed, rerr = uv.fs_rename(tmp, dst)
    if not renamed then
      os.remove(tmp)
      error(string.format("could not write %s: %s", dst, tostring(rerr)))
    end
  end
  if read_file(dst) ~= read_file(src) then
    error("the copy " .. dst .. " does not match " .. src)
  end
end

local function mtime(path)
  local st = uv.fs_stat(path)
  return st and (st.mtime.sec + st.mtime.nsec / 1e9) or 0
end

---Move the 2.2 - 2.7 files into user/: codeart_settings.lua (and its .bak
---copies) and languages/. Safe to run any number of times: each file is
---copied and checked before the original moves to user/backup/, nothing in
---user/ is overwritten, and a second run finds nothing to do.
---Returns nil when there was nothing to move, else
---{ moved = string[], backed_up = string[], warnings = string[] }.
function M.migrate_layout()
  local old_settings = lstat(M.old_user_file)
  local old_baks = vim.fn.glob(M.old_user_file .. ".bak*", true, true)
  local old_langs = lstat(M.old_languages_dir)
  if not old_settings and #old_baks == 0 and not old_langs then
    return nil
  end
  local report = { moved = {}, backed_up = {}, warnings = {} }
  vim.fn.mkdir(M.user_dir, "p")
  if not uv.fs_stat(M.user_dir) then
    error("could not create " .. M.user_dir)
  end

  if old_settings then
    if not lstat(M.user_file) then
      copy_or_link(M.old_user_file, M.user_file)
      report.moved[#report.moved + 1] = "codeart_settings.lua → user/settings.lua"
      -- Code (not comments: the example's mention both) that uses the old paths.
      local code = (read_file(M.user_file) or ""):gsub("%-%-%[(=*)%[.-%]%1%]", ""):gsub("%-%-[^\n]*", "")
      if code:find("codeart_settings", 1, true) or code:find("languages/", 1, true) then
        report.warnings[#report.warnings + 1] =
          "user/settings.lua mentions codeart_settings.lua or languages/; check those paths (now user/settings.lua and user/languages/)"
      end
    elseif read_file(M.user_file) ~= read_file(M.old_user_file) then
      -- Both exist and differ (e.g. edited after a rollback to 2.7): keep the
      -- newer one as user/settings.lua; the other goes to user/backup/.
      if mtime(M.old_user_file) > mtime(M.user_file) then
        local kept = move_into(M.user_file, M.backup_dir)
        copy_or_link(M.old_user_file, M.user_file)
        report.warnings[#report.warnings + 1] = string.format(
          "codeart_settings.lua was newer than user/settings.lua, so it is now user/settings.lua; the older user/settings.lua is %s",
          short(kept)
        )
      else
        report.warnings[#report.warnings + 1] =
          "codeart_settings.lua differed from user/settings.lua (which is newer and is used)"
      end
    end
    report.backed_up[#report.backed_up + 1] = short(move_into(M.old_user_file, M.backup_dir))
  end

  for _, bak in ipairs(old_baks) do
    report.backed_up[#report.backed_up + 1] = short(move_into(bak, M.backup_dir))
  end

  if old_langs then
    local backup_langs = vim.fs.joinpath(M.backup_dir, "languages")
    if old_langs.type == "link" then
      if not lstat(M.languages_dir) then
        local ok, err = uv.fs_symlink(link_target(M.old_languages_dir), M.languages_dir)
        if not ok then
          error("could not create the link " .. M.languages_dir .. ": " .. tostring(err))
        end
        report.moved[#report.moved + 1] = "languages/ → user/languages/ (a link to the same folder)"
      else
        report.warnings[#report.warnings + 1] =
          "languages/ is a link and user/languages/ exists; user/languages/ is used"
      end
      report.backed_up[#report.backed_up + 1] = short(move_into(M.old_languages_dir, M.backup_dir))
    elseif old_langs.type == "directory" then
      vim.fn.mkdir(M.languages_dir, "p")
      local count = 0
      for name in vim.fs.dir(M.old_languages_dir) do
        local src = vim.fs.joinpath(M.old_languages_dir, name)
        local dst = vim.fs.joinpath(M.languages_dir, name)
        if not lstat(dst) then
          local ok, err = uv.fs_rename(src, dst)
          if not ok then
            error(string.format("could not move %s to %s: %s", src, dst, tostring(err)))
          end
          count = count + 1
        else
          if read_file(dst) ~= read_file(src) then
            report.warnings[#report.warnings + 1] = string.format(
              "languages/%s differs from user/languages/%s, which is used; the old one is in user/backup/languages/",
              name,
              name
            )
          end
          report.backed_up[#report.backed_up + 1] = short(move_into(src, backup_langs))
        end
      end
      if count > 0 then
        report.moved[#report.moved + 1] = string.format("languages/ → user/languages/ (%d file(s))", count)
      end
      if not uv.fs_rmdir(M.old_languages_dir) then
        report.warnings[#report.warnings + 1] = "languages/ could not be removed"
      end
    end
  end
  return report
end

local function report_migration(report)
  if not report then
    return
  end
  local lines = { "CodeArt 2.8 keeps your files in " .. short(M.user_dir) .. "/ (lua/ is CodeArt's own code):" }
  for _, m in ipairs(report.moved) do
    lines[#lines + 1] = "  " .. m
  end
  for _, w in ipairs(report.warnings) do
    lines[#lines + 1] = "  Note: " .. w
  end
  if #report.backed_up > 0 then
    lines[#lines + 1] = "The originals are in " .. short(M.backup_dir) .. "/."
  end
  lines[#lines + 1] = "See the 2.8 migration notes (docs/migration.md)."
  local level = #report.warnings > 0 and vim.log.levels.WARN or vim.log.levels.INFO
  local msg = table.concat(lines, "\n")
  vim.schedule(function()
    notify(msg, level)
  end)
end

---Run migrate_layout() and report it; on an error say so and keep using the
---old files.
function M.run_migration()
  local ok, result = pcall(M.migrate_layout)
  if not ok then
    M.migration_error = tostring(result)
    vim.schedule(function()
      notify(
        "CodeArt could not move your settings into "
          .. short(M.user_dir)
          .. "/:\n"
          .. M.migration_error
          .. "\nYour files were left where they are and are still used. Run :CodeArtMigrateSettings to try again.",
        vim.log.levels.ERROR
      )
    end)
    return nil
  end
  M.migration = result
  report_migration(result)
  return result
end

---Return "missing", "unchanged" or "modified" for the legacy lua/user_settings.lua.
---Compares against the hash of the shipped file, so it works without git and
---also catches edits the user committed locally.
function M.legacy_status()
  local content = read_file(M.legacy_file)
  if not content then
    return "missing"
  end
  content = content:gsub("\r\n", "\n")
  if vim.fn.sha256(content) == M.LEGACY_SHA256 then
    return "unchanged"
  end
  return "modified"
end

-- Modules that moved under lua/codeart/ in 2.5 (old name -> new name).
M.RENAMED_MODULES = {
  user_settings = "codeart.settings",
  utils = "codeart.utils",
  settings = "codeart.options",
  maps = "codeart.maps",
  theme = "codeart.theme",
  plugins = "codeart.plugins",
}

---Rewrite the `utils` module and the other pre-2.5 module names in Lua
---source to their lua/codeart/ names. Used when copying an old settings file.
---@param content string
---@return string content, integer count
function M.rewrite_requires(content)
  local total = 0
  for old, new in pairs(M.RENAMED_MODULES) do
    local n1, n2
    content, n1 = content:gsub("require%((['\"])" .. old .. "%1%)", 'require("' .. new .. '")')
    content, n2 = content:gsub("require%((['\"])" .. old .. "%.", 'require("' .. new .. ".")
    total = total + n1 + n2
  end
  return content, total
end

---Explain an error caused by a pre-2.5 module name, or return nil.
function M.renamed_module_hint(err)
  local name = tostring(err):match("module '([%w_%.%-]+)' not found")
  if not name then
    return nil
  end
  local head, rest = name:match("^([%w_]+)(.*)$")
  local new = head and M.RENAMED_MODULES[head]
  if not new then
    return nil
  end
  return string.format(
    'CodeArt 2.5 moved its modules under lua/codeart/: use require("%s%s") instead of require("%s").',
    new,
    rest,
    name
  )
end

---Load a settings file. Returns a table ({} on error, with a notification).
function M.load_file(path)
  local ok, result
  if path == M.legacy_file then
    -- The 2.1 file requires the old `utils` module; load it with the 2.5 names.
    local content = read_file(path) or ""
    local chunk, err = loadstring((M.rewrite_requires(content)), "@" .. path)
    if chunk then
      ok, result = pcall(chunk)
    else
      ok, result = false, err
    end
  else
    ok, result = pcall(dofile, path)
  end
  if not ok then
    M.load_error = tostring(result)
    local hint = M.renamed_module_hint(result)
    notify(
      "Error in " .. path .. ":\n" .. tostring(result) .. (hint and ("\n" .. hint) or "") .. "\nUsing CodeArt defaults.",
      vim.log.levels.ERROR
    )
    return {}
  end
  if result == nil then
    return {}
  end
  if type(result) ~= "table" then
    M.load_error = "must return a table (got " .. type(result) .. ")"
    notify(path .. " must return a table (got " .. type(result) .. "). Using CodeArt defaults.", vim.log.levels.ERROR)
    return {}
  end
  return result
end

---Deep-merge user settings over a fresh copy of the defaults.
function M.merge(user)
  local v3 = require("codeart.schema_v3")
  local effective = v3.is_v3(user) and v3.v3_to_v2(user) or (user or {})
  return vim.tbl_deep_extend("force", vim.deepcopy(require("codeart.defaults")), effective)
end

---Create codeart_settings.lua from the example. Returns true on success.
function M.create_from_example()
  if exists(M.user_file) then
    return true
  end
  vim.fn.mkdir(M.user_dir, "p")
  local ok, err = copy_file(M.example_file, M.user_file)
  if not ok then
    notify("Could not create " .. M.user_file .. ": " .. tostring(err), vim.log.levels.ERROR)
    return false
  end
  notify("Created " .. M.user_file .. ". Put your CodeArt settings there.")
  return true
end

---Copy the edited legacy lua/user_settings.lua (2.1) into user/settings.lua.
---An existing user/settings.lua is backed up first.
---@param quiet? boolean no message when there is nothing to copy
function M.migrate(quiet)
  if M.legacy_status() ~= "modified" then
    if not quiet then
      notify("Nothing to migrate: lua/user_settings.lua matches the shipped default.")
    end
    return false
  end
  vim.fn.mkdir(M.user_dir, "p")
  if exists(M.user_file) then
    local backup = M.user_file .. ".bak-" .. os.date("%Y%m%d-%H%M%S")
    local ok, err = copy_file(M.user_file, backup)
    if not ok then
      notify("Could not back up " .. M.user_file .. ": " .. tostring(err), vim.log.levels.ERROR)
      return false
    end
    notify("Backed up your current settings to " .. backup)
  end
  -- Copy with the 2.5 module names (utils -> codeart.utils).
  local ok, err = write_file(M.user_file, (M.rewrite_requires(read_file(M.legacy_file) or "")))
  if not ok then
    notify("Could not write " .. M.user_file .. ": " .. tostring(err), vim.log.levels.ERROR)
    return false
  end
  os.remove(M.declined_marker)
  M.pending_migration = false
  notify(
    "Copied your edits from lua/user_settings.lua to user/settings.lua.\n"
      .. "Restart Neovim to apply. You can now restore the tracked file with:\n"
      .. "  git -C "
      .. M.root
      .. " checkout -- lua/user_settings.lua"
  )
  return true
end

---:CodeArtMigrateSettings: move the 2.2 - 2.7 files into user/ and copy the
---edits of a 2.1 lua/user_settings.lua; says when there is nothing to do.
function M.migrate_command()
  local ok, result = pcall(M.migrate_layout)
  if not ok then
    notify("Could not move your files into " .. short(M.user_dir) .. "/:\n" .. tostring(result), vim.log.levels.ERROR)
    return false
  end
  report_migration(result)
  local legacy = M.migrate(true)
  if not result and not legacy then
    notify("Nothing to migrate: your settings are in " .. short(M.user_file) .. ".")
  elseif result then
    vim.schedule(function()
      notify("Restart Neovim to use " .. short(M.user_dir) .. "/.")
    end)
  end
  return result ~= nil or legacy
end

---User said no: start from the example and do not ask again.
function M.decline()
  vim.fn.mkdir(M.state_dir, "p")
  write_file(M.declined_marker, os.date("%Y-%m-%d %H:%M:%S") .. "\n")
  M.pending_migration = false
  if M.create_from_example() then
    notify(
      "Your edits in lua/user_settings.lua were left untouched and are no longer used after a restart.\n"
        .. "Run :CodeArtMigrateSettings any time to copy them into user/settings.lua."
    )
  end
end

---Ask whether to copy the edited legacy file. `on_done(answer)` runs after
---the choice with "yes", "no" or nil (dismissed).
function M.prompt(on_done)
  vim.ui.select({
    "Yes, copy my edits into user/settings.lua",
    "No, start from the example (ask me never again)",
  }, {
    prompt = "CodeArt: settings now live in user/settings.lua. Your lua/user_settings.lua has edits. Copy them?",
  }, function(_, idx)
    local answer
    if idx == 1 then
      M.migrate()
      answer = "yes"
    elseif idx == 2 then
      M.decline()
      answer = "no"
    else
      notify("Settings migration skipped for now. CodeArt will ask again next start (or run :CodeArtMigrateSettings).")
    end
    if on_done then
      on_done(answer)
    end
  end)
end

---:CodeArtConfig: open user/settings.lua, creating it from the example if
---it is missing. While an edited lua/user_settings.lua is still in use, ask
---about migrating first so its edits are not silently replaced.
function M.open_config()
  local function open()
    if exists(M.user_file) then
      vim.cmd.edit(vim.fn.fnameescape(M.user_file))
    end
  end
  if exists(M.user_file) then
    return open()
  end
  if M.legacy_status() == "modified" and not exists(M.declined_marker) then
    return M.prompt(function(answer)
      if answer then
        open()
      end
    end)
  end
  if M.create_from_example() then
    open()
  end
end

---Decide which file to load. Returns the path, or nil to use defaults only.
function M.resolve_source()
  if exists(M.user_file) then
    return M.user_file
  end
  -- Moving it into user/ failed this start: keep using it.
  if exists(M.old_user_file) then
    return M.old_user_file
  end
  if M.legacy_status() == "modified" and not exists(M.declined_marker) then
    -- Keep using the user's edited legacy file this session; ask after startup.
    M.pending_migration = true
    return M.legacy_file
  end
  if M.create_from_example() then
    return M.user_file
  end
  return nil
end

---Warn once per start about unknown or renamed keys in the user's file.
function M.report_issues()
  M.issues = require("codeart.schema").check(M.user)
  if #M.issues == 0 then
    return
  end
  local lines = {
    string.format("%d unknown setting(s) in %s (ignored):", #M.issues, vim.fn.fnamemodify(M.source, ":~")),
  }
  local max = 10
  for i, issue in ipairs(M.issues) do
    if i > max then
      lines[#lines + 1] = string.format("... and %d more", #M.issues - max)
      break
    end
    lines[#lines + 1] = "- " .. issue.message
  end
  lines[#lines + 1] = "See :checkhealth codeart and the configuration docs."
  local msg = table.concat(lines, "\n")
  vim.schedule(function()
    notify(msg, vim.log.levels.WARN)
  end)
end

---Load a user/ Lua file (keymaps.lua, autocmds.lua, plugins/*.lua) and
---return its result; errors are reported once and recorded for health.
function M.load_user_file(path)
  local ok, result = pcall(dofile, path)
  if not ok then
    M.file_errors[path] = tostring(result)
    notify("Error in " .. path .. ":\n" .. tostring(result), vim.log.levels.ERROR)
    return nil
  end
  M.file_errors[path] = nil
  return result
end

local function is_spec(v)
  return type(v) == "string" or (type(v) == "table" and (type(v[1]) == "string" or v.dir or v.url or v.import))
end

---lazy.nvim specs from user/plugins/*.lua (in file name order). A file
---returns one spec or a list of specs; a spec for a plugin CodeArt already
---has is merged into CodeArt's by lazy.nvim.
---@return table[]
function M.plugin_specs()
  local specs = {}
  M.plugin_files = {}
  if not uv.fs_stat(M.plugins_dir) then
    return specs
  end
  local files = {}
  for name, kind in vim.fs.dir(M.plugins_dir) do
    if name:match("%.lua$") and (kind == "file" or kind == "link") then
      files[#files + 1] = name
    end
  end
  table.sort(files)
  for _, name in ipairs(files) do
    local path = vim.fs.joinpath(M.plugins_dir, name)
    local result = M.load_user_file(path)
    if result ~= nil then
      if is_spec(result) then
        specs[#specs + 1] = result
        M.plugin_files[#M.plugin_files + 1] = path
      elseif type(result) == "table" and vim.islist(result) then
        local bad = false
        for _, spec in ipairs(result) do
          if not is_spec(spec) then
            bad = true
          end
        end
        if bad then
          M.file_errors[path] = 'must return a lazy.nvim spec or a list of them, like { "owner/repo", opts = {} }'
          notify(path .. " " .. M.file_errors[path], vim.log.levels.ERROR)
        else
          vim.list_extend(specs, result)
          M.plugin_files[#M.plugin_files + 1] = path
        end
      else
        M.file_errors[path] = 'must return a lazy.nvim spec or a list of them, like { "owner/repo", opts = {} }'
        notify(path .. " " .. M.file_errors[path], vim.log.levels.ERROR)
      end
    end
  end
  return specs
end

---Run user/keymaps.lua, then user/autocmds.lua (init.lua calls this last).
function M.load_after()
  for _, path in ipairs({ M.keymaps_file, M.autocmds_file }) do
    if uv.fs_stat(path) then
      M.load_user_file(path)
    end
  end
end

function M.setup()
  M.pending_migration = false
  M.load_error = nil
  M.migration_error = nil
  M.file_errors = {}
  M.run_migration()
  M.source = M.resolve_source()
  M.user = M.source and M.load_file(M.source) or {}
  local v3 = require("codeart.schema_v3")
  M.schema_version = v3.is_v3(M.user) and 3 or 2
  M.effective_user = M.schema_version == 3 and v3.v3_to_v2(M.user) or M.user
  M.values = M.merge(M.user)
  require("codeart.compat").apply(M.values, M.effective_user)
  require("codeart.picker").validate(M.values)
  require("codeart.languages").setup(M.values)
  M.report_issues()
  -- Every `require("codeart.settings")` in CodeArt now gets the merged table.
  package.loaded["codeart.settings"] = M.values

  vim.api.nvim_create_user_command("CodeArtMigrateSettings", function()
    M.migrate_command()
  end, {
    nargs = 0,
    desc = "Move codeart_settings.lua and languages/ into user/, or copy edits from lua/user_settings.lua",
  })

  vim.api.nvim_create_user_command("CodeArtConfig", function()
    M.open_config()
  end, { nargs = 0, desc = "Open user/settings.lua (created from the example if missing)" })

  vim.api.nvim_create_user_command("CodeArtMigrateV3", function()
    require("codeart.migrate_v3").open_preview()
  end, { nargs = 0, desc = "Preview user/settings.lua converted to schema v3 (dry run, no files written)" })

  if M.pending_migration then
    vim.api.nvim_create_autocmd("VimEnter", {
      once = true,
      callback = function()
        vim.schedule(function()
          -- No UI (headless/scripts): never block on a prompt.
          if #vim.api.nvim_list_uis() == 0 then
            return
          end
          M.prompt()
        end)
      end,
    })
  end

  return M.values
end

return M
