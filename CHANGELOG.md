# Changelog

## [Unreleased]

## [3.0.0-beta.2] - 2026-12-31

### Highlights

- **Migration fix:** `:CodeArtMigrateV3` and `:CodeArtMigrateSettings` keep `lsp.setup` and `hooks.after` bodies when another key shares their name, a bug in `v3.0.0-beta.1`.
- **Opt-in extras:** `extras.vimtex = true` adds VimTeX for the `tex` pack, and `extras.herald = true` adds herald.nvim window file labels.
- **Faster remote sessions:** in SSH or remote sessions, Esc is instant, smooth scrolling and animations are off, and better-escape is skipped; `editor.remote_tuning = false` turns this off.
- **Updated plugins:** 37 plugins updated in `lazy-lock.json`.
- **Feedback wanted:** share your v2 to v3 migration experience in the [v3 migration discussion](https://github.com/artart222/CodeArt/discussions/115).


### Added

- **herald.nvim extra (off by default):** `extras.herald = true` adds [herald.nvim](https://github.com/lesnik2u/herald.nvim), a floating file name label in each window, loaded on `VeryLazy`. By default labels omit the Git branch and diagnostics already shown by the status line, and are hidden when the buffer's windows have a winbar. See [Extras](docs/extras.md#herald-extra).

- **Low-latency defaults for remote sessions:** in an SSH session (`SSH_TTY` / `SSH_CONNECTION`) or with `CODEART_REMOTE` set, CodeArt sets `'ttimeoutlen'` to 10 ms so Esc is instant (`'timeoutlen'` stays at 200 ms for which-key), turns off snacks.nvim smooth scrolling and animations, and skips better-escape.nvim. Local sessions are unchanged. `editor.remote_tuning = false` turns this off, and a table (`ttimeoutlen`, `smooth_scroll`, `better_escape`, `enabled`) changes single parts. See [Remote and containers: Slow links](docs/remote.md#slow-links).

- **VimTeX extra (off by default):** `extras.vimtex = true` adds [VimTeX](https://github.com/NvimTeX/vimtex) (v3, now `NvimTeX/vimtex`) for the `tex` pack: SyncTeX forward and inverse search, conceal, text objects, compile and view. It is loaded at startup when enabled, as VimTeX asks, so inverse search works. texlab stays the language server and VimTeX's own completion is off. The PDF viewer is Skim on macOS or zathura on Linux when installed (SumatraPDF on Windows is VimTeX's own default), and `extras.vimtex.view_method` overrides it. `extras.vimtex = { enabled = true, vimtex = false }` (v2: `disable_plugins.vimtex = true`) drops it again. See [Extras](docs/extras.md#vimtex-extra).

### Changed

- **Plugin versions:** updated 37 plugins in `lazy-lock.json` (including `lazy.nvim`, `nvim-lspconfig`, `nvim-treesitter`, `snacks.nvim`, `conform.nvim`, `nvim-lint`, `nvim-dap`, `gitsigns.nvim`, `overseer.nvim`, `trouble.nvim`, `codecompanion.nvim`, and `rustaceanvim`) and locked 4 optional plugins (`better-escape.nvim`, `catppuccin`, `otter.nvim`, `vim-dadbod`).

### Fixed

- **Migration keeps `lsp.setup` and `hooks.after`:** `:CodeArtMigrateV3` and `:CodeArtMigrateSettings` no longer replace `lsp.setup` (or `hooks.after`) with an empty TODO stub when another key in the file shares its name, such as a language-pack option like `lua = { lsp = "lua_ls" }` or a comment or string. Function bodies are matched by their table path and kept verbatim. This bug was in `v3.0.0-beta.1`; if you rewrote your settings with beta.1, compare the result with your backup `user/backup/settings-v2-<timestamp>.lua`.

### Documentation

- **Migration pages retitled for 3.0:** [Migrating](docs/migration.md) (English and Persian) and the docs navigation no longer say "Migrating to 2.2 – 2.8", and the examples for smooth scrolling, lspsaga and the resize keys use schema v3 syntax (v2 settings still auto-convert in 3.x). The stale 2.x notes in the stability, troubleshooting, update, configuration and keymaps pages were fixed too.
- **v3 migration issue form:** a "v3 migration problem" issue template, and links to the [v3 migration discussion](https://github.com/artart222/CodeArt/discussions/115) for feedback.

## [3.0.0-beta.1] - 2026-12-27

### Highlights

- **Schema v3 is the default:** new `user/settings.lua` files use `schema_version = 3` with domain tables (`plugins`, `ui`, `editor`, `lsp`, ...) and positive booleans; existing v2 files keep working through in-memory auto-conversion.
- **Migrate when you are ready:** `:CodeArtMigrateV3` previews the conversion and `:CodeArtMigrateSettings` rewrites `user/settings.lua` to v3 with a timestamped backup. See [Migrating](docs/migration.md).
- **Legacy 2.x files and shims removed:** `lua/user_settings.lua`, `lua/codeart/compat.lua`, the 2.2–2.7 auto-move code and the `:TZ*` commands are gone.

### Breaking Changes (v3.0.0-beta.1)

- **Schema v3 is now the default:** `lua/codeart/defaults.lua` and `user_settings.example.lua` use `schema_version = 3` with domain tables and positive booleans (fixing the four previously inverted flags: `catppuccin`, `smooth_scroll`, `better_escape`, and `lspsaga`).
- **Removed legacy 2.x files and shims:** deleted `lua/user_settings.lua`, `lua/codeart/compat.lua`, the 2.2–2.7 auto-move code for `codeart_settings.lua` / `languages/`, and the `:TZFocus`, `:TZAtaraxis`, `:TZNarrow`, and `:TZMinimalist` commands.
- **Deprecations target 4.0:** `lua/codeart/deprecations.lua` now tracks in-memory v2-to-v3 auto-conversion for removal in 4.0 (kept through 3.x).

### Added

- **LuaLS schema annotations:** added `lua/codeart/types.lua` and updated `.luarc.json` so editors get autocomplete for `user/settings.lua`.
- **In-memory v2→v3 auto-conversion & `:CodeArtMigrateSettings` rewrite:** v2 settings files auto-convert in memory at startup with a one-time notice; `:CodeArtMigrateSettings` saves a timestamped backup under `user/backup/settings-v2-<timestamp>.lua` and writes a clean v3 file (preserving `lsp.setup` and `hooks.after` bodies).
- **Startup type/enum validation:** startup now runs both key validation (with Levenshtein typo suggestions) and type/enum checks.
- **Non-blocking `vim.pack` CI workflow:** added `.github/workflows/vim-pack.yml` (`continue-on-error: true`) running on Ubuntu with Neovim 0.12 and nightly.

## [2.19.0] - 2026-12-26

### Highlights

- **Dry-run schema v3 migration preview (`:CodeArtMigrateV3`):** preview your current settings converted to `schema_version = 3` in a read-only `nofile` Lua scratch buffer before v3.0.0 — listing removed 2.3 compat keys, unmapped/unknown keys, and inverted flags without writing any files.

### Added

- **Schema v3 migration preview (`:CodeArtMigrateV3`):** opens a read-only `nofile` Lua scratch buffer showing your current settings converted to `schema_version = 3` using `lua/codeart/schema_v3.lua`, with a header listing removed 2.3 compat keys, unmapped/unknown keys, and inverted flags applied (highlighting the four previously inverted defaults: `catppuccin`, `smooth_scroll`, `better_escape`, and `lspsaga`). Writes no files. If settings are already v3, says so and shows them normalized.

## [2.18.0] - 2026-12-25

### Highlights

- **Schema v3 dual-read preview (`schema_version = 3`):** keeps v2 settings as the non-breaking default while accepting the domain-grouped v3 format with positive booleans, key/type/enum validation, and Levenshtein typo suggestions.
- **Plugin backend adapter & experimental `vim.pack` prototype:** extracts `lazy.nvim` into `lua/codeart/pkg/lazy.lua` and adds opt-in `lua/codeart/pkg/vim_pack.lua` (`plugins.backend = "vim_pack"` or `CODEART_PLUGINS_BACKEND=vim_pack`), keeping `lazy.nvim` default and `lazy-lock.json` untouched.
- **Automatic file reload (`config.autoread`) and generic organize-imports (`<leader>lO`):** native 0.13 file-watcher autoread (0.12 `checktime` fallback), generic LSP `source.organizeImports` helper, Treesitter buffer-validity/indent guards, and updated Neovim 0.13 remote docs and recipes.

### Added

- **Automatic file reload (`config.autoread`, default `true`):** enables `'autoread'` so buffers reload when formatters, git, or external tools modify files on disk. Neovim 0.13 uses native OS file watchers (`uv_fs_event_t`) with a light `FocusGained` check; Neovim 0.12 falls back to `FocusGained`/`BufEnter`/`TermClose`/`TermLeave` `checktime` autocmds.
- **Generic LSP organize-imports action (`<leader>lO`):** new `lua/codeart/plugins/lsp/actions.lua` helper triggers `source.organizeImports` (and exact advertised sub-kinds such as `source.organizeImports.ruff`) for any attached LSP server supporting code actions. Bound to `<leader>lO` to keep `<leader>lo` as Symbol outline.
- **Schema v3 dual-read preview (`schema_version = 3`):** `lua/codeart/schema_v3.lua` and `lua/codeart/schema.lua` accept the domain-grouped v3 settings format alongside v2 without breaking existing `user/settings.lua` files, including positive booleans, `extras.<name>` boolean shorthand or table form, key/type/enum validation with Levenshtein suggestions, and `:checkhealth codeart` schema reporting.
- **Plugin backend adapter (`lua/codeart/pkg/`) and experimental `vim.pack` prototype:** extracts `lazy.nvim` bootstrap/setup into `pkg/lazy.lua` and adds an opt-in experimental `pkg/vim_pack.lua` prototype selected via `plugins.backend = "vim_pack"`, `config.plugins_backend = "vim_pack"`, or `CODEART_PLUGINS_BACKEND=vim_pack`. `lazy.nvim` stays the default and `lazy-lock.json` is never touched by `vim_pack`. Reported in `:checkhealth codeart` under **Plugin backend**.
- **`:TZ*` commands listed in 3.0 deprecations:** `lua/codeart/deprecations.lua` now includes `:TZFocus`, `:TZAtaraxis`, `:TZNarrow` and `:TZMinimalist` so `:checkhealth codeart` reports references to them.

### Fixed

- **Treesitter buffer-validity and indent guards:** `lua/codeart/plugins/treesitter.lua` now verifies buffer validity, skips non-normal buffers (`buftype ~= ""`) and `bigfile` buffers, and clears stale Treesitter `indentexpr` when parser attachment fails or does not apply.

### Documentation

- Updated `docs/remote.md` and `docs/fa/remote.md` for Neovim 0.13's built-in `:connect` menu (`serverlist()` + `~/.ssh/config`), `:connect ssh://[user@]host[:port]`, and `:detach!`.
- Added optional recipes (English and Persian) for [agent-review.nvim](https://github.com/therestlesscat/agent-review.nvim), [snippet-picker.nvim](https://github.com/jo4086/snippet-picker.nvim), [tsconfig-lens.nvim](https://github.com/harukikuri/tsconfig-lens.nvim), and [pack-ui.nvim](https://github.com/jtprogru/pack-ui.nvim).
- Documented the `schema_version = 3` dual-read preview, `autoread`, `<leader>lO`, and the experimental `vim.pack` backend in `docs/configuration.md`, `docs/plugins.md`, `docs/keymaps.md`, and their Persian counterparts.

## [2.17.0] - 2026-12-24

### Highlights

- **Kotlin tests with neotest-kotlin:** the `kotlin` pack's `<leader>T` now runs Kotest 5 / 6, kotlin.test and JUnit 4 / 5 / 6 in Gradle and Maven projects.
- **Opt-in EmmyLuaLs for the `lua` pack** (`config.language_packs.lua.lsp = "emmylua_ls"`), with `lua_ls` staying the default.
- **New docs recipe:** viewing CSV and TSV files, including an opt-in `csvview.nvim` setup that respects the big-file guard.

### Added

- **EmmyLuaLs as an opt-in language server for the `lua` pack** (`config.language_packs.lua.lsp`). `lsp = "emmylua_ls"` uses [EmmyLuaLs](https://github.com/EmmyLuaLs/emmylua-analyzer-rust) instead of the default `"lua_ls"`. The pack then installs Mason's `emmylua_ls` instead of `lua-language-server`, and mason-lspconfig does not start the server that was not picked, even if it is installed. stylua, local-lua-debugger and neotest-plenary stay the same. `:checkhealth codeart` says which server is in use, and an unknown `lsp` value is reported and falls back to lua_ls. See [Lua](docs/language-packs.md#lua).

### Changed

- **Kotlin tests now run through [neotest-kotlin](https://github.com/ajmal-amirzad/neotest-kotlin)** instead of neotest-gradle. The `kotlin` pack's `<leader>T` now covers Kotest 5 / 6 specs (every spec style, single nested tests and `context` blocks), kotlin.test and JUnit 4 / 5 / 6 tests, in Gradle and Maven projects (wrappers and multi-module builds included), shows compile errors as diagnostics and debugs through nvim-dap. The Gradle 9 report-folder workaround is gone, `:checkhealth codeart` accepts `gradle` or `mvn` for Kotlin tests, and adapter options go in `config.neotest.adapter_options["neotest-kotlin"]`. See [Testing](docs/testing.md#kotlin).

### Documentation

- **CSV and TSV viewing recipe** next to the big-files section, in English and Persian. It covers the built-in ways to read wide files (`:setlocal nowrap`, `zl`/`zh`/`zL`/`zH`, `*`), how the big-file guard treats large CSV and TSV files, and an opt-in [csvview.nvim](https://github.com/hat0uma/csvview.nvim) spec that lines up columns but leaves files flagged by the big-file guard as plain text. See [CSV and TSV files](docs/lsp-treesitter.md#csv-tsv).

## [2.16.0] - 2026-12-19

### Highlights

- **Built-in folding upgrade:** native syntax-highlighted closed folds (`foldtext = ""`) and LSP-first `vim.lsp.foldexpr()` with automatic Tree-sitter fallback, while keeping folds off on big files.
- **Opt-in JetBrains `intellij-lsp.nvim`** backend for the `java` and `kotlin` language packs (`lsp = "intellij"`), with explicit user EULA opt-in.
- **Optional `sidekick.nvim` extra** (`config.extras.sidekick`) for Copilot next edit suggestions and an AI CLI terminal alongside CodeCompanion.
- **New docs & recipes:** large repos / monorepos guidance and a zero-plugin Yazi floating file picker recipe using `snacks.nvim`.

### Added

- **Built-in folding upgrade** (no new plugin): `foldtext = ""` renders closed folds with native syntax highlighting, and `LspAttach` switches buffers whose language server supports `textDocument/foldingRange` to `vim.lsp.foldexpr()`, falling back to `vim.treesitter.foldexpr()` when no folding-capable server is attached or when it detaches. Buffers flagged by `config.bigfile` keep folds off (`foldmethod = "manual"`, `foldenable = false`). See [Folding](docs/lsp-treesitter.md#folding).

- **JetBrains' intellij-lsp.nvim as an opt-in language server for the `java` and `kotlin` packs** (`config.language_packs.java.lsp` / `kotlin.lsp`). `lsp = "intellij"` uses [intellij-lsp.nvim](https://github.com/JetBrains/intellij-lsp.nvim) (pre-alpha) instead of the default `"jdtls"` or `"kotlin_lsp"`. The pack then does not install or start jdtls (or kotlin_lsp and kotlin-debug-adapter), mason-lspconfig does not start an installed jdtls / kotlin_lsp either, and nvim-jdtls is not loaded for Java. The plugin serves only the filetypes of the packs that picked it, loads at startup (it starts the server from the build file) and registers its own nvim-dap adapter (`intellij_jvm`) for run and debug. CodeArt never accepts JetBrains' EULA for you: the plugin asks on first start, and `intellij_accept_eula = true` in a pack that uses it passes `accept_eula = true` on after you read the bundle's EULA. CodeArt also sets `keymaps = false` (the plugin's buffer-local `<leader>` maps would hide CodeArt's `<leader>b`, `<leader>d` and `<leader>t` groups) and `colorscheme = false`; other plugin options go in `config.intellij_lsp`. `java.spring` stays off while Java uses the plugin. `:checkhealth codeart` reports the packs that use it, whether it is installed and whether the EULA opt-in is set, and an unknown `lsp` value is reported. See [IntelliJ LSP](docs/language-packs.md#intellij-lsp).

- **folke/sidekick.nvim as an optional extra** (`config.extras.sidekick`, off by default and separate from the AI extra). It adds GitHub Copilot next edit suggestions and a terminal for AI command-line tools next to CodeCompanion. The terminal toggles on `<leader>aA`, so CodeCompanion keeps `<leader>aa` and `<leader>ai`; `<leader>as`, `<leader>ad`, `<leader>at`, `<leader>af`, `<leader>av`, `<leader>ap` and `<C-.>` are sidekick's keys. In insert mode `<Tab>` (blink.cmp) jumps to or applies a next edit suggestion after the snippet and menu actions; in normal mode `<Tab>` stays bufferline's next buffer. Next edit suggestions need `copilot-language-server` enabled with `vim.lsp.enable`, which CodeArt does not do for you. `disable_plugins.sidekick = true` drops it, options go in `config.sidekick`, and `:checkhealth codeart` lists it with the extras. See [sidekick.nvim](docs/ai.md#sidekick).

### Documentation

- **Yazi floating file picker recipe** using CodeArt's built-in `snacks.nvim` (`Snacks.terminal.open` with `yazi --chooser-file`), added to both the English and Persian configuration guides. See [Yazi floating file picker](docs/configuration.md#yazi-floating-picker).

- **Large repos and monorepos guide** in English and Persian covering file watchers, pickers, language servers and generated big files. See [Large repos and monorepos](docs/lsp-treesitter.md#large-repos).

- **Release checklist** updated to reflect the separate `Install (macOS)` workflow.

### CI

- **Java pack tests:** added a stand-in `mvnw` wrapper to the Spring test fixture so CI tests do not depend on a system Maven install.

## [2.15.0] - 2026-12-17

### Added

- **VS Code style multicursor keys** (`config.multicursor`, off by default, Neovim 0.13 or later). With `config.multicursor = { enabled = true }`, `<C-n>` selects the word under the cursor and, in Visual mode, adds a cursor at the next match of the selection (like Ctrl+D in VS Code; it wraps around and skips matches that already have a cursor), and `<A-n>` puts a cursor on every match of the word or selection (like Ctrl+Shift+L). It is built on Neovim 0.13's own multicursor (`zq` and the `nvim.multicursor` extmarks), so there is no plugin, and edits, `u`, `<C-l>` and `Q` work as the built-in multicursor does. `config.multicursor.keys.next` and `.all` change the keys (`false` leaves one unmapped); `<C-d>` is not used because it scrolls half a page. In Visual mode the selection can be charwise (`v`), linewise (`V`, which matches whole lines) or a single-line block (`<C-v>`); a block over several lines shows a warning. On Neovim 0.12 nothing is mapped and `:checkhealth codeart` (new "Multicursor" section) says that Neovim 0.13 is needed. See [Multicursor](docs/keymaps.md#multicursor).

- **The number of multicursors in the status line** (`config.multicursor.statusline`, on by default with `config.multicursor.enabled`, Neovim 0.13 or later). While there are two or more cursors, lualine shows an icon and the count, for example `󰗧 3`: the cursors in the `nvim.multicursor` extmark namespace plus the primary cursor (the one you move, which has no extmark); a place that holds two cursors counts once, so `Q` on the cursor you are on is still one cursor until you move. It goes away when the cursors are cleared (`<C-l>`, or `<Esc>` in Normal mode). `statusline = false` turns it off and `statusline_icon` changes the icon (`"MC"` for plain text, `""` for the number only). `require("codeart.multicursor").statusline()` gives the same text for your own status line. On Neovim 0.12 nothing is shown, and `:checkhealth codeart` mentions the count when it is on. See [Multicursor](docs/configuration.md#multicursor).

- **A big-file guard** (`config.bigfile`, on by default). A file larger than 1.5 MB, or whose lines average more than 1000 characters (minified JavaScript, one-line JSON), now opens with the filetype `bigfile`, so no language server and no Tree-sitter parser start for it, and folds, indent guides, matching-pair highlighting (matchparen and vim-matchup) and completion are off in that buffer. Regular syntax highlighting stays on and a notice names the file. It uses the `bigfile` module of snacks.nvim, which now also loads when the first file is read. Other files are not affected. `config.bigfile = { enabled = false }` turns it off, `notify = false` hides the notice, and `size` (bytes) and `line_length` change the limits (see [Big files](docs/lsp-treesitter.md#big-files)). A file opened through a symlinked folder is not detected (snacks.nvim compares the path with the buffer name).

- **`<Esc>` in Normal mode clears the multicursors** (with `config.multicursor.enabled`, Neovim 0.13 or later). While there are two or more cursors, `<Esc>` in Normal mode clears them, like `<C-l>`, which still works. In Visual mode `<Esc>` still only leaves Visual mode and keeps the cursors, so a second `<Esc>` clears them. Without extra cursors `<Esc>` does what it did before; an `<Esc>` mapping defined before CodeArt's key maps still runs then, and one in `user/keymaps.lua` replaces this one. On Neovim 0.12, and while `config.multicursor` is off, `<Esc>` is not mapped. See [Multicursor](docs/keymaps.md#multicursor).

### Fixed

- **`<Esc>` clears the multicursors even when `<C-l>` is mapped to something else** (with `config.multicursor.enabled`, Neovim 0.13 or later). `<Esc>` in Normal mode cleared the cursors by pressing `<C-l>` for you, so a mapping of your own for `<C-l>` (window navigation with `<C-w>l`, for example) ran instead: the cursors stayed, and the mapping did its own thing, such as moving to another window. `<Esc>` now does directly what Neovim 0.13's built-in `<C-l>` does, so it clears the cursors whatever `<C-l>` is mapped to. Without extra cursors `<Esc>` is unchanged. See [Multicursor](docs/keymaps.md#multicursor).

- **Windows sessions with Neovim 0.13.** On Windows, sessions (`config.sessions.enabled`, `:CodeArtSession`, `<leader>s`) are named after the working directory. Neovim 0.13 turns on `'shellslash'` when `'shell'` is PowerShell or a Unix shell ([neovim#40031](https://github.com/neovim/neovim/pull/40031)), and CodeArt sets `'shell'` to `pwsh` / `powershell` on Windows, so `getcwd()` now returns `C:/Users/...` instead of `C:\Users\...`. resession.nvim only replaces `\` and `:` in the session name, so the session was saved in subfolders of `dirsession/` under a different name: sessions saved with Neovim 0.12 were no longer found (`:CodeArtSession load` said "No session"), and the picker (`<leader>sp`) and the `[session]` markers in `:CodeArtProjects` did not list the new ones. CodeArt now uses `\` in the session name on Windows, so each folder keeps the same flat session file as before.

### Changed

- **Neovim 0.13: opening a folder no longer shows the built-in directory browser.** Neovim 0.13 replaced netrw with a built-in directory browser (`runtime/plugin/dir.lua`). CodeArt turns netrw off, but not this browser, so `nvim <dir>` (a folder other than `.`) and `:edit <dir>` opened the built-in browser instead of the empty folder buffer Neovim 0.12 shows. CodeArt now turns the browser off as well (`vim.g.loaded_nvim_dir_plugin` in `init.lua`, and `dir` in lazy.nvim's `disabled_plugins`, next to netrw), so these open as on Neovim 0.12. `nvim .` still opens neo-tree on 0.12, 0.13 and nightly.

- **Neovim 0.13: `Q` is Neovim's built-in multicursor.** Neovim 0.13 changed `Q` and `v_Q` to add multicursors instead of replaying the last recorded register. CodeArt does not map `Q`, so the new behavior applies as is (see `:help Q` in Neovim 0.13 for how to get the old behavior back).

### CI

- **The macOS jobs of CI run in their own `macOS` workflow** (`.github/workflows/macos.yml`: `startup smoke (macos)` and `settings tests (macos)`, the same steps as before). GitHub sometimes cancels a `macos-latest` job that no hosted runner picked up, and that turned the whole CI run on `main` red although no step ran. CI now runs the startup smoke test on Ubuntu and Windows and the settings tests on Windows (Ubuntu runs them in `neovim-checks.yml`), so it stays green in that case. A real macOS failure turns the macOS workflow red, where it stays visible, and `Re-run unstarted jobs` also re-runs macOS jobs that never started.

- **Settings tests: opening a folder and `<Esc>` with multicursors.** `scripts/ci/settings_test.lua` starts CodeArt with `nvim .`, `nvim . a.txt` and `nvim <dir>` and runs `:edit <dir>`, and checks that `nvim .` lands in neo-tree and that no buffer is Neovim 0.13's built-in directory browser. It also checks that `<Esc>` in Normal mode clears the cursors and the status line count, that `<Esc>` in Visual mode keeps them, that `<C-l>` still clears them, that a plain `<Esc>` and `d<Esc>` are unchanged, that an earlier `<Esc>` mapping still runs when there is nothing to clear, and that `<Esc>` is not mapped when multicursor is off or on Neovim 0.12.

- **Settings tests: `config.multicursor`.** `scripts/ci/settings_test.lua` checks that nothing is mapped by default, that the keys are mapped (and can be changed or left out) on Neovim 0.13 or later, and that Neovim 0.12 maps nothing and reports it in `:checkhealth`. On 0.13 it also types the keys in a headless child Neovim and checks the cursors, the selection, a `cX` edit and `u` for the word, the next match (wrapping, whole words, a selection of two lines), all matches and `<C-l>`.
- **Settings tests: the multicursor status line.** `scripts/ci/settings_test.lua` checks the count after `<C-n>`, `<A-n>` (word, selection and linewise) and `Q` (extra cursors plus the primary cursor, nothing for a single match or `Q` on the cursor itself), that `<C-l>` and clearing the namespace empty it, `statusline = false`, `statusline_icon`, `enabled = false`, and that Neovim 0.12 shows nothing and raises no error.
- **Settings tests: `config.bigfile`.** `scripts/ci/settings_test.lua` opens a regular file, a file over the size limit and a minified file with a stand-in language server, and checks the filetype, Tree-sitter, the language server, folds, completion, indent guides and the notice, plus `enabled = false`, `notify = false`, `size`, `line_length` and a user's indent-blankline exclude list.
- **Settings tests: wait for the async `:checkhealth`.** Neovim 0.13 (and nightly before it) runs `:checkhealth` in the background ([neovim#41673](https://github.com/neovim/neovim/pull/41673)), so the report buffer is still empty right after the command. A shared helper in `scripts/ci/settings_test.lua` now waits until the buffer's filetype is `checkhealth` (up to 10 s) instead of reading it at once or after a fixed 500 / 1000 ms. This fixes the Android extra health test on stable and nightly.

- **The macOS jobs of the Install and Language packs workflows run in their own workflows** (`.github/workflows/install-macos.yml`, `Install (macOS)`: the `macos` fresh install; `.github/workflows/packs-macos.yml`, `Language packs (macOS)`: the macOS packs, with the same pack selection). They have the same triggers, schedules and steps as before. GitHub sometimes cancels a `macos-latest` job that no hosted runner picked up, and that turned the whole Install or Language packs run red although no step ran. Install now runs on Linux and Windows and Language packs on Ubuntu and Windows, so they stay green in that case. A real macOS failure turns the macOS workflow red, where it stays visible, and `Re-run unstarted jobs` also watches both.

### Documentation

- **Multicursor: yank and paste across buffers on Neovim 0.13.** The [Multicursor](docs/keymaps.md#multicursor) section (English and Persian) notes that yanking with several cursors in one buffer and pasting into several cursors in another buffer does not work yet: after the cursors are cleared, every cursor in the other buffer pastes all of the yanked lines. It gives a workaround: collect the lines in a named register without multicursors (`V` and `"ay` for lines next to each other, `"ayy` and then `"Ayy` for lines that are not, or `:g/pattern/y A`) and paste once in the other buffer with `"ap`.

## [2.14.0] - 2026-12-09

### Added

- **An opt-in debug UI: nvim-dap-view** (`config.debug.ui = "dap-view"`). It replaces nvim-dap-ui (which is then not installed or loaded) with [nvim-dap-view](https://github.com/igorlfs/nvim-dap-view) (v1.4.0 or later, pinned in `lazy-lock.json`): one window below the code with a winbar for watches, scopes, exceptions, breakpoints, threads, REPL and console. The keys do not change: `<leader>du` toggles it, `<leader>de` evaluates the expression under the cursor or the selection in a floating window, and the UI still opens when a session starts (`config.debug.auto_open_ui`). Options go in `config.dapview`, and `disable_plugins.nvim_dap_ui` turns off whichever UI is chosen. The default stays `"dap-ui"`, so nothing changes unless you set it; an unknown value is reported by `:checkhealth codeart` (which also has a new "Debugging" section naming the active UI) and means nvim-dap-ui. See [Debugging](docs/debugging.md#choosing-the-ui).

## [2.13.0] - 2026-12-09

### Highlights

- **An Android extra** (`config.extras.android`): Gradle tasks through overseer, an `adb` device picker, an emulator launcher, and a logcat buffer filtered to your app, under `<leader>A` and `:CodeArtAndroid`, with SDK detection and `:checkhealth` warnings. No plugins are added.
- **The `java` pack** no longer offers `gradle run` in Android projects.

### Added

- **An Android extra.** `config.extras.android = true` builds, installs, runs and shows the logs of Android apps from Neovim, with keys under `<leader>A` and `:CodeArtAndroid`. `<leader>Ag` picks a Gradle task (`assembleDebug`, `installDebug`, `test`, `connectedAndroidTest`, `lint`, `clean`, `bundleRelease`, your `config.android.gradle_tasks` or any other), run through overseer.nvim (a terminal split when overseer is off) and also listed in `<leader>Rp` as `android: <task>`; `<leader>Ab` / `<leader>Ai` / `<leader>At` build, install and test the variant (`config.android.variant`), and `<leader>Ar` installs and starts the app. `<leader>Ad` picks the device from `adb devices` (Gradle gets it as `ANDROID_SERIAL`, adb as `-s`; a single connected device is used without asking), `<leader>Ae` starts an AVD from `emulator -list-avds` and uses it once it has booted, and `<leader>Al` starts or stops a logcat buffer filtered to the app's processes (followed across restarts), from `config.android.logcat_level` up, with errors and warnings colored. The SDK is found through `config.android.sdk`, `ANDROID_HOME`, `ANDROID_SDK_ROOT`, `local.properties` or the usual install folder, and every key says what to set or install when a tool is missing; `:checkhealth codeart` has an "Android extra" section (SDK, adb, emulator and AVDs, the JDK for Gradle, the project, a reminder to add the `kotlin` / `java` packs). No plugin is added. See [Android extra](docs/extras.md#android-extra).

### Changed

- **`java`: no `gradle run` task in Android projects.** Android apps have no `run` task (the plugin for that is `application`), so the `java` pack's `gradle run` template is no longer offered when the project uses the Android Gradle plugin; with the Android extra on, use `<leader>Ar` instead.

### Fixed

- **Android extra: the `android:` templates in `<leader>Rp` pick the device too.** Before a task that needs a device (`install...`, `uninstall...`, `connected...`) starts, also when it is rerun with `<leader>Rr`, the device is checked against `adb devices`: the picked device while it is connected, else the only connected one, else the picker asks. Cancelling the picker does not start the task.

## [2.12.0] - 2026-12-08

### Highlights

- **Spring Boot in the `java` pack** (`language_packs.java.spring`): the Spring Boot language server and spring-boot.nvim for `application.yml` / `.properties`, beans, endpoints and `bootRun` tasks.
- **An `erlang` pack** with two language servers you choose between: ELP (default) or Erlang LS (`language_packs.erlang.server`).
- **Kotlin tests through neotest**, **`:CodeArtCompileCommands`** for C/C++ projects without CMake, and **a minimap extra** (`config.extras.minimap`).
- **Python multi-root workspaces** (`python.extra_roots`), **XAML** in the `csharp` pack (opt-in) and docs for extra Roslyn analyzers.
- **jdtls installs again**: CodeArt's Mason registry replaces mason-org's broken jdtls download.

### Added

- **An `erlang` pack** (aliases `erl`, `otp`, `rebar`, `rebar3`) with two language servers, picked by `language_packs.erlang.server`: `"elp"` (default), WhatsApp's [Erlang Language Platform](https://whatsapp.github.io/erlang-language-platform/), or `"erlangls"`, [Erlang LS](https://erlang-ls.github.io/), which is archived upstream and no longer in nvim-lspconfig but still built by Mason (with rebar3); CodeArt brings its server config. Only the picked server is installed and started, even when both are in Mason. The tree-sitter `erlang` parser, erlfmt formatting when it is installed (else Erlang LS formats), and `<leader>R` tasks: `rebar3 compile` / `shell` / `eunit` / `ct` / `dialyzer`, `escript <file>` and `erl <file>`. `:checkhealth codeart` shows the server and whether `erl` and `rebar3` are installed. No debugger yet. See [Erlang](docs/language-packs.md#erlang).
- **A minimap extra.** `config.extras.minimap = true` adds [xmap.nvim](https://github.com/ivantokar/xmap.nvim), an Xcode-style minimap beside the current window with Tree-sitter symbols and the distance of each line from the cursor (Lua, Markdown, C, C++, Rust, Swift, TypeScript). `<leader>Mm` toggles it, `<leader>Mf` moves into it (`<CR>` jumps), `<leader>Ms` picks the symbol kinds it shows and `<leader>Mr` redraws it; xmap's own `<leader>m...` keys are off so the `cpp` pack's CMake keys keep working. It loads only on those keys or its `:Xmap...` commands. `disable_plugins.xmap`, options in `config.xmap`, offered by `:CodeArtSetup` and listed by `:checkhealth codeart`. See [Minimap extra](docs/extras.md#minimap-extra).
- **Kotlin tests through neotest.** The `kotlin` pack brings [neotest-gradle](https://github.com/weilbith/neotest-gradle): `<leader>T` runs JUnit 4 / 5 and kotlin.test tests in `*Test.kt` files of Gradle projects (`gradlew` when the project has one), with results and failure diagnostics from Gradle's JUnit XML reports, including with Gradle 9. neotest-java no longer picks up `*Test.kt` files, so the two packs share a mixed project. `:checkhealth codeart` checks for `gradle`. Kotest specs and Maven-only Kotlin projects still run from `<leader>R`. See [Kotlin](docs/testing.md#kotlin).
- **Python multi-root workspaces.** `language_packs.python.extra_roots = { "../shared-lib", ... }` gives basedpyright more project folders, as `extraPaths` and as workspace folders: imports from them resolve, and go to definition, references and the workspace symbol search reach across all of them. `require("codeart.languages.util").python_roots(true)` returns the working directory and those folders, for a grep or file search across every root. See [Python: several projects at once](docs/language-packs.md#python).
- **`:CodeArtCompileCommands`** in the `cpp` pack, for projects without CMake: runs the build command (asks, `make` by default) under [Bear](https://github.com/rizsotto/Bear) or [compiledb](https://github.com/nickdiego/compiledb), whichever is installed, writes `compile_commands.json` in the project folder, reports how many files it recorded and restarts clangd. `:checkhealth codeart` says which tool it found. The C/C++ docs also cover clangd with Visual Studio solutions (Clang Power Tools, an MSBuild logger, `compile_flags.txt` with `--driver-mode=cl`). Packs get a `commands` field for user commands. See [Projects without CMake](docs/language-packs.md#compile-commands).
- **XAML in the `csharp` pack (opt-in).** `language_packs.csharp.xaml = true` opens `.xaml` (WPF, WinUI, MAUI) and `.axaml` (Avalonia) files as XML with the tree-sitter `xml` parser and [lemminx](https://github.com/eclipse-lemminx/lemminx) (Mason's `lemminx`): mismatched tags are reported as you type, tags complete and close, and the file formats. There is no XAML-aware language server to install. The C# docs now show how to add extra Roslyn analyzers (a `PackageReference` or `Directory.Build.props`, severities in `.editorconfig`) and that Roslyn needs a `.sln` / `.slnx` to load a project's analyzers. See [C# and .NET](docs/language-packs.md#csharp).
- **Spring Boot in the `java` pack (opt-in).** `language_packs.java.spring = true` installs Mason's `vscode-spring-boot-tools` and loads [spring-boot.nvim](https://github.com/JavaHello/spring-boot.nvim): in Spring Boot projects the Spring Boot language server completes and validates `application.yml` / `application.properties` keys and values, and the workspace symbol search and `:SpringBoot` list beans (`@+`), request mappings (`@/`) and annotations. jdtls starts with the tools' extension jars as bundles. `<leader>R` gets `mvn spring-boot:run`, `mvn spring-boot:test-run`, `gradle bootRun` and `gradle bootTestRun` in Spring Boot projects; `:checkhealth codeart` says whether the server is installed. Options go in `config.spring_boot`. See [Java](docs/language-packs.md#java).

### Fixed

- **`java`: jdtls installs again.** mason-org's jdtls package (v1.64.0) downloads `jdt-language-server-1.64.0-202610191322.tar.gz` from Eclipse's snapshots folder, a build that does not exist, so `:MasonInstall jdtls` and the language packs CI failed (404, `wget` exit 8). CodeArt's own Mason registry now has a jdtls entry that downloads the same 1.64.0 release from Eclipse's milestones folder (`lua/codeart/mason_registry/jdtls.lua`, removed once mason-org's package works). The registry is now listed on every system, not only on Apple silicon, where it still holds the arm64 netcoredbg.

## [2.11.1] - 2026-12-08

### Highlights

- **`:Dotnet debug` stops at breakpoints on macOS again** with `debugger = "sharpdbg"`: it keeps easy-dotnet's netcoredbg there.
- **`:checkhealth codeart` warns about sharpdbg older than 0.1.22**, which cannot debug tests with `<leader>Td`.
- **Docs:** the Clojure cache folders with a `.gitignore` snippet, and how Conjure reaches Fennel and Common Lisp.

### Fixed

- `csharp`: with `debugger = "sharpdbg"` and `easy_dotnet`, `:Dotnet debug` on macOS keeps easy-dotnet's bundled netcoredbg; its bundled sharpdbg failed to attach ("Value does not fall within the expected range") and the breakpoint never stopped. `<F5>`, launch.json and `<leader>Td` still use sharpdbg.
- `csharp`: `:checkhealth codeart` warns when sharpdbg is older than 0.1.22 (Mason installs 0.1.13): that version attaches to the test host of `<leader>Td` but never stops at a breakpoint. The debugging docs say to install `sharpdbg@0.1.22`.

### Documentation

- `clojure`: how Conjure reaches Fennel (`fennel` on PATH) and Common Lisp (a Swank server on port 4005).
- `clojure`: the cache folders clojure-lsp and clj-kondo write into a project (`.lsp/.cache/`, `.clj-kondo/.cache/`), with a `.gitignore` snippet.

## [2.11.0] - 2026-12-07

### Highlights

- **`.vscode/launch.json` like VS Code**, persistent breakpoints, and a DAP UI that opens when a debug session starts.
- **An `r` pack**: the R languageserver, air in `air.toml` projects, R.nvim for the console, treesitter, and run templates.
- **A `clojure` pack** for Clojure, ClojureScript, Fennel and Common Lisp: clojure-lsp, Conjure, nvim-paredit, and `lein` / `deps.edn` tasks.
- **CMake in the `cpp` pack**: cmake-tools.nvim under `<leader>m` (configure, build, run and debug) plus neocmakelsp.
- **C# improvements**: `:CodeArtRazorSetup` installs or updates the Roslyn server, an opt-in **sharpdbg** debugger, and a working **arm64 netcoredbg** on Apple silicon.

### Added

- **sharpdbg instead of netcoredbg (opt-in).** `language_packs.csharp.debugger = "sharpdbg"` installs [SharpDbg](https://github.com/MattParkerDev/sharpdbg), a newer .NET debugger written in C# (it shows `DebuggerDisplay` and `DebuggerTypeProxy` values that netcoredbg does not), through Mason's `sharpdbg` package (a .NET tool, so `dotnet` must be on PATH), and registers it as the `coreclr` adapter with `sharpdbg --interpreter=vscode`. Launching from `<F5>` (**SharpDbg: Launch**), `.vscode/launch.json` files, `<leader>Td` (neotest-vstest attaches to the test host) and easy-dotnet work as with netcoredbg; with `easy_dotnet` on, its `debugger.engine` is set to `"sharpdbg"` (your `config.easy_dotnet.debugger` still wins). Things to know: Mason's package lags NuGet (0.1.13 when this was written, NuGet had 0.1.22; `:MasonInstall sharpdbg@<version>` installs a newer one), sharpdbg 0.1.18 and later need the .NET 11 runtime, and there is no hot reload or Edit and Continue yet. `:checkhealth codeart` shows the installed version and warns when it needs .NET 11 and none is installed. Other values of `debugger` are reported by `:checkhealth codeart` and mean `"netcoredbg"`.
- **A `clojure` pack** (aliases `clj`, `cljs`, `edn`, `bb`, `lisp`, `fennel`, ...): clojure-lsp (completion, clj-kondo diagnostics, refactors, cljfmt formatting), the clojure, commonlisp and fennel parsers, [Conjure](https://github.com/Olical/conjure) for evaluating code in a REPL (Clojure through nREPL, Fennel, Common Lisp; only in those filetypes, `K` stays the LSP hover) and [nvim-paredit](https://github.com/julienvincent/nvim-paredit) for structural editing. `<leader>R` gets `lein` tasks (including `lein repl`), an nREPL with cider-nrepl for `deps.edn` projects, `clojure -M`, `bb`, `fennel` and `sbcl --script`. nvim-autopairs stops pairing `'` and `` ` `` in Lisp buffers. Options `clojure.conjure` and `clojure.paredit` (both `true`), `config.conjure` and `config.nvim_paredit`; `:checkhealth codeart` reports whether the Clojure CLI or Leiningen is installed.
- **An `r` pack**: the R languageserver (completion, hover, lintr diagnostics, styler formatting), [air](https://github.com/posit-dev/air) in projects with an `air.toml`, the tree-sitter `r` and `rnoweb` parsers, and [R.nvim](https://github.com/R-nvim/R.nvim) for the R console (send lines, selections, chunks and files to R, the object browser, help, R Markdown rendering). `Rscript`, `rmarkdown::render()`, `R CMD INSTALL`, `R CMD build` and testthat tasks in `<leader>R`. Without R nothing starts and `:checkhealth codeart` says what to install. `languages = { "r" }`; see [R](docs/language-packs.md#r).
- **CMake in the `cpp` pack**: [cmake-tools.nvim](https://github.com/Civitasv/cmake-tools.nvim) loads for C, C++ and CMake files when the working directory has a `CMakeLists.txt`: configure and build presets, build and launch targets, build types and kits under `<leader>m`, builds as overseer tasks, and `<leader>md` debugs the launch target with codelldb. [neocmakelsp](https://github.com/neocmakelsp/neocmakelsp) and the tree-sitter `cmake` parser for `CMakeLists.txt`. `config.language_packs.cpp.cmake = false` turns cmake-tools off; its options go in `config.cmake_tools`. See [C, C++ and CMake](docs/language-packs.md#cpp).
- **`:CodeArtRazorSetup`** (with `csharp.razor`): installs or updates roslyn-language-server as a .NET tool in the background (`dotnet tool install|update -g roslyn-language-server --prerelease --source ...`), shows its progress and result, and checks the new version against Razor's minimum. The red "too old for Razor" error now names it. See [C# and .NET](docs/language-packs.md#csharp).
- **`.vscode/launch.json` like VS Code**: it is found in the working directory or the nearest folder above the file (with `${workspaceFolder}` set to that folder), VS Code debugger types run on CodeArt's adapters (`lldb`, `cppdbg` and `cppvsdbg` on codelldb, `debugpy`, `go`, `PowerShell`, `lua-local`, `rdbg`, `msedge`, `dotnet`), and `<F5>` offers only the configurations for the file's language. See [launch.json](docs/debugging.md#launch-json).
- **Persistent breakpoints**: breakpoints (with conditions and log messages) are saved per file and come back when you open it again; their lines follow your edits. `<leader>dbx` forgets them all.
- `config.debug` options: `launch_json`, `filter_launch_json`, `persistent_breakpoints` and `auto_open_ui` (all `true`).

### Changed

- **The DAP UI opens when a debug session starts** (`config.debug.auto_open_ui = false` for the old behavior) and stays open after the program ends. Its side panel gives the variables more room, the console comes before the REPL at the bottom, and the line where the program stopped is highlighted (`DapStoppedLine`). nvim-dap-ui stays (nvim-dap-view was considered) so `config.dapui` and the debug keys keep working.

### Fixed

- **netcoredbg on Apple silicon**: Mason's package points at an Intel build (`netcoredbg-osx-amd64.tar.gz`, which the current release does not have, and which could not debug arm64 .NET anyway). CodeArt now installs Samsung's `osx-arm64` build of the same release through its own Mason registry (`lua/codeart/mason_registry/`, listed first on Apple silicon only), so C# debugging works there out of the box. `:checkhealth codeart` warns about an Intel netcoredbg left from before; `config.language_packs.csharp.netcoredbg_arm64 = false` turns this off.
- Programs that a debug adapter starts in a terminal (codelldb by default, debugpy or js-debug with `"console": "integratedTerminal"`) no longer fail to start with "requires unmodified buffer" when toggleterm.nvim is on, and their output shows in the DAP UI's console again.
- Rejected breakpoints show CodeArt's sign instead of nvim-dap's `R` (the sign was defined under a wrong name).

## [2.10.0] - 2026-12-05

### Highlights

- **Debug front ends in Chrome** in the `web` pack: Launch Chrome against localhost and Attach to Chrome, including `.vscode/launch.json` files with `"type": "chrome"`.
- **Razor and Blazor** (`csharp.razor`) and an opt-in **easy-dotnet.nvim** (`csharp.easy_dotnet`) in the C# pack, plus a `dotnet watch` template and a .NET debugging guide. An outdated Roslyn server shows a red error in the first Razor buffer, and `DOTNET_ROOT` is set when easy-dotnet would otherwise miss the SDK behind a shim.
- **Java code generation and Lombok** in the `java` pack: `<leader>lj` organizes imports and generates getters, constructors and extracts, and jdtls starts with Mason's `lombok.jar`.
- **Helm charts** in the `yaml` pack, and a new **Swift pack** (sourcekit-lsp, format, debug, and `swift` build, run and test tasks).
- **An opt-in notebooks extra** (`config.extras.notebooks`): open and save Jupyter notebooks, run cells, and get LSP in Quarto and Markdown code cells.

### Added

- **Debug front ends in Chrome** (`web` pack): js-debug's `pwa-chrome` adapter is registered next to `pwa-node`, with **Launch Chrome against localhost** and **Attach to Chrome (port 9222)** for JavaScript, TypeScript, JSX/TSX and `.vue` files. The page Chrome opens is `config.language_packs.web.chrome_url` (default `http://localhost:5173`, Vite's dev server). `.vscode/launch.json` files with `"type": "chrome"` work too. See [Debugging](docs/debugging.md#front-ends-in-chrome).
- **Razor and Blazor** in the `csharp` pack (`config.language_packs.csharp.razor = true`): [roslyn.nvim](https://github.com/seblyng/roslyn.nvim) runs Roslyn for `.cs`, `.razor` and `.cshtml` files (cohosting), with the html server for the markup. `.razor` and `.cshtml` files get the treesitter `razor` parser either way, and a newer `roslyn-language-server` installed as a .NET tool is used instead of Mason's. See [C# and .NET](docs/language-packs.md#csharp).
- **easy-dotnet.nvim** as an opt-in in the `csharp` pack (`config.language_packs.csharp.easy_dotnet = true`): `:Dotnet` runs, watches, tests and debugs projects with a launch profile picker, manages NuGet packages, creates items from templates and edits user secrets. CodeArt's language server, debugger and neotest adapter stay in charge; its options go in `config.easy_dotnet`.
- **`dotnet watch`** run template next to a `.csproj`, and a [.NET debugging](docs/debugging.md#net) guide (netcoredbg, `launch.json`, ASP.NET and Blazor).
- **Java code generation and refactors** (`java` pack): [nvim-jdtls](https://github.com/mfussenegger/nvim-jdtls) handles jdtls' prompts, and `<leader>lj` in Java files organizes imports, generates getters, setters, constructors, `toString()`, `hashCode()` and `equals()`, and extracts variables, constants and methods. See [Java](docs/language-packs.md#java).
- **Lombok** in the `java` pack: jdtls starts with Mason's `lombok.jar` as a `-javaagent`, so Lombok annotations no longer show false errors. See [Java](docs/language-packs.md#java).
- **Pack options** under `config.language_packs.<pack>`, checked for typos and wrong types like every other setting.
- **Helm charts** in the `yaml` pack: chart templates get the `helm` filetype, with helm_ls, the tree-sitter `helm` parser and `helm lint` / `helm template .` tasks. See [Helm charts](docs/language-packs.md#helm).
- **A `swift` pack**: sourcekit-lsp and `swift format` from the Swift toolchain (Xcode on macOS), lldb-dap (or codelldb) for debugging, the tree-sitter parser and `swift build` / `run` / `test` tasks. `languages = { "swift" }`; see [Swift](docs/language-packs.md#swift).
- A `filetype` field for language packs: filetype detection (a `vim.filetype.add()` table) that applies while the pack is on.
- **An opt-in notebooks extra** (`config.extras.notebooks`, off by default): work on Jupyter notebooks in Neovim.
  - [jupytext.nvim](https://github.com/GCBallesteros/jupytext.nvim) opens `.ipynb` files as `# %%` percent scripts or as Markdown and writes them back when you save. A notebook it cannot convert opens as read-only JSON instead of an empty buffer.
  - [molten-nvim](https://github.com/benlubas/molten-nvim) runs cells in a Jupyter kernel with the output under the cell, on `<leader>j` (kernel, run cell, line, selection or all, re-run, output, interrupt, next and previous cell), with a which-key group. Plots show as images when snacks.nvim or image.nvim can draw them, and as text otherwise.
  - [quarto-nvim](https://github.com/quarto-dev/quarto-nvim) and [otter.nvim](https://github.com/jmbuhr/otter.nvim) give code cells in `.qmd` and Markdown files completion, diagnostics and hover.
  - Options in `config.notebooks` (`format`, `markdown`, `python`), plus `config.molten`, `config.jupytext`, `config.quarto` and `config.otter`; the `jupytext`, `molten` and `quarto` flags in `disable_plugins` drop one plugin.
  - `:checkhealth codeart` has a "Notebooks extra" section for Python, pynvim, jupyter_client, ipykernel, the `jupytext` command and the image backend, with install hints. A missing tool is a warning, never an error at startup.
  - New [Notebooks](https://artart222.github.io/CodeArt/notebooks/) docs page (English and Persian); `:CodeArtSetup` offers the extra.

### Fixed

- **Razor with an old Roslyn server:** when `csharp.razor` is on and the Roslyn server CodeArt starts (a `dotnet tool` install, else Mason's `roslyn-language-server`) is older than 5.12.0-1.26453.19, the first `.razor` or `.cshtml` buffer of a session shows a red error with the `dotnet tool install -g roslyn-language-server ...` command that fixes it. It is shown once per session, never at startup, and C# files are not affected.
- **easy-dotnet with a mise or asdf `dotnet` shim:** when `DOTNET_ROOT` is unset, CodeArt sets it from `dotnet --list-sdks` before easy-dotnet starts its server, so the server can find the SDK (otherwise it reports "No .NET SDKs were found").

### CI

- The settings tests cover the Razor version check (reading a server's version, the comparison with the minimum, once per session) and use `error("SKIP...", 0)` in the flash.nvim test, so its skip is no longer counted as a failure.
- The settings tests cover setting `DOTNET_ROOT` from `dotnet --list-sdks` when it is unset, and leaving a value the user already set alone.
- The neotest fixture harness waits until the expected passed and failed counts arrive (or eight seconds with no further updates), instead of stopping at the first result once `running` is 0. That was why the csharp fixture sometimes reported only `Adds` as passed and missed `FailsOnPurpose`.
- The settings tests cover the notebooks extra: it loads when on, adds nothing when off, and `:checkhealth` runs. The tests that need pynvim, jupytext and a Jupyter kernel (a real kernel run, the `.ipynb` round trip) skip when they are not installed.

## [2.9.1] - 2026-12-03

### Highlights

- **`:checkhealth` tests pass on Neovim nightly** again. Nightly now fills the health buffer asynchronously, so the settings tests wait for it before they read it. Stable 0.12 is unchanged.
- **CI jobs that never get a runner are re-run automatically.** When GitHub cancels a macOS job because no hosted runner picked it up, a follow-up workflow re-runs those jobs (up to two more times). A real test failure still turns the run red.
- **Neovim 0.12.7** is picked up automatically: the installers and CI already use the latest stable release. The minimum stays 0.12.0.

### Fixed

- **Settings tests on Neovim nightly:** four `:checkhealth codeart` checks read the buffer before nightly had written it, and failed even though the health report itself was fine.
- **The rust neotest fixture** no longer treats rust-analyzer as ready when it has only a `test-mod` runnable, and the run gets its own timeout after the language server is ready. That was why CI sometimes reported the passing test as skipped, or timed out just as rust-analyzer listed the tests.

### CI

- A `workflow_run` workflow re-runs a failed CI, Install or Language packs run when every failed job was cancelled with no steps and the "not acquired by Runner" note. It does not re-run a job that started and then failed or timed out.

## [2.9.0] - 2026-12-03

### Highlights

- **12 new language packs** (25 in all): SQL, PHP, Ruby, Kotlin, Terraform, Zig, PowerShell, Vue, Dart, LaTeX and Typst, Nix and Elixir, each checked on a sample project in CI.
- **An opt-in AI extra** (`config.extras.ai`): CodeCompanion chat on `<leader>aa` and inline edits on `<leader>ai`, with any LLM, including a local model through Ollama.
- **Projects and the IDE loop:** `:CodeArtProjects` (`<leader>fp`) switches projects, debugging builds first through overseer, and JSON files validate against SchemaStore.
- **Remote editing with no plugin:** a CodeArt server behind SSH with Neovim 0.12's `--remote-ui` and `:connect`, tested in CI; the server stops when the last UI disconnects or the SSH session ends. Plus a dev container example.
- **The docs move to Zensical**, the Windows installer prefers winget, releases publish themselves from a tag, and a stability policy announces what 3.0 removes.

### Changed

- **The docs site is built with [Zensical](https://zensical.org/)** instead of MkDocs and Material for MkDocs, which reaches end of life on 5 May 2027. Zensical reads the same `mkdocs.yml` and `mkdocs-fa.yml`, and the `classic` theme variant keeps the look. The English and Persian sites, the GitHub Pages deploy and the wiki sync work as before; `docs/requirements.txt` pins `zensical`, and Dependabot bumps it. To preview: `zensical serve` (see [Contributing](docs/contributing.md#editing-these-docs)).
- **The docs home is a landing page** in English and Persian: what CodeArt is, install commands in Linux/macOS and Windows tabs, what you get, screenshots and how it compares.

- **The Windows installer prefers winget** and falls back to Chocolatey (installing it only when needed) for anything winget cannot install. `-PackageManager auto|winget|choco` (or `CODEART_PACKAGE_MANAGER`) picks the path and `-DryRun` shows the plan; the script now exits with an error and lists what it could not install. The Install workflow tests both the default and the Chocolatey-only path.

### Added

- **Zensical run templates** in the markdown pack: `zensical build` and `zensical serve` for a project with `zensical.toml` or `mkdocs.yml`, when `zensical` is installed.
- **Releases publish themselves:** pushing a `vX.Y.Z` tag runs the new Release workflow, which builds the notes from the version's CHANGELOG section (`scripts/release_notes.py`, with a `### Highlights` list at the top) and creates the GitHub release. It can also be run by hand for an existing tag, or as a dry run.
- **CI watches for upstream breakage:** a weekly Mason drift job runs the Java tests with the newest jdtls (the pin stays v1.63.0 until it passes); the nightly run fails when CodeArt's own code calls an API that Neovim deprecated; and `scripts/ci/pack_docs_check.lua` fails when a language pack is missing from the English or Persian pack, run or test tables.
- **12 new language packs** (25 in all): `sql`, `php`, `ruby`, `kotlin`, `terraform`, `zig`, `powershell`, `vue`, `dart`, `tex` (LaTeX and Typst), `nix` and `elixir`, each with its servers, formatter, parsers, run templates, debugger where there is one, install hints and English and Persian docs. Test adapters for PHPUnit, RSpec, Dart/Flutter and ExUnit. Aliases such as `postgres`, `rails`, `tf`, `opentofu`, `pwsh`, `flutter`, `latex`, `typst` and `phoenix` work in `languages`. See [Language packs](docs/language-packs.md).
- **Packs can name the programs they need** (`needs`, for example `{ "terraform", "tofu" }`): `:checkhealth codeart` reports them with an install hint for your OS.
- **Per-pack CI:** the Language packs workflow installs each pack on a clean config and checks it on a small project (`scripts/ci/pack_check.lua`): servers attach, formatting gives the expected output, run templates are offered and run, and the debug adapter is registered. Pull requests run the packs they change; every pack runs weekly.
- **JSON schemas:** the `web` pack's JSON language server validates and completes `package.json`, `tsconfig.json`, GitHub workflows and about 1,600 other files from [SchemaStore](https://www.schemastore.org/) (SchemaStore.nvim, loaded when jsonls starts). Your own `config.lsp` jsonls schemas win. `disable_plugins.schemastore = true` turns the catalog off.
- **`:CodeArtProjects` and `<leader>fp`:** a picker of recent projects (git roots of recent files and folders with a saved session) in your configured picker; picking one changes to it and loads its session, or opens the file picker there. No new plugin.
- **AI extra** (`config.extras.ai = true`, off by default): [codecompanion.nvim](https://github.com/olimorris/codecompanion.nvim) with chat on `<leader>aa` (adds the selection in visual mode) and inline edits on `<leader>ai`; options in `config.codecompanion`. `:checkhealth codeart` warns when no adapter is set. The setup wizard offers it. New AI page with a local-model (Ollama) recipe and `user/` recipes for copilot.lua and claudecode.nvim.
- **Build before debug:** `preLaunchTask` and `postDebugTask` in `launch.json` or your own DAP configurations run as overseer tasks; `${defaultBuildTask}` is the project's build task.
- **3.0 notices:** `:checkhealth codeart` has a "Removed in CodeArt 3.0" section, and if your setup uses something 3.0 removes you get one notice after updating (see Deprecated).
- **CI:** the settings tests also run on macOS and Windows; a remote job runs the SSH and `:connect` recipe against a throwaway sshd (`scripts/ci/remote_check.sh`); and first-use budgets time the first `:CodeArtRun`, `:CodeArtLanguages`, `:CodeArtProjects` and `:checkhealth codeart` in a fresh Neovim (`scripts/ci/first_use_budget.lua`).

### Fixed

- **Run templates on Windows PowerShell 5.1**, which has no `&&`: chained commands (build and run for C, C++ and Rust files, `kotlinc`, the first CMake build) now use `;` and `if ($?)` there and the call operator for quoted program paths.

### Deprecated

These keep working in 2.x and are removed in 3.0, which will be tagged no sooner than six weeks after 2.9.0 (see the new [Stability policy](docs/stability.md)):

- `lua/user_settings.lua`, the 2.1 settings file.
- `:CodeArtMigrateSettings` and the automatic move of `codeart_settings.lua` and `languages/` (2.2 – 2.7) into `user/`.
- The settings of plugins replaced in 2.3 (`disable_plugins.nord`, `.truezen`, `.neoscroll`, `.lsp_signature`, `.vim_resize`, `.ts_context_commentstring`; `config.true_zen`, `.neoscroll`, `.lsp_signature`, `.ts_context_commentstring`, `.comment`).
- `disable_plugins.<name> = false` to turn on an off-by-default plugin; 3.0 replaces these flags with plain on/off switches.

### Documentation

- New pages: **Remote and containers** (plain SSH, a CodeArt server behind SSH with `--remote-ui` and `:connect` that stops when you disconnect, Windows limits, and a tested dev container example in `docs/examples/devcontainer/`), **AI** and **Stability policy**.
- Installation has a **Windows and WSL** section: when to pick WSL, Windows Terminal fonts, the PowerShell pack.
- **Persian parity:** Themes, LSP and Treesitter, Plugins and Migrating now exist in Persian, as do all the new pages.
- The release checklist has the deprecation rule, and Migrating has a "Getting ready for 3.0" section.

## [2.8.0] - 2026-12-02

### Highlights

- **Run and build from the editor** with overseer (`<leader>R`, `:CodeArtRun` / `:CodeArtBuild`). Every language pack now has at least one run or build template, including CMake, dotnet, Maven/Gradle, Python (venv or uv), Go, Rust files, Node.js, Lua, bash, Docker, MkDocs, taplo and yamllint.
- **Your files move into a git-ignored `user/` folder** (**breaking:** `codeart_settings.lua` becomes `user/settings.lua` and packs move from `languages/` to `user/languages/`). The first start of 2.8 moves them automatically. You can also add `user/plugins/*.lua`, `user/keymaps.lua` and `user/autocmds.lua`.
- **Opt-in extras** (`config.extras`): `editing` (flash.nvim, treesitter textobjects, grug-far.nvim) and `git` (diffview-plus.nvim).
- **`:CodeArtUpdate rollback`** goes back to the version you had before an update.

### BREAKING

- **Your files move into a git-ignored `user/` folder.** `codeart_settings.lua` becomes `user/settings.lua` and your packs move from `languages/` to `user/languages/`; `lua/` is only CodeArt's own code. The first start of 2.8 moves them by itself and says so once: each file is copied and checked before the original goes to `user/backup/` (with the `codeart_settings.lua.bak` files), nothing in `user/` is overwritten, symlinks stay symlinks, and a second start finds nothing to do. If both settings files exist, the newer one is used and the other is backed up; if the move fails, the old files are still used. `:CodeArtMigrateSettings` runs the move by hand. Only scripts or dotfile managers that write `codeart_settings.lua` need a change. See [Migrating](docs/migration.md#28-your-files-move-to-user).

### Added

- **`user/plugins/*.lua`:** lazy.nvim specs, one or a list per file, loaded after CodeArt's own plugins, so a spec for a built-in plugin changes it (`enabled = false`, `opts`, `event`, `keys`, ...). A broken file is skipped with a message. `M.additional_plugins` still works.
- **`user/keymaps.lua` and `user/autocmds.lua`** run at the end of startup, after CodeArt's key maps, plugins and theme; their errors are shown and do not stop startup.
- **Run and build templates for every language pack** (the pack's new `run` field, also for your own packs): CMake (`cmake build` configures `build/` with `compile_commands.json`, `ctest`, `cmake clean`) and single C/C++ files, dotnet, Maven and Gradle (with `./mvnw` / `./gradlew`) and single Java files, Python files with the project's virtual environment or `uv run`, `uv sync`, `pip install`, Django's `runserver`, Go modules and files, single Rust files, Node.js and `tsc --noEmit`, `nvim -l` / `lua`, stylua, busted and luarocks, bash and shellcheck, Docker and Docker Compose, hadolint, MkDocs and pandoc, taplo, yamllint and actionlint. A template only shows when its program is installed. A file task remembers its file, so `<leader>Rr` reruns it from another buffer. See [Running and building](docs/running.md).
- **`:checkhealth codeart`** has a "Your files (user/)" section: what the 2.8 move did, files still at the old paths, whether git ignores `user/settings.lua`, and the files in `user/plugins` and `user/languages`.
- **Rolling back to a version before 2.8** copies `user/settings.lua` and `user/languages/*.lua` to the old paths (never overwriting a file), so that version finds them.

- **Run and build project tasks** with [overseer.nvim](https://github.com/stevearc/overseer.nvim), loaded on the first use. Keys under `<leader>R`: rerun the last task (`Rr`), pick a task (`Rp`), build (`Rb`), the task list (`Rl`), the last task's output in the quickfix list (`Rq`) and stop (`RS`); the same actions as `:CodeArtRun [last|pick|build|list|quickfix|stop]`, plus `:CodeArtBuild`. Tasks come from Makefiles, `package.json` scripts, Cargo, Just, mise, Taskfile, `.vscode/tasks.json` and more, and every language pack adds its own (below). A folder with nothing to run says so. Options go in `config.overseer`, and `disable_plugins.overseer = true` turns it off. See [Running and building](docs/running.md).
- **Extras:** opt-in plugin groups, all off by default (`config.extras`). `editing = true` adds [flash.nvim](https://github.com/folke/flash.nvim) on `s` / `S` only (`f`, `t` and `/` keep their Vim behavior), [nvim-treesitter-textobjects](https://github.com/nvim-treesitter/nvim-treesitter-textobjects) (`af`/`if`, `ac`/`ic`, `aa`/`ia`, `]f`/`[f`, `]c`/`[c`) and [grug-far.nvim](https://github.com/MagicDuck/grug-far.nvim) on `<leader>fr`. `git = true` adds [diffview-plus.nvim](https://github.com/dlyongemallo/diffview-plus.nvim), the maintained fork of diffview.nvim (`<leader>gD`, `<leader>gH`, `<leader>gX`). Each plugin also has a `disable_plugins` flag (`flash`, `treesitter_textobjects`, `grug_far`, `diffview`) and a `config.<name>` table. See [Extras](docs/extras.md).
- **`:CodeArtUpdate rollback`** goes back to the version you had before an update. Each update that moves the config saves a snapshot (the commit and its `lazy-lock.json`); the last three are kept in `stdpath("state")/codeart/update-snapshots/`. Rollback asks before it changes anything, then resets the config, restores the plugin versions and syncs plugins, Mason tools and parsers. It refuses with local changes, local commits, a merge or rebase in progress or a detached HEAD. See [Updating](docs/update.md#codeartupdate-rollback).
- **`:CodeArtSetup`** offers overseer and the editing and git extras.
- **`:checkhealth codeart`** has "Running and building" and "Extras" sections, and the Updates section lists the newest rollback snapshot.
- **CI:** the C/C++, Java and C# neotest step now fails the job, and the jdtls version Mason installs is pinned in `scripts/ci/mason-pins`. The settings tests cover the new options, keys, the wizard, health and rollback, and build and rerun a Makefile and an npm project (`scripts/ci/fixtures/run-make`, `run-npm`).

### Fixed

- Rollback snapshots saved in the same second are kept in order (they sorted by commit hash).

### Documentation

- The configuration, language packs, update, setup and troubleshooting pages describe the `user/` folder, and [Migrating](docs/migration.md) has a 2.8 section; [Running and building](docs/running.md) lists the templates of each pack. In English and Persian.
- New [Running and building](docs/running.md), [Extras](docs/extras.md) and [Coming from another config](docs/coming-from.md) pages (LunarVim, LazyVim, AstroNvim, NvChad and kickstart.nvim), in English and Persian. The update, configuration, key maps, plugins and setup wizard pages cover the new features.

## [2.7.0] - 2026-12-02

### BREAKING

- **Rust: rust-analyzer options move to `config.rustaceanvim`.** The `rust` pack now uses [rustaceanvim](https://github.com/mrcjkb/rustaceanvim) (`^9`), which starts rust-analyzer itself (Mason's when it is installed), so rust_analyzer settings in `config.lsp` (`vim.lsp.config("rust_analyzer", ...)`) no longer apply. Only users of the `rust` pack who changed rust-analyzer options are affected. See [Migrating](docs/migration.md#27-rust-options-move-to-configrustaceanvim-breaking).

### Added

- **Tests from the editor** with [neotest](https://github.com/nvim-neotest/neotest), loaded on the first use. Keys under `<leader>T`: nearest test (`Tn`), file (`Tf`), project (`Ta`), last (`Tl`), debug the nearest test (`Td`), summary (`Ts`), output (`To`), output panel (`TO`), watch the file (`Tw`) and stop (`TS`); the same actions as `:CodeArtTest <action>`. Failures show as diagnostics. Options go in `config.neotest`, adapter options in `config.neotest.adapter_options`, and `disable_plugins.neotest = true` turns it off. See [Testing](docs/testing.md).
- **A test adapter in every language pack** except bash, markdown, yaml, toml and docker: neotest-plenary (`lua`), neotest-python (`python`, using the project's virtual environment), neotest-golang (`go`), neotest-jest and neotest-vitest (`web`), rustaceanvim (`rust`), neotest-ctest (`cpp`: GoogleTest, Catch2, doctest and CppUTest through CTest), neotest-java (`java`, needs jdtls and `:NeotestJava setup`) and neotest-vstest (`csharp`). `<leader>Td` debugs a test with the pack's debugger.
- **Language pack fields** `test`, `test_plugins`, `plugins` and `lsp_managed` (a server started by a plugin instead of CodeArt), so your own packs can bring a test adapter or a plugin. `:CodeArtLanguages` shows such servers as "started by plugin", and `:checkhealth codeart` checks them.
- **rustaceanvim** for the `rust` pack: `:RustLsp` (runnables, debuggables, testables, expand macro, explain error, ...), codelldb for `:RustLsp debuggables`, and neotest for Rust tests.
- **Inlay hints and code lens**, on by default for servers that support them. `<leader>lH` toggles inlay hints and `<leader>lC` code lens in the buffer, `<leader>lc` runs the code lens on the line. `config.inlay_hints.enabled` and `config.code_lens.enabled` turn them off. lua_ls, gopls and vtsls get hint settings.
- **Sessions** (opt-in, `config.sessions.enabled = true`) with [resession.nvim](https://github.com/stevearc/resession.nvim): one session per folder, saved when you quit with a file open and never loaded by itself, so `nvim` still opens the dashboard. `<leader>sl` loads, `<leader>ss` saves, `<leader>sp` picks and `<leader>sd` deletes (`:CodeArtSession load|save|pick|delete`). Options go in `config.resession`.
- **Renaming or moving a file in neo-tree updates imports** with [nvim-lsp-file-operations](https://github.com/antosha417/nvim-lsp-file-operations) for servers that support it (`disable_plugins.lsp_file_operations` turns it off).
- **`:CodeArtSetup`** offers neotest and sessions in the optional plugins list.
- **`:checkhealth codeart`** has Testing, LSP inlay hints and code lens, and Sessions sections.
- **CI:** a `neotest` job runs a sample project per adapter (`scripts/ci/fixtures/`, `scripts/ci/neotest_fixtures.lua`): lua, python, go, jest, vitest and rust must pass; cpp, java and csharp run too (they passed on release; that step may still fail without failing the job). The settings tests cover the new options, packs and keys.

### Fixed

- **DAP F-keys before the first debug key:** `<F5>`, `<F9>`, `<F10>`, `<F11>` and `<S-F11>` are now nvim-dap load keys, so they work before nvim-dap or which-key has loaded.
- **Java 25:** the current jdtls (what Mason installs) needs Java 25 and exits with code 13 on Java 21, so the `java` pack and Java tests need a Java 25 JDK. `:checkhealth codeart` warns below 25 and its install hints name the Java 25 packages (`openjdk@25`, `openjdk-25-jdk`, `jdk25-openjdk`, `java-25-openjdk-devel`, `openjdk25`, `EclipseAdoptium.Temurin.25.JDK`). Debian 12 and older Ubuntu releases before 22.04 have no Java 25 package; install Temurin 25 there.

### Documentation

- New [Testing](docs/testing.md) page (English and Persian), and the configuration, key maps, language packs, LSP, debugging, plugins, setup wizard and migration pages cover 2.7.

## [2.6.0] - 2026-12-02

### Added

- **Fresh-install tests** (`.github/workflows/install.yml`, on every push and pull request to `main`, by hand and weekly): CodeArt is cloned into the Neovim config folder and installed with the installer, like a new user does, on Ubuntu 24.04, Debian stable, Fedora, Arch Linux and Alpine (containers), macOS (Homebrew) and Windows (Chocolatey). Each run installs the plugins, installs the `lua` and `python` packs with `:CodeArtLanguages install`, checks that their language servers attach, fails on any ERROR in `:checkhealth codeart`, runs the startup smoke test and checks that the clone is still clean. The steps are in `scripts/ci/fresh_install.sh` and `scripts/ci/install_check.lua`, so the same run works in a local container.
- **Startup budget** (`scripts/ci/startup_budget.lua`, a new `startup budget` job in CI on Ubuntu): the median of 20 headless `--startuptime` runs for the dashboard and for opening a Lua file must stay under 100 ms and 350 ms, and at most 6 and 25 plugins may load at startup. The table goes to the job summary. See [Startup budget](docs/contributing.md#startup-budget).
- **Alpine and other musl systems:** a language server or tool that is already on `PATH` (installed with apk) counts as installed, because Mason's prebuilt `lua-language-server` and others need glibc. `:CodeArtLanguages` marks it "(system)".

### Fixed

- **A fresh install left `lazy-lock.json` modified**, so the first `:CodeArtUpdate` stopped on a local change: lazy.nvim was cloned from its `stable` branch instead of the commit in `lazy-lock.json`. It is now cloned at the locked commit.
- **A fresh install on Windows left `lazy-lock.json` modified** (Git checked it out with CRLF line endings), so `:CodeArtUpdate` would stop on a local change. `.gitattributes` now pins `lazy-lock.json` to LF.
- **`installer/linux-mac.sh`** works on a fresh system:
  - Ubuntu and Debian: their Neovim (0.9 / 0.10) and tree-sitter CLI are too old, so the script installs the official Neovim release and tree-sitter CLI in `~/.local/bin` (glibc Linux, x86_64 and arm64) instead of adding an Ubuntu PPA or stopping on Debian. The same fallback applies on any distribution with an older Neovim or CLI.
  - Alpine (apk) is supported, including `lua-language-server` from apk.
  - Python with `venv` and pip is installed (Mason's Python tools such as basedpyright and debugpy need them).
  - It runs as root without `sudo` (containers), refreshes the package index once instead of once per package, and no longer exits early from `nvim --version | head` under `pipefail`.
  - `CODEART_SKIP_FONT=1` skips the Nerd Font download, and a failed font download only warns.
  - The global `pynvim` (pip) and `neovim` (npm) installs are gone: CodeArt does not use them, and they failed on systems that block global pip installs (PEP 668) and for non-root npm.

### Documentation

- **Installation per OS** (English and Persian): Ubuntu and Debian, Fedora, Arch, Alpine, openSUSE and Gentoo, macOS and Windows, a table to install the requirements yourself, and the systems the Install workflow tests. README badges for CI and the fresh-install tests, and the contributing guide covers the install tests and the startup budget.

## [2.5.0] - 2026-12-02

### BREAKING

- **Modules moved under `lua/codeart/`:** CodeArt's top-level Lua modules were renamed so their generic names can't clash with other plugins. The old names are removed (no forwarding modules). Only code that `require`s them by the old name is affected, for example `require("utils").wk_add` in `codeart_settings.lua` or in your own language pack. Use the new names below; until then the load error names the module to use and CodeArt starts with its defaults. `:CodeArtMigrateSettings` rewrites the old names when it copies an edited 2.1 `lua/user_settings.lua`. See [Migrating](docs/migration.md#25-modules-moved-under-luacodeart-breaking).

| Old `require` | New `require` | File |
| --- | --- | --- |
| `user_settings` | `codeart.settings` | merged settings (`lua/codeart/settings.lua`) |
| `utils` | `codeart.utils` | `lua/utils.lua` → `lua/codeart/utils.lua` |
| `settings` | `codeart.options` | `lua/settings.lua` → `lua/codeart/options.lua` |
| `maps` | `codeart.maps` | `lua/maps.lua` → `lua/codeart/maps.lua` |
| `theme` | `codeart.theme` | `lua/theme.lua` → `lua/codeart/theme.lua` |
| `plugins` | `codeart.plugins` | `lua/plugins.lua` → `lua/codeart/plugins.lua` |
| `plugins.<name>` | `codeart.plugins.<name>` | `lua/plugins/` → `lua/codeart/plugins/` |

The legacy `lua/user_settings.lua` stays in the repo unchanged (input of `:CodeArtMigrateSettings`) until v3.0; it is no longer a module.

### Added

- **`:CodeArtSetup` wizard** (`lua/codeart/setup/`): asks for your languages, theme (previewed live in the Telescope or snacks picker; cancelling restores the old one), picker, file tree, optional plugins and format on save, shows the resulting `codeart_settings.lua` and writes it only after you confirm. An existing file is backed up to `codeart_settings.lua.bak` and only the changed keys are edited, in place, with Neovim's Lua parser: comments, functions and your own keys stay. Values it cannot edit in place go into a marked `CodeArtSetup` block that the file's `return` merges. It never runs by itself; the dashboard shows a hint while the settings file is missing or still the example. See [Setup wizard](docs/setup.md).
- **`config.colorscheme`:** the theme to apply after `config.other_configs` (set by `:CodeArtSetup`). Unset keeps the 2.4 behaviour.
- **`:CodeArtUpdate` updates everything** (`lua/codeart/update.lua`): after the fast-forward it installs the plugin versions pinned in `lazy-lock.json` (`:Lazy restore`, so the lockfile is not rewritten), upgrades the installed Mason packages and runs `:TSUpdate`, then shows one summary: old and new version, the commits pulled in, the breaking changes listed in this changelog, changed plugins, updated Mason tools, parsers and any step that failed.
- **`:CodeArtUpdate check`** fetches and reports what an update would bring and what would stop it, without changing anything.
- **`:checkhealth codeart`:**
  - wrong value types in `codeart_settings.lua` (for example `languages = "python"` or `config.resize.step_h = "3"`), one error per setting
  - a "Runtimes for your language packs" section that checks only what your packs need (Node.js/npm, Python, Go, cargo, Java 21+, dotnet) and names the packs that need each one
  - "Clipboard" (the provider Neovim found; OSC 52 over SSH) and "Icons (Nerd Font)" sections
  - install commands for your system (Homebrew, apt, pacman, dnf, zypper, apk or winget) next to every missing program (`lua/codeart/install_hints.lua`)
  - tools skipped because a runtime is missing are summed up in one warning, and the Neovim section notes development builds and how to upgrade
- **Tests** for the wizard (writing, cancelling at each question, preserving your own keys, the block fallback), the update flow (in temporary git repos, no network) and the new health checks: 75 settings tests in total.

### Changed

- **`:CodeArtUpdate` stops on local changes:** if tracked files have local changes, it now stops before updating, lists the files and explains the options, instead of stashing them and putting them back. The 2.3 behaviour is still there as **`:CodeArtUpdate stash`**. A changed `lazy-lock.json` gets a note that it usually comes from `:Lazy update` and can be restored.
- **`:CodeArtUpdate` no longer runs `:Lazy sync`**, which updated plugins past the tested versions and left `lazy-lock.json` modified; it installs the pinned versions instead.

### Documentation

- New **Setup wizard** page (English and Persian), a Persian **troubleshooting** page, the new update flow on the Update pages, the health checks on the Troubleshooting page, a 2.5 section on the Migrating page, and a **Quick start** in the README (clone, `:CodeArtSetup`, start coding).

## [2.4.0] - 2026-12-01

### Added

- **Language packs:** `languages = { "python", "web", "lua" }` in `codeart_settings.lua` sets up everything a language needs: language servers, formatters (conform.nvim), linters (nvim-lint), treesitter parsers and a debugger. Missing tools install with Mason in the background after startup (only with a UI; `config.language_packs.auto_install = false` turns that off). 13 built-in packs: `lua`, `python`, `web` (JavaScript, TypeScript, HTML, CSS, JSON), `go`, `rust`, `cpp` (C and C++), `java`, `csharp`, `bash`, `markdown`, `yaml`, `toml` and `docker`. Tools that need a toolchain (npm, go, cargo, java, dotnet, python) are skipped with one notice when it is missing. Aliases such as `"c"`, `"typescript"` or `"sh"` work; unknown names get one warning with a suggestion. See [Language packs](docs/language-packs.md).
- **Default pack:** `languages` defaults to `{ "lua" }` (lua-language-server, stylua and the Lua parsers; no Node.js or Python needed). stylua only formats in projects with a `stylua.toml`, so other Lua files keep their style. `languages = {}` keeps the 2.3 behaviour.
- **Your own packs:** `<config>/languages/<name>.lua` (git-ignored) adds a pack or replaces a built-in one. Every pack is validated at startup; a broken one is skipped (or the built-in pack is used) with one warning listing the problems.
- **`:CodeArtLanguages`** shows each active pack's tools and parsers; `:CodeArtLanguages install` installs what is missing. `:checkhealth codeart` has a "Language packs" section.
- **Debugging per language:** the packs set up debugpy, js-debug (Node.js), local-lua-debugger, delve, codelldb (Rust, C/C++), java-debug (through jdtls), bash-debug-adapter and netcoredbg, without replacing configurations you defined. New debug maps: `<F5>` continue, `<F9>` breakpoint, `<F10>`/`<F11>`/`<S-F11>` step over/into/out, `<leader>dbx` clear breakpoints, `<leader>dp` pause and `<leader>de` evaluate. See [Debugging](docs/debugging.md).
- **CI:** a headless startup smoke test with every language pack on Ubuntu, macOS and Windows (`scripts/ci/smoke.lua`), also run on v0.12.0 and nightly, and settings tests for the packs (52 tests in total).

### Fixed

- **nvim-dap failed to load** ("Failed to run config for nvim-dap") because the breakpoint signs used `vim.api.nvim_sign_define`, which does not exist. Debugging works again.
- **`<leader>dsi` and `<leader>dsO` were swapped:** `<leader>dsi` is now step into and `<leader>dsO` step out, as labelled.

### Changed

- **Key descriptions:** which-key labels are clearer and consistent (sentence case). Some groups were renamed: "Plugins", "Colorscheme", "Go to", "Workspace folders", "Lists" and "Breakpoints". The key maps themselves are unchanged.

### Documentation

- **Language packs and Debugging pages** (English and Persian), a CONTRIBUTING section on adding a pack, and a new README tagline: "A complete Neovim IDE: clone it, pick your languages, start coding."

- **README rewrite:** a shorter README with the demo GIF, a feature table, new screenshots, a fair comparison with LazyVim, AstroNvim, NvChad and kickstart, install and configuration pointers, current startup times, and a Donate section with the wallet addresses from `DONATE.md`.
- **New screenshots** in `docs/assets/screenshots/`, recorded with `scripts/demo/screenshots.tape` and compressed with `scripts/demo/optimize.sh` (see "Re-recording the demo GIF and screenshots" in the contributing guide). The 2022 screenshots in `utils/media/` (25 files, 5.6 MB) are removed.
- **Themes page** (`docs/themes.md`), and the LSP page now covers formatting (conform.nvim, format on save) and linting (nvim-lint).
- **Persian (فارسی) docs** in `docs/fa/`: home, installation, update, configuration and key maps, built right to left from `mkdocs-fa.yml` and published at `/fa/` with a language switcher.
- **Key map tables generated from the real maps:** `nvim -l scripts/gen_keymaps.lua` rewrites the leader tables in `docs/keymaps.md`, and CI fails when the page is out of date (`--check`).
- **Wiki generated from `docs/`:** `scripts/wiki/build_wiki.py` turns every docs page (English and Persian) into a wiki page with a generated sidebar and footer, and the sync removes wiki pages that no longer exist in `docs/`.
- **Release checklist** (`docs/release-checklist.md`) for the manual release flow.

## [2.3.0] - 2026-12-01

### Changed

- **Comments:** replaced **Comment.nvim** and **nvim-ts-context-commentstring** with Neovim's built-in commenting (`gc`, `gcc`) and **[ts-comments.nvim](https://github.com/folke/ts-comments.nvim)** for treesitter-aware comment strings (JSX, embedded languages).
  - `gco`, `gcO`, `gcA` and `<leader>/` (normal and visual) work as before, now as CodeArt keymaps (`lua/codeart/comment.lua`).
  - `gb{motion}`, visual `gb` and `gbc` toggle block comments (`/* */`, `{/* */}`, `<!-- -->`, `--[[ ]]`, `#= =#`, `#| |#`, ...) via the new `lua/codeart/block_comment.lua`; `.` repeats them. Covers C-like languages, HTML-like, Lua, Haskell, OCaml/F#, Julia, Nim, PowerShell, Racket/Lisp/Scheme and Pascal, plus own-line markers for Ruby (`=begin`/`=end`) and MATLAB/Octave (`%{`/`%}`), which always work linewise. Languages without block comments fall back to line comments.
  - `disable_plugins.comment = true` now turns off those extra keymaps and ts-comments.nvim (built-in `gc`/`gcc` stay). A one-time notice explains this if you set it.
  - New `disable_plugins.ts_comments` and `config.ts_comments` (ts-comments.nvim options).

- **Saving into a new folder:** replaced **mkdir.nvim** with a small built-in `BufWritePre`/`FileWritePre` autocmd (`lua/settings.lua`) that creates missing parent directories on `:w`. Remote and plugin buffers (`scp://`, `oil://`, `fugitive://`, ...) are skipped. The `disable_plugins.mkdir` flag works as before.
- **Themes:** replaced **shaunsingh/nord.nvim** with **[nordic.nvim](https://github.com/AlexvZyl/nordic.nvim)** (`colorscheme nordic`), lazy-loaded like the other themes. The flag is now `disable_plugins.nordic`. `colorscheme nord` keeps working: it loads `nordic` with a one-time notice (unless you installed a `nord` theme yourself), and `disable_plugins.nord` is applied to `nordic` (one-time notice if it was `true`).
- **Zen / zoom:** replaced **true-zen.nvim** with the zen module of **[snacks.nvim](https://github.com/folke/snacks.nvim)**. `<leader>bm` still maximizes the current buffer (`Snacks.zen.zoom()`); `<leader>bz` toggles zen mode (`Snacks.zen()`). The flag is now `disable_plugins.snacks` (and optional `config.snacks`). `disable_plugins.truezen` is applied to `snacks` (one-time notice if it was `true`). `:TZFocus` (zoom) and `:TZAtaraxis` / `:TZNarrow` / `:TZMinimalist` (zen) still work as deprecated aliases, with a one-time notice.
- **Smooth scrolling:** replaced **neoscroll.nvim** with the scroll module of **[snacks.nvim](https://github.com/folke/snacks.nvim)**. It stays **off by default** (`disable_plugins.smooth_scroll = true`), like neoscroll was. Set `smooth_scroll = false` to turn it on (snacks loads on `VeryLazy` in that case). The cursor is hidden during the animation (`config.snacks.scroll.hide_cursor`, on by default; needs `termguicolors`). Repeated keypresses use a shorter animation (`animate_repeat`: delay 300 ms, total 15 ms). A typematic stop-on-release timer is not used: at 15 ms leftover motion after key release is already about one frame, and a timer would almost always fire after the animation had already finished. `disable_plugins.neoscroll` is applied to `smooth_scroll` (one-time notice if it was `false`, i.e. you had neoscroll on). `config.neoscroll` is no longer used (one-time notice); use `config.snacks.scroll`.
- **Signature help:** replaced **lsp_signature.nvim** with **[blink.cmp](https://github.com/Saghen/blink.cmp)** signature help (on by default, like lsp_signature was) plus a built-in end-of-line hint for the active parameter (`lua/codeart/signature_hint.lua`). `<leader>ls` still opens `vim.lsp.buf.signature_help()`. In insert mode, `<C-k>` toggles blink's signature window (the default blink preset); this takes over Neovim's `i_CTRL-K` digraphs while blink.cmp is enabled. `disable_plugins.lsp_signature` is applied to `disable_plugins.signature_hint` (one-time notice if it was `true`); that also turns off blink's signature float unless you already set `config.blink.signature.enabled`. `config.lsp_signature` is no longer used (one-time notice); use `config.blink.signature` and `config.signature_hint`.
- **Window resize:** replaced **vim-resize** with a built-in edge-aware resize module (`lua/codeart/resize.lua`). The default keys are now `<C-Left>`, `<C-Right>`, `<C-Up>` and `<C-Down>` in normal and terminal mode, so `H`, `J`, `K` and `L` work as in stock Vim. Set `config.resize.keys = "shift_hjkl"` to restore the old Shift+h/j/k/l maps (`step_h` / `step_v` are also configurable). On macOS, Ctrl+Left/Right switch Spaces by default (System Settings → Keyboard → Keyboard Shortcuts → Mission Control). `:call ResizeLeft(3)` (and Right/Up/Down) still work. `disable_plugins.vim_resize` is applied to `disable_plugins.resize` (one-time notice if it was `true`).
- **Safer `:CodeArtUpdate`** (`lua/codeart/update.lua`): local changes to tracked files no longer make it fail. It fetches first (offline, auth or missing-upstream problems stop before anything changes), saves your changes as a patch in `stdpath("state")/codeart/backups/` and as a git stash, fast-forwards, then puts the changes back. If they conflict with the update, the update is kept and your changes stay in the stash and the patch, with the restore commands in the message. Local commits still stop the update (run `git pull --rebase`). It no longer needs plenary.nvim.
- **lspsaga.nvim is now opt-in** (`disable_plugins.lspsaga = true` by default). Neovim's built-in LSP UI has caught up (`K`, `grn`, `gra`, `grr`, `gri`, `grt`, `gO`, `]d` / `[d`, `<C-w>d`), lspsaga is barely maintained upstream, and its hover window has an open markdown rendering bug ([nvimdev/lspsaga.nvim#1568](https://github.com/nvimdev/lspsaga.nvim/issues/1568)). `<leader>la`, `<leader>lh`, `<leader>lr`, `<leader>ld` and `<leader>lgj` / `<leader>lgk` now call `vim.lsp.buf` / `vim.diagnostic` (the same fallbacks CodeArt already used without lspsaga), and code actions use the picker's menu with `config.picker = "snacks"`. Set `disable_plugins.lspsaga = false` to get lspsaga back. If you migrated a 2.1 `lua/user_settings.lua` into `codeart_settings.lua`, it lists `lspsaga = false` and keeps lspsaga on; delete that line to follow the new default.
- **Plugin versions:** `lazy-lock.json` is updated to current versions of the plugins, among them nvim-lspconfig v2.13.0, indent-blankline.nvim v3.11.0, and newer nvim-treesitter (`main`), gitsigns.nvim, neo-tree.nvim and mason-lspconfig.nvim. lspsaga.nvim stays pinned for users who turn it back on. `:Lazy restore` installs exactly these versions.

### Added

- **`config.picker`** (`lua/codeart/picker.lua`): `"telescope"` (default, unchanged behavior) or `"snacks"` to use the snacks.nvim picker for the find, git, colorscheme and diagnostics maps and the dashboard buttons. With `"snacks"`, telescope.nvim and its two extensions are not loaded (3 fewer plugins) and `<leader>fd` (find directories) is rebuilt on snacks. Invalid values, or `"snacks"` with `disable_plugins.snacks = true`, warn and fall back to Telescope; `:checkhealth codeart` shows the active picker. `vim.ui.select` menus (code actions, ...) use the snacks picker with `"snacks"`, and telescope-ui-select with `"telescope"` only if you added that plugin yourself; otherwise the built-in menu stays.
- **Unknown setting warnings:** after loading `codeart_settings.lua`, CodeArt warns once per start about keys it doesn't know, with a "did you mean" suggestion (`disable_plugins.telscope` → `telescope`) and the new name for settings renamed in 2.0 (`config.cmp` → `config.blink`, `disable_plugins.nvim_tree` → `neo_tree`, ...). Old names that 2.3 maps onto their successors keep their one-time notice instead. Plugin option tables (`config.telescope`, ...), `additional_plugins`, `extra_which_keys` and `config.lsp` are free-form and not checked. The known keys live in `lua/codeart/schema.lua`.
- **`:checkhealth codeart`** (`lua/codeart/health.lua`): Neovim version against the minimum, whether `codeart_settings.lua` exists and loads, a pending migration of an edited `lua/user_settings.lua`, unknown or renamed settings, old names still mapped by 2.3, and external tools (git, ripgrep, fd, a C compiler, tree-sitter CLI ≥ 0.26.1, optional Node.js) plus a Nerd Font hint.
- **`:CodeArtConfig`** opens `codeart_settings.lua`, creating it from `user_settings.example.lua` if it is missing. While an edited `lua/user_settings.lua` is still in use, it asks the migration question first, so those edits are not replaced by the example.
- **CI tests** (`scripts/ci/settings_test.lua`, run by `neovim-checks.yml` on v0.12.0, stable and nightly): fresh install, partial, broken and empty settings files, list replacement, the migration paths (yes, no, dismiss, declined, `:CodeArtMigrateSettings` backups, CRLF), unknown-key warnings, `:CodeArtConfig`, `:checkhealth codeart`, and `:CodeArtUpdate` (clean, local changes, conflicts, offline, local commits, no upstream, no git identity, and updating a 2.1 clone with an edited `lua/user_settings.lua`), `config.picker` (Telescope by default, every action on snacks without loading Telescope, fallbacks), `vim.ui.select` routing, and lspsaga being opt-in (fallback maps call `vim.lsp.buf` / `vim.diagnostic`).
- `config.statusline_hide` and `config.cursorline_hide`: the filetypes whose windows hide the global statusline and the cursorline are now settings (`lua/codeart/defaults.lua`), so you can replace the lists from `codeart_settings.lua`. The defaults now also cover the dashboard statusline, neo-tree popups, and the cursorline in toggleterm and the DAP REPL/console.
- `:CodeArtTransparent` also clears the background of float borders and titles, window separators, the tabline and winbar, the fold and sign columns (git and diagnostic signs), Telescope, neo-tree floats, which-key, lazy.nvim, Mason, trouble and lspsaga windows. Foreground colors are kept, groups the colorscheme doesn't define are skipped, and the statusline is left to lualine.

### Fixed

- The toggleterm terminal now goes back to insert mode when you return to its window (for example with `<A-j>` or `<C-w>j`), not only when you open it with `<C-t>`. CodeArt sets toggleterm's `persist_mode = false`; set it back to `true` under `config.toggleterm` if you prefer the terminal to remember its last mode.

### Documentation

- **Startup numbers:** the README's 2022 claim of "around 20 milliseconds" (measured with packer.nvim on a 2-core VM) is replaced with current measurements: on an Apple M5 Pro with Neovim 0.12.6, about 22 ms to the dashboard and about 82 ms when opening a Lua file (lazy.nvim's startup time, median of 10 runs), the same with either picker. The README explains how to measure with `:Lazy profile` or `nvim --startuptime`.
- **Docs website** at <https://artart222.github.io/CodeArt/>, built with MkDocs (Material) from `docs/` and deployed to GitHub Pages by `.github/workflows/docs.yml`. New pages: overview, plugins, migrating to 2.2 / 2.3, troubleshooting and FAQ, contributing and support. The configuration page now lists every `disable_plugins` flag and `config` key, and the key maps page lists every default map.
- **README demo GIF** (`docs/assets/demo.gif`), reproducible with `scripts/demo/setup.sh` and `vhs scripts/demo/demo.tape`, and a current screenshot of the nordic theme.

### Removed

- `disable_plugins.ts_context_commentstring`, `config.comment` and `config.ts_context_commentstring`. If you set `ts_context_commentstring = true`, ts-comments.nvim is disabled instead and a one-time notice is shown.


## [2.2.0] - 2026-12-01

### Added

- **`codeart_settings.lua`** in the config root (next to `init.lua`) is the new user settings file. It is ignored by git, so `:CodeArtUpdate` never conflicts with your settings.
- It is created from the tracked template **`user_settings.example.lua`** on first start, and deep-merged over the new built-in defaults in **`lua/codeart/defaults.lua`** (`vim.tbl_deep_extend("force", ...)`), so partial files work. Lists and functions replace the default.
- **Migration prompt:** if `lua/user_settings.lua` was edited, CodeArt keeps using it and asks once after startup whether to copy the edits into `codeart_settings.lua`. Saying no creates the file from the example and is remembered in `stdpath("state")/codeart/`.
- **`:CodeArtMigrateSettings`** copies edits from `lua/user_settings.lua` into `codeart_settings.lua` at any time (backs up an existing file first).
- **GitHub issue forms** (bug report, feature request) and a **pull request template**.
- **`CONTRIBUTING.md`**: development setup, StyLua, how to test, and Conventional Commits.
- **`DONATE.md`** and **`.github/FUNDING.yml`**: the Sponsor button links to crypto donation addresses (USDT on TRC20, BTC, ETH), since GitHub Sponsors is not available in Iran. `CODEOWNERS` protects these files.
- **CI** also runs on the latest **stable** Neovim, next to the pinned minimum v0.12.0.

### Fixed

- `Invalid highlight color` errors on every colorscheme change when `termguicolors` is off: `utils.highlight()` now maps cterm colors to `ctermbg`/`ctermfg`.

### Changed

- **README**: new Configuration and Support sections, updated Debian/Ubuntu note, correct Enfocado and bufferline links, Catppuccin mentioned, release badge.
- Removed resolved and stale TODO comments.
- `require("user_settings")` now returns the merged settings table (set up by `lua/codeart/user_config.lua` before anything else loads). Existing modules need no changes.
- `:CodeArtUpdate` failure message points to the new settings file.

### Deprecated

- Editing **`lua/user_settings.lua`**. It stays in the repo **unchanged** until v3.0 so `git pull --ff-only` keeps working for users who edited it; it will be removed in v3.0. After migrating, restore it with `git checkout -- lua/user_settings.lua`.

### Not breaking

- Unedited installs behave exactly as 2.1 (defaults mirror the old file). Edited installs keep their settings until they answer the prompt.

## [2.1.0] - 2026-08-06

### Breaking changes

- **Neovim 0.12+** required (was 0.11+).
- **nvim-treesitter** uses the **`main`** rewrite (not the frozen `master` branch).
- **`tree-sitter-cli` ≥ 0.26.1** is required on PATH (OS package manager / cargo — **not** the npm package).
- `user_settings.config.treesitter.ensure_installed` is **opt-in only** (CodeArt ships **no** default parsers). Set it to a list of parser names to install on startup, or use `:TSInstall <language>`.

**Upgrade from an older 2.1 / treesitter `master` install:**

1. Upgrade Neovim to 0.12+
2. Install `tree-sitter-cli` (e.g. `brew install tree-sitter-cli`)
3. Pull CodeArt / run `:CodeArtUpdate`
4. `:Lazy sync`
5. `:TSUninstall all`
6. Restart Neovim, then `:TSUpdate`
7. `:checkhealth nvim-treesitter`

### Fixed

- Migrate **nvim-treesitter** to `main`: install parsers via the new API, enable highlighting with `vim.treesitter.start()`, and set indent except for Python.
- Wire **vim-matchup** and **nvim-ts-context-commentstring** as standalone setups (old treesitter modules no longer exist on `main`).
- Add missing **nvim-neotest/nvim-nio** dependency for **nvim-dap-ui** (DAP UI could not load).
- Rewrite LSP setup for **mason-lspconfig** v2: remove removed `handlers` API; use `vim.lsp.config()` + `LspAttach` and `automatic_enable`.
- Fix **nvim-surround** setup (`require("nvim-surround")` instead of `require("surround")`).
- Fix **lualine** LSP progress component for `vim.lsp.status()` returning a string (no more idle `(0%)` spinner).
- Fix **Comment.nvim** `pre_hook` so treesitter context commentstring is actually returned.
- Fix **tokyonight** user override key typo (`config.tokyonight`).
- Fix **lazy.nvim** bootstrap when git clone fails (notify and abort instead of cascading `module 'lazy' not found`).
- Remove dead `require("theme").icons` from todo-comments config.

### Changed

- **`:CodeArtUpdate`** is config-only: `git pull --ff-only` + `:Lazy sync`. It no longer tries to install/upgrade Neovim via OS package managers.
- Stronger Neovim **0.12+** startup gate: ERROR notify and abort loading CodeArt if the version is too old (upgrade Neovim with your OS package manager).
- Commit **lazy-lock.json** for reproducible plugin versions (removed from `.gitignore`).
- Installers document/install **tree-sitter-cli** where the package manager supports it.
- **conform.nvim** ships with an example `format_on_save` (`lsp_fallback = true`) in `user_settings.config.conform`. Formatters stay opt-in via `formatters_by_ft` (no default formatters). Remove or edit `config.conform` to disable format-on-save.
- Plugin user overrides read `require("user_settings").config` consistently.
- **vim-matchup** loads on `BufAdd` / `BufRead` / `BufNewFile` (was never loading under `defaults.lazy = true`).
- **mason-lspconfig** exposes `:LspInstall` / `:LspUninstall` as lazy `cmd` triggers so they work from Dashboard.
- Remove unused leftover `lua/plugins/alpha.lua` (dashboard replaced alpha).
- CI boots this repo via XDG sandbox, pins Neovim **v0.12.0**, runs `:Lazy sync`, and smokes opening a file (asserts treesitter `main`).

### Notes

- `:CodeArtUpdate` updates CodeArt and plugins only. When a release needs a newer Neovim, CodeArt will tell you at startup — upgrade Neovim yourself.
- Missing `tree-sitter` CLI produces a startup warning; parser installs will fail with ENOENT until the CLI is installed.
- Fresh installs have no treesitter parsers until you `:TSInstall` or set `config.treesitter.ensure_installed`.

## [2.0.0] - 2026-05-29

### Breaking changes

- **Neovim 0.11+** required (was 0.9+).
- Replaced **null-ls** with **conform.nvim** (formatting) and **nvim-lint** (diagnostics).
- Replaced **nvim-cmp** with **blink.cmp**.
- Replaced **nvim-tree** with **neo-tree**.
- Replaced **symbols-outline** with **outline.nvim**.
- Replaced **kommentary** with **Comment.nvim**.
- **lspsaga** moved to `nvimdev/lspsaga.nvim` (new API).
- **Mason** packages moved to `mason-org/*`.
- `user_settings` API changes:
  - `config.null_ls` → `config.conform` / `config.lint`
  - `config.cmp` → `config.blink`
  - `config.nvim_tree` → `config.neo_tree`
  - `disable_plugins.null_ls` → `conform`, `lint`
  - `disable_plugins.nvim_cmp`, `cmp_*` → `blink_cmp`
  - `disable_plugins.nvim_tree` → `neo_tree`
  - `disable_plugins.kommentary` removed; use `comment`
  - `disable_plugins.symbols_outline` → `outline`

### Added

- **folke/trouble.nvim** for diagnostics UI.
- **kylechui/nvim-surround** for surround edits.
- **catppuccin/nvim** colorscheme (disabled by default).
- GitHub Actions CI (stylua check).
- `:CodeArtUpdate` runs `:Lazy sync` after a successful git pull.

### Changed

- Install/update docs use `:Lazy sync` instead of `:PackerSync`.
- Native LSP keymaps when lspsaga is disabled.
- Treesitter foldexpr uses Lua API on Neovim 0.11.
- **neoscroll** disabled by default (keep **nvim-scrollview** only).

### Removed

- packer.nvim references from docs and configs.
- **kommentary**, **null-ls**, **nvim-cmp** and cmp-* plugins.
