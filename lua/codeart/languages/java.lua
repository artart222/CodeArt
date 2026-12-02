-- Java: jdtls (Eclipse JDT language server) with the java-debug plugin for
-- debugging. Formatting comes from jdtls. The current jdtls release needs
-- Java 25+ (older ones ran on 21) and Python for its launcher.

local function debug_bundles()
  local root = require("codeart.languages.install").package_path("java-debug-adapter")
  if not root then
    return {}
  end
  return vim.fn.glob(vim.fs.joinpath(root, "extension", "server", "com.microsoft.java.debug.plugin-*.jar"), true, true)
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
  lsp = { "jdtls" },
  lsp_config = {
    jdtls = { init_options = { bundles = debug_bundles() } },
  },
  formatters_by_ft = {}, -- jdtls formats
  linters_by_ft = {},
  treesitter = { "java" },
  dap = function(dap)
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
    return require("codeart.languages.util").neotest_adapter("neotest-java", {})
  end,
  mason = {
    { "jdtls", needs = "java" },
    { "java-debug-adapter", needs = "java" },
  },
}
