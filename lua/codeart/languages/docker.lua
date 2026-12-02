-- Docker: Dockerfile and Compose language servers, and hadolint for
-- Dockerfile best-practice checks.

return {
  name = "docker",
  description = "Dockerfile and Docker Compose",
  filetypes = { "dockerfile", "yaml.docker-compose" },
  lsp = { "dockerls", "docker_compose_language_service" },
  formatters_by_ft = {},
  linters_by_ft = { dockerfile = { "hadolint" } },
  treesitter = { "dockerfile" },
  mason = {
    { "dockerfile-language-server", needs = "npm" },
    { "docker-compose-language-service", needs = "npm" },
    "hadolint",
  },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md).
  run = {
    {
      name = "docker build",
      root = { "Dockerfile" },
      tags = { "BUILD" },
      cmd = function(ctx)
        local tag = vim.fs.basename(ctx.root):lower():gsub("[^%w%._%-]", "-")
        return { "docker", "build", "-t", tag, "." }
      end,
      needs = "docker",
    },
    {
      name = "docker compose up",
      root = { "compose.yaml", "compose.yml", "docker-compose.yaml", "docker-compose.yml" },
      cmd = { "docker", "compose", "up", "--build" },
      tags = { "RUN" },
    },
    {
      name = "docker compose down",
      root = { "compose.yaml", "compose.yml", "docker-compose.yaml", "docker-compose.yml" },
      cmd = { "docker", "compose", "down" },
    },
    { name = "hadolint $FILE", cmd = { "hadolint", "$FILE" }, filetypes = { "dockerfile" } },
  },
}
