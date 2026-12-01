-- Loads the user's CodeArt settings and exposes them as `require("codeart.settings")`.
--
-- Lookup (first match wins):
--   1. <config>/codeart_settings.lua   (git-ignored, the file users edit)
--   2. <config>/lua/user_settings.lua  (legacy 2.1 file, only while a migration
--                                      prompt is pending for edited copies)
--   3. created from <config>/user_settings.example.lua on first start
-- The chosen file is deep-merged over lua/codeart/defaults.lua.
--
-- The legacy lua/user_settings.lua stays tracked and UNCHANGED until v3.0:
-- touching it upstream would make `git pull --ff-only` fail for users who
-- edited it. LEGACY_SHA256 below must match that committed file.

local M = {}

local uv = vim.uv

-- sha256 of the shipped lua/user_settings.lua (CodeArt 2.1), LF line endings.
M.LEGACY_SHA256 = "2cbc0b4b3f1a1b61a0397eea5d871477a7050642033d1ad5e7ca8c2f84879283"

M.root = vim.fn.stdpath("config")
M.user_file = vim.fs.joinpath(M.root, "codeart_settings.lua")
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
  return vim.tbl_deep_extend("force", vim.deepcopy(require("codeart.defaults")), user or {})
end

---Create codeart_settings.lua from the example. Returns true on success.
function M.create_from_example()
  if exists(M.user_file) then
    return true
  end
  local ok, err = copy_file(M.example_file, M.user_file)
  if not ok then
    notify("Could not create " .. M.user_file .. ": " .. tostring(err), vim.log.levels.ERROR)
    return false
  end
  notify("Created " .. M.user_file .. ". Put your CodeArt settings there.")
  return true
end

---Copy the edited legacy lua/user_settings.lua into codeart_settings.lua.
---An existing codeart_settings.lua is backed up first.
function M.migrate()
  if M.legacy_status() ~= "modified" then
    notify("Nothing to migrate: lua/user_settings.lua matches the shipped default.")
    return false
  end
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
    "Copied your edits from lua/user_settings.lua to codeart_settings.lua.\n"
      .. "Restart Neovim to apply. You can now restore the tracked file with:\n"
      .. "  git -C "
      .. M.root
      .. " checkout -- lua/user_settings.lua"
  )
  return true
end

---User said no: start from the example and do not ask again.
function M.decline()
  vim.fn.mkdir(M.state_dir, "p")
  write_file(M.declined_marker, os.date("%Y-%m-%d %H:%M:%S") .. "\n")
  M.pending_migration = false
  if M.create_from_example() then
    notify(
      "Your edits in lua/user_settings.lua were left untouched and are no longer used after a restart.\n"
        .. "Run :CodeArtMigrateSettings any time to copy them into codeart_settings.lua."
    )
  end
end

---Ask whether to copy the edited legacy file. `on_done(answer)` runs after
---the choice with "yes", "no" or nil (dismissed).
function M.prompt(on_done)
  vim.ui.select({
    "Yes, copy my edits into codeart_settings.lua",
    "No, start from the example (ask me never again)",
  }, {
    prompt = "CodeArt: settings now live in codeart_settings.lua. Your lua/user_settings.lua has edits. Copy them?",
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

---:CodeArtConfig: open codeart_settings.lua, creating it from the example if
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

function M.setup()
  M.pending_migration = false
  M.load_error = nil
  M.source = M.resolve_source()
  M.user = M.source and M.load_file(M.source) or {}
  M.values = M.merge(M.user)
  require("codeart.compat").apply(M.values, M.user)
  require("codeart.picker").validate(M.values)
  require("codeart.languages").setup(M.values)
  M.report_issues()
  -- Every `require("codeart.settings")` in CodeArt now gets the merged table.
  package.loaded["codeart.settings"] = M.values

  vim.api.nvim_create_user_command("CodeArtMigrateSettings", function()
    M.migrate()
  end, { nargs = 0, desc = "Copy edits from lua/user_settings.lua into codeart_settings.lua" })

  vim.api.nvim_create_user_command("CodeArtConfig", function()
    M.open_config()
  end, { nargs = 0, desc = "Open codeart_settings.lua (created from the example if missing)" })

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
