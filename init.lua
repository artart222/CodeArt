-- Sourcing config files.
local utils = require("codeart.utils")
if not utils.has_minimum_version() then
  utils.notify_neovim_too_old()
  return
end

-- Load user/settings.lua merged over the defaults before anything reads
-- require("codeart.settings") (and move 2.2 - 2.7 settings into user/).
require("codeart.user_config").setup()
require("codeart.deprecations").setup()
require("codeart.remote").setup()

require("codeart.options")
require("codeart.maps")
require("codeart.plugins")
require("codeart.theme")
require("codeart.settings").config.other_configs()
require("codeart.theme").apply_colorscheme(require("codeart.settings").config.colorscheme)
-- user/keymaps.lua and user/autocmds.lua, after everything of CodeArt's.
require("codeart.user_config").load_after()
