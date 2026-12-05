-- YAML: yaml-language-server (validation against SchemaStore schemas,
-- completion, formatting), and helm-ls for Helm chart templates: files under
-- a chart's templates/ (next to Chart.yaml) are the `helm` filetype.

-- A file in a chart's templates/ folder (any depth), next to Chart.yaml.
local function helm(path)
  for dir in vim.fs.parents(path) do
    if vim.fs.basename(dir) == "templates" and vim.uv.fs_stat(vim.fs.joinpath(vim.fs.dirname(dir), "Chart.yaml")) then
      return "helm"
    end
  end
end

return {
  name = "yaml",
  description = "YAML and Helm charts",
  filetypes = { "yaml", "helm" },
  filetype = {
    pattern = {
      [".*/templates/.*%.ya?ml"] = { helm, { priority = 10 } },
      [".*/templates/.*%.tpl"] = { helm, { priority = 10 } },
      [".*/templates/NOTES%.txt"] = { helm, { priority = 10 } },
    },
  },
  -- helm-ls runs yaml-language-server itself for the YAML in templates.
  lsp = { "yamlls", "helm_ls" },
  formatters_by_ft = {}, -- yaml-language-server formats
  linters_by_ft = {},
  treesitter = { "yaml", "helm" },
  mason = {
    { "yaml-language-server", needs = "npm" },
    "helm-ls",
  },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md): linters, when
  -- they are installed (not part of the pack).
  run = {
    { name = "yamllint $FILE", cmd = { "yamllint", "$FILE" }, filetypes = { "yaml" } },
    { name = "helm lint", root = { "Chart.yaml" }, cmd = { "helm", "lint", "." }, tags = { "TEST" } },
    {
      name = "helm template",
      root = { "Chart.yaml" },
      cmd = { "helm", "template", "." },
      tags = { "BUILD" },
      desc = "Render the chart's templates",
    },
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
