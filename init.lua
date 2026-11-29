-- Sourcing config files.
local utils = require("utils")
if not utils.has_minimum_version() then
  utils.notify_neovim_too_old()
  return
end

-- Load codeart_settings.lua merged over the defaults before anything reads
-- require("user_settings").
require("codeart.user_config").setup()

require("settings")
require("maps")
require("plugins")
require("theme")
require("user_settings").config.other_configs()
