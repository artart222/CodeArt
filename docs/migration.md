# Migrating to 2.2 and 2.3

CodeArt 2.2 moves your settings to a new file, and 2.3 replaces several plugins with smaller or built-in alternatives. Your old settings keep working: CodeArt maps them onto the new names (`lua/codeart/compat.lua`) and shows a one-time notice where something changed. See the [CHANGELOG](https://github.com/artart222/CodeArt/blob/main/CHANGELOG.md) for every detail.

## 2.2: the new settings file

- Settings now live in **`codeart_settings.lua`** next to `init.lua`. It is ignored by git and merged over `lua/codeart/defaults.lua`, so it only needs the values you change.
- If you edited **`lua/user_settings.lua`**, CodeArt keeps using it and asks once whether to copy your edits into `codeart_settings.lua`. You can also run `:CodeArtMigrateSettings` later (an existing file is backed up first).
- After migrating, restore the tracked file so updates fast-forward cleanly:

  ```bash
  git -C ~/.config/nvim checkout -- lua/user_settings.lua
  ```

- `lua/user_settings.lua` stays in the repo unchanged until v3.0, then it will be removed.

## 2.3: replaced plugins

| Removed plugin | Replaced by | What to do |
|----------------|-------------|------------|
| Comment.nvim + nvim-ts-context-commentstring | Neovim's built-in `gc`/`gcc`, [ts-comments.nvim](https://github.com/folke/ts-comments.nvim) and CodeArt's own `gco`/`gcO`/`gcA`, `gb`/`gbc` and `<leader>/` maps | Nothing; the maps work as before |
| mkdir.nvim | Built-in autocmd that creates missing parent folders on `:w` | Nothing; same flag (`mkdir`) |
| nord.nvim | [nordic.nvim](https://github.com/AlexvZyl/nordic.nvim) | `colorscheme nord` still loads `nordic` (one-time notice) |
| true-zen.nvim | [snacks.nvim](https://github.com/folke/snacks.nvim) zen and zoom | `<leader>bm` zooms, `<leader>bz` toggles zen; `:TZFocus`, `:TZAtaraxis`, `:TZNarrow`, `:TZMinimalist` still work but are deprecated |
| neoscroll.nvim | snacks.nvim scroll | Still **off** by default; set `disable_plugins.smooth_scroll = false` to turn it on |
| lsp_signature.nvim | blink.cmp signature help + a built-in end-of-line parameter hint | Nothing; `<C-k>` in insert mode toggles the signature window |
| vim-resize | Built-in edge-aware resize module | Default keys are now `<C-Left/Right/Up/Down>`; see below |

## Renamed settings

| Old setting | New setting | Notes |
|-------------|-------------|-------|
| `disable_plugins.nord` | `disable_plugins.nordic` | Notice if it was `true` |
| `disable_plugins.truezen` | `disable_plugins.snacks` | Notice if it was `true` |
| `config.true_zen` | `config.snacks` | Old options are ignored (notice) |
| `disable_plugins.neoscroll` | `disable_plugins.smooth_scroll` | Notice if it was `false` (you had smooth scrolling on) |
| `config.neoscroll` | `config.snacks.scroll` | Old options are ignored (notice) |
| `disable_plugins.lsp_signature` | `disable_plugins.signature_hint` | If it was `true`, blink's signature window is also turned off (unless you set `config.blink.signature.enabled`) |
| `config.lsp_signature` | `config.blink.signature` (window) and `config.signature_hint` (hint) | Old options are ignored (notice) |
| `disable_plugins.vim_resize` | `disable_plugins.resize` | Notice if it was `true` |
| `disable_plugins.ts_context_commentstring` | `disable_plugins.ts_comments` | `true` disables ts-comments.nvim (notice) |
| `config.ts_context_commentstring` | `config.ts_comments` | Old options are ignored (notice) |
| `config.comment` | (none) | Comment.nvim options are no longer used (notice) |
| `disable_plugins.comment = true` | (same flag, new meaning) | Turns off CodeArt's extra comment maps and ts-comments.nvim; built-in `gc`/`gcc` stay (notice) |

If you set both the old and the new name, the new one wins. Each notice is shown once; the markers live in `stdpath("state")/codeart/notices/`.

## Key changes to know about

- **Resize keys.** `H`, `J`, `K` and `L` are stock Vim motions again. Splits resize with `<C-Left>`, `<C-Right>`, `<C-Up>` and `<C-Down>` in normal and terminal mode. To get the old Shift+h/j/k/l maps back:

  ```lua
  M.config = {
    resize = { keys = "shift_hjkl" },
  }
  ```

- **macOS:** Ctrl+Left and Ctrl+Right switch Spaces by default, so the terminal never sees them. Turn those shortcuts off in System Settings → Keyboard → Keyboard Shortcuts → Mission Control, or use `keys = "shift_hjkl"`.
- **`<C-k>` in insert mode** toggles blink.cmp's signature window, which takes over Neovim's `i_CTRL-K` digraphs while blink.cmp is enabled.
- **Smooth scrolling** hides the cursor during the animation (`config.snacks.scroll.hide_cursor`, needs `termguicolors`).
- **lspsaga is off by default.** `<leader>la`, `<leader>lh`, `<leader>lr`, `<leader>ld` and `<leader>lgj` / `<leader>lgk` use Neovim's built-in LSP functions, and Neovim's own `K`, `grn`, `gra`, `grr`, `gri`, `grt`, `gO`, `]d` / `[d` and `<C-w>d` work too (see [Key maps](keymaps.md#neovims-own-lsp-keys)). Set `disable_plugins.lspsaga = false` to turn lspsaga back on. A `codeart_settings.lua` migrated from a 2.1 `lua/user_settings.lua` contains `lspsaga = false` and keeps it on.

## Older versions

Coming from 1.x or early 2.x? These renames apply:

- `config.null_ls` → `config.conform` / `config.lint`
- `config.cmp` → `config.blink`
- `config.nvim_tree` → `config.neo_tree`
- `disable_plugins.nvim_tree` → `neo_tree`
- `disable_plugins.null_ls` → `conform` / `lint`
- `disable_plugins.nvim_cmp` / `cmp_*` → `blink_cmp`
- `disable_plugins.symbols_outline` → `outline`

CodeArt 2.1 also moved to the nvim-treesitter `main` branch and needs Neovim 0.12+ and `tree-sitter-cli`; see [Update](update.md#treesitter-main-21).
