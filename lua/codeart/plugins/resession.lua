local resession = require("codeart.utils").safe_require("resession")
if not resession then
  return
end

local opts = {
  -- CodeArt saves on quit itself (lua/codeart/sessions.lua).
  autosave = { enabled = false },
}
local user = require("codeart.settings").config.resession
if type(user) == "table" then
  opts = vim.tbl_deep_extend("force", opts, user)
end
resession.setup(opts)

return resession
