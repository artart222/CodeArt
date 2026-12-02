-- Zig: zls (the Zig language server; it must match your Zig version, so
-- Mason's zls suits the current Zig release), `zig fmt` for formatting and
-- codelldb for debugging. Needs zig on PATH.

return {
  name = "zig",
  description = "Zig",
  filetypes = { "zig", "zir" },
  lsp = { "zls" },
  formatters_by_ft = { zig = { "zigfmt" } },
  linters_by_ft = {}, -- zls reports the compiler's errors
  treesitter = { "zig" },
  dap = function(dap)
    local util = require("codeart.languages.util")
    util.codelldb(dap)
    util.set_configs(dap, { "zig" }, {
      {
        type = "codelldb",
        request = "launch",
        name = "Launch executable",
        program = function()
          return util.ask_program("zig-out/bin/")
        end,
        cwd = "${workspaceFolder}",
        stopOnEntry = false,
      },
    })
  end,
  -- No neotest adapter: neotest-zig's test runner does not build with the
  -- current Zig. `zig build test` and `zig test <file>` are run templates.
  needs = "zig",
  mason = { { "zls", needs = "zig" }, "codelldb" },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md).
  run = (function()
    local function in_build(ctx)
      return require("codeart.run_templates").find_root({ "build.zig" }, ctx.dir) ~= nil
    end
    return {
      { name = "zig build", root = { "build.zig" }, cmd = { "zig", "build" }, tags = { "BUILD" } },
      { name = "zig build run", root = { "build.zig" }, cmd = { "zig", "build", "run" }, tags = { "RUN" } },
      { name = "zig build test", root = { "build.zig" }, cmd = { "zig", "build", "test" }, tags = { "TEST" } },
      {
        name = "zig run $FILE",
        filetypes = { "zig" },
        cmd = { "zig", "run", "$FILE" },
        tags = { "RUN" },
        when = function(ctx)
          return not in_build(ctx)
        end,
      },
      { name = "zig test $FILE", filetypes = { "zig" }, cmd = { "zig", "test", "$FILE" } },
    }
  end)(),
}
