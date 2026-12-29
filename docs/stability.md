# Stability policy

What CodeArt promises to keep working between releases, and how it tells you before something goes away.

## What is public

These are covered by the policy:

- **Settings:** the keys of `user/settings.lua` (`languages`, `config`, `disable_plugins`, ...), as listed in [Configuration](configuration.md).
- **The `user/` folder:** its layout (`settings.lua`, `plugins/`, `languages/`, `keymaps.lua`, `autocmds.lua`) and when each file runs.
- **Language packs:** the format of a pack file, built-in or in `user/languages/`.
- **Commands:** every `:CodeArt*` command and its documented subcommands.
- **Key maps:** the maps listed in [Key maps](keymaps.md).

Everything else is private and can change in any release without notice, in particular the Lua modules under `lua/codeart/` (`require("codeart....")`), the plugin list and plugin options CodeArt does not document, and the CI scripts. If you call a private module from `user/`, pin the CodeArt version you tested with.

## Versions

CodeArt uses `MAJOR.MINOR.PATCH`:

- **Patch** (2.9.1): fixes and plugin updates. Nothing public changes.
- **Minor** (2.9.0): new features. Nothing public is removed; a public item can be **deprecated**.
- **Major** (3.0.0): deprecated items are removed.

## How something is removed

1. A minor release deprecates it: it keeps working, the CHANGELOG lists it, this page lists it below, `:checkhealth codeart` shows it under "Removed in CodeArt X.0", and if your setup uses it you get **one** notice after updating.
2. It stays deprecated for **at least one minor release**.
3. The next major release removes it. The major release is tagged no sooner than **six weeks** after the minor release that announced the removal, and its CHANGELOG says what to do for each item.

A deprecated setting keeps working until the next major release. The 2.3 compatibility layer that mapped renamed settings onto their new names (`lua/codeart/compat.lua`) was removed in 3.0. Through 3.x, a v2 `user/settings.lua` is still auto-converted to schema v3 in memory; that conversion is removed in 4.0.

## Removed in 4.0

| What goes away | What to do |
|----------------|------------|
| In-memory auto-conversion of v2 `user/settings.lua` files (kept through 3.x) | Run `:CodeArtMigrateV3` to preview and `:CodeArtMigrateSettings` to rewrite `user/settings.lua` to schema v3 with a backup |

## Removed in 3.0 (completed) {#removed-in-30}

Announced in 2.9.0 and removed in 3.0.

| What was removed | What to do |
|------------------|------------|
| `lua/user_settings.lua`, the 2.1 settings file | Keep your settings in `user/settings.lua` (`:CodeArtConfig`). 3.0 does not read the old file; if your edits never reached `user/settings.lua`, copy them there yourself |
| The automatic move of `codeart_settings.lua` and `languages/` (2.2 – 2.7) into `user/` | If you are still on 2.7 or older, update to 2.9 and start Neovim once before moving to 3.0, so the move happens while it still exists. In 3.0, `:CodeArtMigrateSettings` instead rewrites a v2 `user/settings.lua` to schema v3 |
| The settings of plugins replaced in 2.3: `disable_plugins.nord`, `.truezen`, `.neoscroll`, `.lsp_signature`, `.vim_resize`, `.ts_context_commentstring`, and `config.true_zen`, `.neoscroll`, `.lsp_signature`, `.ts_context_commentstring`, `.comment` | Use the new names: `nordic`, `snacks`, `smooth_scroll`, `signature_hint`, `resize`, `ts_comments`, and `config.snacks` / `config.blink` (see [Migrating](migration.md)) |
| Turning on an off-by-default plugin with `disable_plugins.<name> = false` (a double negative) | 3.0 replaced these flags with plain on/off switches in schema v3 (`plugins.enabled.<name>`). A v2 file is auto-converted in memory through 3.x; run `:CodeArtMigrateV3` to preview it and `:CodeArtMigrateSettings` to rewrite it |

`:checkhealth codeart` tells you which of these your setup uses.
