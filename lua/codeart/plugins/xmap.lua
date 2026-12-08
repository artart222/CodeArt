local xmap = require("codeart.utils").safe_require("xmap")
if not xmap then
  return
end

-- The keys are the plugin spec's lazy.nvim keys under <leader>M
-- (lua/codeart/extras.lua); xmap's own global maps are off. <CR> and q
-- inside the minimap stay.
xmap.setup(require("codeart.extras").opts("xmap", {
  keymaps = { toggle = false, focus = false, symbols = false },
}))

return xmap
