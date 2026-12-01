local match_up = require("codeart.utils").safe_require("match-up")
if not match_up then
  return
end

local matchup_config = {
  treesitter = {
    enabled = true,
  },
}

local config = require("codeart.settings").config
if config.vim_matchup then
  matchup_config = vim.tbl_deep_extend("force", matchup_config, config.vim_matchup)
end

match_up.setup(matchup_config)
