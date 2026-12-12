# Coming from another config

CodeArt is a full config you clone, not a starter you fork: you never edit its files. Everything you change goes in the **`user/` folder**: `user/settings.lua` (which `:CodeArtConfig` opens and `:CodeArtSetup` fills in with a few questions), plugin specs in `user/plugins/`, `user/keymaps.lua` and `user/autocmds.lua`. Git ignores it, so `:CodeArtUpdate` never touches it. Plugins are managed by lazy.nvim, like in most configs below, so plugin specs you already have work unchanged.

Install CodeArt next to your current config first and try it without touching anything (see [Try CodeArt without replacing your config](installation.md#try-codeart-without-replacing-your-config)).

## LunarVim

LunarVim has had no release since 1.4 and almost no commits since 2025, so many people are moving. CodeArt is the closest fit: one settings file instead of `config.lua`, plugins on lazy.nvim, and language servers, formatters and debuggers installed with Mason for you.

| LunarVim (`~/.config/lvim/config.lua`) | CodeArt (`user/`) |
|----------------------------------------|------------------------------|
| `lvim.plugins = { ... }` | One file per plugin in `user/plugins/` (same lazy.nvim specs), or `M.additional_plugins` in `user/settings.lua` |
| `lvim.colorscheme = "tokyonight"` | `M.config.colorscheme = "tokyonight"` |
| `lvim.builtin.<plugin>.active = false` | `M.disable_plugins.<plugin> = true` (names in [Configuration](configuration.md#mdisable_plugins)) |
| `lvim.format_on_save.enabled = true` | On by default: `M.config.conform.format_on_save` |
| `lvim.lsp.installer.setup.ensure_installed`, `lvim.builtin.treesitter.ensure_installed` | `M.languages = { "python", "go", ... }`: each [language pack](language-packs.md) installs its server, formatter, linter, parsers and debugger |
| `require("lvim.lsp.null-ls.formatters").setup({ ... })` | `M.config.conform = { formatters_by_ft = { ... } }` (conform.nvim replaced null-ls) |
| `require("lvim.lsp.null-ls.linters").setup({ ... })` | `M.config.lint = { linters_by_ft = { ... } }` (nvim-lint) |
| `lvim.keys.normal_mode["<C-s>"] = ":w<CR>"` | `vim.keymap.set("n", "<C-s>", "<Cmd>w<CR>")` in `user/keymaps.lua` |
| `lvim.builtin.which_key.mappings["P"] = { ... }` | `wk_add({ { "<leader>P", ... } }, ..., M.extra_which_keys)` (which-key v3 specs, see [Extra which-key maps](configuration.md#extra-which-key-maps)) |
| `lvim.builtin.<plugin>.<option>` | `M.config.<plugin> = { ... }`, merged into that plugin's setup (or a spec for the plugin in `user/plugins/`) |
| `lvim.autocommands` | `vim.api.nvim_create_autocmd(...)` in `user/autocmds.lua` |
| `:LvimUpdate` | `:CodeArtUpdate` (also plugins, Mason tools and parsers; `:CodeArtUpdate rollback` goes back) |
| `:LvimInfo` | `:checkhealth codeart` |

What is different:

- **Leader key** is `Space` in both. Most groups are close: `<leader>f` find, `<leader>g` git, `<leader>l` LSP, `<leader>d` debug, `<leader>p` plugins. Terminal is `<leader>t`, tests `<leader>T`, run and build `<leader>R`. The full list is in [Key maps](keymaps.md).
- **Completion** is blink.cmp, not nvim-cmp. **File tree** is neo-tree, not nvim-tree. **Formatting** is conform.nvim and **linting** nvim-lint, not null-ls.
- **Running code:** LunarVim had none built in. CodeArt runs Makefile, npm, Cargo, Go and VS Code tasks with `<leader>R` ([Running and building](running.md)).
- **Extras** you may have added by hand (flash, text objects, project search and replace, diffview) are one switch each ([Extras](extras.md)).

## LazyVim

| LazyVim | CodeArt |
|---------|---------|
| `lua/plugins/*.lua` (your specs) | `user/plugins/*.lua`; the specs are the same, and a spec for a built-in plugin changes it |
| `:LazyExtras` (`lang.python`, `lang.go`, ...) | `M.languages` (language packs) |
| `editor.flash` (on by default), `editor.grug-far`, `coding.mini-surround` | `config.extras.editing` (flash on `s` / `S` only, grug-far on `<leader>fr`); nvim-surround is built in |
| `<leader>gg` lazygit | `<leader>tl` |
| `lua/config/keymaps.lua`, `autocmds.lua` | `user/keymaps.lua`, `user/autocmds.lua` (run after CodeArt's) |
| `lua/config/options.lua` | `M.config.other_configs` in `user/settings.lua`, or `user/keymaps.lua` |
| `opts = function(_, opts) ... end` to change a bundled plugin | `M.config.<plugin> = { ... }`, or a spec in `user/plugins/` |

LazyVim turns flash, `f`/`t` enhancements and many extras on by default. CodeArt keeps the stock Vim keys unless you turn an extra on.

## AstroNvim

| AstroNvim | CodeArt |
|-----------|---------|
| AstroCommunity language packs | `M.languages` |
| AstroCommunity `git/diffview-plus-nvim` | `config.extras.git` (the same plugin) |
| `astrocore` `mappings` | `vim.keymap.set` in `user/keymaps.lua`, or `wk_add` in `M.extra_which_keys` |
| `lua/plugins/*.lua` | `user/plugins/*.lua` |
| `astroui` `colorscheme` | `M.config.colorscheme` |

## NvChad

| NvChad | CodeArt |
|--------|---------|
| `chadrc.lua` `base46.theme` | `M.config.colorscheme` (`<leader>cp` previews them) |
| `lua/plugins/init.lua` | `user/plugins/*.lua` |
| `lua/mappings.lua` | `user/keymaps.lua` |
| `lua/configs/lspconfig.lua` | Language packs, or `M.config.lsp` for a server no pack covers |

## kickstart.nvim

kickstart is one `init.lua` you own and edit. In CodeArt you keep the same habits without forking: put the plugins you added to kickstart's `require("lazy").setup({ ... })` in `user/plugins/`, your `vim.opt` lines and key maps in `user/keymaps.lua`, autocommands in `user/autocmds.lua`, and the servers from `servers = { ... }` become `M.languages` in `user/settings.lua`. Telescope, which-key, gitsigns, conform, blink.cmp and Treesitter are already set up.

## VS Code

| VS Code | CodeArt |
|---------|---------|
| Ctrl+D (select next occurrence) | `config.multicursor = { enabled = true }`: `<C-n>` selects the word, press it again in Visual mode for the next match (Neovim 0.13 or later, [Multicursor](keymaps.md#multicursor)) |
| Ctrl+Shift+L (select all occurrences) | `<A-n>` with the same setting |
| Ctrl+P / Ctrl+Shift+F | `<leader>ff` / `<leader>fw` |
| `.vscode/launch.json` | Read as is, see [Debugging](debugging.md#launch-json) |

Neovim 0.13 has a built-in multicursor of its own (`Q` adds a cursor, `zq{motion}` adds many, `:help multicursor`), so no plugin is needed. `<C-d>` stays Vim's half-page scroll.
