local overseer = require("codeart.utils").safe_require("overseer")
if not overseer then
  return
end

local opts = {
  task_list = {
    direction = "bottom",
  },
}
local user = require("codeart.settings").config.overseer
if type(user) == "table" then
  opts = vim.tbl_deep_extend("force", opts, user)
end
overseer.setup(opts)

-- Templates from the language packs (the `run` field): CMake, dotnet,
-- Maven, Gradle, go, Python, single files, ... (lua/codeart/run_templates.lua).
require("codeart.run_templates").register(overseer)

-- Android extra: the Gradle tasks of an Android project (lua/codeart/android.lua).
if require("codeart.extras").on("android") then
  require("codeart.android").register(overseer)
end

return overseer
