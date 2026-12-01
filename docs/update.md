# Update

## `:CodeArtUpdate`

Updates **CodeArt config and plugins only**:

1. `git fetch` and a fast-forward of the config directory (local changes are backed up and put back, see below)
2. `:Lazy sync`

It does **not** upgrade Neovim. Install or upgrade Neovim with your OS package manager (Homebrew, apt, pacman, winget, etc.).

### Steps

1. Run `:CodeArtUpdate` inside Neovim
2. Restart Neovim
3. Run `:MasonUpdate` and `:TSUpdate` if needed
4. Restart Neovim

If CodeArt reports that Neovim is too old after an update, upgrade Neovim first, then reopen the editor.

## Customizations and dirty trees

Put customizations in `codeart_settings.lua` (config root, ignored by git). See [Configuration](configuration.md).

If you edited `lua/user_settings.lua` before 2.2, run `:CodeArtMigrateSettings` (CodeArt also offers this on first start), then `git checkout -- lua/user_settings.lua`. `:CodeArtUpdate` would otherwise back up and re-apply those edits on every update.

### Local changes to tracked files

`:CodeArtUpdate` fetches first, so if you are offline or the remote can't be reached it stops before changing anything. If tracked files have local changes, it then:

1. saves them as a patch in `stdpath("state")/codeart/backups/<date-time>.patch` (`~/.local/state/nvim/codeart/backups/` on Linux and macOS) and in a git stash named `CodeArtUpdate backup <date-time>`
2. fast-forwards the config to the new version
3. puts your changes back and tells you where the backup is

If your changes conflict with the update (for example a `lazy-lock.json` changed on both sides), the updated files are kept, your changes are **not** put back, and they stay in the stash and the patch. The message shows the commands to restore them:

```sh
git -C ~/.config/nvim stash apply <stash id>        # from the message or `git stash list`
git -C ~/.config/nvim apply --3way <path to patch>  # same changes, from the backup file
```

Both leave conflict markers where your change and the update touched the same lines. Untracked and git-ignored files (such as `codeart_settings.lua`) are never touched. If your config has local commits, `:CodeArtUpdate` stops and asks you to run `git pull --rebase` yourself.

## Migrating from older CodeArt

See [CHANGELOG.md](https://github.com/artart222/CodeArt/blob/main/CHANGELOG.md) for breaking changes.

From 1.x / early 2.x renames (examples):

- `config.null_ls` → `config.conform` / `config.lint`
- `config.cmp` → `config.blink`
- `config.nvim_tree` → `config.neo_tree`
- `disable_plugins.nvim_tree` → `neo_tree`
- `disable_plugins.null_ls` → `conform` / `lint`
- `disable_plugins.nvim_cmp` / `cmp_*` → `blink_cmp`

### Treesitter `main` (2.1)

1. Upgrade Neovim to 0.12+
2. Install `tree-sitter-cli` (e.g. `brew install tree-sitter-cli`)
3. Pull CodeArt / `:CodeArtUpdate`
4. `:Lazy sync`
5. `:TSUninstall all`
6. Restart, then `:TSUpdate`
7. `:checkhealth nvim-treesitter`
