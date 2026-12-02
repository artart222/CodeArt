local textobjects = require("codeart.utils").safe_require("nvim-treesitter-textobjects")
if not textobjects then
  return
end

-- The maps are the plugin spec's lazy.nvim keys (lua/codeart/extras.lua).
textobjects.setup(require("codeart.extras").opts("treesitter_textobjects", {
  select = { lookahead = true },
  move = { set_jumps = true },
}))

return textobjects
