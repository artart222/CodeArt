-- C and C++ (alias "c"): clangd, clang-format (only in projects with a
-- .clang-format file; clangd formats the rest) and codelldb for debugging.

return {
  name = "cpp",
  description = "C and C++",
  filetypes = { "c", "cpp", "objc", "objcpp", "cuda" },
  lsp = { "clangd" },
  formatters_by_ft = { c = { "clang-format" }, cpp = { "clang-format" } },
  formatters = {
    ["clang-format"] = {
      cwd = function(self, ctx)
        return require("conform.util").root_file({ ".clang-format", "_clang-format" })(self, ctx)
      end,
      require_cwd = true,
    },
  },
  linters_by_ft = {}, -- clangd runs clang-tidy when the project has a .clang-tidy
  treesitter = { "c", "cpp" },
  dap = function(dap)
    local util = require("codeart.languages.util")
    util.codelldb(dap)
    util.set_configs(dap, { "c", "cpp" }, {
      {
        type = "codelldb",
        request = "launch",
        name = "Launch executable",
        program = function()
          return util.ask_program()
        end,
        cwd = "${workspaceFolder}",
        stopOnEntry = false,
      },
    })
  end,
  -- CTest: GoogleTest, Catch2, doctest and CppUTest tests that CMake
  -- registers (gtest_discover_tests() and friends). Build the tests first;
  -- the adapter does not compile. Debugging uses codelldb.
  test_plugins = { { "orjangj/neotest-ctest" } },
  test = function()
    return require("codeart.languages.util").neotest_adapter("neotest-ctest", { dap_adapter = "codelldb" }, "setup")
  end,
  mason = {
    "clangd",
    { "clang-format", needs = { "python3", "python" } },
    "codelldb",
  },
}
