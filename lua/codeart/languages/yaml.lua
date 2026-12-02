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
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md): linters, when
  -- they are installed (not part of the pack).
  run = {
    { name = "yamllint $FILE", cmd = { "yamllint", "$FILE" }, filetypes = { "yaml" } },
    {
      name = "actionlint",
      root = { ".github" },
      cmd = { "actionlint" },
      when = function(ctx)
        return vim.uv.fs_stat(vim.fs.joinpath(ctx.root, ".github", "workflows")) ~= nil
      end,
    },
  },
}
