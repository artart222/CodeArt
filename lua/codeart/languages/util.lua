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

---A neotest adapter from `module`, called with `opts` merged with
---config.neotest.adapter_options[module] (the user's options win). Adapters
---that are plain tables (no options) are returned as they are.
---@param module string e.g. "neotest-python"
---@param opts? table the pack's defaults
---@param call? "setup" the adapter is made with require(module).setup(opts)
function M.neotest_adapter(module, opts, call)
  local adapter = require(module)
  local cfg = require("codeart.settings").config.neotest
  local user = type(cfg) == "table" and type(cfg.adapter_options) == "table" and cfg.adapter_options[module] or nil
  opts = vim.tbl_deep_extend("force", opts or {}, user or {})
  if call == "setup" then
    return adapter.setup(opts)
  end
  local mt = getmetatable(adapter)
  local callable = type(adapter) == "function" or (mt and mt.__call)
  if callable and (next(opts) ~= nil or type(adapter) == "function") then
    return adapter(opts)
  end
  return adapter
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
