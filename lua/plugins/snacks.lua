local snacks = require("utils").safe_require("snacks")
if not snacks then
  return
end

-- Only the zen module (zen mode + zoom) is enabled by default. Other snacks
-- modules stay off unless the user turns them on via config.snacks.
local snacks_config = {
  zen = { enabled = true },
}

local config = require("user_settings").config
if config.snacks then
  snacks_config = vim.tbl_deep_extend("force", snacks_config, config.snacks)
end

snacks.setup(snacks_config)
