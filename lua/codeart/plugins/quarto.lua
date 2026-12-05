local quarto = require("codeart.utils").safe_require("quarto")
if not quarto then
  return
end

-- LSP, completion and diagnostics in code cells (through otter.nvim), and
-- molten to run them (:QuartoSend, ...). Your options: config.quarto.
quarto.setup(require("codeart.extras").opts("quarto", {
  lspFeatures = {
    enabled = true,
    languages = { "python", "r", "julia", "bash", "lua", "javascript", "typescript" },
    diagnostics = { enabled = true, triggers = { "BufWritePost" } },
    completion = { enabled = true },
  },
  codeRunner = { enabled = true, default_method = "molten" },
}))

local otter = require("codeart.utils").safe_require("otter")
if otter then
  otter.setup(require("codeart.extras").opts("otter", {}))
end

return quarto
