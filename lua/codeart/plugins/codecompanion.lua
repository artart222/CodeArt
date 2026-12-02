local codecompanion = require("codeart.utils").safe_require("codecompanion")
if not codecompanion then
  return
end

-- codecompanion reads its prompt library with the yaml parser.
local ok, ts = pcall(require, "nvim-treesitter")
if ok and not pcall(vim.treesitter.language.inspect, "yaml") then
  pcall(ts.install, { "yaml" })
end

-- Your options (adapters, models, ...) go in config.codecompanion; see docs/ai.md.
codecompanion.setup(require("codeart.extras").opts("codecompanion", {}))

return codecompanion
