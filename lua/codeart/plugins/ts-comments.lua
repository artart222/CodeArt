local ts_comments = require("codeart.utils").safe_require("ts-comments")
if not ts_comments then
  return
end

local ts_comments_config = {}

local config = require("codeart.settings").config
if config.ts_comments then
  ts_comments_config = vim.tbl_deep_extend("force", ts_comments_config, config.ts_comments)
end

ts_comments.setup(ts_comments_config)
