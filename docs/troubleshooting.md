# Troubleshooting and FAQ

Start with **`:checkhealth codeart`**. It checks your Neovim version, whether `codeart_settings.lua` exists and loads, a pending move of an edited `lua/user_settings.lua`, unknown or renamed settings, and the external tools CodeArt uses (git, ripgrep, fd, a C compiler and the tree-sitter CLI for treesitter, optional Node.js), and reminds you about Nerd Fonts. Then try `:checkhealth` (or `:checkhealth vim.lsp`, `:checkhealth nvim-treesitter`, ...) and `:Lazy` to see which plugins failed to install or load. `:messages` shows earlier notices.

## "CodeArt requires Neovim 0.12+"

CodeArt refuses to load on older versions. Upgrade Neovim with your OS package manager, or install a current build from the [Neovim releases](https://github.com/neovim/neovim/releases) (Debian and Ubuntu stable usually ship an older version). `:CodeArtUpdate` never upgrades Neovim itself.

## Icons show up as boxes or question marks

Set your terminal's font to a [Nerd Font](https://www.nerdfonts.com/). The installers download JetBrains Mono Nerd Font; you still have to select it in your terminal's settings.

## Treesitter: parser installs fail, or a startup warning about `tree-sitter`

nvim-treesitter's `main` branch builds parsers with the **`tree-sitter` CLI ≥ 0.26.1**. Install `tree-sitter-cli` with your OS package manager or cargo (not the npm package), then run `:TSUpdate`. Fresh installs have no parsers until you run `:TSInstall <language>` or set `config.treesitter.ensure_installed`. See [LSP, formatting and Treesitter](lsp-treesitter.md).

## No completion or diagnostics in a file

Install a language server with `:LspInstall <server>` (for example `:LspInstall lua_ls`) or from `:Mason`. Installed servers are enabled automatically (`mason_lspconfig.automatic_enable`). `<leader>li` (`:checkhealth vim.lsp`) shows which servers are attached.

## `:CodeArtUpdate` failed or didn't put my changes back

- **Could not reach the remote:** check your connection and try again. Nothing was changed.
- **Local commits:** your config has commits that aren't on the remote. Run `git -C ~/.config/nvim pull --rebase` yourself.
- **No upstream branch:** you are on another branch. Run `git -C ~/.config/nvim switch main`.
- **Your local changes conflict with the update:** CodeArt is updated, and your edits to tracked files are kept in a git stash and in a patch under `stdpath("state")/codeart/backups/`. Restore them with the `git stash apply` or `git apply --3way` command from the message. See [Update](update.md#local-changes-to-tracked-files).

Your settings belong in `codeart_settings.lua`, which git ignores and updates never touch. If `lua/user_settings.lua` still has edits, run `:CodeArtMigrateSettings`, then `git checkout -- lua/user_settings.lua`.

## A warning about unknown settings

Your `codeart_settings.lua` has a key CodeArt doesn't read, so it has no effect. Usually it's a typo (the warning suggests the closest name) or a setting renamed in 2.0, such as `config.cmp` (now `config.blink`) or `disable_plugins.nvim_tree` (now `neo_tree`). Fix or remove the key and restart. Options inside a plugin's table (for example `config.telescope.defaults`) are passed to the plugin and never reported.

## A one-time notice about a renamed setting

CodeArt 2.3 replaced some plugins and read your old setting under its new name. The notice explains what changed; it is not shown again. See [Migrating to 2.2 / 2.3](migration.md).

## Ctrl+Left / Ctrl+Right do nothing on macOS

macOS uses them to switch Spaces. Turn them off in System Settings → Keyboard → Keyboard Shortcuts → Mission Control, or set `config.resize.keys = "shift_hjkl"` to resize with Shift+h/j/k/l.

## `<C-k>` in insert mode doesn't insert digraphs

While blink.cmp is enabled, `<C-k>` toggles its signature window. Use `:digraphs` to look a digraph up, or remap the key in `config.blink.keymap`.

## How do I turn off the signature popup or the end-of-line hint?

- Popup: `config.blink.signature.enabled = false`
- Hint: `disable_plugins.signature_hint = true`
- Both: the old `disable_plugins.lsp_signature = true` still does that.

## How do I turn on smooth scrolling?

Set `disable_plugins.smooth_scroll = false`. The cursor is hidden during the animation; set `config.snacks.scroll.hide_cursor = false` to keep it visible. Hiding needs `termguicolors`.

## Linux: yank and paste don't reach the system clipboard

Install a clipboard provider: `xclip` or `xsel` on X11, `wl-clipboard` on Wayland. CodeArt warns once per session if none is found.

## The colorscheme resets when I restart

Pick it permanently in `codeart_settings.lua`:

```lua
M.config = {
  other_configs = function()
    vim.cmd("colorscheme nordic")
  end,
}
```

## Where are plugins and state stored?

Plugins live in `stdpath("data")/lazy` (`~/.local/share/nvim/lazy` on Linux and macOS). Migration answers and notice markers live in `stdpath("state")/codeart/`. With `NVIM_APPNAME`, `nvim` in those paths becomes your app name.

## Still stuck?

Ask on [Discord](https://discord.gg/mhy9aK9Qzp) or open an [issue](https://github.com/artart222/CodeArt/issues) with the bug report template (include `nvim --version` and the error from `:messages`).
