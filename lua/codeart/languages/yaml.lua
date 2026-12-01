-- YAML: yaml-language-server (validation against SchemaStore schemas,
-- completion, formatting).

return {
  name = "yaml",
  description = "YAML",
  filetypes = { "yaml" },
  lsp = { "yamlls" },
  formatters_by_ft = {}, -- yaml-language-server formats
  linters_by_ft = {},
  treesitter = { "yaml" },
  mason = {
    { "yaml-language-server", needs = "npm" },
  },
}
