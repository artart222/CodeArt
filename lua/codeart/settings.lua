-- `require("codeart.settings")`: the user's settings (codeart_settings.lua)
-- merged over lua/codeart/defaults.lua. codeart.user_config.setup() (called
-- from init.lua) loads them and replaces this module in package.loaded, so
-- this file only runs when something asks for the settings before setup.
local uc = require("codeart.user_config")
return uc.values or uc.setup()
