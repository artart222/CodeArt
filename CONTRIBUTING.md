# Contributing to CodeArt

Thanks for helping improve CodeArt! Bug reports, docs fixes, and pull requests are all welcome.

- Questions and chat: [Discord](https://discord.gg/mhy9aK9Qzp)
- Bugs and feature ideas: [issues](https://github.com/artart222/CodeArt/issues) (please use the templates)

## Development setup

You need **Neovim 0.12+**, `git`, `ripgrep`, `fd`, a C compiler, and **`tree-sitter-cli` ≥ 0.26.1** (from your OS package manager or cargo, not npm). See [docs/installation.md](docs/installation.md).

Work on a separate copy so your everyday config is not touched. `NVIM_APPNAME` gives it its own config, data, state, and cache folders:

```bash
git clone https://github.com/<your-username>/CodeArt ~/.config/codeart-dev
NVIM_APPNAME=codeart-dev nvim
```

On first start CodeArt creates `user/settings.lua` from `user_settings.example.lua`. The `user/` folder is ignored by git, so you can change your own settings, plugins and key maps freely while developing.

## Where things live

| Path | What it is |
| --- | --- |
| `init.lua` | Entry point: version check, settings loader, then `codeart.options`, `codeart.maps`, `codeart.plugins`, `codeart.theme` |
| `lua/codeart/defaults.lua` | Built-in default settings |
| `lua/codeart/user_config.lua` | Loads `user/settings.lua` (merged over the defaults), `user/plugins/`, `user/keymaps.lua` and `user/autocmds.lua`; moves 2.7 files into `user/` |
| `user_settings.example.lua` | Template copied to `user/settings.lua` on first start |
| `lua/user_settings.lua` | **Legacy 2.1 file, not a module. Do not edit**: it must stay unchanged until v3.0 so `git pull` keeps working for users who edited it (CI checks this). Code reads the settings with `require("codeart.settings")` |
| `lua/codeart/options.lua`, `lua/codeart/utils.lua`, `lua/codeart/theme.lua` | Editor options and commands, shared helpers, colorscheme helpers |
| `lua/codeart/plugins.lua` | lazy.nvim plugin specs |
| `lua/codeart/plugins/*.lua` | One setup file per plugin |
| `lua/codeart/compat.lua`, `colors/nord.lua` | Map settings of replaced plugins onto their successors (one-time notices) |
| `lua/codeart/languages/` | Language packs: `init.lua` (loader, validation, aliases), `install.lua` (Mason installer, `:CodeArtLanguages`), `util.lua` (helpers) and one `<name>.lua` per pack |
| `lua/codeart/maps.lua`, `lua/codeart/plugins/which-key.lua` | Keymaps |
| `lua/codeart/setup/` | `:CodeArtSetup` wizard: `init.lua` (questions, theme preview, writing) and `lua_edit.lua` (edits `codeart_settings.lua` in place with the Lua treesitter parser) |
| `lua/codeart/update.lua` | `:CodeArtUpdate` (fetch, fast-forward, plugins, Mason, parsers, summary; `check` and `stash`) |
| `lua/codeart/health.lua`, `lua/codeart/schema.lua`, `lua/codeart/install_hints.lua` | `:checkhealth codeart`, the known settings and their types, install commands per OS |
| `docs/` | Documentation (synced to the GitHub wiki) |

When you add a user option, give it a default in `lua/codeart/defaults.lua` and a commented example in `user_settings.example.lua`. Plugin setup files read options with `require("codeart.settings").config`, which returns the merged settings.

## Adding a language pack

A pack is one file, `lua/codeart/languages/<name>.lua`, that returns a table. The fields are listed in [docs/language-packs.md](docs/language-packs.md#pack-fields); copy a pack close to yours (`go.lua` for a compiled language, `yaml.lua` for a small one) and change it.

1. **Pick the tools.** Use what Mason ships and what is well maintained: one language server (plus a lint server if the language has a standard one), the formatter the community uses, a linter only when the language server does not already lint, and a debug adapter if there is one.
2. **Check the names.** `lsp` uses nvim-lspconfig names (`lsp/<name>.lua` in nvim-lspconfig), `formatters_by_ft` conform.nvim names, `linters_by_ft` nvim-lint names, `treesitter` nvim-treesitter parser names, and `mason` Mason package names (`:Mason`, or the [registry](https://mason-registry.dev/registry/list)). The settings tests check the first four against the installed plugins.
3. **Declare toolchains.** If Mason needs a program to install a package (npm, go, cargo, dotnet, python3, java), write `{ "package", needs = "program" }`. Users without it get one notice instead of a failed install.
4. **Do not surprise people.** A formatter that rewrites files in its own style when the project has no config for it should only run with a config file (`require_cwd = true`, see `lua.lua` and `cpp.lua`). Packs never replace a user's own dap configurations (`util.set_configs`). Only list parsers the language really needs; never install parsers for every filetype.
5. **Register it.** Add the name to `M.builtin` and any common other names to `M.aliases` in `lua/codeart/languages/init.lua`, and update the built-in pack count in the "every built-in pack" test in `scripts/ci/settings_test.lua`.
6. **Document it.** Add a row to the pack table and its aliases to the alias table in `docs/language-packs.md`, its run templates to `docs/running.md`, its test adapter (if any) to `docs/testing.md`, the same rows in the Persian pages under `docs/fa/`, a row in `docs/debugging.md` if it has a debugger, and a CHANGELOG entry. `nvim -l scripts/ci/pack_docs_check.lua` (run in CI) fails until every one of those rows is there.
7. **Test it.** `nvim -l scripts/ci/settings_test.lua` (all packs load and validate), then in a sandbox set `languages = { "<name>" }`, run `:CodeArtLanguages install`, open a file and check `:checkhealth vim.lsp`, formatting on save, and a debug session if the pack has one.
8. **Give it a fixture.** Add a small project in `scripts/ci/fixtures/packs/<name>/` and what to check in `CHECKS` in `scripts/ci/pack_check.lua` (servers that must attach, `fmt.x` files with the expected `fmt.expected.x`, run templates to offer and run, the debug adapter). The `Language packs` workflow (`.github/workflows/packs.yml`) runs it for every pack a pull request changes; see [Language pack tests](docs/contributing.md#language-pack-tests).

## Code style

Lua is formatted with [StyLua](https://github.com/JohnnyMorganz/StyLua) **2.5.2** (the version CI uses), configured in `stylua.toml` (2 spaces, double quotes).

```bash
stylua .          # format
stylua --check .  # what CI runs
```

## Testing your change

Run what CI runs, in an isolated config (replace the path with your clone):

```bash
export NVIM_APPNAME=codeart-dev
nvim --headless -c "Lazy! sync" -c qa                     # plugins install without errors
nvim --headless README.md -c "lua vim.wait(3000)" -c qa   # startup and opening a file work
nvim -l scripts/ci/settings_test.lua                      # settings, migration, health and update tests
nvim -l scripts/gen_keymaps.lua --check                  # docs/keymaps.md matches the key maps
nvim --headless --cmd "luafile scripts/ci/smoke.lua"      # startup smoke test (run from the config dir)
```

`scripts/ci/settings_test.lua` boots CodeArt in throwaway sandboxes (it never touches your own config or state), so it is safe to run anywhere. Set `CODEART_TEST_FILTER` to a Lua pattern to run only some cases, for example `CODEART_TEST_FILTER=update`. Add a case there when you change settings loading, migration, `:checkhealth codeart` or `:CodeArtUpdate`.

If you add, remove or rename a leader map, run `nvim -l scripts/gen_keymaps.lua` to update the tables in `docs/keymaps.md`.

Then open Neovim normally and check the feature you changed, plus `:checkhealth` for related plugins. If your change touches settings loading, also test a fresh start with `user/` moved away.

`:Lazy sync` updates `lazy-lock.json`. Only commit lockfile changes when your PR is meant to update plugin versions.

## Commit messages

Use [Conventional Commits](https://www.conventionalcommits.org/):

```text
feat: add rust language defaults
fix(lsp): stop double formatting with conform
docs: explain user/settings.lua
chore(ci): test on latest stable Neovim
```

Common types: `feat`, `fix`, `docs`, `refactor`, `perf`, `chore`, `ci`. Add `!` after the type (for example `feat!:`) and a `BREAKING CHANGE:` line in the body for breaking changes. Keep commits small and focused.

## Pull requests

1. Fork the repo and create a branch from `main`.
2. Make your change, run `stylua --check .` and the tests above.
3. Update `README.md`, `docs/`, and `CHANGELOG.md` (under the newest "Unreleased" section) if behavior changes.
4. Open a pull request and fill in the template.

By contributing, you agree that your contributions are licensed under the [GPL-3.0](LICENSE) license of this project.

## Releases

Releases are made by hand by the maintainer. The steps (tests, plugin update, CHANGELOG, tag, GitHub release, announcement) are in [docs/release-checklist.md](docs/release-checklist.md).
