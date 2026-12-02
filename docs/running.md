# Running and building

CodeArt runs your project's tasks from the editor with [overseer.nvim](https://github.com/stevearc/overseer.nvim): build it, start it, or run any script your project already defines. overseer loads only when you press a `<leader>R` key or run `:CodeArtRun` / `:CodeArtBuild`, so it costs nothing at startup.

Tests are separate: they stay on `<leader>T` and `:CodeArtTest` (see [Testing](testing.md)).

## Quick start

1. Open a file in your project (or `:cd` into it).
2. Press `<leader>Rb` to build. CodeArt picks the build task (for example `make all`, `npm run build`, `cargo build` or `go build ./...`); when there are several, it asks which one.
3. The output opens in overseer's task list at the bottom. The cursor stays where it was.
4. Press `<leader>Rr` to run the same task again.

| Keys | Command | What it does |
|------|---------|--------------|
| `<leader>Rr` | `:CodeArtRun` | Run the last task again, or pick one if nothing has run yet |
| `<leader>Rp` | `:CodeArtRun pick` | Pick a task from everything found in this project |
| `<leader>Rb` | `:CodeArtBuild` | Run the build task |
| `<leader>Rl` | `:CodeArtRun list` | Show or hide the task list (output, status, rerun and stop from there) |
| `<leader>Rq` | `:CodeArtRun quickfix` | Put the last task's output in the quickfix list (with `'errorformat'`) |
| `<leader>RS` | `:CodeArtRun stop` | Stop the last task if it is still running |

`:CodeArtRun last` reruns the last task and says so when there is none. overseer's own commands (`:OverseerRun`, `:OverseerToggle`, `:OverseerShell`, ...) work too.

## What is found

Tasks are looked up from the folder of the current file upwards (or from the working directory when no file is open).

| Project file | Tasks |
|--------------|-------|
| `Makefile` | Every make target (`make all`, `make build`, ...) |
| `package.json` | Every script, run with npm, yarn, pnpm or bun (whichever lock file the project has) |
| `Cargo.toml` | `cargo build`, `cargo run`, `cargo check`, `cargo test`, `cargo clean`, ... |
| `go.mod` | `go build ./...`, `go run .`, `go vet ./...` (added by CodeArt) |
| `Justfile`, `mise.toml`, `Taskfile.yml`, `Rakefile`, `mix.exs`, `composer.json`, `deno.json`, `tox.ini` | Their tasks |
| `.vscode/tasks.json` | The tasks VS Code would run, with their problem matchers |

### Which task is the build

`:CodeArtBuild` uses the tasks overseer marks as builds (`cargo build`, `go build`, VS Code tasks in the `build` group). Without those it looks for `make all`, `make build`, then any task with `build` in its name. If nothing matches it says so; `<leader>Rp` still lists every task.

### A project with nothing to run

If no project file is found, `:CodeArtRun` says "No tasks to run" instead of doing nothing. Add a Makefile or a `package.json` script, or write a `.vscode/tasks.json`.

## Options

overseer options go in `config.overseer` and are merged over CodeArt's (the task list opens at the bottom):

```lua
M.config = {
  overseer = {
    task_list = { direction = "right" },
  },
}
```

To turn running off completely (no `<leader>R` keys, no `:CodeArtRun`):

```lua
M.disable_plugins = {
  overseer = true,
}
```

`:CodeArtSetup` can turn it on or off too (in the optional plugins question).
