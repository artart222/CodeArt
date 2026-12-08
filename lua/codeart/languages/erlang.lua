-- Erlang/OTP: one of two language servers, picked with
-- language_packs.erlang.server:
--   "elp"      (default) WhatsApp's Erlang Language Platform: completion, go
--              to definition, references, rename, diagnostics (its own,
--              the compiler's and, with a rebar3 project, eqwalizer types)
--              and code actions. Mason's build is for OTP 27 (it also ran
--              on OTP 28 here); it needs `erl` on PATH.
--   "erlangls" Erlang LS. Its repository was archived in 2025 and
--              nvim-lspconfig dropped its config, so CodeArt brings one.
--              Mason builds it with rebar3, so rebar3 must be on PATH.
-- Formatting: erlfmt when installed, else the server (Erlang LS only).
-- No debugger: Mason's edb is built for OTP 27 only and
-- els_dap went with Erlang LS.

local util = require("codeart.languages.util")

local server = util.option("erlang", "server") == "erlangls" and "erlangls" or "elp"
local ROOT_MARKERS = { "rebar.config", "erlang.mk", ".git" }

local function rebar3(args, tags, desc)
  return {
    name = "rebar3 " .. table.concat(args, " "),
    root = { "rebar.config" },
    cmd = vim.list_extend({ "rebar3" }, args),
    tags = tags,
    desc = desc,
  }
end

return {
  name = "erlang",
  description = "Erlang/OTP",
  filetypes = { "erlang" },
  lsp = { server },
  -- If both servers are installed, mason-lspconfig must start only the one
  -- picked.
  lsp_exclude = { server == "elp" and "erlangls" or "elp" },
  lsp_config = server == "erlangls" and {
    erlangls = { cmd = { "erlang_ls" }, filetypes = { "erlang" }, root_markers = ROOT_MARKERS },
  } or nil,
  -- erlfmt when it is on PATH (no Mason package; see docs). Without it,
  -- Erlang LS formats; ELP has no formatting of its own.
  formatters_by_ft = { erlang = { "erlfmt" } },
  linters_by_ft = {}, -- the language server reports the diagnostics
  treesitter = { "erlang" },
  mason = {
    server == "elp" and { "elp", needs = "erl" } or { "erlang-ls", needs = "rebar3" },
  },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md).
  run = {
    rebar3({ "compile" }, { "BUILD" }),
    rebar3({ "shell" }, { "RUN" }, "An Erlang shell with the project's applications loaded"),
    rebar3({ "eunit" }, { "TEST" }),
    rebar3({ "ct" }, { "TEST" }, "Common Test suites"),
    rebar3({ "dialyzer" }, nil, "Type analysis with Dialyzer"),
    {
      name = "escript $FILE",
      filetypes = { "erlang" },
      cmd = { "escript", "$FILE" },
      tags = { "RUN" },
      when = function(ctx)
        if ctx.file:match("%.escript$") then
          return true
        end
        local first = vim.fn.readfile(ctx.file, "", 1)[1] or ""
        return first:match("^#!.*escript") ~= nil
      end,
      desc = "Run the escript",
    },
    {
      -- A module with main/0 outside a rebar3 project: compile it next to
      -- the file and call main().
      name = "erl $FILE",
      filetypes = { "erlang" },
      cmd = function(ctx)
        local mod = vim.fn.fnamemodify(ctx.file, ":t:r")
        return util.chain({
          { "erlc", vim.fn.fnamemodify(ctx.file, ":t") },
          { "erl", "-noshell", "-s", mod, "main", "-s", "init", "stop" },
        })
      end,
      needs = { "erlc", "erl" },
      cwd = "file",
      tags = { "RUN" },
      when = function(ctx)
        return ctx.file:match("%.erl$") ~= nil
          and not require("codeart.run_templates").find_root({ "rebar.config", "erlang.mk" }, ctx.dir)
      end,
      desc = "Compile the module and call its main/0",
    },
  },
}
