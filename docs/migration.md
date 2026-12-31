# Migrating to 3.0 (and 2.x)

CodeArt 2.2 moves your settings to a new file, 2.3 replaces several plugins with smaller or built-in alternatives, 2.5 moves CodeArt's Lua modules under `lua/codeart/`, 2.7 moves rust-analyzer options to `config.rustaceanvim`, and 2.8 moves your settings and packs into the `user/` folder. In 2.x, your old settings kept working: CodeArt mapped them onto the new names and showed a one-time notice where something changed. CodeArt 3.0 removed that compatibility layer (`lua/codeart/compat.lua`); a v2 `user/settings.lua` is still auto-converted to schema v3 in memory through 3.x. Only code that calls CodeArt's modules by their old names needs a change in 2.5. See the [CHANGELOG](https://github.com/artart222/CodeArt/blob/main/CHANGELOG.md) for every detail.

## Migrating to 3.0 (schema v3, breaking)

CodeArt 3.0 makes the domain-grouped **schema v3** (`schema_version = 3`) the default with positive booleans, adds LuaLS type definitions (`lua/codeart/types.lua` + `.luarc.json`), validates keys (with Levenshtein typo suggestions) and types/enums on startup, and removes the 2.x legacy files and shims:

- **Deleted:** `lua/user_settings.lua`, `lua/codeart/compat.lua`, the 2.2–2.7 auto-move code for `codeart_settings.lua` / `languages/`, and the `:TZFocus` / `:TZAtaraxis` / `:TZNarrow` / `:TZMinimalist` commands.
- **Auto-conversion:** Existing v2 `user/settings.lua` files are converted to v3 in memory at startup (with a one-time notice) through CodeArt 3.x.
- **Rewrite in place:** Run `:CodeArtMigrateV3` to preview the conversion without changing files, then `:CodeArtMigrateSettings` to back up your v2 file to `user/backup/settings-v2-<timestamp>.lua` and write the clean v3 file (preserving `lsp.setup` and `hooks.after` function bodies verbatim).

## Coming from 2.x to 3.0

2.9 changed nothing you needed to act on, and announced the 3.0 removals: the 2.1 `lua/user_settings.lua`, the 2.2–2.7 move of `codeart_settings.lua` and `languages/` into `user/`, the renamed settings below, and `disable_plugins.<name> = false` for off-by-default plugins. 3.0 removed them. `:CodeArtMigrateSettings` itself was kept, with a new job: in 3.0 it rewrites a v2 `user/settings.lua` to schema v3. If you are still on 2.7 or older, update to 2.9 and start Neovim once before moving to 3.0, so your files are moved into `user/` while that move still exists. See the [Stability policy](stability.md#removed-in-30).

### Previewing your settings in schema v3 (`:CodeArtMigrateV3`)

Run `:CodeArtMigrateV3` to open a dry-run preview of your current `user/settings.lua` converted to `schema_version = 3` in a `nofile` Lua scratch buffer. Nothing is written to disk. The header summarizes:

- removed 2.3 compatibility keys (with their v3 replacements),
- unmapped or unknown keys, and
- inverted `disable_plugins.*` flags applied (calling out the four previously inverted defaults: `catppuccin`, `smooth_scroll`, `better_escape`, and `lspsaga`).

If your settings already use `schema_version = 3`, the preview says so and displays them normalized.

## 2.8: your files move to `user/`

Your files now live in one git-ignored folder, `user/`, next to `init.lua`; `lua/` is only CodeArt's code. **Nothing to do for most people:** on the first start of 2.8 CodeArt moves them for you and says what it did once.

| 2.7 and older | 2.8 |
|---------------|-----|
| `codeart_settings.lua` | `user/settings.lua` |
| `codeart_settings.lua.bak`, `.bak-<date>` | `user/backup/` |
| `languages/<name>.lua` | `user/languages/<name>.lua` |
| `additional_plugins` in the settings file | still works; or one spec per file in `user/plugins/` |
| key maps and autocmds in `config.other_configs` | still works; or `user/keymaps.lua` and `user/autocmds.lua` |

How the move works:

- Each file is copied, the copy is checked, and only then the original moves to **`user/backup/`**. Nothing in `user/` is overwritten, and starting again finds nothing left to move.
- A symlinked `codeart_settings.lua` or `languages/` (dotfiles) becomes a link to the same place, so your dotfiles keep working.
- If both `codeart_settings.lua` and `user/settings.lua` exist, the newer one is used and the other goes to `user/backup/`. A pack in `languages/` that differs from the one in `user/languages/` goes to `user/backup/languages/`. Either way you get a note.
- If the move failed (for example a file named `user` is in the way), 2.8 said why and kept using the old files; you could fix the cause and run `:CodeArtMigrateSettings`. CodeArt 3.0 removed that move and that use of the command.
- `:checkhealth codeart` shows what moved and any old files left behind.

Then:

- If your settings refer to the old paths in code, for example `dofile(vim.fn.stdpath("config") .. "/languages/x.lua")`, change them (CodeArt's note mentions it).
- Dotfiles: track `user/` instead of `codeart_settings.lua` and `languages/`.
- Going back with `:CodeArtUpdate rollback` to a version before 2.8 copies `user/settings.lua` and `user/languages/` to the old places for it; 2.8 moves them back again.

## 2.7: Rust options move to `config.rustaceanvim` (breaking)

Only users of the `rust` pack who set rust_analyzer options in `config.lsp` are affected. The pack now uses [rustaceanvim](https://github.com/mrcjkb/rustaceanvim), which starts rust-analyzer itself, so `vim.lsp.config("rust_analyzer", ...)` no longer applies. Move the settings:

```lua
-- before (2.6)
M.config.lsp = function()
  vim.lsp.config("rust_analyzer", {
    settings = { ["rust-analyzer"] = { cargo = { allFeatures = true } } },
  })
end

-- after (2.7)
M.config.rustaceanvim = {
  server = {
    default_settings = { ["rust-analyzer"] = { cargo = { allFeatures = true } } },
  },
}
```

See [Rust and rustaceanvim](language-packs.md#rust-and-rustaceanvim).

## 2.5: modules moved under `lua/codeart/` (breaking)

All of CodeArt's Lua code now lives under `lua/codeart/`, so its generic module names (`utils`, `settings`, `plugins`, ...) can no longer clash with other plugins. **The old names are gone**; there are no forwarding modules.

| Old name | New name | File |
|----------|----------|------|
| `require("user_settings")` | `require("codeart.settings")` | settings merged over the defaults (`lua/codeart/settings.lua`, filled by `lua/codeart/user_config.lua`) |
| `require("utils")` | `require("codeart.utils")` | `lua/utils.lua` → `lua/codeart/utils.lua` |
| `require("settings")` | `require("codeart.options")` | `lua/settings.lua` → `lua/codeart/options.lua` (editor options and commands) |
| `require("maps")` | `require("codeart.maps")` | `lua/maps.lua` → `lua/codeart/maps.lua` |
| `require("theme")` | `require("codeart.theme")` | `lua/theme.lua` → `lua/codeart/theme.lua` |
| `require("plugins")` | `require("codeart.plugins")` | `lua/plugins.lua` → `lua/codeart/plugins.lua` (lazy.nvim specs) |
| `require("plugins.<name>")` | `require("codeart.plugins.<name>")` | `lua/plugins/` → `lua/codeart/plugins/` (for example `codeart.plugins.lsp.utils`) |

What to do:

- **Most people: nothing.** Settings in `codeart_settings.lua` are unchanged.
- If your `codeart_settings.lua` or one of your packs in `languages/` calls an old name, for example `local wk_add = require("utils").wk_add`, change it to the new name (`require("codeart.utils").wk_add`). Until you do, CodeArt reports the load error with the new name to use and falls back to its defaults.
- In 2.5–2.9, `:CodeArtMigrateSettings` rewrote the old names when it copied an edited 2.1 `lua/user_settings.lua`.
- `lua/user_settings.lua` stayed in the repo, unchanged, as the input of that migration until 3.0 removed it.

## 2.2: the new settings file

- Settings now live in **`codeart_settings.lua`** next to `init.lua`. It is ignored by git and merged over `lua/codeart/defaults.lua`, so it only needs the values you change.
- If you edited **`lua/user_settings.lua`**, 2.2 kept using it and asked once whether to copy your edits into `codeart_settings.lua`. You could also run `:CodeArtMigrateSettings` later (an existing file was backed up first).
- After that migration, the tracked file was restored so updates fast-forward cleanly:

  ```bash
  git -C ~/.config/nvim checkout -- lua/user_settings.lua
  ```

- `lua/user_settings.lua` stayed in the repo unchanged until 3.0 removed it. 3.0 does not read it.

## 2.3: replaced plugins

| Removed plugin | Replaced by | What to do |
|----------------|-------------|------------|
| Comment.nvim + nvim-ts-context-commentstring | Neovim's built-in `gc`/`gcc`, [ts-comments.nvim](https://github.com/folke/ts-comments.nvim) and CodeArt's own `gco`/`gcO`/`gcA`, `gb`/`gbc` and `<leader>/` maps | Nothing; the maps work as before |
| mkdir.nvim | Built-in autocmd that creates missing parent folders on `:w` | Nothing; same flag (`mkdir`) |
| nord.nvim | [nordic.nvim](https://github.com/AlexvZyl/nordic.nvim) | `colorscheme nord` still loads `nordic` (one-time notice) |
| true-zen.nvim | [snacks.nvim](https://github.com/folke/snacks.nvim) zen and zoom | `<leader>bm` zooms, `<leader>bz` toggles zen; `:TZFocus`, `:TZAtaraxis`, `:TZNarrow` and `:TZMinimalist` were deprecated in 2.x and removed in 3.0 |
| neoscroll.nvim | snacks.nvim scroll | Still **off** by default; set `ui.smooth_scroll = true` (v2: `disable_plugins.smooth_scroll = false`, still auto-converted in 3.x) to turn it on |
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

In 2.3–2.9, if you set both the old and the new name, the new one won, and each notice was shown once (markers in `stdpath("state")/codeart/notices/`). CodeArt 3.0 removed these old names: they are ignored, and a v2 file reports them as unknown settings. `:CodeArtMigrateV3` and `:CodeArtMigrateSettings` list them with their v3 replacements and leave them out of the v3 result, so set the replacement yourself if you relied on the old name.

## Key changes to know about

- **Resize keys.** `H`, `J`, `K` and `L` are stock Vim motions again. Splits resize with `<C-Left>`, `<C-Right>`, `<C-Up>` and `<C-Down>` in normal and terminal mode. To get the old Shift+h/j/k/l maps back:

  ```lua
  return {
    schema_version = 3,
    editor = {
      resize = { keys = "shift_hjkl" },
    },
  }
  ```

  (In v2 settings, `config.resize = { keys = "shift_hjkl" }` still auto-converts in 3.x.)

- **macOS:** Ctrl+Left and Ctrl+Right switch Spaces by default, so the terminal never sees them. Turn those shortcuts off in System Settings → Keyboard → Keyboard Shortcuts → Mission Control, or use `keys = "shift_hjkl"`.
- **`<C-k>` in insert mode** toggles blink.cmp's signature window, which takes over Neovim's `i_CTRL-K` digraphs while blink.cmp is enabled.
- **Smooth scrolling** hides the cursor during the animation (`plugins.opts.snacks.scroll.hide_cursor`, or v2 `config.snacks.scroll.hide_cursor`; needs `termguicolors`).
- **lspsaga is off by default.** `<leader>la`, `<leader>lh`, `<leader>lr`, `<leader>ld` and `<leader>lgj` / `<leader>lgk` use Neovim's built-in LSP functions, and Neovim's own `K`, `grn`, `gra`, `grr`, `gri`, `grt`, `gO`, `]d` / `[d` and `<C-w>d` work too (see [Key maps](keymaps.md#neovims-own-lsp-keys)). Set `lsp.lspsaga = true` (v2: `disable_plugins.lspsaga = false`, still auto-converted in 3.x) to turn lspsaga back on. A settings file migrated from a 2.1 `lua/user_settings.lua` contains `lspsaga = false` and keeps it on.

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
