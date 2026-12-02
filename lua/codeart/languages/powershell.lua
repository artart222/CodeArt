-- PowerShell: PowerShell Editor Services (the server behind VS Code's
-- PowerShell extension: completion, PSScriptAnalyzer diagnostics,
-- formatting and the debugger). Needs PowerShell 7 (pwsh); Windows
-- PowerShell 5.1 (powershell.exe) is used when pwsh is missing.

local function shell()
  if vim.fn.executable("pwsh") == 1 then
    return "pwsh"
  end
  return vim.fn.executable("powershell") == 1 and "powershell" or "pwsh"
end

local function bundle()
  return require("codeart.languages.install").package_path("powershell-editor-services")
end

-- The command that starts Editor Services, for the language server or (with
-- -DebugServiceOnly) for the debugger.
local function start_cmd(debug)
  local root = bundle()
  if not root then
    return nil
  end
  local cache = vim.fn.stdpath("cache")
  local name = debug and "powershell_es_dap" or "powershell_es"
  local command = string.format(
    "& '%s/PowerShellEditorServices/Start-EditorServices.ps1' -BundledModulesPath '%s' -LogPath '%s/%s.log' -SessionDetailsPath '%s/%s.session.json' -FeatureFlags @() -AdditionalModules @() -HostName nvim -HostProfileId 0 -HostVersion 1.0.0 -Stdio -LogLevel Warning%s",
    root,
    root,
    cache,
    name,
    cache,
    name,
    debug and " -DebugServiceOnly" or ""
  )
  return { shell(), "-NoLogo", "-NoProfile", "-NonInteractive", "-Command", command }
end

return {
  name = "powershell",
  description = "PowerShell",
  filetypes = { "ps1" },
  lsp = { "powershell_es" },
  lsp_config = {
    powershell_es = {
      -- Started like nvim-lspconfig does, from Mason's package folder, with
      -- pwsh (or Windows PowerShell 5.1 when pwsh is missing).
      cmd = function(dispatchers)
        local cmd = start_cmd(false)
        if not cmd then
          vim.lsp.log.error("[powershell_es] powershell-editor-services is not installed")
          return nil
        end
        return vim.lsp.rpc.start(cmd, dispatchers)
      end,
      -- Braces on the same line, as VS Code's PowerShell extension formats.
      settings = { powershell = { codeFormatting = { preset = "OTBS" } } },
    },
  },
  formatters_by_ft = {}, -- Editor Services formats (PSScriptAnalyzer's code formatting rules)
  linters_by_ft = {}, -- and reports PSScriptAnalyzer's diagnostics
  treesitter = { "powershell" },
  dap = function(dap)
    if not dap.adapters.ps1 then
      dap.adapters.ps1 = function(cb)
        local cmd = start_cmd(true)
        if not cmd then
          vim.notify("powershell-editor-services is not installed (:CodeArtLanguages install)", vim.log.levels.WARN)
          return
        end
        cb({ type = "executable", command = cmd[1], args = vim.list_slice(cmd, 2) })
      end
    end
    require("codeart.languages.util").set_configs(dap, { "ps1" }, {
      { type = "ps1", request = "launch", name = "Launch file", script = "${file}", cwd = "${workspaceFolder}" },
      {
        type = "ps1",
        request = "launch",
        name = "Launch file with arguments",
        script = "${file}",
        args = function()
          return vim.split(vim.fn.input("Arguments: "), " +", { trimempty = true })
        end,
        cwd = "${workspaceFolder}",
      },
    })
  end,
  needs = { "pwsh", "powershell" },
  mason = { "powershell-editor-services" },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md).
  run = {
    {
      name = "pwsh $FILE",
      filetypes = { "ps1" },
      needs = {},
      tags = { "RUN" },
      cmd = function(ctx)
        local sh = shell()
        if vim.fn.executable(sh) == 0 then
          return nil
        end
        return { sh, "-NoProfile", "-File", ctx.file }
      end,
    },
    {
      name = "Invoke-Pester",
      filetypes = { "ps1" },
      needs = {},
      tags = { "TEST" },
      desc = "Run the Pester tests in the file's folder (Pester 5)",
      when = function(ctx)
        return ctx.file:match("%.Tests%.ps1$") ~= nil
      end,
      cmd = function(ctx)
        local sh = shell()
        if vim.fn.executable(sh) == 0 then
          return nil
        end
        return { sh, "-NoProfile", "-Command", "Invoke-Pester -Output Detailed -Path '" .. ctx.file .. "'" }
      end,
    },
  },
}
