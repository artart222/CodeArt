-- Python: basedpyright (types, completion, go to definition), ruff (lint
-- diagnostics and quick fixes as a language server, and the formatter) and
-- debugpy for debugging. Everything installs with Python alone (no Node.js).

local function python_path()
  local venv = vim.env.VIRTUAL_ENV or vim.env.CONDA_PREFIX
  local win = vim.fn.has("win32") == 1
  local rel = win and { "Scripts", "python.exe" } or { "bin", "python" }
  local candidates = {}
  if venv and venv ~= "" then
    candidates[#candidates + 1] = vim.fs.joinpath(venv, unpack(rel))
  end
  for _, dir in ipairs({ ".venv", "venv" }) do
    candidates[#candidates + 1] = vim.fs.joinpath(vim.fn.getcwd(), dir, unpack(rel))
  end
  for _, path in ipairs(candidates) do
    if vim.fn.executable(path) == 1 then
      return path
    end
  end
  return vim.fn.exepath("python3") ~= "" and "python3" or "python"
end

return {
  name = "python",
  description = "Python",
  filetypes = { "python" },
  lsp = { "basedpyright", "ruff" },
  lsp_config = {
    -- "standard" matches Pylance's default; basedpyright's own default
    -- ("recommended") reports far more warnings than most projects expect.
    basedpyright = {
      settings = { basedpyright = { analysis = { typeCheckingMode = "standard" } } },
    },
  },
  formatters_by_ft = { python = { "ruff_format" } },
  linters_by_ft = {}, -- ruff's language server reports the lint diagnostics
  treesitter = { "python", "toml" },
  dap = function(dap)
    -- mason-nvim-dap sets these up when debugpy is installed; this covers
    -- disable_plugins.mason_nvim_dap = true and a debugpy outside Mason.
    if not dap.adapters.python then
      local install = require("codeart.languages.install")
      local adapter = install.bin("debugpy-adapter")
      if adapter then
        dap.adapters.python = { type = "executable", command = adapter, args = {} }
      elseif vim.fn.executable("python3") == 1 or vim.fn.executable("python") == 1 then
        dap.adapters.python = {
          type = "executable",
          command = vim.fn.exepath("python3") ~= "" and "python3" or "python",
          args = { "-m", "debugpy.adapter" },
        }
      end
    end
    if not dap.configurations.python then
      dap.configurations.python = {
        {
          type = "python",
          request = "launch",
          name = "Launch file",
          program = "${file}",
          pythonPath = python_path,
          console = "integratedTerminal",
        },
        {
          type = "python",
          request = "launch",
          name = "Launch file with arguments",
          program = "${file}",
          args = function()
            return vim.split(vim.fn.input("Arguments: "), " +", { trimempty = true })
          end,
          pythonPath = python_path,
          console = "integratedTerminal",
        },
      }
    end
  end,
  -- pytest (or unittest when pytest is missing), with the project's virtual
  -- environment; debugging uses the debugpy adapter above.
  test_plugins = { { "nvim-neotest/neotest-python" } },
  test = function()
    return require("codeart.languages.util").neotest_adapter("neotest-python", { python = python_path })
  end,
  mason = {
    { "basedpyright", needs = { "python3", "python" } },
    "ruff",
    { "debugpy", needs = { "python3", "python" } },
  },
}
