-- Nix: nil (the Nix language server: completion, go to definition,
-- diagnostics, and formatting through nixfmt) and nixfmt, the official
-- formatter. Both come from Nix, not Mason (Mason builds nil with cargo and
-- needs Nix for that, and has nixfmt for Linux x64 only):
--   nix profile install nixpkgs#nil nixpkgs#nixfmt
-- They are used from PATH.

return {
  name = "nix",
  description = "Nix",
  filetypes = { "nix" },
  lsp = { "nil_ls" },
  lsp_config = {
    nil_ls = { settings = { ["nil"] = { formatting = { command = { "nixfmt" } } } } },
  },
  formatters_by_ft = { nix = { "nixfmt" } },
  linters_by_ft = {}, -- nil reports the diagnostics
  treesitter = { "nix" },
  needs = "nix",
  mason = {},
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md).
  run = {
    { name = "nix build", root = { "flake.nix" }, cmd = { "nix", "build" }, tags = { "BUILD" } },
    { name = "nix run", root = { "flake.nix" }, cmd = { "nix", "run" }, tags = { "RUN" } },
    { name = "nix flake check", root = { "flake.nix" }, cmd = { "nix", "flake", "check" }, tags = { "TEST" } },
    { name = "nix flake update", root = { "flake.nix" }, cmd = { "nix", "flake", "update" } },
    {
      name = "nix-build",
      root = { "default.nix" },
      cmd = { "nix-build" },
      tags = { "BUILD" },
      when = function(ctx)
        return vim.uv.fs_stat(vim.fs.joinpath(ctx.root, "flake.nix")) == nil
      end,
    },
    {
      name = "nix eval $FILE",
      filetypes = { "nix" },
      cmd = { "nix-instantiate", "--eval", "--strict", "$FILE" },
      desc = "Evaluate the file and print the result",
    },
  },
}
