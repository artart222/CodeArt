-- Kotlin: JetBrains' Kotlin LSP (the official server, built on IntelliJ;
-- it formats with IntelliJ's Kotlin style and reads .editorconfig) and
-- kotlin-debug-adapter for debugging. Gradle and Maven projects use the
-- java pack's run templates; this pack adds single files and scripts.
-- Needs a JDK (17 or newer).
--
-- Options (config.language_packs.kotlin, docs/language-packs.md#intellij-lsp):
--   lsp     "kotlin_lsp" (default) or "intellij": JetBrains' intellij-lsp.nvim
--           instead of kotlin_lsp (lua/codeart/languages/intellij.lua).
--   intellij_accept_eula
--           true passes accept_eula = true to intellij-lsp.nvim, after you
--           read the server bundle's EULA. CodeArt never accepts it for you.

local intellij = require("codeart.languages.util").option("kotlin", "lsp") == "intellij"

return {
  name = "kotlin",
  description = "Kotlin",
  filetypes = { "kotlin" },
  lsp = intellij and {} or { "kotlin_lsp" },
  -- An installed kotlin_lsp must not be started by mason-lspconfig either.
  lsp_exclude = intellij and { "kotlin_lsp" } or nil,
  plugins = { require("codeart.languages.intellij").spec("kotlin") },
  formatters_by_ft = {}, -- the language server formats
  linters_by_ft = {}, -- and reports the diagnostics
  treesitter = { "kotlin" },
  -- mason-nvim-dap sets up kotlin-debug-adapter; this covers
  -- disable_plugins.mason_nvim_dap = true.
  dap = function(dap)
    if not dap.adapters.kotlin then
      local adapter = require("codeart.languages.install").bin("kotlin-debug-adapter")
      if adapter then
        dap.adapters.kotlin =
          { type = "executable", command = adapter, options = { auto_continue_if_many_stopped = false } }
      end
    end
    require("codeart.languages.util").set_configs(dap, { "kotlin" }, {
      {
        type = "kotlin",
        request = "launch",
        name = "Launch main class",
        projectRoot = "${workspaceFolder}",
        mainClass = function()
          -- src/main/kotlin/com/example/App.kt -> com.example.AppKt
          local file = vim.fn.expand("%:p")
          local rel = file:match("src/main/kotlin/(.+)%.kt$") or vim.fn.expand("%:t:r")
          local default = rel:gsub("/", ".") .. "Kt"
          return vim.fn.input("Main class: ", default)
        end,
      },
      {
        type = "kotlin",
        request = "attach",
        name = "Attach (port 5005)",
        projectRoot = "${workspaceFolder}",
        hostName = "localhost",
        port = 5005,
        timeout = 2000,
      },
    })
  end,
  -- neotest-gradle runs `gradle test --tests ...` and reads the JUnit XML
  -- reports (JUnit 4/5, kotlin.test; not Kotest specs). It also matches
  -- *Test.java, so CodeArt hands it only Kotlin files and leaves Java
  -- tests to neotest-java (java pack).
  test_plugins = { { "weilbith/neotest-gradle" } },
  test = function()
    local gradle = require("codeart.languages.util").neotest_adapter("neotest-gradle", {})
    return setmetatable({
      name = "codeart-kotlin-gradle",
      is_test_file = function(file)
        return file:match("%.kt$") ~= nil and gradle.is_test_file(file)
      end,
      -- neotest-gradle asks Gradle for `testResultsDir`, a property Gradle 9
      -- removed (it answers "null"); fall back to the default report folder.
      build_spec = function(args)
        local spec = gradle.build_spec(args)
        local ctx = spec and spec.context
        local dir = ctx and ctx.test_resuls_directory or ""
        if ctx and (dir == "" or vim.fn.isdirectory(vim.fs.dirname(dir)) == 0) then
          local project = gradle.root(args.tree:data().path)
          ctx.test_resuls_directory = vim.fs.joinpath(project, "build", "test-results", "test")
        end
        return spec
      end,
    }, { __index = gradle })
  end,
  mason = intellij and {} or {
    { "kotlin-lsp", needs = "java" },
    { "kotlin-debug-adapter", needs = "java" },
  },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md).
  run = {
    {
      name = "kotlinc $FILE",
      filetypes = { "kotlin" },
      cmd = function(ctx)
        if ctx.file:match("%.kts$") then
          return { "kotlinc", "-script", ctx.file }
        end
        local jar = vim.fn.fnamemodify(ctx.file, ":r") .. ".jar"
        return require("codeart.languages.util").chain({
          { "kotlinc", ctx.file, "-include-runtime", "-d", jar },
          { "java", "-jar", jar },
        })
      end,
      needs = { "kotlinc", "java" },
      tags = { "RUN" },
      when = function(ctx)
        return not require("codeart.run_templates").find_root(
          { "settings.gradle", "settings.gradle.kts", "build.gradle", "build.gradle.kts", "pom.xml" },
          ctx.dir
        )
      end,
      desc = "Compile and run the file (a .kts file runs as a script)",
    },
  },
}
