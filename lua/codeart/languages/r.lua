-- R: the R languageserver (completion, hover, lintr diagnostics, styler
-- formatting), air for formatting in projects with an air.toml, and R.nvim
-- for the R console: send lines, selections, chunks and files to R running
-- in a terminal, the object browser, help and R Markdown / Quarto rendering.
-- Needs R on PATH; Mason builds the languageserver package with it.
--
-- Options (config.language_packs.r, docs/language-packs.md#r):
--   r_nvim  R.nvim (default on). Its own language server is off, so
--           completion and diagnostics come from one server (the R
--           languageserver); R.nvim's options go in config.r_nvim.

local util = require("codeart.languages.util")
local r_nvim = util.option("r", "r_nvim") ~= false

-- The languageserver Mason installed (its launcher sets the library path),
-- else the package from R's own library, as nvim-lspconfig starts it.
local function server_cmd()
  local bin = require("codeart.languages.install").bin("r-languageserver")
  return bin and { bin } or { "R", "--no-echo", "-e", "languageserver::run()" }
end

-- Every R.nvim language server feature, turned off: the R languageserver
-- answers these, and two servers would list everything twice.
-- R on PATH (the languageserver and R.nvim's console run it).
local function have_r()
  return vim.fn.executable("R") == 1
end

local r_ls_off = {
  completion = false,
  hover = false,
  signature = false,
  implementation = false,
  definition = false,
  references = false,
  document_highlight = false,
  document_symbol = false,
  workspace_symbol = false,
  rename = false,
}

return {
  name = "r",
  description = "R (R Markdown, Sweave)",
  filetypes = { "r", "rmd", "rnoweb", "rhelp" },
  lsp = { "r_language_server" },
  lsp_config = {
    r_language_server = {
      -- Without R the server cannot start: stay quiet instead of failing
      -- on every R file (:checkhealth codeart reports the missing R).
      root_dir = function(bufnr, on_dir)
        if have_r() then
          on_dir(vim.fs.root(bufnr, ".git") or vim.uv.os_homedir())
        end
      end,
      cmd = function(dispatchers, config)
        return vim.lsp.rpc.start(server_cmd(), dispatchers, {
          cwd = config.cmd_cwd,
          env = config.cmd_env,
          detached = config.detached,
        })
      end,
    },
  },
  -- air (Posit's formatter) is a language server too; it formats through
  -- conform.nvim instead.
  lsp_exclude = { "air" },
  formatters_by_ft = { r = { "air" } },
  -- Only in projects with an air.toml or .air.toml: elsewhere the
  -- languageserver formats with styler, so files keep the tidyverse style.
  formatters = { air = { require_cwd = true } },
  linters_by_ft = {}, -- the languageserver runs lintr
  treesitter = { "r", "rnoweb" },
  plugins = {
    {
      "R-nvim/R.nvim",
      enabled = r_nvim,
      -- It runs R as soon as an R file opens. On Windows it finds R in the
      -- registry, so R need not be on PATH there.
      cond = function()
        return vim.fn.has("win32") == 1 or have_r()
      end,
      ft = { "r", "rmd", "quarto", "rnoweb", "rhelp" },
      config = function()
        local user = require("codeart.settings").config.r_nvim
        local opts = vim.tbl_deep_extend("force", {
          R_args = { "--quiet", "--no-save" },
          r_ls = r_ls_off,
        }, type(user) == "table" and user or {})
        require("r").setup(opts)
      end,
    },
  },
  mason = {
    { "r-languageserver", needs = "R" },
    "air",
  },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md).
  run = (function()
    -- An R string literal for a path (forward slashes work on Windows too).
    local function r_path(file)
      return string.format("%q", (file:gsub("\\", "/")))
    end
    return {
      { name = "Rscript $FILE", filetypes = { "r" }, cmd = { "Rscript", "$FILE" }, tags = { "RUN" } },
      {
        name = "render $FILE",
        filetypes = { "rmd" },
        needs = "Rscript",
        tags = { "BUILD" },
        cmd = function(ctx)
          return { "Rscript", "-e", "rmarkdown::render(" .. r_path(ctx.file) .. ")" }
        end,
        desc = "rmarkdown::render() (needs the rmarkdown package)",
      },
      -- An R package (a DESCRIPTION file).
      {
        name = "R CMD INSTALL .",
        root = { "DESCRIPTION" },
        cmd = { "R", "CMD", "INSTALL", "." },
        tags = { "BUILD" },
      },
      {
        name = "testthat",
        root = { "DESCRIPTION" },
        when = function(ctx)
          return vim.uv.fs_stat(vim.fs.joinpath(ctx.root, "tests", "testthat")) ~= nil
        end,
        cmd = { "Rscript", "-e", "testthat::test_local()" },
        tags = { "TEST" },
        desc = "testthat::test_local() (needs the testthat package)",
      },
      { name = "R CMD build .", root = { "DESCRIPTION" }, cmd = { "R", "CMD", "build", "." } },
    }
  end)(),
}
