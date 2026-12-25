# Language packs

A language pack turns on everything a language needs in one line: language servers, a formatter, a linter, treesitter parsers, a debugger and a test adapter. CodeArt installs the tools with [Mason](https://github.com/mason-org/mason.nvim) in the background, so you can clone, pick your languages and start coding.

```lua
-- user/settings.lua (:CodeArtConfig opens it)
local M = {}

M.languages = { "python", "web", "lua" }

return M
```

Restart Neovim. Missing tools and parsers install in the background a moment after startup, and a notification tells you when they are done. Open `:Mason` to watch the progress.

- **Default:** `{ "lua" }`. lua-language-server and stylua are self-contained programs, so the default pack works without Node.js or Python. Every CodeArt user edits Lua, if only this config.
- Setting `languages` replaces the default list. Add `"lua"` to your list if you want to keep it.
- `languages = {}` turns every pack off. CodeArt then behaves like 2.3: nothing is installed for you, and formatters and linters are opt-in.
- Unknown names get one warning after startup, with a suggestion for typos (`"pyhton"` → `"python"`). Other names for a pack also work: `"c"`, `"typescript"`, `"sh"`, `"yml"` and so on (see [Aliases](#aliases)).

## Built-in packs

| Pack | Language servers | Formatter | Linter | Debugger | Needs on PATH |
|------|------------------|-----------|--------|----------|---------------|
| `lua` | lua_ls, or emmylua_ls by setting ([Lua](#lua)) | stylua ¹ | the server | local-lua-debugger | Node.js and luajit (or lua 5.1–5.4) for debugging |
| `python` | basedpyright, ruff | ruff format | ruff (server) | debugpy | Python |
| `web` | vtsls, html, cssls, jsonls, eslint | prettier ² | eslint (server) | js-debug (Node.js and Chrome) | Node.js / npm |
| `go` | gopls | goimports, gofumpt | gopls | delve | Go |
| `rust` | rust_analyzer (started by rustaceanvim ⁵) | rustfmt ³ | rust-analyzer (cargo check) | codelldb | cargo (rustup) |
| `cpp` | clangd, neocmakelsp | clang-format ⁴ | clangd (clang-tidy) | codelldb | Python for clang-format |
| `java` | jdtls (with [nvim-jdtls and Lombok](#java)), spring-boot ([`spring`](#java)) | jdtls | jdtls | java-debug (through jdtls) | Java 25+ (current jdtls), Python for the jdtls launcher |
| `bash` | bashls | shfmt | shellcheck (through bashls) | bash-debug-adapter | Node.js / npm |
| `markdown` | marksman | – | markdownlint-cli2 | – | Node.js / npm for the linter |
| `yaml` | yamlls, helm_ls ([Helm charts](#helm)) | yamlls | yamlls (schemas) | – | Node.js / npm; helm for the chart tasks |
| `toml` | taplo | taplo | taplo | – | – |
| `docker` | dockerls, docker_compose_language_service | – | hadolint | – | Node.js / npm |
| `csharp` | roslyn_ls (roslyn.nvim with [`razor`](#csharp)), lemminx ([`xaml`](#csharp)) | csharpier | roslyn_ls (analyzers) | netcoredbg ([or sharpdbg](debugging.md#sharpdbg)) | .NET SDK (dotnet); Node.js / npm for Razor markup |
| `swift` | sourcekit ([sourcekit-lsp, from the toolchain](#swift)) | swift format (Swift 6+) | sourcekit (the compiler) | lldb-dap from the toolchain, else codelldb | Swift: Xcode or the Command Line Tools on macOS, [swift.org](https://www.swift.org/install/) elsewhere (nothing but codelldb comes from Mason) |
| `sql` | sqls, sqruff | sqruff ⁶ | sqruff (server) | – | Go for sqls |
| `php` | phpactor | pint or php-cs-fixer ⁷ | phpactor | php-debug-adapter (Xdebug) | PHP; Node.js for the debugger |
| `zig` | zls | zig fmt | zls | codelldb | Zig (zls must match its version) |
| `ruby` | ruby_lsp | ruby_lsp (the project's RuboCop or Standard) | ruby_lsp (RuboCop) | rdbg (debug gem) | Ruby (with its headers) |
| `kotlin` | kotlin_lsp (JetBrains) | kotlin_lsp | kotlin_lsp | kotlin-debug-adapter | Java 17+ (a JDK) |
| `terraform` | terraformls, tflint | terraform fmt (or tofu fmt) | tflint (server) | – | terraform or tofu for formatting and the tasks |
| `powershell` | powershell_es (PowerShell Editor Services) | powershell_es | PSScriptAnalyzer (through powershell_es) | PowerShell Editor Services | PowerShell 7 (`pwsh`); Windows PowerShell 5.1 works too |
| `vue` | vue_ls, vtsls (with the Vue TypeScript plugin) | prettier | eslint (with the `web` pack) | js-debug (with the `web` pack) | Node.js / npm |
| `dart` | dartls (from the SDK) | dart format | dartls | the SDK's debug adapter | The Dart or Flutter SDK (nothing comes from Mason) |
| `tex` | texlab, tinymist (Typst) | latexindent (through texlab), typstyle (through tinymist) | chktex (through texlab), tinymist | – | latexmk (TeX Live, MacTeX, MiKTeX) or Tectonic for LaTeX; nothing extra for Typst |
| `nix` | nil_ls ⁸ | nixfmt ⁸ | nil_ls | – | Nix |
| `elixir` | elixirls (ElixirLS) | mix format | elixirls (compiler, Dialyzer) | ElixirLS's debug adapter | Elixir (and Erlang/OTP) |
| `erlang` | elp ([ELP](#erlang)), or erlangls (Erlang LS) by setting | erlfmt when installed, else Erlang LS | the server (compiler; eqwalizer with ELP) | – | Erlang/OTP (`erl`); rebar3 for projects, and for Mason to build Erlang LS |
| `r` | r_language_server (the R languageserver) | air ⁹, else styler (through the server) | lintr (through the server) | – | R (Mason builds the languageserver with it); make and a C compiler for [R.nvim](#r)'s console |
| `clojure` | clojure_lsp ([clojure-lsp](#clojure)) | cljfmt (through clojure-lsp) | clj-kondo (through clojure-lsp) | – | The Clojure CLI or Leiningen (and a JDK) for the REPL and the tasks |

1. Only in projects with a `stylua.toml` or `.stylua.toml`. Elsewhere the language server (lua_ls or emmylua_ls) formats, so files outside your projects keep their style.
2. A project's own prettier in `node_modules` wins over Mason's.
3. rustfmt comes with rustup, not Mason.
4. Only in projects with a `.clang-format` file. Elsewhere clangd formats.
5. [rustaceanvim](https://github.com/mrcjkb/rustaceanvim) starts rust-analyzer (Mason's when it is installed) and adds `:RustLsp` (runnables, debuggables, testables, expand macro, explain error, ...). Its options go in `config.rustaceanvim`; settings for rust_analyzer in `config.lsp` do not apply to it (see [rustaceanvim](#rust-and-rustaceanvim)).
6. Only in projects with a `.sqruff` file (it sets the dialect and rules). sqls connects to the databases in its `config.yml` (see [sqls](https://github.com/sqls-server/sqls#configuration)); `:DBUI` (vim-dadbod-ui) browses a database and runs queries.
7. Laravel Pint in projects with `pint.json` or `vendor/bin/pint`, php-cs-fixer in projects with `.php-cs-fixer.php` or `.php-cs-fixer.dist.php`. Elsewhere phpactor formats.
8. nil and nixfmt come from Nix, not Mason (Mason builds nil with cargo, which needs Nix too, and has nixfmt for Linux x64 only): `nix profile install nixpkgs#nil nixpkgs#nixfmt`. They are used from PATH; `:CodeArtLanguages install` installs nothing for this pack.
9. Only in projects with an `air.toml` or `.air.toml`. Elsewhere the R languageserver formats with styler (the tidyverse style).

These packs also bring a test adapter for [neotest](testing.md): `lua` (neotest-plenary), `python` (neotest-python), `go` (neotest-golang), `web` (neotest-jest and neotest-vitest), `rust` (rustaceanvim), `cpp` (neotest-ctest), `java` (neotest-java), `kotlin` (neotest-kotlin), `csharp` (neotest-vstest), `php` (neotest-phpunit), `ruby` (neotest-rspec), `dart` (neotest-dart), `elixir` (neotest-elixir). See [Testing](testing.md#per-language).

In the `web` pack, jsonls validates and completes JSON files against the [SchemaStore](https://www.schemastore.org/) catalog (`package.json`, `tsconfig.json`, `.eslintrc.json`, ...) through [SchemaStore.nvim](https://github.com/b0o/SchemaStore.nvim); jsonls downloads a schema the first time a file needs it. Your own `json.schemas` in `config.lsp.jsonls` replace the catalog. `disable_plugins.schemastore = true` turns SchemaStore off.

Every pack also installs the treesitter parsers for its languages (for example `python` and `toml` for the Python pack). Neovim already ships the `lua`, `markdown`, `vim`, `vimdoc`, `query` and `c` parsers, so those are never downloaded.

When a program in the last column is missing, its tools are skipped with one notice that names the program. Install it and run `:CodeArtLanguages install`.

Mason's netcoredbg download for macOS has been broken upstream at times; if it fails, install netcoredbg from your package manager and it is picked up from PATH.

### Aliases

| You write | Pack |
|-----------|------|
| `c`, `c++`, `cxx`, `objc` | `cpp` |
| `c#`, `cs`, `dotnet` | `csharp` |
| `dockerfile`, `compose` | `docker` |
| `golang` | `go` |
| `md` | `markdown` |
| `py`, `python3` | `python` |
| `luajit` | `lua` |
| `rs` | `rust` |
| `sh`, `shell`, `zsh` | `bash` |
| `javascript`, `js`, `typescript`, `ts`, `html`, `css`, `json`, `node` | `web` |
| `yml` | `yaml` |
| `postgresql`, `postgres`, `mysql`, `sqlite` | `sql` |
| `rb`, `rails` | `ruby` |
| `kt` | `kotlin` |
| `tf`, `opentofu`, `tofu`, `hcl` | `terraform` |
| `pwsh`, `ps1` | `powershell` |
| `vuejs` | `vue` |
| `flutter` | `dart` |
| `latex`, `typst`, `bibtex` | `tex` |
| `nixos` | `nix` |
| `ex`, `exs`, `phoenix`, `heex` | `elixir` |
| `erl`, `otp`, `rebar`, `rebar3` | `erlang` |
| `swiftui` | `swift` |
| `rlang`, `rstats`, `rmd`, `rmarkdown` | `r` |
| `clj`, `cljs`, `clojurescript`, `edn`, `bb`, `babashka`, `lisp`, `commonlisp`, `fennel`, `fnl` | `clojure` |

## :CodeArtLanguages

`:CodeArtLanguages` lists the active packs and, for each one, which tools (✓ installed, ✗ missing, – needs a program that is not on PATH) and parsers are installed. `:CodeArtLanguages install` installs whatever is missing right away. `:checkhealth codeart` has a "Language packs" section with the same information.

To install only when you ask for it, turn the background install off:

```lua
M.config = {
  language_packs = {
    auto_install = false,
  },
}
```

The background install only runs when Neovim has a UI. Headless and scripted runs (`nvim --headless`, CI) never install anything.

### Pack options

Some packs have options. They go in `config.language_packs`, in a table named after the pack:

```lua
M.config = {
  language_packs = {
    web = { chrome_url = "http://localhost:3000" },
  },
}
```

| Option | Default | What it does |
|--------|---------|--------------|
| `lua.lsp` | `"lua_ls"` | `"emmylua_ls"`: [EmmyLuaLs](#lua) instead of lua-language-server |
| `web.chrome_url` | `"http://localhost:5173"` | The page **Launch Chrome against localhost** opens (see [Debugging](debugging.md#front-ends-in-chrome)) |
| `csharp.razor` | `false` | Razor and Blazor (`.razor`, `.cshtml`) through roslyn.nvim (see [C# and .NET](#csharp)) |
| `csharp.easy_dotnet` | `false` | easy-dotnet.nvim and its `:Dotnet` command (see [C# and .NET](#csharp)) |
| `cpp.cmake` | `true` | cmake-tools.nvim in CMake projects: presets, targets, `<leader>m` (see [C, C++ and CMake](#cpp)) |
| `csharp.debugger` | `"netcoredbg"` | `"sharpdbg"` debugs .NET with [SharpDbg](https://github.com/MattParkerDev/sharpdbg) instead of netcoredbg (see [.NET debugging](debugging.md#net)) |
| `csharp.xaml` | `false` | `.xaml` / `.axaml` files as XML, with the xml parser and lemminx (see [C# and .NET](#csharp)) |
| `csharp.netcoredbg_arm64` | `true` | Apple silicon: Samsung's arm64 netcoredbg instead of Mason's Intel build (see [.NET debugging](debugging.md#net)) |
| `python.extra_roots` | `{}` | More project folders for basedpyright: imports, go to definition and symbol search across several projects (see [Python](#python)) |
| `java.spring` | `false` | Spring Boot: the Spring Boot language server (`application.yml` / `.properties` completion and validation, beans, endpoints) through spring-boot.nvim (see [Java](#java)) |
| `java.lsp` | `"jdtls"` | `"intellij"`: JetBrains' [intellij-lsp.nvim](#intellij-lsp) instead of jdtls |
| `java.intellij_accept_eula` | `false` | `true` accepts the intellij-server bundle's EULA for intellij-lsp.nvim, after you read it (see [IntelliJ LSP](#intellij-lsp)) |
| `kotlin.lsp` | `"kotlin_lsp"` | `"intellij"`: JetBrains' [intellij-lsp.nvim](#intellij-lsp) instead of kotlin_lsp |
| `kotlin.intellij_accept_eula` | `false` | As `java.intellij_accept_eula` |
| `r.r_nvim` | `true` | R.nvim, the R console (see [R](#r)) |
| `erlang.server` | `"elp"` | The Erlang language server: `"elp"` or `"erlangls"` (see [Erlang](#erlang)) |
| `clojure.conjure` | `true` | Conjure, the REPL client for the Lisps (see [Clojure and Lisps](#clojure)) |
| `clojure.paredit` | `true` | nvim-paredit, structural editing for the Lisps (see [Clojure and Lisps](#clojure)) |

A misspelled option is reported after startup and in `:checkhealth codeart`, like any other setting.

### C, C++ and CMake {#cpp}

The `cpp` pack runs clangd for C, C++, Objective-C and CUDA, codelldb for debugging, and clang-format in projects with a `.clang-format` file (clangd formats the rest). `CMakeLists.txt` and `*.cmake` files get [neocmakelsp](https://github.com/neocmakelsp/neocmakelsp) (completion, go to definition, diagnostics) and the tree-sitter `cmake` parser.

**CMake projects.** When the working directory has a `CMakeLists.txt` and `cmake` is on PATH, opening a C, C++ or CMake file loads [cmake-tools.nvim](https://github.com/Civitasv/cmake-tools.nvim) and adds these keys in those buffers:

| Keys | Action |
|------|--------|
| `<leader>mg` | Configure (generate) |
| `<leader>mb` | Build the build target |
| `<leader>mr` | Run the launch target (in a terminal) |
| `<leader>md` | Debug the launch target (codelldb) |
| `<leader>mt` / `<leader>ml` | Pick the build target / the launch target |
| `<leader>mp` / `<leader>mP` | Pick the configure preset / the build preset |
| `<leader>my` | Pick the build type (Debug, Release, ...) |
| `<leader>mk` | Pick a kit (compiler) |
| `<leader>mT` | Run tests (CTest) |
| `<leader>mc` | Clean |
| `<leader>ms` | Launch target settings (arguments, environment) |
| `<leader>mx` | Stop the build |

- **Presets:** with a `CMakePresets.json` or `CMakeUserPresets.json`, configure and build use the presets you pick (`<leader>mp`, `<leader>mP`), and the preset's `binaryDir` is the build folder. Without presets the build folder is `build/`, the same one the `cmake build` task in `<leader>R` uses, so both see the same build.
- **Builds** run as overseer tasks, so their output is in the task list (`<leader>Rl`). Programs run in a terminal, where they can read input.
- **Debugging** (`<leader>md`, `:CMakeDebug`) builds the launch target and starts it under codelldb with its arguments and environment; breakpoints and the DAP UI work as in [Debugging](debugging.md).
- **clangd** gets the build's `compile_commands.json` through a link that cmake-tools puts in the project folder (add `compile_commands.json` to your `.gitignore`).
- Every `:CMake...` command (`:CMakeQuickRun`, `:CMakeSelectCwd`, ...) also works outside these buffers and loads the plugin. When the top `CMakeLists.txt` is not in the working directory, `:CMakeSelectCwd` points cmake-tools at it.

cmake-tools.nvim's options go in `config.cmake_tools`; `language_packs.cpp.cmake = false` turns it off (the `cmake` tasks in `<leader>R` stay).

**Projects without CMake** {#compile-commands}. clangd needs to know how each file is compiled (include paths, defines, the language standard), and reads it from a `compile_commands.json` in the project folder (or a `build/` folder under it). CMake writes one; for Make, Autotools, Ninja files or build scripts, run **`:CodeArtCompileCommands`**: it asks for the build command (`make` by default; `:CodeArtCompileCommands make -j8` skips the question), runs it in the project folder (the nearest `Makefile`, `GNUmakefile`, `build.ninja`, `configure` or `meson.build` above the current file) under [Bear](https://github.com/rizsotto/Bear) or [compiledb](https://github.com/nickdiego/compiledb), whichever is installed, says how many files it recorded, and restarts clangd so it uses them.

- Install one of them: `brew install bear` / `sudo apt install bear` (Linux and macOS), or `pip install compiledb` (`pipx install compiledb`; any OS, Make only). `:checkhealth codeart` says which one it found.
- Only files that are actually compiled are recorded, so run a full build: `make -B` (or `make clean` first) when the project is already built.
- compiledb runs `make` itself; any other build command is piped into it, so it must print the compiler command lines (`ninja -v`, `make V=1`).
- Add `compile_commands.json` to your `.gitignore`; run the command again when you add files or change flags.

**Visual Studio solutions (`.sln`, `.vcxproj`).** Bear and compiledb cannot read MSBuild, and clangd does not read `.vcxproj` files. Ways to give clangd a database:

- If the solution is generated by CMake, configure it with CMake directly (`cmake -S . -B build -G Ninja -DCMAKE_EXPORT_COMPILE_COMMANDS=ON`, or the `cmake build` task) and the CMake section above applies.
- In Visual Studio, the [Clang Power Tools](https://clangpowertools.com/) extension has **Export Compilation Database**, which writes `compile_commands.json` for the solution.
- From the command line, the [MsBuildCompileCommandsJson](https://github.com/0xabu/MsBuildCompileCommandsJson) logger (build it once with `dotnet build`) writes it during a full build: `msbuild MyApp.sln /t:Rebuild /logger:path\to\CompileCommandsJson.dll`.
- For a small project, a `compile_flags.txt` next to the sources (one flag per line, for example `-std=c++20`, `-Iinclude`, `-DUNICODE`) is enough: clangd uses the same flags for every file. With MSVC headers and flags, add `--driver-mode=cl` as the first line so clangd reads `/I`, `/D` and `/std:c++20` the way `cl.exe` does.

Start Neovim from the "x64 Native Tools Command Prompt" (or run `vcvarsall.bat x64` first) so clangd finds the MSVC and Windows SDK headers.

### C# and .NET {#csharp}

The `csharp` pack starts roslyn_ls (Mason's `roslyn-language-server`, the server behind VS Code's C# extension), formats with CSharpier and debugs with netcoredbg (see [Debugging](debugging.md#net); `debugger = "sharpdbg"` [switches to SharpDbg](debugging.md#sharpdbg)). `.razor` and `.cshtml` files are highlighted by the treesitter `razor` parser either way. Two options add more:

```lua
M.config = {
  language_packs = {
    csharp = { razor = true, easy_dotnet = true },
  },
}
```

**`razor = true`: Razor and Blazor.** [roslyn.nvim](https://github.com/seblyng/roslyn.nvim) then starts Roslyn instead of CodeArt, for `.cs`, `.razor` and `.cshtml` files ("cohosting": one server for C# and Razor). It sends the HTML parts of Razor files to the html server (Mason's `html-lsp`, installed with the pack; it needs npm), so markup gets completion and hover too. Other things it adds: `:Roslyn target` picks the solution when a folder has several, and source-generated files open. Its options go in `config.roslyn`.

Razor needs a Roslyn server from 5.12.0-1.26453.19 on. When the server CodeArt starts is older (Mason's `roslyn-language-server`; `:Mason` shows the version), the first `.razor` or `.cshtml` file you open in a session shows a red error that says so and gives the fix (once per session, nothing at startup; C# files are not affected). Run **`:CodeArtRazorSetup`**: it installs the current build as a .NET tool in the background (or updates it, when it is installed already), shows its progress and the result, and checks the new version against the minimum. CodeArt then uses that server instead of Mason's; restart Neovim to start it. The command is there when `csharp.razor` is on and needs the .NET SDK (`dotnet`). It runs:

```sh
dotnet tool install -g roslyn-language-server --prerelease --source https://pkgs.dev.azure.com/azure-public/vside/_packaging/vs-impl/nuget/v3/index.json
```

(`dotnet tool update -g ...` with the same arguments updates it; run it yourself if you prefer.) C# files work with Mason's server either way.

**`easy_dotnet = true`: [easy-dotnet.nvim](https://github.com/GustavEikaas/easy-dotnet.nvim).** Adds `:Dotnet` for the things an IDE's solution explorer does: `:Dotnet run`, `watch`, `build`, `test` and `debug` with a project and launch profile picker, `:Dotnet add package` (NuGet search), `:Dotnet outdated`, `:Dotnet new` (projects and files from templates), `:Dotnet secrets`, solution and project references, and `.csproj` package completion. It needs its server, a .NET tool: `dotnet tool install -g EasyDotnet` (easy-dotnet installs it itself the first time it loads, if it is missing). It loads only when `dotnet` is on PATH. When `DOTNET_ROOT` is unset, CodeArt sets it from `dotnet --list-sdks` so easy-dotnet's server can find the SDK behind a mise or asdf shim (otherwise the server reports that no .NET SDK was found).

**`xaml = true`: XAML files.** `.xaml` (WPF, WinUI, .NET MAUI) and `.axaml` (Avalonia) files open as XML, with the tree-sitter `xml` parser and [lemminx](https://github.com/eclipse-lemminx/lemminx), Red Hat's XML language server (Mason's `lemminx`, a native program): mismatched or unclosed tags are reported as you type, tags complete and close, and the file formats. Neither knows XAML itself (controls, properties, bindings): there is no XAML language server Mason can install. lemminx also attaches to other XML files, such as `.csproj` and `Directory.Build.props`.

**Extra Roslyn analyzers** {#csharp-analyzers}. Roslyn runs the analyzers your projects reference, the same ones `dotnet build` runs, so there is nothing to set in CodeArt. Add the package to a project:

```sh
dotnet add package Roslynator.Analyzers   # or StyleCop.Analyzers, SonarAnalyzer.CSharp, Meziantou.Analyzer, ...
```

or to every project under a folder at once, in a `Directory.Build.props` next to the solution:

```xml
<Project>
  <ItemGroup>
    <PackageReference Include="Roslynator.Analyzers" Version="4.15.0" PrivateAssets="all" />
  </ItemGroup>
</Project>
```

A local analyzer DLL goes in the same place as `<Analyzer Include="path/to/MyAnalyzers.dll" />`. Set rule severities in `.editorconfig` (`dotnet_diagnostic.RCS1102.severity = warning`; `none` silences one). Then run `dotnet restore` (or `dotnet build`) and restart the server (`:lsp restart roslyn_ls`, or restart Neovim): the analyzers' diagnostics show up next to Roslyn's own. Roslyn loads projects through a solution, so keep a `.sln` or `.slnx` in the folder you open (`dotnet new sln`, then `dotnet sln add <project>.csproj`); a folder with only a `.csproj` is opened as loose files, without the project's analyzers. Diagnostics are reported for open files; for the whole solution add `config.lsp` settings for `roslyn_ls`: `["csharp|background_analysis"] = { dotnet_analyzer_diagnostics_scope = "fullSolution" }`.

CodeArt keeps its own language server (easy-dotnet's Roslyn is off, so diagnostics are not reported twice) and its neotest adapter (`<leader>T`); easy-dotnet's test runner is on `:Dotnet testrunner`. Its options go in `config.easy_dotnet`; to let easy-dotnet run Roslyn instead, set `config.easy_dotnet = { lsp = { enabled = true } }` and turn CodeArt's off with `vim.lsp.enable("roslyn_ls", false)` in `config.lsp` (without `razor`).

### Java {#java}

The `java` pack starts jdtls with [nvim-jdtls](https://github.com/mfussenegger/nvim-jdtls) on the client side, so jdtls' code generation and refactors work as in VS Code. In a Java file:

| Keys | What they do |
|------|--------------|
| `<leader>ljo` | Organize imports (asks when a name could come from several packages) |
| `<leader>ljg` | Generate: getters and setters, constructors, `toString()`, `hashCode()` and `equals()`, override or implement methods, add missing imports |
| `<leader>ljr` | Refactor menu (the code actions jdtls offers on the cursor: inline, convert, move, ...) |
| `<leader>ljv` | Extract variable (normal mode: the expression on the cursor; visual mode: the selection) |
| `<leader>ljV` | Extract variable and replace all occurrences |
| `<leader>ljc` | Extract constant |
| `<leader>ljm` | Extract method (select the lines first) |
| `<leader>ljs` | Go to the super implementation of the method |

The same actions are in the code action menu (`<leader>la`). Some ask first, for example which fields go into `toString()` or which `List` to import.

**Lombok:** Mason's jdtls package comes with `lombok.jar`, and CodeArt starts jdtls with it as a `-javaagent`, so `@Getter`, `@Builder`, `@Data` and the rest are understood: no false "method undefined" errors, and completion knows the generated methods. Your project still needs Lombok as a dependency (`provided` in Maven, `compileOnly` and `annotationProcessor` in Gradle). Extra JVM options for jdtls go in `$JDTLS_JVM_ARGS`, as with nvim-lspconfig.

jdtls needs Java 25 or newer to run (your projects can target older Java versions). Mason's own jdtls package currently points at a download that does not exist (a 404, or `wget` exit 8), so CodeArt's Mason registry (`lua/codeart/mason_registry/jdtls.lua`) supplies the 1.64.0 release from Eclipse's milestones folder; it goes away once mason-org's package works again.

**Spring Boot (`java.spring = true`).** Off by default. Turn it on with:

```lua
M.config = {
  language_packs = {
    java = { spring = true },
  },
}
```

CodeArt then installs Mason's `vscode-spring-boot-tools` (the Spring Boot language server from VS Code's Spring Boot Tools) and loads [spring-boot.nvim](https://github.com/JavaHello/spring-boot.nvim), which starts it in Spring Boot projects (a `spring-boot` dependency or plugin in `pom.xml` or `build.gradle(.kts)`):

- **`application.yml` / `application.properties`:** completion of property keys and values (`server.port`, `spring.datasource.url`, your own `@ConfigurationProperties`), hover docs, validation (unknown keys, wrong types) and go to the Java code behind a property.
- **Java files:** Spring symbols in the workspace symbol search (`:lua vim.lsp.buf.workspace_symbol()`, `:Telescope lsp_dynamic_workspace_symbols`): `@/` lists the request mappings (`@/hello -- GET`), `@+` the beans, `@` the annotations. `:SpringBoot` asks which list you want and opens it in the picker (`:SpringBoot Beans`, `:SpringBoot RequestMappings`).
- **jdtls** starts with the tools' extension jars as bundles, so the Spring server gets the project's class path from jdtls (open a `.java` file of the project once so jdtls imports it).
- **`<leader>R`** offers `mvn spring-boot:run` / `gradle bootRun` and `mvn spring-boot:test-run` / `gradle bootTestRun` (the app with the test class path, for Testcontainers) in Spring Boot projects, next to the usual Maven and Gradle tasks. `mvn test` / `gradle test` and neotest run the tests.

spring-boot.nvim's options go in `config.spring_boot` (for example `ls_path` for a server outside Mason, `log_file`, or `project_filter` to start it in other projects too). `:checkhealth codeart` says whether the server is installed. The server needs Java 21 or newer, which jdtls' Java 25 covers.

### IntelliJ LSP for Java and Kotlin {#intellij-lsp}

JetBrains' [intellij-lsp.nvim](https://github.com/JetBrains/intellij-lsp.nvim) is a Neovim client for JetBrains' `intellij-server` bundle: one language server for Java and Kotlin with indexing, navigation, diagnostics, completion, quick fixes and refactorings, type and call hierarchy, formatting, run/debug and git. JetBrains marks it **pre-alpha**: options, commands and keys can change between releases. It needs Neovim 0.11 or newer and about 2 GB of free memory for the server. The plugin downloads the bundle for your platform on first start (`curl`, and `tar` or `unzip`). The bundle is a separate JetBrains product: every build starts with a free 30-day trial, and after that it needs an IntelliJ IDEA Ultimate subscription.

It is **off by default**. Pick it per pack:

```lua
M.config = {
  language_packs = {
    java = { lsp = "intellij" },   -- instead of jdtls
    kotlin = { lsp = "intellij" }, -- instead of kotlin_lsp
    -- After reading the bundle's EULA.txt, if you accept it:
    -- java = { lsp = "intellij", intellij_accept_eula = true },
  },
}
```

Then restart Neovim and run `:Lazy install`.

- **Only the server you picked runs.** With `java.lsp = "intellij"`, jdtls is not installed, not started (also not by mason-lspconfig when it is installed already) and nvim-jdtls is not loaded, so the `<leader>lj` maps are not there. With `kotlin.lsp = "intellij"`, kotlin_lsp and kotlin-debug-adapter are not installed. A pack that keeps its default keeps its own server: the plugin only serves the filetypes of the packs that picked it.
- **The EULA.** Before its first server starts, the plugin asks for your region, shows the bundle's EULA (`a` accepts) and asks whether to send usage statistics. CodeArt never accepts the EULA for you. If you read `EULA.txt` in the downloaded bundle and accept it, `intellij_accept_eula = true` in the pack that uses the plugin passes `accept_eula = true` to the plugin, so it does not ask. Without a UI (`--headless`) the plugin starts no server until the EULA is accepted. `:IntellijLspLicense setup` asks again.
- **Run and debug** go through the plugin, which registers its own nvim-dap adapter (`intellij_jvm`): the Run / Debug lenses on main classes and on JUnit or TestNG tests, `:IntellijLspRun`, `:IntellijLspTest` and `:IntellijLspTestDebug`. CodeArt's debug keys (`<leader>d...`, `<F5>` to continue) work on its sessions. For Java, jdtls' debug adapter is not set up while the plugin is the server.
- **Keys.** The plugin's own `<leader>` maps are buffer-local and would hide CodeArt's `<leader>b` (Buffer), `<leader>d` (Debugging) and `<leader>t` (Terminal) groups in Java and Kotlin files, so CodeArt turns them off (`keymaps = false`). Its commands work instead: `:IntellijLspTypeHierarchy`, `:IntellijLspCallHierarchy`, `:IntellijLspSymbols`, `:IntellijLspReferences`, `:IntellijLspFormat` and the others. `keymaps = true` or `{ prefix = "<localleader>" }` in `config.intellij_lsp` turns them back on.
- **Colorscheme.** CodeArt sets `colorscheme = false`, so the plugin does not apply its islands-dark scheme.
- **Options** for the plugin (`server_path` for your own bundle, `default_sdk`, `region`, `data_sharing`, ...) go in `config.intellij_lsp`; they are merged over CodeArt's. `filetypes` and `accept_eula` there are ignored: the packs that picked the plugin decide the filetypes, and only `intellij_accept_eula` accepts the EULA.
- **Spring Boot** (`java.spring`) works through jdtls and spring-boot.nvim, so it stays off while `java.lsp = "intellij"`.
- `:checkhealth codeart` says which packs use the plugin, whether it is installed and whether the EULA opt-in is set. `:checkhealth intellij-lsp` shows the server, its license and the consent it started with.

### Python: several projects at once {#python}

Coming from a VS Code multi-root workspace, or working on an app and the library it imports side by side? Start Neovim in one of them and list the others in `extra_roots`:

```lua
M.config = {
  language_packs = {
    python = { extra_roots = { "../shared-lib", "~/work/api" } },
  },
}
```

Paths are absolute, start with `~`, or are relative to the folder Neovim starts in; folders that do not exist are left out. basedpyright then gets them as `extraPaths` (so `import shared_lib` resolves to the source, not to a missing package) and as extra workspace folders, so it indexes them: go to definition (`gd`), references, hover and the workspace symbol search (`:lua vim.lsp.buf.workspace_symbol()`) reach across all the projects, and an import from another root is no longer reported as unresolved. A project installed in your virtual environment with `pip install -e` / `uv pip install -e` works without this; `extra_roots` is for folders that are not installed.

**Searching every root.** `<leader>fw` and `<leader>ff` search the working directory. For a search across all the roots, add keys in `user/keymaps.lua`; `require("codeart.languages.util").python_roots(true)` returns the working directory followed by the `extra_roots`:

```lua
local roots = function()
  return require("codeart.languages.util").python_roots(true)
end
-- Telescope (the default picker)
vim.keymap.set("n", "<leader>fW", function()
  require("telescope.builtin").live_grep({ search_dirs = roots() })
end, { desc = "Grep in every project root" })
vim.keymap.set("n", "<leader>fF", function()
  require("telescope.builtin").find_files({ search_dirs = roots() })
end, { desc = "Find files in every project root" })
-- With config.picker = "snacks":
--   Snacks.picker.grep({ dirs = roots() }) and Snacks.picker.files({ dirs = roots() })
```

For a one-off, `:lua vim.lsp.buf.add_workspace_folder("~/other-project")` adds a folder to the servers of the current buffer until you quit (`:lua vim.lsp.buf.list_workspace_folders()` shows them). Your own `basedpyright` settings in `config.lsp` still win over `extra_roots`.

### Swift {#swift}

The `swift` pack uses the tools of your Swift toolchain, so install Swift first: Xcode or the Command Line Tools (`xcode-select --install`) on macOS, [swift.org](https://www.swift.org/install/) (swiftly) on Linux and Windows. sourcekit-lsp is used from PATH (through `xcrun` when only Xcode has it) and only for Swift files; C, C++ and Objective-C stay with clangd from the `cpp` pack. Formatting is `swift format`, part of the toolchain since Swift 6 (for an older Swift, set `swift = { "swift_format" }` in `config.conform.formatters_by_ft` and install swift-format). Debugging uses the toolchain's `lldb-dap`, which knows Swift types best; when the toolchain has none, codelldb from Mason.

sourcekit-lsp works best in a Swift package (`Package.swift`): run `swift build` once so it can index the package and its dependencies. For an Xcode project (`.xcodeproj`), install [xcode-build-server](https://github.com/SolaWing/xcode-build-server) and run `xcode-build-server config` in the project, which writes the `buildServer.json` sourcekit-lsp reads. `<leader>R` offers `swift build`, `swift run` and `swift test` in a package, and `swift <file>` for a script.

### R {#r}

The `r` pack needs R on PATH ([CRAN](https://cran.r-project.org/), `brew install r`, `sudo apt install r-base r-base-dev`). Mason installs the [R languageserver](https://github.com/REditorSupport/languageserver) with your R, so completion, hover, go to definition, lintr diagnostics and styler formatting work in `.R`, `.Rmd` and Quarto files. In a project with an `air.toml` (or `.air.toml`), [air](https://github.com/posit-dev/air), Posit's fast formatter, formats on save instead. Without R the pack stays quiet: nothing starts, and `:checkhealth codeart` says what is missing.

[R.nvim](https://github.com/R-nvim/R.nvim) adds the R console, on the local leader (`\` unless you set `maplocalleader`):

| Keys | What they do |
|------|--------------|
| `\rf` | Start R in a terminal split (`\rq` quits it) |
| `\l` / `\d` | Send the line (`\d` moves to the next one) |
| `\ss` | Send the selection (visual mode) |
| `\pp` / `\aa` | Send the paragraph / the whole file |
| `\cc` | Send the R Markdown or Quarto chunk |
| `\ro` | The object browser (data frames, lists, functions in the R session) |
| `\rh` / `\rp` | Help for / print the object under the cursor |
| `\kr` | Render the R Markdown or Quarto file |

The first time it starts R, R.nvim builds two small helpers (rnvimserver and the nvimcom R package), which needs make and a C compiler (Rtools on Windows). R.nvim's own language server is off, so completion and diagnostics come from one server; its options go in `config.r_nvim`, and `language_packs.r.r_nvim = false` turns it off. `<leader>R` offers `Rscript <file>`, rendering an R Markdown file, and in a package (a `DESCRIPTION` file) `R CMD INSTALL .`, `R CMD build .` and `testthat::test_local()`.

### Lua {#lua}

The `lua` pack (the default pack) has two language servers; `language_packs.lua.lsp` picks one, and only that one is installed and started:

```lua
M.config = {
  language_packs = {
    lua = { lsp = "lua_ls" }, -- or "emmylua_ls"
  },
}
```

- **`"lua_ls"` (default)**: [lua-language-server](https://luals.github.io/) (Mason's `lua-language-server`).
- **`"emmylua_ls"`**: [EmmyLuaLs](https://github.com/EmmyLuaLs/emmylua-analyzer-rust), a Lua language server written in Rust (Mason's `emmylua_ls`, server name `emmylua_ls` in nvim-lspconfig). It reads its own `.emmyrc.json` / `.emmyrc.lua` and also lua_ls' `.luarc.json`. Inlay hints and code lens are on, as for lua_ls.

If both are installed in Mason (after switching), the other one is not started. Everything else in the pack stays the same: stylua formats in projects with a `stylua.toml` (elsewhere the server formats), local-lua-debugger debugs, and neotest-plenary runs plenary tests. An unknown `lsp` value is reported after startup and in `:checkhealth codeart`, and lua_ls is used. `:checkhealth codeart` says which server is in use.

### Erlang {#erlang}

The `erlang` pack has two language servers; `language_packs.erlang.server` picks one, and only that one is installed and started:

```lua
M.config = {
  language_packs = {
    erlang = { server = "elp" }, -- or "erlangls"
  },
}
```

- **`"elp"` (default)**: WhatsApp's [Erlang Language Platform](https://whatsapp.github.io/erlang-language-platform/) (Mason's `elp`). Completion, go to definition, references, rename, code actions and diagnostics (its own, the compiler's and, in rebar3 projects, [eqwalizer](https://github.com/WhatsApp/eqwalizer) types). Mason's build is for OTP 27 (it also ran on OTP 28 here). It needs `erl` on PATH. ELP does not format.
- **`"erlangls"`**: [Erlang LS](https://erlang-ls.github.io/) (Mason's `erlang-ls`, 1.1.0). It formats Erlang files itself. Its repository was archived in 2025 and nvim-lspconfig dropped its `erlangls` config, which is why LazyVim moved to ELP; Mason still builds it (with rebar3, so rebar3 must be on PATH), and CodeArt brings the server config itself. Without an `erlang_ls.config` in the project it says so once when it starts; the defaults work. Pick it if you rely on its formatting or features ELP does not have yet.

If both are installed in Mason (after switching), the other one is not started. Formatting uses [erlfmt](https://github.com/WhatsApp/erlfmt) when it is on PATH (there is no Mason package: build its escript with `rebar3 as release escriptize`, or add `{project_plugins, [erlfmt]}` to `rebar.config` and run `rebar3 fmt`); without it, Erlang LS formats and ELP leaves the file as it is. `<leader>R` offers `rebar3 compile`, `rebar3 shell`, `rebar3 eunit`, `rebar3 ct` and `rebar3 dialyzer` in a project with a `rebar.config`, `escript <file>` for an escript, and `erl <file>` (compile the module and call its `main/0`) for a module outside a project. There is no debugger in the pack: Mason's edb is built for OTP 27 only, and Erlang LS's els_dap went with it. `:checkhealth codeart` says which server is in use and whether `erl` and `rebar3` are installed.

### Clojure and Lisps {#clojure}

The `clojure` pack runs [clojure-lsp](https://clojure-lsp.io/) (Mason's `clojure-lsp`, a native program) for Clojure, ClojureScript and EDN files: completion, go to definition, references, rename and refactors as code actions, [clj-kondo](https://github.com/clj-kondo/clj-kondo) diagnostics and [cljfmt](https://github.com/weavejester/cljfmt) formatting (it reads your project's `.cljfmt.edn`). It also installs the treesitter parsers for Clojure, Common Lisp and Fennel. The aliases `lisp`, `fennel` and `fnl` select the same pack, so `languages = { "fennel" }` works.

**A REPL with Conjure.** [Conjure](https://github.com/Olical/conjure) evaluates code in a running REPL and prints the result in a small log window next to your code. It only attaches to Clojure, Fennel and Common Lisp files (not to Python, Lua or R files, which it also supports). Start an nREPL in your project, and Conjure connects to it through the `.nrepl-port` file the server writes:

- `<leader>R` offers `lein repl` (Leiningen projects) or `clojure nREPL` (`deps.edn` projects; it starts nREPL with [cider-nrepl](https://github.com/clojure-emacs/cider-nrepl) for Conjure's completion and documentation, no `:nrepl` alias needed in your project).
- **Fennel** needs only `fennel` on your PATH: Conjure starts it on the first evaluation. **Common Lisp** connects to a Swank server on port 4005. Start one in your Lisp, for example in `sbcl` with Quicklisp: `(ql:quickload :swank)` then `(swank:create-server :port 4005 :dont-close t)`. Conjure connects when you evaluate, and `:ConjureConnect` reconnects.
- Keys on the local leader (`\` unless you set `maplocalleader`):

| Keys | What they do |
|------|--------------|
| `\ee` / `\er` | Evaluate the form under the cursor / the outermost ("root") form |
| `\eb` / `\ef` | Evaluate the buffer / a file |
| `\E` | Evaluate the selection (visual mode) or a motion |
| `\ew` | Evaluate the word under the cursor |
| `\lg` / `\ls` / `\lv` | Toggle / split / vertical-split the log |
| `\lr` | Clear the log |

`K` stays the language server's hover (Conjure's own documentation lookup is off so the two do not fight). Conjure's options go in `config.conjure`, written without the `conjure#` prefix (`conjure = { ["log#hud#enabled"] = false }` is `vim.g["conjure#log#hud#enabled"]`). For Fennel it starts a `fennel` process; set `config.conjure = { ["filetype#fennel"] = "conjure.client.fennel.nfnl" }` to use [nfnl](https://github.com/Olical/nfnl) instead.

**Structural editing with nvim-paredit.** [nvim-paredit](https://github.com/julienvincent/nvim-paredit) edits code as forms, with treesitter (it never rebalances parentheses on its own):

| Keys | What they do |
|------|--------------|
| `>)` / `<)` | Slurp / barf forwards: pull the next element in or push the last one out |
| `<(` / `>(` | Slurp / barf backwards |
| `>e` / `<e` | Drag the element right / left |
| `>f` / `<f` | Drag the form right / left |
| `\o` / `\O` | Raise the form / the element (replace its parent) |
| `\@` | Splice: remove the parentheses around the cursor |
| `af` / `if`, `ae` / `ie` | Text objects: a form, an element |

In Lisp buffers `W`, `B` and `E` move by element and `(` / `)` jump to the start and end of the enclosing form. Its options go in `config.nvim_paredit` (for example `nvim_paredit = { use_default_keys = false }`).

nvim-autopairs does not pair `'` and `` ` `` in Lisp buffers, where they quote code. `<leader>R` also offers `lein run`, `lein test` and `lein uberjar`, `clojure -M <file>` for a script outside a Leiningen project, `bb <file>` for a `.bb` file, `fennel <file>` and `sbcl --script <file>`. The pack needs no program from Mason except clojure-lsp, but the REPL and the tasks need the [Clojure CLI](https://clojure.org/guides/install_clojure) or [Leiningen](https://leiningen.org/), and both need a JDK; `:checkhealth codeart` says what is missing. There is no Fennel language server in the pack (fennel-ls needs LuaRocks); Fennel gets highlighting, Conjure and paredit.

**Cache folders.** clojure-lsp and clj-kondo write their caches into the project: `.lsp/.cache/` and `.clj-kondo/.cache/` (plus `.clj-kondo/` folders imported from your dependencies). Keep the caches out of git, but keep `.lsp/config.edn` and `.clj-kondo/config.edn` if you have them, because those are your project's settings:

```gitignore
# clojure-lsp and clj-kondo caches
.lsp/.cache/
.clj-kondo/.cache/
.clj-kondo/*/
```

`language_packs.clojure.conjure = false` and `language_packs.clojure.paredit = false` turn the two plugins off.

### Web: inspecting `tsconfig.json` {#web}

In monorepos or projects with layered `extends` chains, [tsconfig-lens.nvim](https://github.com/harukikuri/tsconfig-lens.nvim) shows which `tsconfig.json` governs the current JS/TS buffer. Add it as an opt-in plugin in `user/plugins/tsconfig-lens.lua`:

```lua
return {
  "harukikuri/tsconfig-lens.nvim",
  ft = { "typescript", "typescriptreact", "javascript", "javascriptreact" },
  cmd = { "TsconfigLens" },
  opts = {},
}
```

### Helm charts {#helm}

The `yaml` pack knows Helm charts: a `.yaml` or `.tpl` file under a chart's `templates/` folder (a folder next to `Chart.yaml`), and its `NOTES.txt`, get the `helm` filetype instead of `yaml`. There [helm_ls](https://github.com/mrjosh/helm-ls) completes and checks `{{ .Values.* }}`, `.Release`, `.Chart` and template functions, with hover docs and go to definition into `values.yaml`, and the tree-sitter `helm` parser highlights the template syntax. yamlls stays on plain YAML files (`values.yaml`, `Chart.yaml`), where Go templates would only give it false errors; helm_ls runs yamlls itself for the YAML parts of a template.

`<leader>R` in a chart offers `helm lint` and `helm template .`; both need the `helm` program on PATH.

### Rust and rustaceanvim

Since 2.7 the `rust` pack uses rustaceanvim, which starts rust-analyzer itself, so neither CodeArt nor mason-lspconfig do. rust-analyzer options move from `config.lsp` to `config.rustaceanvim`:

```lua
M.config = {
  rustaceanvim = {
    server = {
      default_settings = {
        ["rust-analyzer"] = { cargo = { allFeatures = true } },
      },
    },
  },
}
```

`config.rustaceanvim` is merged over CodeArt's options (the Mason rust-analyzer, blink.cmp capabilities, codelldb for `:RustLsp debuggables`, and neotest as the test executor). It may also be a function that returns the table.

## Your settings win

Packs are a base layer. Anything you set yourself is applied on top:

- `config.conform.formatters_by_ft`: a filetype you list replaces the pack's formatters for it.
- `config.lint.linters_by_ft`: the same for linters.
- `config.lsp`: runs after the pack's server defaults, so `vim.lsp.config(...)` there wins and `vim.lsp.enable("ruff", false)` turns a pack's server off.
- `config.mason_lspconfig.automatic_enable`: kept as you set it; packs only add tools such as stylua to its `exclude` list so they are not started as language servers.
- Debugger launch configurations: a pack only adds configurations for filetypes that have none yet.

```lua
M.languages = { "python", "web" }

M.config = {
  conform = {
    formatters_by_ft = {
      python = { "black" }, -- instead of ruff format
    },
  },
  lsp = function()
    vim.lsp.config("basedpyright", {
      settings = { basedpyright = { analysis = { typeCheckingMode = "strict" } } },
    })
  end,
}
```

## Your own packs

Put a file in `user/languages/` (for example `~/.config/nvim/user/languages/ocaml.lua`). The file name is the pack name. Like the rest of `user/`, the folder is ignored by git, so `:CodeArtUpdate` never touches it. (CodeArt 2.7 and older read packs from `languages/` next to `init.lua`; 2.8 moves them.)

```lua
-- ~/.config/nvim/user/languages/ocaml.lua
return {
  description = "OCaml",
  filetypes = { "ocaml" },
  lsp = { "ocamllsp" },
  formatters_by_ft = { ocaml = { "ocamlformat" } },
  treesitter = { "ocaml" },
  mason = { "ocaml-lsp", "ocamlformat" },
}
```

```lua
-- user/settings.lua
M.languages = { "ocaml", "lua" }
```

A file with the same name as a built-in pack (for example `user/languages/python.lua`) replaces that pack. Copy the built-in one from `lua/codeart/languages/` and change what you need.

A pack that needs CodeArt's helpers requires them by their `codeart.` names, for example `require("codeart.languages.util")` or `require("codeart.utils")`. The old top-level names (`utils`, `plugins.…`) were removed in 2.5 (see [Migrating](migration.md#25-modules-moved-under-luacodeart-breaking)). `:CodeArtSetup` lists your own packs next to the built-in ones.

Every pack is checked when CodeArt starts. A pack that fails to load or has a wrong field is skipped (or the built-in pack is used instead) and you get one warning that lists the problems.

### Pack fields

| Field | Type | What it does |
|-------|------|--------------|
| `name` | string | Optional; must match the file name |
| `description` | string | Shown by `:CodeArtLanguages` |
| `filetypes` | list of strings | The filetypes the pack is for |
| `filetype` | table for `vim.filetype.add()` | Filetype detection the pack adds while it is on (the `yaml` pack's `helm` for chart templates) |
| `lsp` | list of strings | Server names from [nvim-lspconfig](https://github.com/neovim/nvim-lspconfig/tree/master/lsp). Mason-installed servers start automatically; servers already on PATH are enabled too |
| `lsp_config` | `{ server = vim.lsp.Config }` | Defaults for those servers (before `config.lsp`) |
| `lsp_exclude` | list of strings | Mason packages that must not be started as a language server |
| `formatters_by_ft` | `{ filetype = { formatter, ... } }` | [conform.nvim](https://github.com/stevearc/conform.nvim) formatters |
| `formatters` | `{ formatter = options }` | conform.nvim formatter overrides (for example `require_cwd = true`) |
| `linters_by_ft` | `{ filetype = { linter, ... } }` | [nvim-lint](https://github.com/mfussenegger/nvim-lint) linters; they run once they are installed |
| `treesitter` | list of strings | Parsers to install |
| `dap` | `function(dap)` | Sets up debug adapters and launch configurations when nvim-dap loads |
| `test` | `function()` | Returns the [neotest](testing.md) adapter (or a list of them); called when neotest loads |
| `test_plugins` | list of lazy.nvim specs | The adapter plugins `test` uses; installed only while the pack is on and neotest is not disabled |
| `plugins` | list of lazy.nvim specs | Other plugins the pack needs (the `rust` pack's rustaceanvim); installed only while the pack is on |
| `lsp_managed` | `{ server = "plugin" }` | Servers a plugin starts itself; CodeArt and mason-lspconfig leave them alone and `:CodeArtLanguages` shows who starts them |
| `mason` | list | Mason packages: `"name"` or `{ "name", needs = "program" }` (`needs` may be a list; any one of them is enough) |
| `needs` | string or list | A program the pack's tools need on PATH when no Mason package names it (a server that comes with its SDK, like `dart`); `:checkhealth codeart` reports it with an install hint |
| `commands` | `{ Name = { function(opts), desc = ..., nargs = ... } }` | User commands created while the pack is on (the `cpp` pack's `:CodeArtCompileCommands`) |
| `run` | list of templates | Run and build tasks for `<leader>R` / `:CodeArtRun`, offered whether or not the pack is on; see [Running and building](running.md#templates-in-your-own-packs) |

`require("codeart.languages.install").bin("name")` returns the full path of a program from Mason (or PATH), and `require("codeart.languages.util").set_configs(dap, filetypes, configs)` adds launch configurations without replacing existing ones. See [Debugging](debugging.md).
