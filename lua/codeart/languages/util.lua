-- Small helpers shared by the built-in language packs (and usable from
-- your own packs).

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

-- Run templates (the `run` pack field, see lua/codeart/run_templates.lua).

---The project's Python: `.venv` or `venv` in `root`, then $VIRTUAL_ENV or
---$CONDA_PREFIX, then python3 (python on Windows).
---@param root? string
---@return string
function M.python(root)
  local win = vim.fn.has("win32") == 1
  local rel = win and { "Scripts", "python.exe" } or { "bin", "python" }
  local candidates = {}
  for _, dir in ipairs({ ".venv", "venv" }) do
    if root then
      candidates[#candidates + 1] = vim.fs.joinpath(root, dir, unpack(rel))
    end
  end
  for _, venv in ipairs({ vim.env.VIRTUAL_ENV, vim.env.CONDA_PREFIX }) do
    if venv and venv ~= "" then
      candidates[#candidates + 1] = vim.fs.joinpath(venv, unpack(rel))
    end
  end
  for _, path in ipairs(candidates) do
    if vim.fn.executable(path) == 1 then
      return path
    end
  end
  if not win and vim.fn.executable("python3") == 1 then
    return "python3"
  end
  return "python"
end

---A project's wrapper script (./gradlew, ./mvnw) when `root` has one, else
---the program on PATH.
---@param root string
---@param wrapper string e.g. "gradlew"
---@param program string e.g. "gradle"
---@return string
function M.wrapper(root, wrapper, program)
  local win = vim.fn.has("win32") == 1
  local path = vim.fs.joinpath(root, win and (wrapper .. (wrapper == "mvnw" and ".cmd" or ".bat")) or wrapper)
  if vim.uv.fs_stat(path) then
    return path
  end
  return program
end

---A shell command that compiles `file` with `compiler` and runs the result
---(single-file programs: C, C++, Rust).
---@param compiler string[] compiler and flags; the output flag is added
---@param file string
---@return string
function M.build_and_run(compiler, file)
  local win = vim.fn.has("win32") == 1
  local out = vim.fn.fnamemodify(file, ":r") .. (win and ".exe" or "")
  local parts = vim.tbl_map(vim.fn.shellescape, compiler)
  local cmd = table.concat(parts, " ") .. " " .. vim.fn.shellescape(file) .. " -o " .. vim.fn.shellescape(out)
  return cmd .. " && " .. vim.fn.shellescape(out)
end

return M
