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
  -- neotest-kotlin runs Kotest (5 and 6) specs, kotlin.test and JUnit 4/5/6
  -- tests through Gradle (gradlew when there is one) or Maven (mvnw), in
  -- multi-module builds too, and reads the JUnit XML reports. It only takes
  -- .kt files; Java tests stay with neotest-java (java pack).
  test_plugins = { { "ajmal-amirzad/neotest-kotlin" } },
  test = function()
    return require("codeart.languages.util").neotest_adapter("neotest-kotlin", {})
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
