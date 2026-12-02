local dap = require("codeart.utils").safe_require("dap")
if not dap then
  return
end

if
  require("codeart.utils").is_plugin_installed("toggleterm.nvim")
  and not require("codeart.settings").disable_plugins.toggleterm
then
  dap.defaults.fallback.terminal_win_cmd = "ToggleTerm"
end

vim.fn.sign_define("DapBreakpoint", { text = "● ", texthl = "DiagnosticSignError", linehl = "", numhl = "" })
vim.fn.sign_define("DapBreakpointCondition", { text = "● ", texthl = "DiagnosticSignWarn", linehl = "", numhl = "" })
vim.fn.sign_define("DapLogPoint", { text = "● ", texthl = "DiagnosticSignInfo", linehl = "", numhl = "" })
vim.fn.sign_define("DapStopped", { text = "→ ", texthl = "DiagnosticSignWarn", linehl = "", numhl = "" })
vim.fn.sign_define("DapBreakpointReject", { text = "●", texthl = "DiagnosticSignHint", linehl = "", numhl = "" })

-- Debug adapters and launch configurations from the active language packs
-- (lua/codeart/languages/). mason-nvim-dap runs first; packs only fill in
-- adapters and configurations that are not set yet, so your own win.
for _, pack in ipairs(require("codeart.languages").get_tools().dap) do
  local ok, err = pcall(pack.setup, dap)
  if not ok then
    vim.notify(
      string.format("Language pack %s: debugger setup failed:\n%s", pack.name, err),
      vim.log.levels.WARN,
      { title = "CodeArt" }
    )
  end
end

-- preLaunchTask and postDebugTask (in .vscode/launch.json or your own
-- configurations) run through overseer: its setup() hooks nvim-dap, so load it
-- now, before the first session starts, even if no task has run yet.
-- "${defaultBuildTask}" is the project's build task (:CodeArtBuild).
if require("codeart.run").enabled() then
  pcall(require, "overseer")
end
