-- C and C++ (alias "c"): clangd, clang-format (only in projects with a
-- .clang-format file; clangd formats the rest) and codelldb for debugging.
-- CMake projects: neocmakelsp for CMakeLists.txt, and cmake-tools.nvim
-- (presets, build and launch targets, <leader>m; lua/codeart/cmake.lua).
--
-- Options (config.language_packs.cpp, docs/language-packs.md#cpp):
--   cmake  cmake-tools.nvim in CMake projects (default on); its options go
--          in config.cmake_tools.
--
-- Other build systems (Make, Autotools, scripts): :CodeArtCompileCommands
-- runs the build under Bear or compiledb and writes compile_commands.json
-- for clangd (lua/codeart/compile_commands.lua).

local cmake = require("codeart.languages.util").option("cpp", "cmake") ~= false

return {
  name = "cpp",
  description = "C and C++",
  filetypes = { "c", "cpp", "objc", "objcpp", "cuda", "cmake" },
  lsp = { "clangd", "neocmake" },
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
  treesitter = { "c", "cpp", "cmake" },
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
  commands = {
    CodeArtCompileCommands = {
      function(opts)
        require("codeart.compile_commands").command_fn(opts)
      end,
      desc = "Write compile_commands.json for clangd: run the build under bear or compiledb (default: make)",
      complete = "shellcmd",
    },
  },
  test = function()
    return require("codeart.languages.util").neotest_adapter("neotest-ctest", { dap_adapter = "codelldb" }, "setup")
  end,
  plugins = {
    {
      "Civitasv/cmake-tools.nvim",
      enabled = cmake,
      dependencies = { "nvim-lua/plenary.nvim" },
      cmd = require("codeart.cmake").commands,
      -- Loads for C, C++ and CMake files when the working directory has a
      -- CMakeLists.txt (and cmake is on PATH).
      init = function()
        require("codeart.cmake").init()
      end,
      opts = function()
        return require("codeart.cmake").opts()
      end,
    },
  },
  mason = {
    "clangd",
    "neocmakelsp",
    { "clang-format", needs = { "python3", "python" } },
    "codelldb",
  },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md). Makefile
  -- targets come from overseer itself. The CMake build folder is build/,
  -- with compile_commands.json for clangd.
  run = {
    {
      name = "cmake build",
      root = { "CMakeLists.txt" },
      outermost = true,
      needs = "cmake",
      tags = { "BUILD" },
      cmd = function(ctx)
        if vim.uv.fs_stat(vim.fs.joinpath(ctx.root, "build", "CMakeCache.txt")) then
          return { "cmake", "--build", "build" }
        end
        return require("codeart.languages.util").chain({
          { "cmake", "-S", ".", "-B", "build", "-DCMAKE_BUILD_TYPE=Debug", "-DCMAKE_EXPORT_COMPILE_COMMANDS=ON" },
          { "cmake", "--build", "build" },
        })
      end,
    },
    {
      name = "cmake configure",
      root = { "CMakeLists.txt" },
      outermost = true,
      cmd = { "cmake", "-S", ".", "-B", "build", "-DCMAKE_BUILD_TYPE=Debug", "-DCMAKE_EXPORT_COMPILE_COMMANDS=ON" },
    },
    {
      name = "ctest",
      root = { "CMakeLists.txt" },
      outermost = true,
      cmd = { "ctest", "--test-dir", "build", "--output-on-failure" },
      tags = { "TEST" },
    },
    {
      name = "cmake clean",
      root = { "CMakeLists.txt" },
      outermost = true,
      cmd = { "cmake", "--build", "build", "--target", "clean" },
      tags = { "CLEAN" },
    },
    -- A single file outside a CMake or Make project.
    {
      name = "build and run $FILE",
      filetypes = { "c", "cpp" },
      tags = { "RUN" },
      when = function(ctx)
        return not require("codeart.run_templates").find_root({ "CMakeLists.txt", "Makefile", "makefile" }, ctx.dir)
      end,
      needs = {},
      cmd = function(ctx)
        local cpp = ctx.filetype == "cpp"
        local cc
        for _, c in ipairs(cpp and { "c++", "g++", "clang++" } or { "cc", "gcc", "clang" }) do
          if vim.fn.executable(c) == 1 then
            cc = c
            break
          end
        end
        if not cc then
          return nil
        end
        local flags = cpp and { cc, "-std=c++20", "-g", "-Wall" } or { cc, "-std=c17", "-g", "-Wall" }
        return require("codeart.languages.util").build_and_run(flags, ctx.file)
      end,
    },
  },
}
