# Debugging

CodeArt debugs with [nvim-dap](https://github.com/mfussenegger/nvim-dap) and [nvim-dap-ui](https://github.com/rcarriga/nvim-dap-ui), or with [nvim-dap-view](https://github.com/igorlfs/nvim-dap-view) if you choose it (see [Choosing the UI](#choosing-the-ui)). They load the first time you use a debug key, so they cost nothing at startup. The debug adapters come from the [language packs](language-packs.md): turn on a pack and its debugger is installed and set up.

## Quick start

1. Open a file of a language whose pack is on (for example a Python file with `languages = { "python" }`).
2. Put the cursor on a line and press `<F9>` (or `<leader>dbt`) to set a breakpoint.
3. Press `<F5>` (or `<leader>dc`) and pick a launch configuration.
4. The DAP UI opens when the session starts (scopes, watches, call stack, breakpoints, console and REPL). Step with `<F10>` (over), `<F11>` (into) and `<S-F11>` (out). `<leader>du` closes or opens the debug UI; `<leader>de` evaluates the expression under the cursor or the selection.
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

## launch.json, breakpoints and the DAP UI {#launch-json}

**`.vscode/launch.json`.** CodeArt reads the `launch.json` in the working directory, or else the one in the nearest folder above the file you are in, so a project opened from a parent folder (a monorepo, `~/code`) still gets its configurations. `${workspaceFolder}` is the folder that holds `.vscode`. `<F5>` offers only the configurations for the file's language (all of them in a file that none match, such as a README), and starts it straight away when there is only one. Comments in the file are fine.

The `type` of a VS Code configuration runs on CodeArt's adapter for it, so a `launch.json` written for VS Code works without changes:

| VS Code `type` | Runs with |
|----------------|-----------|
| `lldb` (CodeLLDB), `cppdbg`, `cppvsdbg` (Microsoft C/C++) | codelldb. For `cppdbg`, `environment` becomes `env` and `stopAtEntry` becomes `stopOnEntry`; gdb-only fields (`MIMode`, `miDebuggerPath`, `setupCommands`) are ignored |
| `debugpy` | debugpy (`python`) |
| `go` | delve |
| `PowerShell` | PowerShell Editor Services |
| `lua-local` (Local Lua Debugger) | local-lua-debugger |
| `rdbg` | rdbg (`ruby`) |
| `node`, `chrome`, `msedge` | js-debug (`pwa-node`, `pwa-chrome`) |
| `dotnet` | netcoredbg (`coreclr`) |

`coreclr`, `python`, `java`, `kotlin`, `php`, `dart` and `mix_task` already have those names. An adapter you set up under one of these names (for example `cppdbg` with Microsoft's cpptools) is used instead.

**Breakpoints are saved.** Breakpoints, with their conditions, hit counts and log messages, are kept per file and come back when you open the file again, in a new Neovim too. Their lines follow your edits when you save. `<leader>dbx` (clear all breakpoints) forgets every saved one, also those of files that are not open. They are stored in `codeart/breakpoints.json` in Neovim's state folder (`:echo stdpath("state")`). Opening a file that has saved breakpoints loads nvim-dap; other files do not.

**The DAP UI** opens when a session starts: variables on the left (scopes, watches, the call stack and breakpoints), and the program's output (console) and the REPL at the bottom. It stays open when the program ends so its output can still be read; `<leader>du` closes it. The line where the program stopped is highlighted (`DapStoppedLine`, linked to `Visual`; set it in your color scheme to change it). Programs that an adapter starts in a terminal run in the DAP UI's console.

Before 2.11, launch.json was read from the working directory only, with the `type` names nvim-dap knows; breakpoints were lost on quit; the UI opened only with `<leader>du`; and programs started in a terminal (codelldb, for example) failed to start when toggleterm.nvim was on.

## Choosing the UI {#choosing-the-ui}

nvim-dap-ui is the default, so `config.dapui`, `disable_plugins.nvim_dap_ui`, `<leader>du` and `<leader>de` keep working as before ([stability promise](stability.md)). Since 2.14 you can use [nvim-dap-view](https://github.com/igorlfs/nvim-dap-view) instead, a lighter UI that is one window with a winbar for its sections (watches, scopes, exceptions, breakpoints, threads, REPL and console) rather than several panels:

```lua
-- user/settings.lua
return {
  config = {
    debug = { ui = "dap-view" }, -- "dap-ui" (default) or "dap-view"
    -- dapview = { windows = { size = 0.4 } }, -- nvim-dap-view options, merged into its setup()
  },
}
```

Only the UI you choose is installed and loaded (run `:Lazy install` after changing it; the other one is removed by `:Lazy clean`). The keys do not change:

| Key | nvim-dap-ui | nvim-dap-view |
|-----|-------------|---------------|
| `<leader>du` | `require("dapui").toggle()` | `require("dap-view").toggle()` |
| `<leader>de` (normal and visual mode) | `require("dapui").eval()` | `require("dap-view").hover()`, a floating window with the value |
| A session starts (`config.debug.auto_open_ui`) | opens the panels | opens the window below the code; it stays open when the program ends |

In nvim-dap-view press `g?` in its window for the keys of the section you are in, and use `:DapViewWatch` to watch the expression under the cursor. The program's output is the `console` section. `disable_plugins.nvim_dap_ui = true` turns off whichever UI is chosen. `:checkhealth codeart` shows which one is active; an unknown value of `config.debug.ui` is reported there and means nvim-dap-ui.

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
- **Apple silicon:** CodeArt installs Samsung's arm64 build of netcoredbg (Mason's own package points at an Intel build, which cannot debug programs of an arm64 .NET SDK and is not even in the current release). It comes from a small Mason registry in CodeArt (`lua/codeart/mason_registry/`), listed before mason-org's (the arm64 entry is used on Apple silicon only); `language_packs.csharp.netcoredbg_arm64 = false` turns that off, and your own `config.mason.registries` replace it. If you installed netcoredbg before 2.11, `:checkhealth codeart` warns when it is the Intel build: run `:MasonUninstall netcoredbg`, then `:MasonInstall netcoredbg`. On Intel Macs and Linux, Mason's package is used as before.

### sharpdbg instead of netcoredbg {#sharpdbg}

[SharpDbg](https://github.com/MattParkerDev/sharpdbg) is a newer .NET debugger, written in C# (it shows `DebuggerDisplay` and `DebuggerTypeProxy` values, which netcoredbg does not). It is opt-in:

```lua
M.config = {
  language_packs = {
    csharp = { debugger = "sharpdbg" }, -- default: "netcoredbg"
  },
}
```

Mason then installs its `sharpdbg` package instead of netcoredbg (a .NET tool: `dotnet` must be on PATH) and CodeArt registers it as the `coreclr` adapter, run as `sharpdbg --interpreter=vscode`. Everything above works the same: **SharpDbg: Launch** on `<F5>` (same steps; it appears when netcoredbg's own configuration is not installed), `.vscode/launch.json` files with `"type": "coreclr"` (or `"dotnet"`), `<leader>Td` for a single test (neotest-vstest attaches the debugger to the test host), and `:Dotnet debug` with `easy_dotnet`, whose `debugger.engine` CodeArt sets to `"sharpdbg"` (easy-dotnet bundles its own copy; a `config.easy_dotnet.debugger` of yours wins, and `debugger.bin_path` would override the engine). **On macOS** `:Dotnet debug` keeps easy-dotnet's bundled netcoredbg (an arm64 build): the sharpdbg easy-dotnet bundles stops with "Attach to process … failed: Value does not fall within the expected range" there. `<F5>`, launch.json and `<leader>Td` still use sharpdbg.

Three things to know:

- **Mason lags NuGet.** Mason's package was at 0.1.13 when this was written; NuGet had 0.1.22. Install a newer one with `:MasonInstall sharpdbg@0.1.22` (or whichever version you want); CodeArt uses what is installed. Debugging a test with `<leader>Td` needs 0.1.22 or later: 0.1.13 attaches to the test host but never stops or finishes, and `:checkhealth codeart` warns about it.
- **Versions 0.1.18 and later need the .NET 11 runtime** (earlier ones run on older runtimes). `:checkhealth codeart` shows the installed version and warns when it needs .NET 11 and none is installed.
- **No hot reload yet:** SharpDbg has no Edit and Continue. `dotnet watch` (`<leader>R`) still reloads ASP.NET and Blazor apps when you run them without the debugger.

## Your own launch configurations

Add them in `config.other_configs` (it runs after everything else loads), or in a `.vscode/launch.json` in your project (read when you start a session; see [launch.json](#launch-json)). Configurations you set for a filetype are kept; packs never replace them.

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
| `disable_plugins.nvim_dap_ui` | `false` | `true` turns off the debug UI (nvim-dap-ui, or nvim-dap-view with `config.debug.ui = "dap-view"`) |
| `disable_plugins.mason_nvim_dap` | `false` | `true` leaves all adapter setup to the packs |
| `config.debug.launch_json` | `true` | Read `.vscode/launch.json` from the working directory or the nearest folder above the file, with VS Code `type` names mapped to CodeArt's adapters. `false` leaves it to nvim-dap (working directory only) |
| `config.debug.filter_launch_json` | `true` | Offer only the launch.json configurations for the file's language (all of them when none match) |
| `config.debug.persistent_breakpoints` | `true` | Save breakpoints per file and bring them back when the file opens |
| `config.debug.auto_open_ui` | `true` | Open the debug UI when a session starts |
| `config.debug.ui` | `"dap-ui"` | `"dap-ui"` (nvim-dap-ui) or `"dap-view"` (nvim-dap-view, 2.14 and later); see [Choosing the UI](#choosing-the-ui) |
| `config.dapui` | | Options merged into `require("dapui").setup()` (the layout, for example) |
| `config.dapview` | | Options merged into `require("dap-view").setup()` when `config.debug.ui = "dap-view"` |
| `config.mason_dap_config` | | Options merged into `require("mason-nvim-dap").setup()` |

## Troubleshooting

- **"Debug adapter didn't respond"**: the adapter is not installed or could not start. Run `:CodeArtLanguages` to see what is missing, and `:lua require("dap").set_log_level("TRACE")` then check `:DapShowLog`.
- **No configuration for the filetype**: the pack for that language is not in `languages`, or another plugin set an empty list.
- **macOS asks for permission, or codelldb hangs at launch**: allow Terminal (or your terminal app) under System Settings → Privacy & Security → Developer Tools, or run `sudo DevToolsSecurity -enable` once.
