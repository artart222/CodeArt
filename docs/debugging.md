# Debugging

CodeArt debugs with [nvim-dap](https://github.com/mfussenegger/nvim-dap) and [nvim-dap-ui](https://github.com/rcarriga/nvim-dap-ui). Both load the first time you use a debug key, so they cost nothing at startup. The debug adapters come from the [language packs](language-packs.md): turn on a pack and its debugger is installed and set up.

## Quick start

1. Open a file of a language whose pack is on (for example a Python file with `languages = { "python" }`).
2. Put the cursor on a line and press `<F9>` (or `<leader>dbt`) to set a breakpoint.
3. Press `<F5>` (or `<leader>dc`) and pick a launch configuration.
4. Step with `<F10>` (over), `<F11>` (into) and `<S-F11>` (out). `<leader>du` opens the DAP UI (scopes, breakpoints, call stack, watches, REPL and console); `<leader>de` evaluates the expression under the cursor or the selection.
5. `<leader>dt` stops the session. `<leader>dl` runs the last configuration again.

All debug keys are on the [Key maps](keymaps.md#debugging) page.

To debug a single test, put the cursor in it and press `<leader>Td` (`:CodeArtTest debug`): neotest runs it under the same adapter. See [Testing](testing.md#debugging-a-test).

Before 2.7 the function keys only worked after the key map plugin had loaded; now `<F5>`, `<F9>`, `<F10>`, `<F11>` and `<S-F11>` also load nvim-dap on their own.

## Per language

| Pack | Adapter | Launch configurations |
|------|---------|-----------------------|
| `python` | debugpy | Launch file; Launch file with arguments. Uses `$VIRTUAL_ENV`, `$CONDA_PREFIX`, `./.venv` or `./venv` when there is one |
| `web` | js-debug (`pwa-node` and `pwa-chrome`, also answer to `node` and `chrome`) | Launch file (Node.js); Attach to a Node.js process; Launch Chrome against localhost; Attach to Chrome (port 9222). `.vue` files get the two Chrome ones (turn on `web` with `vue`). See [Front ends in Chrome](#front-ends-in-chrome) |
| `lua` | local-lua-debugger | Launch file (Lua), run with luajit (or lua) |
| `go` | delve | Debug package; Debug file; Debug test (package) |
| `rust` | codelldb | Launch: asks for the program (`target/debug/...`). Run `cargo build` first. `:RustLsp debuggables` (rustaceanvim) lists the binaries and tests to debug without asking for a path |
| `cpp` | codelldb | Launch executable: asks for the program. Build with `-g` |
| `java` | java-debug through jdtls | Launch main class (jdtls finds the main class and class path). Open a `.java` file first so jdtls is running |
| `bash` | bash-debug-adapter | Launch file (set up by mason-nvim-dap) |
| `csharp` | netcoredbg | NetCoreDbg: Launch: asks for the `.dll` (set up by mason-nvim-dap). Run `dotnet build` first. See [.NET](#net) |
| `php` | php-debug-adapter (Xdebug) | Listen for Xdebug (port 9003); Launch file (Xdebug). Needs the Xdebug extension in your PHP |
| `zig` | codelldb | Launch executable: asks for the program (`zig-out/bin/...`). Run `zig build` first |
| `swift` | lldb-dap (the toolchain's; codelldb when there is none) | Launch executable: asks for the program (`.build/debug/...`). Run `swift build` first |
| `ruby` | rdbg (the debug gem) | Launch file; Launch file with bundle exec; RSpec current file; Attach to rdbg (port 12345, for `rdbg --open --port 12345`) |
| `kotlin` | kotlin-debug-adapter | Launch main class (asks for it, for example `com.example.AppKt`); Attach (port 5005). Build with Gradle or Maven first |
| `powershell` | PowerShell Editor Services | Launch file; Launch file with arguments |
| `dart` | the SDK's debug adapter (`dart debug_adapter`, or `flutter debug_adapter` in a Flutter project) | Launch file (Dart); Launch app (Flutter, `lib/main.dart`) |
| `elixir` | ElixirLS's debug adapter (`mix_task`) | mix test; mix run |

[mason-nvim-dap](https://github.com/jay-babu/mason-nvim-dap.nvim) sets up adapters it knows about first (debugpy, delve, codelldb, bash, netcoredbg, php, kotlin, dart and elixir); a pack then only adds what is still missing.

## Front ends in Chrome

The `web` pack also debugs JavaScript and TypeScript that runs in the browser (React, Vue, Svelte, plain pages, ...) with the same js-debug adapter, so there is nothing more to install. You need Google Chrome (or Chromium); js-debug finds it on its own.

1. Start your dev server as usual (`npm run dev`, or the `npm` task in `<leader>R`).
2. Set a breakpoint in a `.ts`, `.tsx`, `.js`, `.jsx` or `.vue` file and press `<F5>`.
3. Pick **Launch Chrome against localhost**. CodeArt opens a new Chrome window on the dev server's page and stops at your breakpoints. Source maps from Vite, webpack and the like map the bundled code back to your files; `webRoot` is the project folder.

**Launch Chrome against localhost** opens `http://localhost:5173` (Vite's dev server) by default. For Create React App, Next.js or another port, set the page in `user/settings.lua`:

```lua
M.config = {
  language_packs = {
    web = { chrome_url = "http://localhost:3000" },
  },
}
```

**Attach to Chrome (port 9222)** connects to a Chrome you started yourself with remote debugging on, for example `google-chrome --remote-debugging-port=9222 --user-data-dir=/tmp/chrome-debug` (on macOS: `open -a "Google Chrome" --args --remote-debugging-port=9222 --user-data-dir=/tmp/chrome-debug`). Use it to debug in a browser window that keeps its tabs and logins between sessions.

For Microsoft Edge or another browser, or a different page per project, put a configuration in `.vscode/launch.json` with `"type": "chrome"` (or `"pwa-chrome"`) and `"runtimeExecutable"` set to the browser; CodeArt reads it like VS Code does.

## .NET {#net}

The `csharp` pack debugs with [netcoredbg](https://github.com/Samsung/netcoredbg) (Samsung's open-source .NET debugger; Microsoft's vsdbg is licensed for Visual Studio and VS Code only). mason-nvim-dap registers it as the `coreclr` adapter with one configuration, **NetCoreDbg: Launch**:

1. Build with debug symbols: `dotnet build` (the default Debug configuration), or `<leader>Rb` / `:CodeArtBuild`.
2. Set a breakpoint in a `.cs` file and press `<F5>`.
3. Pick **NetCoreDbg: Launch** and give the path of the built program, for example `bin/Debug/net8.0/MyApp.dll` (the `.dll`, not the native launcher).

To build first on every run, and to set arguments, environment variables or the working directory, use a `.vscode/launch.json`:

```json
{
  "version": "0.2.0",
  "configurations": [
    {
      "type": "coreclr",
      "request": "launch",
      "name": "Build and debug MyApp",
      "program": "${workspaceFolder}/bin/Debug/net8.0/MyApp.dll",
      "args": [],
      "cwd": "${workspaceFolder}",
      "env": { "ASPNETCORE_ENVIRONMENT": "Development" },
      "preLaunchTask": "${defaultBuildTask}"
    }
  ]
}
```

- **A single test:** put the cursor in it and press `<leader>Td`; neotest-vstest runs it under netcoredbg.
- **ASP.NET Core and Blazor Server** run as normal .NET processes, so they debug the same way (set `ASPNETCORE_ENVIRONMENT` as above). **Blazor WebAssembly** code runs in the browser, which netcoredbg cannot reach.
- **With [`easy_dotnet`](language-packs.md#csharp)**, `:Dotnet debug` picks the project and launch profile (`Properties/launchSettings.json`), builds it and starts the debugger for you; easy-dotnet also adds its own entry to the `cs` configurations.
- **macOS:** Mason's netcoredbg download has been broken upstream at times; install it from your package manager and it is picked up from PATH. On Apple silicon, use an arm64 build of netcoredbg with an arm64 .NET SDK.

## Your own launch configurations

Add them in `config.other_configs` (it runs after everything else loads), or in a `.vscode/launch.json` in your project (nvim-dap reads it when you start a session). Configurations you set for a filetype are kept; packs never replace them.

```lua
M.config = {
  other_configs = function()
    vim.cmd("colorscheme enfocado")
    local ok, dap = pcall(require, "dap")
    if ok then
      dap.configurations.python = {
        { type = "python", request = "launch", name = "Django", program = "${workspaceFolder}/manage.py", args = { "runserver", "--noreload" } },
      }
    end
  end,
}
```

## Build before debugging

Name a task in `preLaunchTask` and it runs before the debug session starts; the session starts only if the task succeeds. `postDebugTask` runs after the session ends. `"${defaultBuildTask}"` is the project's build task, the one `:CodeArtBuild` runs (CMake, Cargo, `go build`, `dotnet build`, `zig build`, ...); any other name is a task from `<leader>R`, such as `"zig build"` or `"cmake build"`. The tasks run through [overseer.nvim](https://github.com/stevearc/overseer.nvim) (see [Running and building](running.md)), so their output is in the task list (`<leader>Rl`).

In `.vscode/launch.json`:

```json
{
  "version": "0.2.0",
  "configurations": [
    {
      "type": "codelldb",
      "request": "launch",
      "name": "Build and debug",
      "program": "${workspaceFolder}/zig-out/bin/app",
      "preLaunchTask": "${defaultBuildTask}"
    }
  ]
}
```

Or in `config.other_configs`, with `preLaunchTask = "${defaultBuildTask}"` in the configuration. With `disable_plugins.overseer = true`, these fields are ignored.

## Settings

| Setting | Default | Effect |
|---------|---------|--------|
| `disable_plugins.nvim_dap` | `false` | `true` turns off debugging and the debug keys |
| `disable_plugins.nvim_dap_ui` | `false` | `true` turns off the DAP UI |
| `disable_plugins.mason_nvim_dap` | `false` | `true` leaves all adapter setup to the packs |
| `config.dapui` | | Options merged into `require("dapui").setup()` |
| `config.mason_dap_config` | | Options merged into `require("mason-nvim-dap").setup()` |

## Troubleshooting

- **"Debug adapter didn't respond"**: the adapter is not installed or could not start. Run `:CodeArtLanguages` to see what is missing, and `:lua require("dap").set_log_level("TRACE")` then check `:DapShowLog`.
- **No configuration for the filetype**: the pack for that language is not in `languages`, or another plugin set an empty list.
- **macOS asks for permission, or codelldb hangs at launch**: allow Terminal (or your terminal app) under System Settings → Privacy & Security → Developer Tools, or run `sudo DevToolsSecurity -enable` once.
