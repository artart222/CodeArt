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

## Folding

CodeArt uses Neovim's built-in folding with no extra plugin:

- **`foldtext = ""`** renders closed folds with native syntax highlighting instead of plain text, and `foldlevel = 99` opens files unfolded.
- **LSP-first, Tree-sitter fallback:** when an attached language server supports `textDocument/foldingRange`, CodeArt switches that buffer's window to `vim.lsp.foldexpr()`. Buffers without an LSP folding provider keep `vim.treesitter.foldexpr()`, and detaching the last folding-capable server falls back to Tree-sitter.
- **Big files:** buffers flagged by [Big files](#big-files) keep folds off (`foldmethod = "manual"`, `foldenable = false`), even if you later attach a language server.

Standard Neovim fold keys (`za`, `zc`, `zo`, `zM`, `zR`) work out of the box.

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

## CSV and TSV files {#csv-tsv}

Neovim opens `.csv` and `.tsv` files with the `csv` and `tsv` filetypes and highlights them, but it shows them as plain text, and long rows wrap. A few built-in commands make wide files easier to read:

- `:setlocal nowrap` turns line wrapping off in this window, so each row stays on one screen line.
- `zl` / `zh` scroll the window one column to the right or left, and `zL` / `zH` scroll it by half a screen. Moving the cursor past the edge scrolls too.
- With the cursor on a value, `*` finds the same text elsewhere, which helps follow one column's values down the file.

A CSV or TSV larger than 1.5 MB, or whose lines average more than 1000 characters, is a [big file](#big-files): its filetype becomes `bigfile`, and the heavy features stay off. The `csv` or `tsv` highlighting stays on.

### Aligned columns with csvview.nvim

For columns that line up and a header row that stays at the top of the window, add [csvview.nvim](https://github.com/hat0uma/csvview.nvim) as one of [your plugins](configuration.md#your-plugins-userplugins). It draws the alignment with virtual text, so the file itself is not changed, and it turns wrapping off in the buffers it shows. This spec turns the view on for `csv` and `tsv` files:

```lua
-- user/plugins/csvview.lua
return {
  "hat0uma/csvview.nvim",
  ft = { "csv", "tsv" },
  cmd = { "CsvViewEnable", "CsvViewDisable", "CsvViewToggle" },
  opts = {},
  config = function(_, opts)
    require("csvview").setup(opts)
    local function enable(buf)
      -- Leave files that the big-file guard flagged as plain text.
      if vim.api.nvim_buf_is_valid(buf) and not vim.b[buf].codeart_bigfile then
        vim.api.nvim_buf_call(buf, function()
          vim.cmd.CsvViewEnable()
        end)
      end
    end
    vim.api.nvim_create_autocmd("FileType", {
      pattern = { "csv", "tsv" },
      callback = function(ev)
        enable(ev.buf)
      end,
    })
    -- The file that loaded the plugin has already fired FileType.
    if vim.tbl_contains({ "csv", "tsv" }, vim.bo.filetype) then
      enable(vim.api.nvim_get_current_buf())
    end
  end,
}
```

lazy.nvim installs the plugin the next time Neovim starts. `:CsvViewToggle` turns the view off or on in the current buffer, and `:CsvViewInfo` shows the delimiter and the size it detected.

A big CSV or TSV still loads the plugin, because Neovim sets the `csv` or `tsv` filetype before the [big-file guard](#big-files) changes it to `bigfile`. The spec does not turn the view on for those files, so they stay light. `:CsvViewToggle` still works there if you want the aligned view, but parsing a very large file can be slow.

## Large repos and monorepos {#large-repos}

The [big-file guard](#big-files) keeps one huge file responsive. In a large repository or a monorepo the slow parts are usually elsewhere: listing files, the file tree and the language servers. What CodeArt already does, and what you can change:

- **File watchers.** neo-tree does not use its libuv file watcher (`use_libuv_file_watcher = false`), so the tree does not watch every folder of a large repo; it refreshes when you use it. neo-tree also hides git-ignored files, dotfiles, `node_modules`, `.cache` and `__pycache__` (`<C-h>` in the tree shows hidden files).
- **Pickers.** Telescope's file search uses `fd` with `--follow --exclude=.git`, and live grep uses `rg` with `--hidden --glob=!.git/`, so both respect your ignore rules for everything except hidden files in live grep. `<leader>fd` (find directories) also needs `fd`. Search from a subfolder when the repo is very large, or narrow a picker with `config.telescope` / `config.snacks.picker`.
- **Language servers.** CodeArt starts servers by filetype and leaves the project root and indexing to each server and nvim-lspconfig's defaults. In a monorepo, a server roots itself at the nearest project file (`go.work` / `go.mod`, `package.json`, ...) or the folder Neovim started in. Start Neovim in the sub-project you work on, so the server indexes less. For basedpyright, `config.language_packs.python.extra_roots` adds other project folders to one workspace ([Python](language-packs.md#python)). `:LspInfo` shows the root a server picked.
- **Big generated files.** Minified bundles and large JSON files open with the heavy features off; see [Big files](#big-files) for the limits.
