-- Clojure and other Lisps (aliases lisp, fennel, ...): clojure-lsp for
-- Clojure, ClojureScript and EDN (completion, diagnostics with clj-kondo,
-- refactors, cljfmt formatting), Conjure to evaluate code in a running REPL
-- (Clojure through nREPL, Fennel, Common Lisp through Swank), nvim-paredit
-- for structural editing, and the clojure, commonlisp and fennel parsers.
--
-- Options (config.language_packs.clojure, docs/language-packs.md#clojure):
--   conjure  Conjure, the REPL client (default on); its settings go in
--            config.conjure (names without the "conjure#" prefix).
--   paredit  nvim-paredit (default on); its options go in
--            config.nvim_paredit.

local util = require("codeart.languages.util")
local conjure = util.option("clojure", "conjure") ~= false
local paredit = util.option("clojure", "paredit") ~= false

-- The Lisp filetypes this pack handles.
local lisps = { "clojure", "fennel", "lisp" }

-- nREPL with CIDER's middleware for Conjure, for deps.edn projects.
local NREPL = '{:deps {nrepl/nrepl {:mvn/version "1.8.0"} cider/cider-nrepl {:mvn/version "0.64.1"}}}'

return {
  name = "clojure",
  description = "Clojure, ClojureScript, Fennel and Common Lisp",
  filetypes = lisps,
  lsp = { "clojure_lsp" },
  formatters_by_ft = {}, -- clojure-lsp formats Clojure (cljfmt)
  linters_by_ft = {}, -- clojure-lsp runs clj-kondo
  treesitter = { "clojure", "commonlisp", "fennel" },
  plugins = {
    {
      "Olical/conjure",
      enabled = conjure,
      ft = lisps,
      init = function()
        -- Only the Lisps: Conjure would also take over Python, Lua, R, ...
        -- files otherwise.
        vim.g["conjure#filetypes"] = lisps
        vim.g["conjure#filetype#fennel"] = "conjure.client.fennel.stdio"
        -- K stays the language server's hover (Conjure maps K to its own
        -- doc lookup otherwise).
        vim.g["conjure#mapping#doc_word"] = false
        local user = require("codeart.settings").config.conjure
        for k, v in pairs(type(user) == "table" and user or {}) do
          vim.g["conjure#" .. k] = v
        end
      end,
    },
    {
      "julienvincent/nvim-paredit",
      enabled = paredit,
      ft = { "clojure", "fennel", "scheme", "lisp", "janet" },
      config = function()
        local user = require("codeart.settings").config.nvim_paredit
        require("nvim-paredit").setup(type(user) == "table" and user or {})
      end,
    },
  },
  mason = { "clojure-lsp" },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md).
  run = {
    -- Leiningen (project.clj)
    { name = "lein run", root = { "project.clj" }, cmd = { "lein", "run" }, tags = { "RUN" } },
    { name = "lein test", root = { "project.clj" }, cmd = { "lein", "test" }, tags = { "TEST" } },
    {
      name = "lein repl",
      root = { "project.clj" },
      cmd = { "lein", "repl", ":headless" },
      desc = "nREPL for Conjure (it connects through .nrepl-port)",
    },
    { name = "lein uberjar", root = { "project.clj" }, cmd = { "lein", "uberjar" }, tags = { "BUILD" } },
    -- Clojure CLI (deps.edn)
    {
      name = "clojure nREPL",
      root = { "deps.edn" },
      cmd = {
        "clojure",
        "-Sdeps",
        NREPL,
        "-M",
        "-m",
        "nrepl.cmdline",
        "--middleware",
        '["cider.nrepl/cider-middleware"]',
      },
      desc = "nREPL with cider-nrepl for Conjure (it connects through .nrepl-port)",
    },
    -- Single files
    {
      name = "clojure -M $FILE",
      filetypes = { "clojure" },
      when = function(ctx)
        return ctx.file:match("%.clj$") ~= nil
          and not require("codeart.run_templates").find_root({ "project.clj" }, ctx.dir)
      end,
      cmd = { "clojure", "-M", "$FILE" },
      tags = { "RUN" },
    },
    {
      name = "bb $FILE",
      filetypes = { "clojure" },
      when = function(ctx)
        return ctx.file:match("%.bb$") ~= nil
      end,
      cmd = { "bb", "$FILE" },
      tags = { "RUN" },
    },
    { name = "fennel $FILE", filetypes = { "fennel" }, cmd = { "fennel", "$FILE" }, tags = { "RUN" } },
    { name = "sbcl --script $FILE", filetypes = { "lisp" }, cmd = { "sbcl", "--script", "$FILE" }, tags = { "RUN" } },
  },
}
