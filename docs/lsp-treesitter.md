# LSP, formatting and Treesitter

!!! tip "Language packs"
    The quickest way to get a language working is a [language pack](language-packs.md): `languages = { "python", "web", "lua" }` installs and sets up the servers, formatters, linters, parsers and debugger for you. This page covers setting things up by hand, on top of or instead of the packs.

## LSP

Install a language server (Mason + mason-lspconfig):

```vim
:LspInstall <server_or_filetype>
```

Examples: `:LspInstall lua_ls`, `:LspInstall pyright`.

Open `:Mason` for the UI. Commands work from a fresh Dashboard session (`LspInstall` / `LspUninstall` lazy-load mason-lspconfig).

Configure servers in `codeart_settings.lua`:

```lua
M.config.lsp = function()
  -- vim.lsp.config("lua_ls", {})
  -- vim.lsp.enable("lua_ls")
end
```

The LSP key maps (`<leader>l…` and Neovim's own `K`, `grn`, `gra`, ...) are listed on the [Key maps](keymaps.md#lsp) page. `:checkhealth vim.lsp` (`<leader>li`) shows which servers are attached.

## Formatting

[conform.nvim](https://github.com/stevearc/conform.nvim) formats the buffer. `<leader>r` formats on demand (conform with LSP fallback, or the language server alone if conform is disabled). CodeArt's defaults turn on format-on-save with LSP fallback. Formatters come from your [language packs](language-packs.md); add or replace them per filetype here:

```lua
M.config.conform = {
  format_on_save = {
    timeout_ms = 500,
    lsp_fallback = true,
  },
  formatters_by_ft = {
    lua = { "stylua" },
    python = { "black" },
  },
}
```

Install formatters with `:Mason` or your OS package manager. To format only with `<leader>r`, set `format_on_save = false` in `config.conform`.

## Linting

[nvim-lint](https://github.com/mfussenegger/nvim-lint) runs linters when you open a buffer, save it, or leave insert mode. Apart from the ones [language packs](language-packs.md) add (markdownlint-cli2, hadolint), no linters are set up; add your own here:

```lua
M.config.lint = {
  linters_by_ft = {
    python = { "flake8" },
    sh = { "shellcheck" },
  },
}
```

Lint results show up as diagnostics, like the language server's.

## Treesitter

CodeArt uses nvim-treesitter on the **`main`** branch (Neovim 0.12+).

Requires **`tree-sitter` CLI ≥ 0.26.1** on `PATH` (install `tree-sitter-cli` via your OS package manager — not npm).

### Install parsers

Interactively:

```vim
:TSInstall lua
:TSUpdate
```

Or ensure on startup (opt-in; no defaults shipped):

```lua
M.config.treesitter = {
  ensure_installed = { "lua", "vim", "python" },
}
```

Fresh installs have **no** parsers until you install some. Neovim may still highlight a few languages using bundled parsers.

### Health

```vim
:checkhealth nvim-treesitter
```
