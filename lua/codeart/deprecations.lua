-- Public items that CodeArt 4.0 plans to remove (docs/stability.md).
-- The 2.x deprecations (lua/user_settings.lua, 2.2-2.7 auto-move, compat.lua,
-- and :TZ* shims) were removed in CodeArt 3.0.
local M = {}

-- Bump when a release announces new removals, so the notice shows again.
M.NOTICE_VERSION = "3.0"
M.REMOVAL = "4.0"

---@class codeart.Deprecation
---@field id string
---@field what string what goes away in the next major release
---@field instead string what to do instead
---@field used fun(uc: table): string|nil why this user is affected, or nil

---@type codeart.Deprecation[]
M.items = {
  {
    id = "v2-settings-auto-convert",
    what = "in-memory auto-conversion of v2 user/settings.lua files (without schema_version = 3)",
    instead = "Run :CodeArtMigrateV3 to preview and :CodeArtMigrateSettings to rewrite user/settings.lua to schema v3 (with a backup)",
    used = function(uc)
      if uc.auto_converted then
        return "your user/settings.lua is still in v2 format"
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
