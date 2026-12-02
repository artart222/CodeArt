-- TOML: taplo (language server with validation, completion and formatting).

return {
  name = "toml",
  description = "TOML",
  filetypes = { "toml" },
  lsp = { "taplo" },
  formatters_by_ft = {}, -- taplo formats through the language server
  linters_by_ft = {},
  treesitter = { "toml" },
  mason = { "taplo" },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md). taplo comes
  -- with the pack (Mason).
  run = {
    { name = "taplo check $FILE", cmd = { "taplo", "check", "$FILE" }, filetypes = { "toml" } },
    { name = "taplo fmt --check", root = { ".taplo.toml", "taplo.toml" }, cmd = { "taplo", "fmt", "--check" } },
  },
}
