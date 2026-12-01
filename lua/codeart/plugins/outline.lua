local outline = require("codeart.utils").safe_require("outline")
if not outline then
  return
end

local outline_config = {
  outline_window = {
    position = "right",
    width = 30,
  },
}

local config = require("codeart.settings").config
if config.outline then
  outline_config = vim.tbl_deep_extend("force", outline_config, config.outline)
end

outline.setup(outline_config)
