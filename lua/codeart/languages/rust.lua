-- Rust: rust-analyzer, rustfmt (comes with rustup, not Mason) and codelldb
-- for debugging. Needs a Rust toolchain (cargo) on PATH.

return {
  name = "rust",
  description = "Rust",
  filetypes = { "rust" },
  lsp = { "rust_analyzer" },
  formatters_by_ft = { rust = { "rustfmt" } },
  linters_by_ft = {}, -- rust-analyzer runs cargo check
  treesitter = { "rust", "toml" },
  dap = function(dap)
    local util = require("codeart.languages.util")
    util.codelldb(dap)
    util.set_configs(dap, { "rust" }, {
      {
        type = "codelldb",
        request = "launch",
        name = "Launch (target/debug/...)",
        program = function()
          return util.ask_program("target/debug/")
        end,
        cwd = "${workspaceFolder}",
        stopOnEntry = false,
      },
    })
  end,
  mason = {
    { "rust-analyzer", needs = "cargo" },
    "codelldb",
  },
}
