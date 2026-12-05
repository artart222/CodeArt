local dap = require("codeart.utils").safe_require("dap")
if not dap then
  return
end

-- Programs that a debug adapter starts in a terminal (codelldb, debugpy,
-- js-debug, ... with "console": "integratedTerminal") run in the DAP UI's
-- console, or in nvim-dap's own split without the UI. Before 2.11 this was
-- "ToggleTerm", which replaced the DAP UI's console and failed to start the
-- program ("requires unmodified buffer"), since ToggleTerm's window already
-- holds a shell.

vim.fn.sign_define("DapBreakpoint", { text = "● ", texthl = "DiagnosticSignError", linehl = "", numhl = "" })
vim.fn.sign_define("DapBreakpointCondition", { text = "● ", texthl = "DiagnosticSignWarn", linehl = "", numhl = "" })
vim.fn.sign_define("DapLogPoint", { text = "● ", texthl = "DiagnosticSignInfo", linehl = "", numhl = "" })
vim.fn.sign_define(
  "DapStopped",
  { text = "→ ", texthl = "DiagnosticSignWarn", linehl = "DapStoppedLine", numhl = "" }
)
-- nvim-dap names it DapBreakpointRejected (before 2.11 the name was missing
-- the "ed", so rejected breakpoints showed nvim-dap's own "R" sign).
vim.fn.sign_define("DapBreakpointRejected", { text = "● ", texthl = "DiagnosticSignHint", linehl = "", numhl = "" })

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

-- .vscode/launch.json (found above the buffer too, VS Code debugger types
-- mapped to these adapters), persistent breakpoints and the DAP UI opening
-- with a session: lua/codeart/debug.lua, config.debug.
require("codeart.debug").setup(dap)

-- preLaunchTask and postDebugTask (in .vscode/launch.json or your own
-- configurations) run through overseer: its setup() hooks nvim-dap, so load it
-- now, before the first session starts, even if no task has run yet.
-- "${defaultBuildTask}" is the project's build task (:CodeArtBuild).
if require("codeart.run").enabled() then
  pcall(require, "overseer")
end
