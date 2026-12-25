-- Public items that CodeArt 3.0 removes (docs/stability.md). Each item can
-- tell whether this user still relies on it. :checkhealth codeart lists them,
-- and the items that apply are shown once in a notice after updating to the
-- release that announced them (one marker per NOTICE_VERSION under
-- stdpath("state")/codeart/notices, the same folder as codeart.compat).
local M = {}

-- Bump when a release announces new removals, so the notice shows again.
M.NOTICE_VERSION = "2.9"
M.REMOVAL = "3.0"

-- disable_plugins flags of the 2.3 replacements, mapped by codeart.compat.
local OLD_FLAGS = { "nord", "truezen", "neoscroll", "lsp_signature", "vim_resize", "ts_context_commentstring" }
local OLD_CONFIG = { "true_zen", "neoscroll", "lsp_signature", "ts_context_commentstring", "comment" }

local function tbl(v)
  return type(v) == "table" and v or {}
end

---@class codeart.Deprecation
---@field id string
---@field what string what goes away in 3.0
---@field instead string what to do instead
---@field used fun(uc: table): string|nil why this user is affected, or nil

---@type codeart.Deprecation[]
M.items = {
  {
    id = "legacy-user-settings",
    what = "lua/user_settings.lua, the 2.1 settings file (kept unchanged only so `git pull` works)",
    instead = "Keep your settings in user/settings.lua (:CodeArtConfig). Run :CodeArtMigrateSettings first if your edits are still in the old file",
    used = function(uc)
      local status = uc.legacy_status()
      if status == "modified" then
        return "your lua/user_settings.lua has edits"
      end
      if uc.source == uc.legacy_file then
        return "CodeArt still reads your settings from lua/user_settings.lua"
      end
    end,
  },
  {
    id = "migrate-settings",
    what = ":CodeArtMigrateSettings and the automatic move of codeart_settings.lua and languages/ (2.2 - 2.7) into user/",
    instead = "Update to 2.9 before 3.0 and start Neovim once, so the move happens while it still exists",
    used = function(uc)
      if uc.pending_migration then
        return "a settings migration is still pending"
      end
      if vim.uv.fs_lstat(uc.old_user_file) or vim.uv.fs_lstat(uc.old_languages_dir) then
        return "codeart_settings.lua or languages/ is still in the config folder"
      end
    end,
  },
  {
    id = "renamed-plugin-settings",
    what = "the settings of plugins replaced in 2.3 (`disable_plugins.nord`, `.truezen`, `.neoscroll`, `.lsp_signature`, `.vim_resize`, `.ts_context_commentstring` and `config.true_zen`, `.neoscroll`, `.lsp_signature`, `.ts_context_commentstring`, `.comment`), which CodeArt still maps onto their successors",
    instead = "Use the new names: nordic, snacks, smooth_scroll, signature_hint, resize, ts_comments, and config.snacks / config.blink",
    used = function(uc)
      local user = tbl(uc.user)
      local found = {}
      for _, k in ipairs(OLD_FLAGS) do
        if tbl(user.disable_plugins)[k] ~= nil then
          found[#found + 1] = "disable_plugins." .. k
        end
      end
      for _, k in ipairs(OLD_CONFIG) do
        if tbl(user.config)[k] ~= nil then
          found[#found + 1] = "config." .. k
        end
      end
      if #found > 0 then
        return "you set " .. table.concat(found, ", ")
      end
    end,
  },
  {
    id = "backwards-disable-flags",
    what = "turning on an off-by-default plugin with `disable_plugins.<name> = false` (a double negative); 3.0 replaces these flags with plain on/off switches, listed in its changelog",
    instead = "Nothing to do yet: your setting keeps working in 2.x, and the 3.0 changelog gives the new key for each flag",
    used = function(uc)
      local defaults = tbl(require("codeart.defaults").disable_plugins)
      local found = {}
      for k, v in pairs(tbl(tbl(uc.user).disable_plugins)) do
        if v == false and defaults[k] == true then
          found[#found + 1] = "disable_plugins." .. k .. " = false"
        end
      end
      table.sort(found)
      if #found > 0 then
        return "you set " .. table.concat(found, ", ")
      end
    end,
  },
  {
    id = "tz-commands",
    what = "the :TZFocus, :TZAtaraxis, :TZNarrow and :TZMinimalist compatibility commands from true-zen.nvim (replaced in 2.3)",
    instead = "Use snacks.nvim zen/zoom keys (<leader>bm to zoom, <leader>bz for zen mode) instead",
    used = function(uc)
      local user = tbl(uc.user)
      local found = {}
      if tbl(user.disable_plugins).truezen ~= nil then
        found[#found + 1] = "disable_plugins.truezen"
      end
      if tbl(user.config).true_zen ~= nil then
        found[#found + 1] = "config.true_zen"
      end
      for _, file in ipairs({ uc.keymaps_file, uc.autocmds_file }) do
        if type(file) == "string" and vim.uv.fs_stat(file) then
          local fd = io.open(file, "r")
          if fd then
            local body = fd:read("*a") or ""
            fd:close()
            if
              body:match("TZFocus")
              or body:match("TZAtaraxis")
              or body:match("TZNarrow")
              or body:match("TZMinimalist")
            then
              found[#found + 1] = vim.fn.fnamemodify(file, ":t")
            end
          end
        end
      end
      if #found > 0 then
        return "referenced in " .. table.concat(found, ", ")
      end
    end,
  },
}

---Items this user relies on, as { item, reason } pairs.
---@param uc? table codeart.user_config (after setup)
function M.affected(uc)
  uc = uc or require("codeart.user_config")
  local out = {}
  for _, item in ipairs(M.items) do
    local ok, reason = pcall(item.used, uc)
    if ok and reason then
      out[#out + 1] = { item = item, reason = reason }
    end
  end
  return out
end

function M.marker()
  return vim.fs.joinpath(vim.fn.stdpath("state"), "codeart", "notices", "removals-" .. M.NOTICE_VERSION)
end

---The notice text for the affected items, or nil when nothing applies.
function M.message(affected)
  if #affected == 0 then
    return nil
  end
  local lines = { "CodeArt " .. M.REMOVAL .. " will remove things your setup still uses:" }
  for _, a in ipairs(affected) do
    lines[#lines + 1] = "- " .. a.item.what .. " (" .. a.reason .. "). " .. a.item.instead .. "."
  end
  lines[#lines + 1] = "Details: :checkhealth codeart and https://artart222.github.io/CodeArt/stability/"
  return table.concat(lines, "\n")
end

---Show the notice once per NOTICE_VERSION, after startup. Writes the marker
---even when nothing applies, so later starts only stat one file.
function M.notify_once()
  local marker = M.marker()
  if vim.uv.fs_stat(marker) then
    return
  end
  vim.fn.mkdir(vim.fs.dirname(marker), "p")
  local fd = io.open(marker, "w")
  if fd then
    fd:write(os.date("%Y-%m-%d %H:%M:%S") .. "\n")
    fd:close()
  end
  local msg = M.message(M.affected())
  if msg then
    vim.notify(msg, vim.log.levels.WARN, { title = "CodeArt" })
  end
end

---Called from init.lua: check after VimEnter, off the startup path, and
---only with a UI (headless runs and scripts never see or consume the notice).
function M.setup()
  vim.api.nvim_create_autocmd("VimEnter", {
    once = true,
    callback = function()
      vim.defer_fn(function()
        if #vim.api.nvim_list_uis() > 0 then
          M.notify_once()
        end
      end, 200)
    end,
  })
end

return M
