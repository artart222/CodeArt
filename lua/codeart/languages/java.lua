-- Java: jdtls (Eclipse JDT language server) with the java-debug plugin for
-- debugging. Formatting comes from jdtls. The current jdtls release needs
-- Java 25+ (older ones ran on 21) and Python for its launcher.
-- nvim-jdtls adds the client side of jdtls' code generation and refactors
-- (<leader>lj in Java buffers, and the code actions), and Lombok runs as a
-- javaagent when Mason's jdtls package has lombok.jar.
--
-- Options (config.language_packs.java, docs/language-packs.md#java):
--   spring  Spring Boot: spring-boot.nvim starts the Spring Boot language
--           server (Mason's vscode-spring-boot-tools) for application.yml /
--           .properties and Java files, and its jdtls extension jars go into
--           jdtls' bundles (beans, endpoints, :SpringBoot). Off by default.
--   lsp     "jdtls" (default) or "intellij": JetBrains' intellij-lsp.nvim
--           instead of jdtls (lua/codeart/languages/intellij.lua).
--   intellij_accept_eula
--           true passes accept_eula = true to intellij-lsp.nvim, after you
--           read the server bundle's EULA. CodeArt never accepts it for you;
--           without it the plugin asks on first start.

local spring = require("codeart.languages.util").option("java", "spring") == true
-- JetBrains' intellij-lsp.nvim instead of jdtls.
local intellij = require("codeart.languages.util").option("java", "lsp") == "intellij"

local function debug_bundles()
  local root = require("codeart.languages.install").package_path("java-debug-adapter")
  if not root then
    return {}
  end
  return vim.fn.glob(vim.fs.joinpath(root, "extension", "server", "com.microsoft.java.debug.plugin-*.jar"), true, true)
end

-- The jdtls extension jars of the Spring Boot tools (Spring annotations,
-- beans and the class path for the Spring Boot language server).
local function spring_bundles()
  local root = require("codeart.languages.install").package_path("vscode-spring-boot-tools")
  if not root then
    return {}
  end
  local jars = {}
  for _, dir in ipairs({ "extension/jars", "jars", "jdtls" }) do
    for _, jar in ipairs(vim.fn.glob(vim.fs.joinpath(root, dir, "*.jar"), true, true)) do
      local name = vim.fs.basename(jar)
      for _, want in ipairs({
        "io.projectreactor.reactor-core.jar",
        "org.reactivestreams.reactive-streams.jar",
        "jdt-ls-commons.jar",
        "jdt-ls-extension.jar",
        "sts-gradle-tooling.jar",
      }) do
        if name == want then
          jars[#jars + 1] = jar
        end
      end
    end
    if #jars > 0 then
      break
    end
  end
  return jars
end

-- Mason's jdtls package ships lombok.jar next to the launcher.
local function lombok_jar()
  local root = require("codeart.languages.install").package_path("jdtls")
  local jar = root and vim.fs.joinpath(root, "lombok.jar")
  return jar and vim.uv.fs_stat(jar) and jar or nil
end

-- The jdtls command line (as nvim-lspconfig's: a workspace folder per
-- project, $JDTLS_JVM_ARGS), with Lombok as a javaagent when there is one.
local function jdtls_cmd(dispatchers, config)
  local data = vim.fs.joinpath(vim.fn.stdpath("cache"), "jdtls", "workspace")
  if config.root_dir then
    data = vim.fs.joinpath(data, vim.fs.basename(vim.fs.normalize(config.root_dir)))
  end
  local cmd = { "jdtls", "-data", data }
  local lombok = lombok_jar()
  if lombok then
    cmd[#cmd + 1] = "--jvm-arg=-javaagent:" .. lombok
  end
  for arg in (vim.env.JDTLS_JVM_ARGS or ""):gmatch("%S+") do
    cmd[#cmd + 1] = "--jvm-arg=" .. arg
  end
  return vim.lsp.rpc.start(cmd, dispatchers, {
    cwd = config.cmd_cwd,
    env = config.cmd_env,
    detached = config.detached,
  })
end

-- Tell jdtls the client handles its code generation prompts and advanced
-- refactors (nvim-jdtls registers the client commands they call).
local function jdtls_before_init(params)
  local ok, caps = pcall(require, "jdtls.capabilities")
  if not ok then
    return
  end
  pcall(require, "jdtls")
  -- A copy: the capabilities may be shared with other servers.
  params.capabilities = vim.deepcopy(params.capabilities or {})
  params.initializationOptions = params.initializationOptions or {}
  params.initializationOptions.extendedClientCapabilities = params.initializationOptions.extendedClientCapabilities
    or vim.deepcopy(caps)
  local kinds =
    vim.tbl_get(params, "capabilities", "textDocument", "codeAction", "codeActionLiteralSupport", "codeActionKind")
  if kinds and type(kinds.valueSet) == "table" then
    for _, kind in ipairs({ "source.generate.toString", "source.generate.hashCodeEquals", "source.organizeImports" }) do
      if not vim.tbl_contains(kinds.valueSet, kind) then
        kinds.valueSet[#kinds.valueSet + 1] = kind
      end
    end
  end
end

-- Java maps under <leader>lj in buffers jdtls attaches to.
local function jdtls_keymaps(_, bufnr)
  if vim.b[bufnr].codeart_java_maps then
    return
  end
  vim.b[bufnr].codeart_java_maps = true
  local function jdtls(fn, opts)
    return function()
      require("jdtls")[fn](opts)
    end
  end
  local function visual(fn)
    -- nvim-jdtls reads the selection from the '< and '> marks.
    return "<Esc><Cmd>lua require('jdtls')." .. fn .. "({ visual = true })<CR>"
  end
  local function actions(kind)
    return function()
      vim.lsp.buf.code_action({ context = { only = { kind }, diagnostics = {} } })
    end
  end
  local maps = {
    { "n", "o", jdtls("organize_imports"), "Organize imports" },
    { "n", "g", actions("source"), "Generate (getters, setters, constructors, toString, ...)" },
    { "n", "r", actions("refactor"), "Refactor" },
    { "n", "v", jdtls("extract_variable"), "Extract variable" },
    { "x", "v", visual("extract_variable"), "Extract variable" },
    { "n", "V", jdtls("extract_variable_all"), "Extract variable (all occurrences)" },
    { "x", "V", visual("extract_variable_all"), "Extract variable (all occurrences)" },
    { "n", "c", jdtls("extract_constant"), "Extract constant" },
    { "x", "c", visual("extract_constant"), "Extract constant" },
    { "n", "m", jdtls("extract_method"), "Extract method" },
    { "x", "m", visual("extract_method"), "Extract method" },
    { "n", "s", jdtls("super_implementation"), "Go to the super implementation" },
  }
  for _, m in ipairs(maps) do
    vim.keymap.set(m[1], "<leader>lj" .. m[2], m[3], { buffer = bufnr, desc = m[4], silent = true })
  end
  local ok, wk = pcall(require, "which-key")
  if ok and type(wk.add) == "function" then
    wk.add({ { "<leader>lj", group = "Java", buffer = bufnr, mode = { "n", "x" } } })
  end
end

local function jdtls_client()
  return vim.lsp.get_clients({ name = "jdtls" })[1]
end

local function command(client, cmd, args)
  local res = client:request_sync("workspace/executeCommand", { command = cmd, arguments = args }, 20000)
  if not res or res.err then
    error(string.format("jdtls %s failed: %s", cmd, res and vim.inspect(res.err) or "timeout"), 0)
  end
  return res.result
end

-- Main class and class path of the current file, asked from jdtls.
local resolved = {}
local function resolve()
  local client = jdtls_client()
  if not client then
    error("Java debugging needs jdtls running: open a .java file in the project first.", 0)
  end
  local file = vim.api.nvim_buf_get_name(0)
  if resolved.file == file and resolved.tick == vim.b.changedtick then
    return resolved
  end
  local mains = command(client, "vscode.java.resolveMainClass") or {}
  local main
  for _, m in ipairs(mains) do
    if m.filePath and vim.fs.normalize(m.filePath) == vim.fs.normalize(file) then
      main = m
      break
    end
  end
  main = main or mains[1]
  if not main then
    error("jdtls found no main class in this project.", 0)
  end
  local paths = command(client, "vscode.java.resolveClasspath", { main.mainClass, main.projectName }) or {}
  resolved = {
    file = file,
    tick = vim.b.changedtick,
    mainClass = main.mainClass,
    projectName = main.projectName,
    modulePaths = paths[1] or {},
    classPaths = paths[2] or {},
  }
  return resolved
end

return {
  name = "java",
  description = "Java",
  filetypes = { "java" },
  lsp = intellij and {} or { "jdtls" },
  -- An installed jdtls must not be started by mason-lspconfig either.
  lsp_exclude = intellij and { "jdtls" } or nil,
  lsp_config = intellij and {} or {
    jdtls = {
      cmd = jdtls_cmd,
      init_options = { bundles = vim.list_extend(debug_bundles(), spring and spring_bundles() or {}) },
      before_init = jdtls_before_init,
      on_attach = jdtls_keymaps,
    },
  },
  -- The client side of jdtls' code generation and refactors; loaded when
  -- jdtls starts.
  plugins = {
    { "mfussenegger/nvim-jdtls", lazy = true, enabled = not intellij },
    require("codeart.languages.intellij").spec("java"),
    -- Spring Boot (java.spring): the Spring Boot language server for
    -- application.yml / .properties and Java files, and :SpringBoot (beans,
    -- endpoints, annotations). Options go in config.spring_boot.
    {
      "JavaHello/spring-boot.nvim",
      -- spring-boot.nvim works through jdtls, so not with intellij-lsp.nvim.
      enabled = spring and not intellij,
      ft = { "java", "yaml", "jproperties" },
      cmd = "SpringBoot",
      dependencies = { "mfussenegger/nvim-jdtls" },
      opts = function()
        local user = require("codeart.settings").config.spring_boot
        return vim.tbl_deep_extend("force", {
          -- Only in Spring Boot projects (a spring-boot dependency or plugin
          -- in pom.xml / build.gradle), not in every Java project.
          project_filter = function(root_dir)
            local ok, util = pcall(require, "spring_boot.util")
            return not ok or util.has_spring_boot_dependency(root_dir)
          end,
        }, type(user) == "table" and user or {})
      end,
    },
  },
  formatters_by_ft = {}, -- jdtls formats
  linters_by_ft = {},
  treesitter = { "java" },
  -- With intellij-lsp.nvim, debugging goes through its own nvim-dap adapter
  -- ("intellij_jvm"): its run and debug lenses, or :IntellijLspRun.
  dap = not intellij and function(dap)
    if not dap.adapters.java then
      dap.adapters.java = function(callback)
        local client = jdtls_client()
        if not client then
          vim.notify("Java debugging needs jdtls running: open a .java file first.", vim.log.levels.WARN)
          return
        end
        client:request("workspace/executeCommand", { command = "vscode.java.startDebugSession" }, function(err, port)
          if err or not port then
            vim.notify(
              "jdtls could not start a debug session (is java-debug-adapter installed? Restart after installing): "
                .. vim.inspect(err),
              vim.log.levels.ERROR
            )
            return
          end
          callback({ type = "server", host = "127.0.0.1", port = port })
        end)
      end
    end
    require("codeart.languages.util").set_configs(dap, { "java" }, {
      {
        type = "java",
        request = "launch",
        name = "Launch main class",
        mainClass = function()
          return resolve().mainClass
        end,
        projectName = function()
          return resolve().projectName
        end,
        modulePaths = function()
          return resolve().modulePaths
        end,
        classPaths = function()
          return resolve().classPaths
        end,
        javaExec = function()
          return vim.fn.exepath("java")
        end,
      },
    })
  end,
  -- JUnit 5 through jdtls (the project's class path comes from it). Run
  -- :NeotestJava setup once to download the JUnit console launcher.
  test_plugins = { { "rcasia/neotest-java" } },
  test = function()
    local adapter = require("codeart.languages.util").neotest_adapter("neotest-java", {})
    -- Its file check matches *Test.kt too; Kotlin tests belong to the kotlin
    -- pack's Gradle adapter.
    local is_test_file = adapter.is_test_file
    return setmetatable({
      is_test_file = function(file)
        return not file:match("%.kts?$") and is_test_file(file)
      end,
    }, { __index = adapter })
  end,
  mason = (function()
    local list = {}
    if not intellij then
      list = {
        { "jdtls", needs = "java" },
        { "java-debug-adapter", needs = "java" },
      }
    end
    if spring and not intellij then
      list[#list + 1] = { "vscode-spring-boot-tools", needs = "java" }
    end
    return list
  end)(),
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md). The project's
  -- ./mvnw or ./gradlew is used when there is one.
  run = (function()
    local function maven(goal, tags)
      return {
        name = "mvn " .. goal,
        root = { "pom.xml" },
        tags = tags,
        needs = {},
        cmd = function(ctx)
          local mvn = require("codeart.languages.util").wrapper(ctx.root, "mvnw", "mvn")
          if mvn == "mvn" and vim.fn.executable("mvn") == 0 then
            return nil
          end
          return { mvn, goal }
        end,
      }
    end
    local function gradle_root(ctx)
      local rt = require("codeart.run_templates")
      return rt.find_root({ "gradlew", "settings.gradle", "settings.gradle.kts" }, ctx.dir)
        or rt.find_root({ "build.gradle", "build.gradle.kts" }, ctx.dir)
    end
    local function gradle(task, tags)
      return {
        name = "gradle " .. task,
        root = gradle_root,
        tags = tags,
        needs = {},
        cmd = function(ctx)
          local g = require("codeart.languages.util").wrapper(ctx.root, "gradlew", "gradle")
          if g == "gradle" and vim.fn.executable("gradle") == 0 then
            return nil
          end
          return { g, task }
        end,
      }
    end
    -- Spring Boot projects: the spring-boot Maven / Gradle plugin is there.
    local function boot(ctx)
      for _, f in ipairs({ "pom.xml", "build.gradle", "build.gradle.kts" }) do
        local fd = ctx.root and io.open(vim.fs.joinpath(ctx.root, f), "r")
        if fd then
          local text = fd:read("*a")
          fd:close()
          if text:find("spring%-boot") or text:find("org%.springframework%.boot") then
            return true
          end
        end
      end
      return false
    end
    local function spring_task(t, desc, tags)
      t.when, t.desc, t.tags = boot, desc, tags
      return t
    end
    return {
      spring_task(maven("spring-boot:run"), "Run the Spring Boot application", { "RUN" }),
      spring_task(maven("spring-boot:test-run"), "Run the application with the test class path (Testcontainers, ...)"),
      spring_task(gradle("bootRun"), "Run the Spring Boot application", { "RUN" }),
      spring_task(gradle("bootTestRun"), "Run the application with the test class path (Testcontainers, ...)"),
      maven("compile", { "BUILD" }),
      maven("package"),
      maven("test", { "TEST" }),
      maven("clean", { "CLEAN" }),
      gradle("build", { "BUILD" }),
      -- Android projects have no `run` task: the Android extra's tasks
      -- (installDebug, ...) are there instead.
      (function()
        local t = gradle("run", { "RUN" })
        t.when = function(ctx)
          return not require("codeart.android").is_android(ctx.root)
        end
        return t
      end)(),
      gradle("test", { "TEST" }),
      gradle("clean", { "CLEAN" }),
      -- A single file (Java 11+ runs a source file directly).
      {
        name = "java $FILE",
        filetypes = { "java" },
        cmd = { "java", "$FILE" },
        tags = { "RUN" },
        when = function(ctx)
          return not require("codeart.run_templates").find_root(
            { "pom.xml", "build.gradle", "build.gradle.kts", "settings.gradle", "settings.gradle.kts" },
            ctx.dir
          )
        end,
      },
    }
  end)(),
}
