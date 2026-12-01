-- Small helpers shared by the built-in language packs (and usable from
-- your own packs in <config>/languages/).

local M = {}

---Set launch configurations for filetypes that have none yet, so ones from
---mason-nvim-dap or your own config are never replaced.
---@param dap table require("dap")
---@param filetypes string[]
---@param configs table[]
function M.set_configs(dap, filetypes, configs)
  for _, ft in ipairs(filetypes) do
    if not dap.configurations[ft] then
      dap.configurations[ft] = vim.deepcopy(configs)
    end
  end
end

---Ask for the program to debug (relative to the working directory).
function M.ask_program(default)
  return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/" .. (default or ""), "file")
end

---The codelldb adapter (rust and cpp packs), when Mason installed codelldb.
function M.codelldb(dap)
  if dap.adapters.codelldb then
    return
  end
  local bin = require("codeart.languages.install").bin("codelldb")
  if bin then
    dap.adapters.codelldb = {
      type = "server",
      port = "${port}",
      executable = {
        command = bin,
        args = { "--port", "${port}" },
        detached = vim.fn.has("win32") == 0,
      },
    }
  end
end

return M
