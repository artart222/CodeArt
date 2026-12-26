-- Loads the user's CodeArt settings and exposes them as `require("codeart.settings")`.
--
-- Everything of the user's lives in <config>/user/ (git-ignored, never
-- touched by updates); lua/ is CodeArt's own code:
--   user/settings.lua    the settings (schema v3 default; v2 auto-converted in memory)
--   user/plugins/*.lua   plugin specs (new plugins, or overrides to built-in ones)
--   user/languages/*.lua language packs (replace a built-in pack or add one)
--   user/keymaps.lua     run after CodeArt's own key maps and plugins
--   user/autocmds.lua    run after user/keymaps.lua

local M = {}

local uv = vim.uv

M.root = vim.fn.stdpath("config")
M.user_dir = vim.fs.joinpath(M.root, "user")
M.user_file = vim.fs.joinpath(M.user_dir, "settings.lua")
M.plugins_dir = vim.fs.joinpath(M.user_dir, "plugins")
M.languages_dir = vim.fs.joinpath(M.user_dir, "languages")
M.keymaps_file = vim.fs.joinpath(M.user_dir, "keymaps.lua")
M.autocmds_file = vim.fs.joinpath(M.user_dir, "autocmds.lua")
M.backup_dir = vim.fs.joinpath(M.user_dir, "backup")
M.example_file = vim.fs.joinpath(M.root, "user_settings.example.lua")
M.state_dir = vim.fs.joinpath(vim.fn.stdpath("state"), "codeart")
M.notices_dir = vim.fs.joinpath(M.state_dir, "notices")
M.v2_notice_marker = vim.fs.joinpath(M.notices_dir, "v2-to-v3-auto-convert")

-- Filled by setup().
M.values = nil -- internal merged view (v2-shaped for existing internal modules)
M.v3_values = nil -- merged schema v3 settings table
M.user = nil -- raw table loaded from user/settings.lua
M.user_v3 = nil -- normalized v3 table (auto-converted if file was v2)
M.source = nil
M.load_error = nil -- error message when the settings file failed to load
M.issues = {} -- unknown or removed keys (lua/codeart/schema.lua)
M.type_issues = {} -- type or enum errors (lua/codeart/schema.lua)
M.schema_version = 3
M.auto_converted = false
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

local function short(path)
  return vim.fn.fnamemodify(path, ":~")
end

---A free backup path in `dir` for `name`.
local function free_backup_path(dir, name)
  local path = vim.fs.joinpath(dir, name)
  local i = 0
  while uv.fs_lstat(path) do
    i = i + 1
    path = vim.fs.joinpath(dir, name .. "." .. i)
  end
  return path
end

---Load `path` as a Lua file returning a table. Records load_error on failure.
function M.load_file(path)
  local ok, result = pcall(dofile, path)
  if not ok then
    M.load_error = tostring(result)
    notify("Could not load " .. path .. "; using defaults instead.\n" .. M.load_error, vim.log.levels.ERROR)
    return {}
  end
  if result == nil then
    return {}
  end
  if type(result) ~= "table" then
    M.load_error = "must return a table (got " .. type(result) .. ")"
    notify("Could not load " .. path .. ": " .. M.load_error .. "; using defaults instead.", vim.log.levels.ERROR)
    return {}
  end
  return result
end

local function is_empty_table(t)
  return type(t) ~= "table" or next(t) == nil
end

---Deep-merge user settings (v3 or v2) over a fresh copy of the v3 defaults.
---Returns the internal view (v2-shaped) and optionally the merged v3 table.
function M.merge(user)
  local v3 = require("codeart.schema_v3")
  local defaults_v3 = vim.deepcopy(require("codeart.defaults"))
  local input = type(user) == "table" and user or {}
  local user_v3 = v3.is_v3(input) and input or (is_empty_table(input) and { schema_version = 3 } or v3.v2_to_v3(input))
  local merged_v3 = vim.tbl_deep_extend("force", defaults_v3, user_v3)
  merged_v3.schema_version = 3

  -- If the user set hooks.after (e.g. a v2 config.other_configs calling
  -- vim.cmd("colorscheme ...")) without specifying ui.colorscheme, do not let
  -- the default ui.colorscheme override it.
  local has_user_colorscheme = type(user_v3.ui) == "table" and user_v3.ui.colorscheme ~= nil
  local has_user_after = type(user_v3.hooks) == "table" and user_v3.hooks.after ~= nil
  if has_user_after and not has_user_colorscheme and type(merged_v3.ui) == "table" then
    merged_v3.ui.colorscheme = nil
  end

  local internal = v3.v3_to_v2(merged_v3)
  return internal, merged_v3
end

---Create user/settings.lua from user_settings.example.lua. Returns true on success.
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

---One-time notice when a v2 settings file is auto-converted in memory to v3.
function M.notify_v2_auto_convert_once()
  if uv.fs_stat(M.v2_notice_marker) then
    return
  end
  vim.fn.mkdir(M.notices_dir, "p")
  write_file(M.v2_notice_marker, os.date("%Y-%m-%d %H:%M:%S") .. "\n")
  notify(
    "Your "
      .. short(M.user_file)
      .. " uses the v2 settings format and was auto-converted to schema v3 in memory.\n"
      .. "Run :CodeArtMigrateV3 to preview the converted file, or :CodeArtMigrateSettings to rewrite it with a backup.",
    vim.log.levels.WARN
  )
end

---:CodeArtMigrateSettings: back up user/settings.lua and rewrite it as schema v3.
---@return boolean migrated, string|nil backup_path
function M.migrate_command()
  local v3 = require("codeart.schema_v3")
  if not exists(M.user_file) then
    notify("No " .. short(M.user_file) .. " found. Run :CodeArtConfig to create a v3 settings file.")
    return false, nil
  end
  local ok_load, raw_tbl = pcall(dofile, M.user_file)
  if not ok_load or type(raw_tbl) ~= "table" then
    notify(
      "Cannot migrate " .. short(M.user_file) .. ": failed to load (" .. tostring(raw_tbl) .. ").",
      vim.log.levels.ERROR
    )
    return false, nil
  end
  if v3.is_v3(raw_tbl) then
    notify("Nothing to migrate: " .. short(M.user_file) .. " is already on schema_version = 3.")
    return false, nil
  end

  local raw_text = read_file(M.user_file) or ""
  vim.fn.mkdir(M.backup_dir, "p")
  local backup_name = "settings-v2-" .. os.date("%Y%m%d-%H%M%S") .. ".lua"
  local backup_path = free_backup_path(M.backup_dir, backup_name)
  local bak_ok, bak_err = write_file(backup_path, raw_text)
  if not bak_ok then
    notify("Could not back up " .. short(M.user_file) .. ": " .. tostring(bak_err), vim.log.levels.ERROR)
    return false, nil
  end

  local mig = require("codeart.migrate_v3")
  local new_text = mig.render_migration_file(raw_tbl, M.user_file, raw_text, backup_path)
  local tmp = M.user_file .. ".codeart-tmp"
  local w_ok, w_err = write_file(tmp, new_text)
  if not w_ok then
    os.remove(tmp)
    notify("Could not write " .. short(M.user_file) .. ": " .. tostring(w_err), vim.log.levels.ERROR)
    return false, backup_path
  end
  local r_ok, r_err = uv.fs_rename(tmp, M.user_file)
  if not r_ok then
    os.remove(tmp)
    notify("Could not replace " .. short(M.user_file) .. ": " .. tostring(r_err), vim.log.levels.ERROR)
    return false, backup_path
  end

  os.remove(M.v2_notice_marker)
  M.auto_converted = false
  M.schema_version = 3
  notify(
    "Migrated "
      .. short(M.user_file)
      .. " to schema_version = 3.\n"
      .. "Original backed up to "
      .. short(backup_path)
      .. ".\nRestart Neovim to apply."
  )
  return true, backup_path
end

---:CodeArtConfig: open user/settings.lua, creating it from the example if missing.
function M.open_config()
  if not exists(M.user_file) then
    if not M.create_from_example() then
      return
    end
  end
  vim.cmd.edit(vim.fn.fnameescape(M.user_file))
end

---Decide which file to load. Returns the path, or nil to use defaults only.
function M.resolve_source()
  if exists(M.user_file) then
    return M.user_file
  end
  if M.create_from_example() then
    return M.user_file
  end
  return nil
end

---Validate keys (with typo suggestions) and types/enums, and warn once per start.
function M.report_issues()
  local schema = require("codeart.schema")
  local target = M.auto_converted and M.user or M.user_v3
  M.issues = schema.check(target)
  M.type_issues = schema.types(target)

  local total = #M.issues + #M.type_issues
  if total == 0 then
    return
  end

  local src_label = M.source and short(M.source) or "settings"
  local lines = {
    string.format("%d setting issue(s) in %s:", total, src_label),
  }
  local max = 12
  local shown = 0
  for _, issue in ipairs(M.issues) do
    shown = shown + 1
    if shown > max then
      lines[#lines + 1] = string.format("... and %d more", total - max)
      break
    end
    lines[#lines + 1] = "- [key] " .. issue.message
  end
  if shown <= max then
    for _, issue in ipairs(M.type_issues) do
      shown = shown + 1
      if shown > max then
        lines[#lines + 1] = string.format("... and %d more", total - max)
        break
      end
      lines[#lines + 1] = "- [type] " .. issue.message
    end
  end
  lines[#lines + 1] = "See :checkhealth codeart and docs/configuration.md."
  local msg = table.concat(lines, "\n")
  local level = #M.type_issues > 0 and vim.log.levels.ERROR or vim.log.levels.WARN
  vim.schedule(function()
    notify(msg, level)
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

---Plugin specs from user/plugins/*.lua (in file name order). A file returns
---one spec or a list of specs.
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
          M.file_errors[path] = 'must return a plugin spec or a list of them, like { "owner/repo", opts = {} }'
          notify(path .. " " .. M.file_errors[path], vim.log.levels.ERROR)
        else
          vim.list_extend(specs, result)
          M.plugin_files[#M.plugin_files + 1] = path
        end
      else
        M.file_errors[path] = 'must return a plugin spec or a list of them, like { "owner/repo", opts = {} }'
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
  M.load_error = nil
  M.file_errors = {}
  M.auto_converted = false
  M.source = M.resolve_source()
  M.user = M.source and M.load_file(M.source) or {}

  local v3 = require("codeart.schema_v3")
  if v3.is_v3(M.user) then
    M.schema_version = 3
    M.user_v3 = M.user
  elseif is_empty_table(M.user) then
    M.schema_version = 3
    M.user_v3 = { schema_version = 3 }
  else
    M.schema_version = 2
    M.auto_converted = true
    M.user_v3 = v3.v2_to_v3(M.user)
  end

  M.values, M.v3_values = M.merge(M.user_v3)
  require("codeart.picker").validate(M.values)
  require("codeart.languages").setup(M.values)
  M.report_issues()

  -- Every `require("codeart.settings")` in CodeArt now gets the merged table.
  package.loaded["codeart.settings"] = M.values

  vim.api.nvim_create_user_command("CodeArtMigrateV3", function()
    require("codeart.migrate_v3").open_preview()
  end, { nargs = 0, desc = "Preview user/settings.lua converted to schema v3 (dry run, no files written)" })

  vim.api.nvim_create_user_command("CodeArtMigrateSettings", function()
    M.migrate_command()
  end, {
    nargs = 0,
    desc = "Rewrite user/settings.lua to schema v3 after saving a timestamped backup in user/backup/",
  })

  vim.api.nvim_create_user_command("CodeArtConfig", function()
    M.open_config()
  end, { nargs = 0, desc = "Open user/settings.lua (created from the example if missing)" })

  if M.auto_converted then
    vim.api.nvim_create_autocmd("VimEnter", {
      once = true,
      callback = function()
        vim.defer_fn(function()
          if #vim.api.nvim_list_uis() > 0 then
            M.notify_v2_auto_convert_once()
          end
        end, 150)
      end,
    })
  end

  return M.values
end

return M
