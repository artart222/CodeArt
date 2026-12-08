-- Python: basedpyright (types, completion, go to definition), ruff (lint
-- diagnostics and quick fixes as a language server, and the formatter) and
-- debugpy for debugging. Everything installs with Python alone (no Node.js).
--
-- Options (config.language_packs.python, docs/language-packs.md#python):
--   extra_roots  more project folders (a multi-root workspace): basedpyright
--                resolves imports from them (extraPaths) and indexes them as
--                workspace folders, so go to definition, references and the
--                workspace symbol search reach across all of them.

local roots = require("codeart.languages.util").python_roots()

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
      settings = {
        basedpyright = {
          analysis = { typeCheckingMode = "standard", extraPaths = #roots > 0 and roots or nil },
        },
      },
      -- extra_roots: one server for the project and the extra folders.
      before_init = #roots > 0 and function(params)
        params.workspaceFolders = params.workspaceFolders or {}
        local have = {}
        for _, f in ipairs(params.workspaceFolders) do
          have[f.uri] = true
        end
        for _, dir in ipairs(roots) do
          local uri = vim.uri_from_fname(dir)
          if not have[uri] then
            table.insert(params.workspaceFolders, { uri = uri, name = dir })
          end
        end
      end or nil,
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
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md). Files run with
  -- the project's .venv / venv (or `uv run` in a uv project).
  run = (function()
    local ROOT = { "pyproject.toml", "uv.lock", "setup.py", "setup.cfg", "requirements.txt", "Pipfile", "manage.py" }
    local function project(ctx)
      return require("codeart.run_templates").find_root(ROOT, ctx.dir)
    end
    local function uv(ctx)
      return ctx.root and vim.uv.fs_stat(vim.fs.joinpath(ctx.root, "uv.lock")) ~= nil and vim.fn.executable("uv") == 1
    end
    local function python(ctx)
      return require("codeart.languages.util").python(ctx.root)
    end
    return {
      {
        name = "python $FILE",
        filetypes = { "python" },
        tags = { "RUN" },
        needs = {},
        cmd = function(ctx)
          ctx.root = project(ctx)
          if uv(ctx) then
            return { "uv", "run", ctx.file }
          end
          local py = python(ctx)
          if vim.fn.executable(py) == 0 then
            return nil
          end
          return { py, ctx.file }
        end,
      },
      { name = "uv sync", root = { "uv.lock" }, cmd = { "uv", "sync" }, tags = { "BUILD" } },
      {
        name = "pip install -r requirements.txt",
        root = { "requirements.txt" },
        tags = { "BUILD" },
        needs = {},
        when = function(ctx)
          return not uv(ctx)
        end,
        cmd = function(ctx)
          return { python(ctx), "-m", "pip", "install", "-r", "requirements.txt" }
        end,
      },
      {
        name = "pip install -e .",
        root = { "pyproject.toml", "setup.py" },
        needs = {},
        when = function(ctx)
          return not uv(ctx)
        end,
        cmd = function(ctx)
          return { python(ctx), "-m", "pip", "install", "-e", "." }
        end,
      },
      {
        name = "manage.py runserver",
        root = { "manage.py" },
        tags = { "RUN" },
        needs = {},
        cmd = function(ctx)
          if uv(ctx) then
            return { "uv", "run", "manage.py", "runserver" }
          end
          return { python(ctx), "manage.py", "runserver" }
        end,
      },
    }
  end)(),
}
