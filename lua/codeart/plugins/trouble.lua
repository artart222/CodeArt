local trouble = require("codeart.utils").safe_require("trouble")
if not trouble then
  return
end

local trouble_config = {}

local config = require("codeart.settings").config
if config.trouble then
  trouble_config = vim.tbl_deep_extend("force", trouble_config, config.trouble)
end

trouble.setup(trouble_config)
