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
}
