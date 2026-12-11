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

Configure servers in `user/settings.lua`:

```lua
M.config.lsp = function()
  -- vim.lsp.config("lua_ls", {})
  -- vim.lsp.enable("lua_ls")
end
```

The LSP key maps (`<leader>l…` and Neovim's own `K`, `grn`, `gra`, ...) are listed on the [Key maps](keymaps.md#lsp) page. `:checkhealth vim.lsp` (`<leader>li`) shows which servers are attached.

### Inlay hints and code lens

Inlay hints (types and parameter names shown inside the code) and code lens (actions such as "Run test" or reference counts above a line) are on by default for servers that support them. `<leader>lH` toggles inlay hints and `<leader>lC` toggles code lens in the current buffer; `<leader>lc` runs the code lens on the cursor line. `config.inlay_hints = { enabled = false }` and `config.code_lens = { enabled = false }` turn them off everywhere (see [Configuration](configuration.md#inlay-hints-and-code-lens)).

### Renaming files

Renaming or moving a file in neo-tree tells the language servers about it ([nvim-lsp-file-operations](https://github.com/antosha417/nvim-lsp-file-operations)), so servers that support it (vtsls, basedpyright, rust-analyzer, jdtls, ...) update the imports. `disable_plugins.lsp_file_operations = true` turns it off.

### Servers started by a plugin

rust-analyzer is started by rustaceanvim, not by CodeArt or mason-lspconfig; configure it with `config.rustaceanvim` (see [Language packs](language-packs.md#rust-and-rustaceanvim)). `:CodeArtLanguages` shows it as `rust_analyzer (started by rustaceanvim)`.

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

## Big files

A file larger than 1.5 MB, or whose lines are on average longer than 1000 characters (minified JavaScript, one-line JSON), opens with the heavy features off, so Neovim stays responsive. CodeArt uses the `bigfile` module of snacks.nvim for this. The buffer gets the filetype `bigfile`, and then in that buffer only:

- no language server starts (CodeArt starts them by filetype) and no Tree-sitter parser is loaded;
- folds are off, as are indent guides, matching-pair highlighting (matchparen and vim-matchup) and completion;
- regular syntax highlighting stays on, using the file's real filetype;
- a notice names the file.

Other files are not affected. The limits and the notice are options:

```lua
M.config = {
  bigfile = {
    enabled = true,   -- false: never switch features off
    notify = true,    -- false: no notice
    size = 1.5 * 1024 * 1024, -- bytes
    line_length = 1000,       -- average characters per line
  },
}
```

To work on one big file with everything on, set `enabled = false`, or turn a feature back on in the buffer: `:set filetype=json` gives the file its language server and Tree-sitter again (it can be slow; folds and completion stay off in that buffer).

snacks.nvim only sees a file whose path is the same as the buffer name, so a file opened through a symlinked folder is not detected. snacks.nvim loads when the first file is read (with `enabled = false` it stays lazy). Options for the module itself go in `config.snacks.bigfile` (for example a different `setup` function); they are merged over the ones above.
