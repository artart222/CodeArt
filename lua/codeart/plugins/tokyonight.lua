local tokyonight = require("codeart.utils").safe_require("tokyonight")
if not tokyonight then
  return
end

local tokyonight_config = {
  style = "night", -- The theme comes in three styles, `storm`, `moon`, a darker variant `night` and `day`
}

local config = require("codeart.settings").config
if config.tokyonight then
  tokyonight_config = vim.tbl_deep_extend("force", tokyonight_config, config.tokyonight)
end

tokyonight.setup(tokyonight_config)
