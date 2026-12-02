-- LaTeX and Typst: texlab (completion, references, chktex diagnostics, and
-- formatting with latexindent) and tinymist for Typst (completion, preview
-- export, and formatting with typstyle built in). Building LaTeX needs a TeX
-- distribution with latexmk (TeX Live, MacTeX, MiKTeX) or Tectonic; Typst
-- needs nothing else, tinymist includes the compiler.

return {
  name = "tex",
  description = "LaTeX and Typst",
  filetypes = { "tex", "plaintex", "bib", "typst" },
  lsp = { "texlab", "tinymist" },
  lsp_config = {
    texlab = {
      settings = {
        texlab = {
          -- Build with latexmk on save (:LspTexlabBuild builds by hand).
          build = {
            onSave = false,
            executable = "latexmk",
            args = { "-pdf", "-interaction=nonstopmode", "-synctex=1", "%f" },
          },
          -- chktex ships with TeX Live; texlab skips it when it is missing.
          chktex = { onOpenAndSave = true, onEdit = false },
          latexFormatter = "latexindent",
          latexindent = { modifyLineBreaks = false },
        },
      },
    },
    tinymist = {
      settings = { formatterMode = "typstyle", exportPdf = "never" },
    },
  },
  formatters_by_ft = {}, -- texlab (latexindent) and tinymist (typstyle) format
  linters_by_ft = {}, -- texlab runs chktex
  treesitter = { "latex", "bibtex", "typst" },
  needs = { "latexmk", "tectonic", "typst" },
  mason = { "texlab", "latexindent", "tinymist" },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md).
  run = (function()
    return {
      {
        name = "latexmk -pdf $FILE",
        filetypes = { "tex" },
        cmd = { "latexmk", "-pdf", "-interaction=nonstopmode", "-synctex=1", "$FILE" },
        cwd = "file",
        tags = { "BUILD" },
      },
      {
        name = "latexmk -c",
        filetypes = { "tex" },
        cmd = { "latexmk", "-c" },
        cwd = "file",
        desc = "Remove the auxiliary files",
      },
      {
        name = "tectonic $FILE",
        filetypes = { "tex" },
        cmd = { "tectonic", "$FILE" },
        cwd = "file",
        tags = { "BUILD" },
        when = function()
          return vim.fn.executable("latexmk") == 0
        end,
      },
      {
        name = "typst compile $FILE",
        filetypes = { "typst" },
        cmd = { "typst", "compile", "$FILE" },
        tags = { "BUILD" },
      },
      {
        name = "typst watch $FILE",
        filetypes = { "typst" },
        cmd = { "typst", "watch", "$FILE" },
        tags = { "RUN" },
      },
    }
  end)(),
}
