-- Elixir: ElixirLS (completion, go to definition, Dialyzer and compiler
-- diagnostics, and its debug adapter) and `mix format`. Needs Elixir (with
-- Erlang/OTP); Mason's ElixirLS is a prebuilt release.

return {
  name = "elixir",
  description = "Elixir (and HEEx templates)",
  filetypes = { "elixir", "eelixir", "heex", "surface" },
  lsp = { "elixirls" },
  formatters_by_ft = { elixir = { "mix" }, heex = { "mix" }, eelixir = { "mix" } },
  linters_by_ft = {}, -- ElixirLS reports compiler and Dialyzer diagnostics
  treesitter = { "elixir", "heex", "eex" },
  dap = function(dap)
    if not dap.adapters.mix_task then
      local adapter = require("codeart.languages.install").bin("elixir-ls-debugger")
      if adapter then
        dap.adapters.mix_task = { type = "executable", command = adapter, args = {} }
      end
    end
    require("codeart.languages.util").set_configs(dap, { "elixir" }, {
      {
        type = "mix_task",
        name = "mix test",
        request = "launch",
        task = "test",
        taskArgs = { "--trace" },
        startApps = true,
        projectDir = "${workspaceFolder}",
        requireFiles = { "test/**/test_helper.exs", "test/**/*_test.exs" },
      },
      {
        type = "mix_task",
        name = "mix run",
        request = "launch",
        task = "run",
        projectDir = "${workspaceFolder}",
      },
    })
  end,
  -- ExUnit, with `mix test`.
  test_plugins = { { "jfpedroza/neotest-elixir" } },
  test = function()
    return require("codeart.languages.util").neotest_adapter("neotest-elixir", {})
  end,
  mason = { { "elixir-ls", needs = "elixir" } },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md). mix.exs tasks
  -- (mix deps.get, mix compile, mix test, mix phx.server, ...) come from
  -- overseer itself.
  run = {
    {
      name = "elixir $FILE",
      filetypes = { "elixir" },
      cmd = { "elixir", "$FILE" },
      tags = { "RUN" },
      when = function(ctx)
        return ctx.file:match("%.exs$") ~= nil or not require("codeart.run_templates").find_root({ "mix.exs" }, ctx.dir)
      end,
    },
  },
}
