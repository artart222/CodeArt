-- Sourcing config files.
local utils = require("codeart.utils")
if not utils.has_minimum_version() then
  utils.notify_neovim_too_old()
  return
end

-- Load codeart_settings.lua merged over the defaults before anything reads
-- require("codeart.settings").
require("codeart.user_config").setup()

require("codeart.options")
require("codeart.maps")
require("codeart.plugins")
require("codeart.theme")
require("codeart.settings").config.other_configs()
require("codeart.theme").apply_colorscheme(require("codeart.settings").config.colorscheme)
