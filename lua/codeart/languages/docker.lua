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
}
