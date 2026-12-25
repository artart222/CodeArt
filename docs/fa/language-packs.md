# بسته‌های زبان

هر بستهٔ زبان (language pack) با یک خط همهٔ چیزهایی را که یک زبان لازم دارد روشن می‌کند: سرور زبان (LSP)، قالب‌بند (formatter)، lint، پارسرهای treesitter و دیباگر. CodeArt ابزارها را با [Mason](https://github.com/mason-org/mason.nvim) در پس‌زمینه نصب می‌کند؛ پس کافی است کلون کنید، زبان‌هایتان را انتخاب کنید و کدنویسی را شروع کنید.

```lua
-- user/settings.lua (با :CodeArtConfig باز می‌شود)
local M = {}

M.languages = { "python", "web", "lua" }

return M
```

Neovim را دوباره باز کنید. ابزارها و پارسرهای ناموجود چند لحظه بعد از شروع در پس‌زمینه نصب می‌شوند و وقتی کار تمام شد پیامی می‌بینید. پیشرفت نصب را در `:Mason` ببینید.

- **پیش‌فرض:** `{ "lua" }`. ابزارهای این بسته (lua-language-server و stylua) به Node.js یا Python نیاز ندارند و هر کاربر CodeArt دست‌کم همین پیکربندی را با Lua ویرایش می‌کند.
- مقدار `languages` جای فهرست پیش‌فرض را می‌گیرد؛ اگر Lua را هم می‌خواهید، `"lua"` را به فهرست خودتان اضافه کنید.
- با `languages = {}` همهٔ بسته‌ها خاموش می‌شوند و CodeArt مثل نسخهٔ 2.3 رفتار می‌کند.
- برای نام‌های ناشناخته بعد از شروع یک هشدار می‌بینید که برای غلط‌های تایپی پیشنهاد هم می‌دهد (`"pyhton"` ← `"python"`). نام‌های دیگر هم کار می‌کنند: `"c"`، `"typescript"`، `"sh"`، `"yml"` و ... (جدول «نام‌های دیگر» در پایین همین صفحه).

## بسته‌های همراه CodeArt

| بسته | سرور زبان | قالب‌بند | lint | دیباگر | پیش‌نیاز روی PATH |
|------|-----------|----------|------|--------|-------------------|
| `lua` | lua_ls، یا با تنظیم emmylua_ls ([Lua](#lua)) | stylua ¹ | خود سرور | local-lua-debugger | برای دیباگ: Node.js و luajit (یا lua 5.1 تا 5.4) |
| `python` | basedpyright و ruff | ruff format | ruff (سرور) | debugpy | Python |
| `web` | vtsls، html، cssls، jsonls، eslint | prettier ² | eslint (سرور) | js-debug (Node.js و Chrome) | Node.js / npm |
| `go` | gopls | goimports و gofumpt | gopls | delve | Go |
| `rust` | rust_analyzer (با rustaceanvim ⁵) | rustfmt ³ | rust-analyzer | codelldb | cargo (rustup) |
| `cpp` | clangd، neocmakelsp | clang-format ⁴ | clangd (clang-tidy) | codelldb | Python برای clang-format |
| `java` | jdtls (با [nvim-jdtls و Lombok](#java))، spring-boot ([`spring`](#java)) | jdtls | jdtls | java-debug (از طریق jdtls) | Java 25 به بالا (jdtls فعلی) و Python برای اجرای jdtls |
| `bash` | bashls | shfmt | shellcheck (از طریق bashls) | bash-debug-adapter | Node.js / npm |
| `markdown` | marksman | – | markdownlint-cli2 | – | Node.js / npm برای lint |
| `yaml` | yamlls، helm_ls ([چارت‌های Helm](#helm)) | yamlls | yamlls (schema) | – | Node.js / npm؛ helm برای کارهای چارت |
| `toml` | taplo | taplo | taplo | – | – |
| `docker` | dockerls و docker_compose_language_service | – | hadolint | – | Node.js / npm |
| `csharp` | roslyn_ls (با [`razor`](#csharp) از راه roslyn.nvim)، lemminx ([`xaml`](#csharp)) | csharpier | roslyn_ls | netcoredbg ([یا sharpdbg](debugging.md#sharpdbg)) | .NET SDK (dotnet)؛ Node.js / npm برای markup فایل‌های Razor |
| `swift` | sourcekit ([sourcekit-lsp، از toolchain](#swift)) | swift format (Swift 6 به بعد) | sourcekit (کامپایلر) | lldb-dap از toolchain، وگرنه codelldb | Swift: در macOS برنامهٔ Xcode یا Command Line Tools، جاهای دیگر [swift.org](https://www.swift.org/install/) (از Mason فقط codelldb نصب می‌شود) |
| `sql` | sqls و sqruff | sqruff ⁶ | sqruff (سرور) | – | Go برای sqls |
| `php` | phpactor | pint یا php-cs-fixer ⁷ | phpactor | php-debug-adapter (Xdebug) | PHP؛ Node.js برای دیباگر |
| `zig` | zls | zig fmt | zls | codelldb | Zig (نسخهٔ zls باید با آن جور باشد) |
| `ruby` | ruby_lsp | ruby_lsp (با RuboCop یا Standard پروژه) | ruby_lsp (RuboCop) | rdbg (gem debug) | Ruby (همراه header‌ها) |
| `kotlin` | kotlin_lsp (JetBrains) | kotlin_lsp | kotlin_lsp | kotlin-debug-adapter | Java 17 به بالا (JDK) |
| `terraform` | terraformls و tflint | terraform fmt (یا tofu fmt) | tflint (سرور) | – | terraform یا tofu برای قالب‌بندی و کارها |
| `powershell` | powershell_es (PowerShell Editor Services) | powershell_es | PSScriptAnalyzer (از طریق powershell_es) | PowerShell Editor Services | PowerShell 7 (`pwsh`)؛ Windows PowerShell 5.1 هم کار می‌کند |
| `vue` | vue_ls و vtsls (با افزونهٔ TypeScript ویو) | prettier | eslint (همراه بستهٔ `web`) | js-debug (همراه بستهٔ `web`) | Node.js / npm |
| `dart` | dartls (همراه SDK) | dart format | dartls | دیباگر خود SDK | SDK دارت یا فلاتر (چیزی از Mason نصب نمی‌شود) |
| `tex` | texlab و tinymist (Typst) | latexindent (از طریق texlab) و typstyle (از طریق tinymist) | chktex (از طریق texlab) و tinymist | – | برای LaTeX: latexmk (TeX Live، MacTeX، MiKTeX) یا Tectonic؛ برای Typst چیز دیگری لازم نیست |
| `nix` | nil_ls ⁸ | nixfmt ⁸ | nil_ls | – | Nix |
| `elixir` | elixirls (ElixirLS) | mix format | elixirls (کامپایلر و Dialyzer) | دیباگر ElixirLS | Elixir (و Erlang/OTP) |
| `erlang` | elp ([ELP](#erlang))، یا با تنظیم erlangls (Erlang LS) | erlfmt اگر نصب باشد، وگرنه Erlang LS | خود سرور (کامپایلر؛ با ELP eqwalizer هم) | – | Erlang/OTP (`erl`)؛ rebar3 برای پروژه‌ها و برای ساختن Erlang LS در Mason |
| `r` | r_language_server (languageserver زبان R) | air ⁹، وگرنه styler (از راه سرور) | lintr (از راه سرور) | – | R (Mason سرور را با همین R می‌سازد)؛ make و یک کامپایلر C برای کنسول [R.nvim](#r) |
| `clojure` | clojure_lsp ([clojure-lsp](#clojure)) | cljfmt (از راه clojure-lsp) | clj-kondo (از راه clojure-lsp) | – | Clojure CLI یا Leiningen (و یک JDK) برای REPL و کارها |

1. فقط در پروژه‌هایی که فایل `stylua.toml` یا `.stylua.toml` دارند؛ جاهای دیگر language server (یعنی lua_ls یا emmylua_ls) قالب‌بندی می‌کند.
2. اگر پروژه prettier خودش را در `node_modules` داشته باشد، همان استفاده می‌شود.
3. rustfmt همراه rustup نصب می‌شود، نه با Mason.
4. فقط در پروژه‌هایی که فایل `.clang-format` دارند؛ جاهای دیگر clangd قالب‌بندی می‌کند.
5. از نسخهٔ 2.7 افزونهٔ [rustaceanvim](https://github.com/mrcjkb/rustaceanvim) خودش rust-analyzer را اجرا می‌کند (نسخهٔ Mason اگر نصب باشد) و دستور `:RustLsp` را اضافه می‌کند. تنظیمات rust-analyzer از این به بعد در `config.rustaceanvim` قرار می‌گیرد، نه در `config.lsp`.
6. فقط در پروژه‌هایی که فایل `.sqruff` دارند (dialect و قواعد را تعیین می‌کند). sqls به پایگاه‌دادهٔ تعریف‌شده در `config.yml` خودش وصل می‌شود؛ `:DBUI` (افزونهٔ vim-dadbod-ui) پایگاه‌داده را نشان می‌دهد و query اجرا می‌کند.
7. در پروژه‌هایی که `pint.json` یا `vendor/bin/pint` دارند Laravel Pint، و در پروژه‌هایی که `.php-cs-fixer.php` یا `.php-cs-fixer.dist.php` دارند php-cs-fixer؛ جاهای دیگر phpactor قالب‌بندی می‌کند.
8. nil و nixfmt از Nix نصب می‌شوند، نه از Mason (Mason برای ساختن nil به cargo و خود Nix نیاز دارد و nixfmt را فقط برای Linux x64 دارد): `nix profile install nixpkgs#nil nixpkgs#nixfmt`. هر دو از PATH استفاده می‌شوند و `:CodeArtLanguages install` برای این بسته چیزی نصب نمی‌کند.
9. فقط در پروژه‌هایی که فایل `air.toml` یا `.air.toml` دارند؛ جاهای دیگر languageserver زبان R با styler (سبک tidyverse) قالب‌بندی می‌کند.

این بسته‌ها یک adapter برای اجرای تست با neotest هم دارند: `lua`، `python`، `go`، `web`، `rust`، `cpp`، `java`، `kotlin`، `csharp`، `php`، `ruby`، `dart`، `elixir`. صفحهٔ [اجرای تست‌ها](testing.md) را ببینید.

در بستهٔ `web`، سرور jsonls فایل‌های JSON را با فهرست [SchemaStore](https://www.schemastore.org/) بررسی و کامل می‌کند (`package.json`، `tsconfig.json`، `.eslintrc.json` و ...). این فهرست از [SchemaStore.nvim](https://github.com/b0o/SchemaStore.nvim) می‌آید و jsonls هر schema را اولین باری که لازم شود دانلود می‌کند. اگر خودتان `json.schemas` را در `config.lsp.jsonls` بگذارید، جای این فهرست را می‌گیرد. با `disable_plugins.schemastore = true` این فهرست خاموش می‌شود.

هر بسته پارسرهای treesitter زبان خودش را هم نصب می‌کند. پارسرهای `lua`، `markdown`، `vim`، `vimdoc`، `query` و `c` همراه خود Neovim هستند و دانلود نمی‌شوند.

اگر برنامهٔ ستون آخر نصب نباشد، ابزارهای وابسته به آن نصب نمی‌شوند و یک پیام نام آن برنامه را می‌گوید. آن را نصب کنید و `:CodeArtLanguages install` را اجرا کنید.

### نام‌های دیگر

| می‌نویسید | بسته |
|-----------|------|
| `c`، `c++`، `cxx`، `objc` | `cpp` |
| `c#`، `cs`، `dotnet` | `csharp` |
| `dockerfile`، `compose` | `docker` |
| `golang` | `go` |
| `md` | `markdown` |
| `py`، `python3` | `python` |
| `luajit` | `lua` |
| `rs` | `rust` |
| `sh`، `shell`، `zsh` | `bash` |
| `javascript`، `js`، `typescript`، `ts`، `html`، `css`، `json`، `node` | `web` |
| `yml` | `yaml` |
| `postgresql`، `postgres`، `mysql`، `sqlite` | `sql` |
| `rb`، `rails` | `ruby` |
| `kt` | `kotlin` |
| `tf`، `opentofu`، `tofu`، `hcl` | `terraform` |
| `pwsh`، `ps1` | `powershell` |
| `vuejs` | `vue` |
| `flutter` | `dart` |
| `latex`، `typst`، `bibtex` | `tex` |
| `nixos` | `nix` |
| `ex`، `exs`، `phoenix`، `heex` | `elixir` |
| `erl`، `otp`، `rebar`، `rebar3` | `erlang` |
| `swiftui` | `swift` |
| `rlang`، `rstats`، `rmd`، `rmarkdown` | `r` |
| `clj`، `cljs`، `clojurescript`، `edn`، `bb`، `babashka`، `lisp`، `commonlisp`، `fennel`، `fnl` | `clojure` |

## دستور :CodeArtLanguages

`:CodeArtLanguages` بسته‌های فعال و وضعیت ابزارها (✓ نصب‌شده، ✗ نصب‌نشده، – پیش‌نیاز روی PATH نیست) و پارسرهای هر بسته را نشان می‌دهد. `:CodeArtLanguages install` هر چه را کم است همان لحظه نصب می‌کند. بخش «Language packs» در `:checkhealth codeart` هم همین اطلاعات را دارد.

اگر می‌خواهید فقط با دستور خودتان نصب شود:

```lua
M.config = {
  language_packs = {
    auto_install = false,
  },
}
```

نصب پس‌زمینه فقط وقتی Neovim رابط کاربری دارد اجرا می‌شود؛ در اجرای headless و اسکریپت‌ها (مثل CI) هیچ چیزی نصب نمی‌شود.

### گزینه‌های بسته‌ها {#pack-options}

بعضی بسته‌ها گزینه دارند. این گزینه‌ها در `config.language_packs` و در جدولی هم‌نام بسته قرار می‌گیرند:

```lua
M.config = {
  language_packs = {
    web = { chrome_url = "http://localhost:3000" },
  },
}
```

| گزینه | پیش‌فرض | کارش |
|-------|---------|------|
| `lua.lsp` | `"lua_ls"` | مقدار `"emmylua_ls"`: ‏[EmmyLuaLs](#lua) به جای lua-language-server |
| `web.chrome_url` | `"http://localhost:5173"` | صفحه‌ای که **Launch Chrome against localhost** باز می‌کند ([دیباگ](debugging.md#front-ends-in-chrome) را ببینید) |
| `csharp.razor` | `false` | Razor و Blazor (`.razor`، `.cshtml`) از راه roslyn.nvim ([C# و .NET](#csharp) را ببینید) |
| `csharp.easy_dotnet` | `false` | easy-dotnet.nvim و دستور `:Dotnet` آن ([C# و .NET](#csharp) را ببینید) |
| `python.extra_roots` | `{}` | پوشه‌های پروژهٔ بیشتر برای basedpyright: import، رفتن به تعریف و جست‌وجوی نماد در چند پروژه ([Python](#python) را ببینید) |
| `java.spring` | `false` | Spring Boot: language server اسپرینگ بوت (تکمیل و اعتبارسنجی `application.yml` / `.properties`، beanها، endpointها) از طریق spring-boot.nvim ([Java](#java) را ببینید) |
| `java.lsp` | `"jdtls"` | `"intellij"`: ‏[intellij-lsp.nvim](#intellij-lsp) جت‌برینز به جای jdtls |
| `java.intellij_accept_eula` | `false` | `true` توافق‌نامهٔ مجوز (EULA) بستهٔ intellij-server را پس از خواندن آن برای intellij-lsp.nvim می‌پذیرد ([IntelliJ LSP](#intellij-lsp) را ببینید) |
| `kotlin.lsp` | `"kotlin_lsp"` | `"intellij"`: ‏[intellij-lsp.nvim](#intellij-lsp) جت‌برینز به جای kotlin_lsp |
| `kotlin.intellij_accept_eula` | `false` | مانند `java.intellij_accept_eula` |
| `csharp.xaml` | `false` | فایل‌های `.xaml` / `.axaml` به شکل XML، با parser ‏xml و lemminx ([C# و .NET](#csharp) را ببینید) |
| `cpp.cmake` | `true` | cmake-tools.nvim در پروژه‌های CMake: presetها، targetها، `<leader>m` ([C، C++ و CMake](#cpp) را ببینید) |
| `csharp.debugger` | `"netcoredbg"` | مقدار `"sharpdbg"` به جای netcoredbg با [SharpDbg](https://github.com/MattParkerDev/sharpdbg) دیباگ می‌کند ([دیباگ .NET](debugging.md#net) را ببینید) |
| `csharp.netcoredbg_arm64` | `true` | Apple silicon: نسخهٔ arm64 سامسونگ از netcoredbg به جای نسخهٔ Intel در Mason ([دیباگ .NET](debugging.md#net) را ببینید) |
| `r.r_nvim` | `true` | R.nvim، کنسول R ([R](#r) را ببینید) |
| `erlang.server` | `"elp"` | language server ارلنگ: `"elp"` یا `"erlangls"` ([Erlang](#erlang) را ببینید) |
| `clojure.conjure` | `true` | Conjure، کلاینت REPL برای زبان‌های Lisp ([Clojure و Lispها](#clojure) را ببینید) |
| `clojure.paredit` | `true` | nvim-paredit، ویرایش ساختاری برای زبان‌های Lisp ([Clojure و Lispها](#clojure) را ببینید) |

اگر نام گزینه‌ای را اشتباه بنویسید، مثل هر تنظیم دیگر بعد از شروع و در `:checkhealth codeart` گزارش می‌شود.

### C، C++ و CMake {#cpp}

بستهٔ `cpp` برای C، C++، Objective-C و CUDA سرور clangd، برای دیباگ codelldb، و در پروژه‌هایی که فایل `.clang-format` دارند clang-format را اجرا می‌کند (بقیه را clangd قالب‌بندی می‌کند). فایل‌های `CMakeLists.txt` و `*.cmake` سرور [neocmakelsp](https://github.com/neocmakelsp/neocmakelsp) (تکمیل خودکار، رفتن به تعریف، خطاها) و parser `cmake` در tree-sitter را دارند.

**پروژه‌های CMake.** وقتی پوشهٔ کاری `CMakeLists.txt` دارد و `cmake` در PATH است، باز کردن یک فایل C، C++ یا CMake افزونهٔ [cmake-tools.nvim](https://github.com/Civitasv/cmake-tools.nvim) را بارگذاری می‌کند و این کلیدها را در همان بافرها اضافه می‌کند:

| کلید | کار |
|------|-----|
| `<leader>mg` | پیکربندی (generate) |
| `<leader>mb` | ساختن build target |
| `<leader>mr` | اجرای launch target (در ترمینال) |
| `<leader>md` | دیباگ launch target (با codelldb) |
| `<leader>mt` / `<leader>ml` | انتخاب build target / launch target |
| `<leader>mp` / `<leader>mP` | انتخاب configure preset / build preset |
| `<leader>my` | انتخاب نوع build (Debug، Release و ...) |
| `<leader>mk` | انتخاب kit (کامپایلر) |
| `<leader>mT` | اجرای تست‌ها (CTest) |
| `<leader>mc` | پاک‌سازی (clean) |
| `<leader>ms` | تنظیمات launch target (آرگومان‌ها، متغیرهای محیطی) |
| `<leader>mx` | توقف build |

- **Presetها:** اگر `CMakePresets.json` یا `CMakeUserPresets.json` باشد، پیکربندی و ساخت با presetهایی انجام می‌شود که انتخاب می‌کنید (`<leader>mp`، `<leader>mP`) و پوشهٔ build همان `binaryDir` آن preset است. بدون preset پوشهٔ build همان `build/` است که کار `cmake build` در `<leader>R` هم استفاده می‌کند، پس هر دو یک build را می‌بینند.
- **ساخت‌ها** به‌صورت taskهای overseer اجرا می‌شوند، پس خروجی‌شان در فهرست کارها (`<leader>Rl`) است. برنامه‌ها در ترمینال اجرا می‌شوند تا بتوانند ورودی بخوانند.
- **دیباگ** (`<leader>md`، `:CMakeDebug`) launch target را می‌سازد و با آرگومان‌ها و متغیرهای محیطی‌اش زیر codelldb اجرا می‌کند؛ breakpointها و رابط DAP مثل صفحهٔ [دیباگ](debugging.md) کار می‌کنند.
- **clangd** فایل `compile_commands.json` همان build را از طریق لینکی می‌گیرد که cmake-tools در پوشهٔ پروژه می‌گذارد (`compile_commands.json` را به `.gitignore` اضافه کنید).
- همهٔ دستورهای `:CMake...` (`:CMakeQuickRun`، `:CMakeSelectCwd` و ...) بیرون از این بافرها هم کار می‌کنند و افزونه را بارگذاری می‌کنند. اگر `CMakeLists.txt` اصلی در پوشهٔ کاری نیست، `:CMakeSelectCwd` آن را به cmake-tools معرفی می‌کند.

تنظیمات cmake-tools.nvim در `config.cmake_tools` قرار می‌گیرد؛ `language_packs.cpp.cmake = false` آن را خاموش می‌کند (کارهای `cmake` در `<leader>R` می‌مانند).

**پروژه‌های بدون CMake** {#compile-commands}. clangd باید بداند هر فایل چطور کامپایل می‌شود (مسیرهای include، defineها، استاندارد زبان) و این را از یک `compile_commands.json` در پوشهٔ پروژه (یا پوشهٔ `build/` زیر آن) می‌خواند. CMake آن را می‌نویسد؛ برای Make، Autotools، فایل‌های Ninja یا اسکریپت‌های build، **`:CodeArtCompileCommands`** را اجرا کنید: دستور build را می‌پرسد (پیش‌فرض `make`؛ `:CodeArtCompileCommands make -j8` سؤال را رد می‌کند)، آن را در پوشهٔ پروژه (نزدیک‌ترین `Makefile`، `GNUmakefile`، `build.ninja`، `configure` یا `meson.build` بالای فایل فعلی) زیر [Bear](https://github.com/rizsotto/Bear) یا [compiledb](https://github.com/nickdiego/compiledb) (هر کدام نصب باشد) اجرا می‌کند، می‌گوید چند فایل ثبت شد و clangd را دوباره راه می‌اندازد تا از آن‌ها استفاده کند.

- یکی از آن‌ها را نصب کنید: `brew install bear` / `sudo apt install bear` (لینوکس و macOS)، یا `pip install compiledb` (`pipx install compiledb`؛ هر سیستم‌عاملی، فقط Make). `:checkhealth codeart` می‌گوید کدام را پیدا کرده است.
- فقط فایل‌هایی ثبت می‌شوند که واقعاً کامپایل می‌شوند، پس build کامل بگیرید: وقتی پروژه قبلاً build شده `make -B` (یا اول `make clean`).
- compiledb خودش `make` را اجرا می‌کند؛ هر دستور build دیگری به آن pipe می‌شود، پس باید خط‌های فرمان کامپایلر را چاپ کند (`ninja -v`، `make V=1`).
- `compile_commands.json` را به `.gitignore` اضافه کنید؛ وقتی فایل اضافه می‌کنید یا flagها را عوض می‌کنید دستور را دوباره اجرا کنید.

**Solutionهای Visual Studio (`.sln`، `.vcxproj`).** Bear و compiledb نمی‌توانند MSBuild را بخوانند و clangd هم فایل‌های `.vcxproj` را نمی‌خواند. راه‌های ساختن database برای clangd:

- اگر solution را CMake ساخته است، مستقیم با CMake configure کنید (`cmake -S . -B build -G Ninja -DCMAKE_EXPORT_COMPILE_COMMANDS=ON` یا کار `cmake build`) و بخش CMake بالا صدق می‌کند.
- در Visual Studio، افزونهٔ [Clang Power Tools](https://clangpowertools.com/) گزینهٔ **Export Compilation Database** دارد که `compile_commands.json` را برای solution می‌نویسد.
- از خط فرمان، logger ‏[MsBuildCompileCommandsJson](https://github.com/0xabu/MsBuildCompileCommandsJson) (یک بار با `dotnet build` بسازیدش) آن را هنگام build کامل می‌نویسد: `msbuild MyApp.sln /t:Rebuild /logger:path\to\CompileCommandsJson.dll`.
- برای پروژهٔ کوچک، یک `compile_flags.txt` کنار سورس‌ها (هر خط یک flag، مثلاً `-std=c++20`، `-Iinclude`، `-DUNICODE`) کافی است: clangd همان flagها را برای همهٔ فایل‌ها به کار می‌برد. با headerها و flagهای MSVC، `--driver-mode=cl` را خط اول بگذارید تا clangd ‏`/I`، `/D` و `/std:c++20` را مثل `cl.exe` بخواند.

Neovim را از «x64 Native Tools Command Prompt» باز کنید (یا اول `vcvarsall.bat x64` را اجرا کنید) تا clangd هدرهای MSVC و Windows SDK را پیدا کند.

### C# و .NET {#csharp}

بستهٔ `csharp` سرور roslyn_ls را اجرا می‌کند (`roslyn-language-server` از Mason، همان سرور افزونهٔ C# در VS Code)، با CSharpier قالب‌بندی می‌کند و با netcoredbg دیباگ می‌کند ([دیباگ](debugging.md#net) را ببینید). فایل‌های `.razor` و `.cshtml` در هر حال با پارسر treesitter به نام `razor` رنگ‌آمیزی می‌شوند. دو گزینه امکانات بیشتری اضافه می‌کنند:

```lua
M.config = {
  language_packs = {
    csharp = { razor = true, easy_dotnet = true },
  },
}
```

**`razor = true`: Razor و Blazor.** در این حالت [roslyn.nvim](https://github.com/seblyng/roslyn.nvim) به جای CodeArt سرور Roslyn را برای فایل‌های `.cs`، `.razor` و `.cshtml` اجرا می‌کند (روش «cohosting»: یک سرور برای C# و Razor). بخش‌های HTML فایل‌های Razor را به سرور html می‌فرستد (`html-lsp` از Mason که همراه بسته نصب می‌شود و npm لازم دارد)، پس markup هم تکمیل خودکار و hover دارد. امکانات دیگرش: `:Roslyn target` وقتی یک پوشه چند solution دارد یکی را انتخاب می‌کند، و فایل‌های source-generated هم باز می‌شوند. گزینه‌هایش در `config.roslyn` قرار می‌گیرند.

Razor به سرور Roslyn نسخهٔ 5.12.0-1.26453.19 یا تازه‌تر نیاز دارد. اگر سروری که CodeArt اجرا می‌کند (`roslyn-language-server` از Mason؛ `:Mason` نسخه را نشان می‌دهد) قدیمی‌تر باشد، اولین فایل `.razor` یا `.cshtml` که در یک نشست باز می‌کنید یک خطای قرمز با همین را می‌گوید و راه‌حل را نشان می‌دهد (در هر نشست فقط یک بار و نه در شروع برنامه؛ فایل‌های C# تحت تأثیر نیستند). دستور **`:CodeArtRazorSetup`** را اجرا کنید: نسخهٔ فعلی را در پس‌زمینه به شکل یک ابزار .NET نصب می‌کند (یا اگر نصب است به‌روزش می‌کند)، پیشرفت و نتیجه را نشان می‌دهد و نسخهٔ تازه را با حداقل لازم مقایسه می‌کند. CodeArt از آن سرور به جای نسخهٔ Mason استفاده می‌کند؛ برای اجرایش Neovim را دوباره باز کنید. این دستور وقتی `csharp.razor` روشن است وجود دارد و .NET SDK (`dotnet`) لازم دارد. دستوری که اجرا می‌کند:

```sh
dotnet tool install -g roslyn-language-server --prerelease --source https://pkgs.dev.azure.com/azure-public/vside/_packaging/vs-impl/nuget/v3/index.json
```

(با `dotnet tool update -g ...` و همین آرگومان‌ها به‌روز می‌شود؛ اگر ترجیح می‌دهید خودتان اجرایش کنید.) فایل‌های C# با سرور Mason هم در هر حال کار می‌کنند.

**`easy_dotnet = true`: [easy-dotnet.nvim](https://github.com/GustavEikaas/easy-dotnet.nvim).** دستور `:Dotnet` را برای کارهای solution explorer یک IDE اضافه می‌کند: `:Dotnet run`، `watch`، `build`، `test` و `debug` با انتخاب پروژه و launch profile، `:Dotnet add package` (جستجو در NuGet)، `:Dotnet outdated`، `:Dotnet new` (پروژه و فایل از روی قالب)، `:Dotnet secrets`، ارجاع‌های solution و پروژه، و تکمیل خودکار پکیج‌ها در `.csproj`. به سرور خودش نیاز دارد که یک ابزار .NET است: `dotnet tool install -g EasyDotnet` (اگر نصب نباشد، easy-dotnet اولین بار که بارگذاری شود خودش آن را نصب می‌کند). فقط وقتی `dotnet` روی PATH باشد بارگذاری می‌شود. اگر `DOTNET_ROOT` تنظیم نشده باشد، CodeArt آن را از روی خروجی `dotnet --list-sdks` می‌گذارد تا سرور easy-dotnet بتواند SDK را پشت shimهایی مثل mise یا asdf پیدا کند (وگرنه سرور می‌گوید SDK پیدا نشد).

**`xaml = true`: فایل‌های XAML.** فایل‌های `.xaml` (WPF، WinUI، .NET MAUI) و `.axaml` (Avalonia) به شکل XML باز می‌شوند، با parser درخت‌نحوی `xml` و [lemminx](https://github.com/eclipse-lemminx/lemminx)، language server ‏XML از Red Hat (بستهٔ `lemminx` در Mason، یک برنامهٔ native): تگ‌های ناجور یا بسته‌نشده همان موقع تایپ گزارش می‌شوند، تگ‌ها تکمیل و بسته می‌شوند و فایل قالب‌بندی می‌شود. هیچ‌کدام خود XAML را نمی‌شناسند (کنترل‌ها، propertyها، bindingها): language serverی برای XAML نیست که Mason نصبش کند. lemminx به فایل‌های XML دیگر مثل `.csproj` و `Directory.Build.props` هم وصل می‌شود.

**Analyzerهای اضافهٔ Roslyn** {#csharp-analyzers}. Roslyn همان analyzerهایی را اجرا می‌کند که پروژه‌هایتان به آن‌ها ارجاع می‌دهند (همان‌هایی که `dotnet build` اجرا می‌کند)، پس در CodeArt چیزی برای تنظیم نیست. بسته را به یک پروژه اضافه کنید:

```sh
dotnet add package Roslynator.Analyzers   # or StyleCop.Analyzers, SonarAnalyzer.CSharp, Meziantou.Analyzer, ...
```

یا یک‌جا به همهٔ پروژه‌های زیر یک پوشه، در یک `Directory.Build.props` کنار solution:

```xml
<Project>
  <ItemGroup>
    <PackageReference Include="Roslynator.Analyzers" Version="4.15.0" PrivateAssets="all" />
  </ItemGroup>
</Project>
```

یک DLL محلی analyzer هم همان‌جا به شکل `<Analyzer Include="path/to/MyAnalyzers.dll" />` می‌آید. شدت قانون‌ها را در `.editorconfig` تعیین کنید (`dotnet_diagnostic.RCS1102.severity = warning`؛ مقدار `none` یکی را خاموش می‌کند). بعد `dotnet restore` (یا `dotnet build`) را اجرا کنید و سرور را دوباره راه بیندازید (`:lsp restart roslyn_ls` یا بستن و باز کردن Neovim): خطاهای analyzerها کنار خطاهای خود Roslyn نشان داده می‌شوند. Roslyn پروژه‌ها را از طریق solution بارگذاری می‌کند، پس در پوشه‌ای که باز می‌کنید یک `.sln` یا `.slnx` داشته باشید (`dotnet new sln` و بعد `dotnet sln add <project>.csproj`)؛ پوشه‌ای که فقط `.csproj` دارد به شکل فایل‌های جدا باز می‌شود، بدون analyzerهای پروژه. خطاها برای فایل‌های باز گزارش می‌شوند؛ برای کل solution این تنظیم را در `config.lsp` برای `roslyn_ls` بگذارید: `["csharp|background_analysis"] = { dotnet_analyzer_diagnostics_scope = "fullSolution" }`.

CodeArt سرور زبان خودش را نگه می‌دارد (Roslyn داخلی easy-dotnet خاموش است تا خطاها دو بار گزارش نشوند) و adapter نئوتست خودش را هم (`<leader>T`)؛ اجراکنندهٔ تست easy-dotnet با `:Dotnet testrunner` باز می‌شود. گزینه‌هایش در `config.easy_dotnet` قرار می‌گیرند. اگر می‌خواهید easy-dotnet خودش Roslyn را اجرا کند، `config.easy_dotnet = { lsp = { enabled = true } }` را بگذارید و سرور CodeArt را با `vim.lsp.enable("roslyn_ls", false)` در `config.lsp` خاموش کنید (بدون `razor`).

### Java {#java}

بستهٔ `java` سرور jdtls را همراه [nvim-jdtls](https://github.com/mfussenegger/nvim-jdtls) در سمت کلاینت اجرا می‌کند، پس تولید کد و refactorهای jdtls مثل VS Code کار می‌کنند. در یک فایل Java:

| کلید | کارش |
|------|------|
| `<leader>ljo` | مرتب کردن importها (اگر یک نام در چند پکیج باشد می‌پرسد) |
| `<leader>ljg` | تولید کد: getter و setter، constructor، `toString()`، `hashCode()` و `equals()`، override یا پیاده‌سازی متدها، افزودن importهای جاافتاده |
| `<leader>ljr` | منوی refactor (code actionهایی که jdtls روی مکان‌نما پیشنهاد می‌دهد: inline، تبدیل، جابه‌جایی و ...) |
| `<leader>ljv` | استخراج متغیر (در حالت normal عبارت زیر مکان‌نما، در حالت visual متن انتخاب‌شده) |
| `<leader>ljV` | استخراج متغیر و جایگزینی همهٔ تکرارها |
| `<leader>ljc` | استخراج ثابت |
| `<leader>ljm` | استخراج متد (اول خط‌ها را انتخاب کنید) |
| `<leader>ljs` | رفتن به پیاده‌سازی متد در کلاس پدر |

همین کارها در منوی code action (`<leader>la`) هم هستند. بعضی از آن‌ها اول سؤال می‌پرسند، مثلاً کدام فیلدها در `toString()` بیایند یا کدام `List` import شود.

**Lombok:** بستهٔ jdtls در Mason فایل `lombok.jar` را همراه دارد و CodeArt سرور jdtls را با آن به شکل `-javaagent` اجرا می‌کند؛ پس `@Getter`، `@Builder`، `@Data` و بقیه شناخته می‌شوند: خطای اشتباه «method undefined» نمی‌بینید و تکمیل خودکار متدهای تولیدشده را می‌شناسد. پروژهٔ شما همچنان باید Lombok را به‌عنوان وابستگی داشته باشد (`provided` در Maven، `compileOnly` و `annotationProcessor` در Gradle). گزینه‌های JVM اضافه برای jdtls در `$JDTLS_JVM_ARGS` قرار می‌گیرند، مثل nvim-lspconfig.

jdtls برای اجرا Java نسخهٔ 25 یا تازه‌تر می‌خواهد (پروژه‌هایتان می‌توانند نسخه‌های قدیمی‌تر Java را هدف بگیرند). بستهٔ jdtls خود Mason فعلاً به آدرس دانلودی اشاره می‌کند که وجود ندارد (خطای 404 یا خروج `wget` با کد 8)، برای همین registry مخصوص CodeArt برای Mason (`lua/codeart/mason_registry/jdtls.lua`) نسخهٔ 1.64.0 را از پوشهٔ milestones سایت Eclipse می‌آورد؛ وقتی بستهٔ mason-org دوباره کار کرد این حذف می‌شود.

**Spring Boot (`java.spring = true`).** به‌طور پیش‌فرض خاموش است. برای روشن کردن:

```lua
M.config = {
  language_packs = {
    java = { spring = true },
  },
}
```

CodeArt بعد از آن بستهٔ `vscode-spring-boot-tools` را از Mason نصب می‌کند (language server اسپرینگ بوت از Spring Boot Tools در VS Code) و [spring-boot.nvim](https://github.com/JavaHello/spring-boot.nvim) را بارگذاری می‌کند که آن را در پروژه‌های Spring Boot اجرا می‌کند (پروژه‌ای که در `pom.xml` یا `build.gradle(.kts)` وابستگی یا پلاگین `spring-boot` دارد):

- **`application.yml` / `application.properties`:** تکمیل خودکار کلیدها و مقدارهای property (`server.port`، `spring.datasource.url` و `@ConfigurationProperties` خودتان)، مستندات hover، اعتبارسنجی (کلید ناشناخته، نوع اشتباه) و رفتن به کد Java پشت یک property.
- **فایل‌های Java:** نمادهای Spring در جست‌وجوی نمادهای workspace (`:lua vim.lsp.buf.workspace_symbol()`، `:Telescope lsp_dynamic_workspace_symbols`): `@/` مسیرهای request mapping را نشان می‌دهد (`@/hello -- GET`)، `@+` beanها را و `@` annotationها را. `:SpringBoot` می‌پرسد کدام فهرست را می‌خواهید و آن را در picker باز می‌کند (`:SpringBoot Beans`، `:SpringBoot RequestMappings`).
- **jdtls** با jarهای افزونهٔ این ابزارها به‌عنوان bundle اجرا می‌شود، پس سرور Spring کلاس‌پث پروژه را از jdtls می‌گیرد (یک بار یک فایل `.java` از پروژه را باز کنید تا jdtls آن را import کند).
- **`<leader>R`** در پروژه‌های Spring Boot کنار کارهای معمول Maven و Gradle، `mvn spring-boot:run` / `gradle bootRun` و `mvn spring-boot:test-run` / `gradle bootTestRun` را هم دارد (اجرای برنامه با کلاس‌پث تست، برای Testcontainers). `mvn test` / `gradle test` و neotest تست‌ها را اجرا می‌کنند.

تنظیمات spring-boot.nvim در `config.spring_boot` قرار می‌گیرد (مثلاً `ls_path` برای سروری بیرون از Mason، `log_file`، یا `project_filter` برای اجرا در پروژه‌های دیگر). `:checkhealth codeart` می‌گوید سرور نصب شده است یا نه. سرور Java 21 یا تازه‌تر می‌خواهد که Java 25 مورد نیاز jdtls آن را پوشش می‌دهد.

### ‏IntelliJ LSP برای Java و Kotlin {#intellij-lsp}

‏[intellij-lsp.nvim](https://github.com/JetBrains/intellij-lsp.nvim) از جت‌برینز یک کلاینت Neovim برای بستهٔ `intellij-server` جت‌برینز است: یک سرور زبان برای Java و Kotlin با ایندکس‌گذاری، پیمایش، diagnostics، تکمیل خودکار، quick fix و refactoring، type hierarchy و call hierarchy، قالب‌بندی، اجرا/اشکال‌زدایی و git. جت‌برینز آن را **pre-alpha** می‌داند: گزینه‌ها، دستورها و کلیدها ممکن است بین نسخه‌ها تغییر کنند. به Neovim 0.11 یا تازه‌تر و حدود ۲ گیگابایت حافظهٔ آزاد برای سرور نیاز دارد. افزونه در اولین اجرا بستهٔ مناسب پلتفرم شما را دانلود می‌کند (`curl` و `tar` یا `unzip`). این بسته محصول جداگانه‌ای از جت‌برینز است: هر نسخه با یک دورهٔ آزمایشی رایگان ۳۰ روزه شروع می‌شود و پس از آن به اشتراک IntelliJ IDEA Ultimate نیاز دارد.

به‌طور **پیش‌فرض خاموش** است. آن را برای هر بسته جداگانه انتخاب کنید:

```lua
M.config = {
  language_packs = {
    java = { lsp = "intellij" },   -- به جای jdtls
    kotlin = { lsp = "intellij" }, -- به جای kotlin_lsp
    -- پس از خواندن EULA.txt بسته، اگر آن را می‌پذیرید:
    -- java = { lsp = "intellij", intellij_accept_eula = true },
  },
}
```

سپس Neovim را دوباره اجرا کنید و `:Lazy install` را بزنید.

- **فقط سروری که انتخاب کرده‌اید اجرا می‌شود.** با `java.lsp = "intellij"`، ‏jdtls نصب و اجرا نمی‌شود (حتی توسط mason-lspconfig اگر از قبل نصب باشد) و nvim-jdtls بارگذاری نمی‌شود، پس کلیدهای `<leader>lj` وجود ندارند. با `kotlin.lsp = "intellij"`، ‏kotlin_lsp و kotlin-debug-adapter نصب نمی‌شوند. بسته‌ای که پیش‌فرض خود را نگه می‌دارد سرور خودش را نگه می‌دارد: افزونه فقط filetype بسته‌هایی را پوشش می‌دهد که آن را انتخاب کرده‌اند.
- **توافق‌نامهٔ مجوز (EULA).** پیش از اجرای اولین سرور، افزونه منطقهٔ شما را می‌پرسد، EULA بسته را نشان می‌دهد (`a` آن را می‌پذیرد) و می‌پرسد آیا آمار استفاده فرستاده شود. CodeArt هرگز EULA را به جای شما نمی‌پذیرد. اگر `EULA.txt` داخل بستهٔ دانلودشده را خواندید و آن را می‌پذیرید، `intellij_accept_eula = true` در بسته‌ای که از افزونه استفاده می‌کند `accept_eula = true` را به افزونه می‌دهد تا دیگر نپرسد. بدون رابط کاربری (`--headless`) افزونه تا پذیرفته نشدن EULA هیچ سروری را اجرا نمی‌کند. `:IntellijLspLicense setup` دوباره می‌پرسد.
- **اجرا و اشکال‌زدایی** از راه خود افزونه انجام می‌شود که آداپتور nvim-dap خودش (`intellij_jvm`) را ثبت می‌کند: لنزهای Run / Debug روی کلاس‌های main و تست‌های JUnit یا TestNG، ‏`:IntellijLspRun`، ‏`:IntellijLspTest` و `:IntellijLspTestDebug`. کلیدهای اشکال‌زدایی CodeArt (`<leader>d...`، ‏`<F5>` برای ادامه) روی نشست‌های آن کار می‌کنند. برای Java، تا وقتی این افزونه سرور است آداپتور اشکال‌زدایی jdtls تنظیم نمی‌شود.
- **کلیدها.** کلیدهای `<leader>` خود افزونه مختص بافرند و در فایل‌های Java و Kotlin گروه‌های `<leader>b` (بافر)، `<leader>d` (اشکال‌زدایی) و `<leader>t` (ترمینال) CodeArt را پنهان می‌کردند، پس CodeArt آن‌ها را خاموش می‌کند (`keymaps = false`). به جای آن‌ها دستورهایش کار می‌کنند: `:IntellijLspTypeHierarchy`، ‏`:IntellijLspCallHierarchy`، ‏`:IntellijLspSymbols`، ‏`:IntellijLspReferences`، ‏`:IntellijLspFormat` و بقیه. `keymaps = true` یا `{ prefix = "<localleader>" }` در `config.intellij_lsp` آن‌ها را دوباره روشن می‌کند.
- **رنگ‌بندی.** CodeArt مقدار `colorscheme = false` را می‌گذارد تا افزونه طرح islands-dark خودش را اعمال نکند.
- **گزینه‌های** افزونه (`server_path` برای بستهٔ خودتان، `default_sdk`، `region`، `data_sharing` و ...) در `config.intellij_lsp` قرار می‌گیرند و روی گزینه‌های CodeArt ادغام می‌شوند. `filetypes` و `accept_eula` در آنجا نادیده گرفته می‌شوند: بسته‌هایی که افزونه را انتخاب کرده‌اند filetypeها را تعیین می‌کنند و فقط `intellij_accept_eula` توافق‌نامه را می‌پذیرد.
- **Spring Boot** (`java.spring`) از راه jdtls و spring-boot.nvim کار می‌کند، پس تا وقتی `java.lsp = "intellij"` است خاموش می‌ماند.
- `:checkhealth codeart` می‌گوید کدام بسته‌ها از افزونه استفاده می‌کنند، آیا نصب شده و آیا گزینهٔ پذیرش EULA تنظیم شده است. `:checkhealth intellij-lsp` سرور، مجوز آن و رضایتی را که با آن شروع شده نشان می‌دهد.

### Python: چند پروژه با هم {#python}

از workspace چندریشه‌ای VS Code آمده‌اید، یا روی یک برنامه و کتابخانه‌ای که import می‌کند هم‌زمان کار می‌کنید؟ Neovim را در یکی از آن‌ها باز کنید و بقیه را در `extra_roots` بنویسید:

```lua
M.config = {
  language_packs = {
    python = { extra_roots = { "../shared-lib", "~/work/api" } },
  },
}
```

مسیرها مطلق هستند، با `~` شروع می‌شوند، یا نسبت به پوشه‌ای هستند که Neovim در آن باز شده است؛ پوشه‌هایی که وجود ندارند کنار گذاشته می‌شوند. basedpyright آن‌ها را به‌عنوان `extraPaths` می‌گیرد (پس `import shared_lib` به سورس می‌رسد، نه به یک بستهٔ ناموجود) و به‌عنوان workspace folderهای اضافه، پس آن‌ها را index می‌کند: رفتن به تعریف (`gd`)، references، hover و جست‌وجوی نمادهای workspace (`:lua vim.lsp.buf.workspace_symbol()`) همهٔ پروژه‌ها را پوشش می‌دهند و import از ریشه‌ای دیگر دیگر «resolve نشده» گزارش نمی‌شود. پروژه‌ای که با `pip install -e` / `uv pip install -e` در virtual environment شما نصب شده بدون این هم کار می‌کند؛ `extra_roots` برای پوشه‌هایی است که نصب نشده‌اند.

**جست‌وجو در همهٔ ریشه‌ها.** `<leader>fw` و `<leader>ff` در پوشهٔ کاری جست‌وجو می‌کنند. برای جست‌وجو در همهٔ ریشه‌ها در `user/keymaps.lua` کلید اضافه کنید؛ `require("codeart.languages.util").python_roots(true)` پوشهٔ کاری و بعد `extra_roots` را برمی‌گرداند:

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

برای یک بار، `:lua vim.lsp.buf.add_workspace_folder("~/other-project")` تا وقتی Neovim باز است یک پوشه به سرورهای بافر فعلی اضافه می‌کند (`:lua vim.lsp.buf.list_workspace_folders()` آن‌ها را نشان می‌دهد). تنظیمات `basedpyright` خودتان در `config.lsp` همچنان بر `extra_roots` مقدم است.

### Swift {#swift}

بستهٔ `swift` از ابزارهای toolchain خود Swift استفاده می‌کند، پس اول Swift را نصب کنید: در macOS برنامهٔ Xcode یا Command Line Tools (`xcode-select --install`)، در Linux و Windows از [swift.org](https://www.swift.org/install/) (swiftly). سرور sourcekit-lsp از PATH اجرا می‌شود (اگر فقط Xcode آن را داشته باشد، از راه `xcrun`) و فقط برای فایل‌های Swift؛ C، C++ و Objective-C همچنان با clangd از بستهٔ `cpp` هستند. قالب‌بندی با `swift format` است که از Swift 6 بخشی از toolchain است (برای Swift قدیمی‌تر، `swift = { "swift_format" }` را در `config.conform.formatters_by_ft` بگذارید و swift-format را نصب کنید). دیباگ با `lldb-dap` همان toolchain است که نوع‌های Swift را بهتر از همه می‌شناسد؛ اگر toolchain آن را نداشته باشد، codelldb از Mason.

sourcekit-lsp در یک Swift package (`Package.swift`) بهترین کار را می‌کند: یک بار `swift build` بزنید تا package و وابستگی‌هایش را index کند. برای پروژهٔ Xcode (`.xcodeproj`) برنامهٔ [xcode-build-server](https://github.com/SolaWing/xcode-build-server) را نصب کنید و در پروژه `xcode-build-server config` را اجرا کنید تا فایل `buildServer.json` که sourcekit-lsp می‌خواند ساخته شود. `<leader>R` در یک package گزینه‌های `swift build`، `swift run` و `swift test` و برای یک اسکریپت `swift <file>` را پیشنهاد می‌دهد.

### R {#r}

بستهٔ `r` به R روی PATH نیاز دارد ([CRAN](https://cran.r-project.org/)، `brew install r`، `sudo apt install r-base r-base-dev`). Mason سرور [languageserver](https://github.com/REditorSupport/languageserver) را با همین R نصب می‌کند، پس تکمیل خودکار، hover، رفتن به تعریف، خطاهای lintr و قالب‌بندی با styler در فایل‌های `.R`، `.Rmd` و Quarto کار می‌کند. در پروژه‌ای که `air.toml` (یا `.air.toml`) دارد، [air](https://github.com/posit-dev/air)، قالب‌بند سریع Posit، هنگام ذخیره قالب‌بندی می‌کند. بدون R این بسته ساکت می‌ماند: چیزی اجرا نمی‌شود و `:checkhealth codeart` می‌گوید چه چیزی کم است.

افزونهٔ [R.nvim](https://github.com/R-nvim/R.nvim) کنسول R را اضافه می‌کند، روی local leader (`\`، مگر این‌که `maplocalleader` را عوض کرده باشید):

| کلیدها | کارشان |
|--------|--------|
| `\rf` | R را در یک terminal کناری اجرا می‌کند (`\rq` آن را می‌بندد) |
| `\l` / `\d` | خط فعلی را می‌فرستد (`\d` به خط بعد هم می‌رود) |
| `\ss` | انتخاب را می‌فرستد (در حالت visual) |
| `\pp` / `\aa` | پاراگراف / کل فایل را می‌فرستد |
| `\cc` | chunk فعلی R Markdown یا Quarto را می‌فرستد |
| `\ro` | object browser (data frameها، listها و تابع‌های جلسهٔ R) |
| `\rh` / `\rp` | راهنما / چاپ شیء زیر مکان‌نما |
| `\kr` | فایل R Markdown یا Quarto را render می‌کند |

R.nvim بار اول که R را اجرا می‌کند دو ابزار کوچک (rnvimserver و بستهٔ nvimcom در R) را می‌سازد و برای این کار make و یک کامپایلر C لازم دارد (در Windows برنامهٔ Rtools). language server خود R.nvim خاموش است تا تکمیل خودکار و خطاها فقط از یک سرور بیایند؛ تنظیمات R.nvim در `config.r_nvim` قرار می‌گیرد و `language_packs.r.r_nvim = false` آن را خاموش می‌کند. `<leader>R` گزینه‌های `Rscript <file>` و render فایل R Markdown، و در یک بستهٔ R (فایل `DESCRIPTION`) گزینه‌های `R CMD INSTALL .`، `R CMD build .` و `testthat::test_local()` را پیشنهاد می‌دهد.

### Lua {#lua}

بستهٔ `lua` (بستهٔ پیش‌فرض) دو language server دارد؛ `language_packs.lua.lsp` یکی را انتخاب می‌کند و فقط همان نصب و اجرا می‌شود:

```lua
M.config = {
  language_packs = {
    lua = { lsp = "lua_ls" }, -- or "emmylua_ls"
  },
}
```

- **`"lua_ls"` (پیش‌فرض)**: ‏[lua-language-server](https://luals.github.io/) (بستهٔ `lua-language-server` در Mason).
- **`"emmylua_ls"`**: ‏[EmmyLuaLs](https://github.com/EmmyLuaLs/emmylua-analyzer-rust)، یک language server برای Lua که با Rust نوشته شده است (بستهٔ `emmylua_ls` در Mason؛ نام سرور در nvim-lspconfig هم `emmylua_ls` است). فایل تنظیمات خودش، `.emmyrc.json` یا `.emmyrc.lua`، و همچنین `.luarc.json` مربوط به lua_ls را می‌خواند. inlay hint و code lens مثل lua_ls روشن هستند.

اگر هر دو در Mason نصب باشند (بعد از تغییر سرور)، آن یکی اجرا نمی‌شود. بقیهٔ بسته تغییری نمی‌کند: stylua در پروژه‌هایی که `stylua.toml` دارند قالب‌بندی می‌کند (جاهای دیگر خود سرور)، local-lua-debugger دیباگ می‌کند و neotest-plenary تست‌های plenary را اجرا می‌کند. مقدار ناشناخته برای `lsp` بعد از شروع و در `:checkhealth codeart` گزارش می‌شود و lua_ls به کار می‌رود. `:checkhealth codeart` می‌گوید کدام سرور استفاده می‌شود.

### Erlang {#erlang}

بستهٔ `erlang` دو language server دارد؛ `language_packs.erlang.server` یکی را انتخاب می‌کند و فقط همان نصب و اجرا می‌شود:

```lua
M.config = {
  language_packs = {
    erlang = { server = "elp" }, -- یا "erlangls"
  },
}
```

- **`"elp"` (پیش‌فرض)**: [Erlang Language Platform](https://whatsapp.github.io/erlang-language-platform/) از WhatsApp (پکیج `elp` در Mason). تکمیل، رفتن به تعریف، ارجاع‌ها، تغییر نام، code actionها و diagnosticها (مال خودش، کامپایلر و در پروژه‌های rebar3 نوع‌های [eqwalizer](https://github.com/WhatsApp/eqwalizer)). نسخهٔ Mason برای OTP 27 ساخته شده (روی OTP 28 هم کار کرد). `erl` باید روی PATH باشد. ELP قالب‌بندی نمی‌کند.
- **`"erlangls"`**: [Erlang LS](https://erlang-ls.github.io/) (پکیج `erlang-ls` نسخهٔ 1.1.0 در Mason). خودش فایل‌های Erlang را قالب‌بندی می‌کند. مخزنش در ۲۰۲۵ بایگانی شد و nvim-lspconfig تنظیم `erlangls` را حذف کرد (به همین دلیل LazyVim به ELP رفت)؛ اما Mason هنوز آن را می‌سازد (با rebar3، پس rebar3 باید روی PATH باشد) و CodeArt تنظیم سرور را خودش می‌آورد. اگر پروژه `erlang_ls.config` نداشته باشد هنگام شروع یک بار این را می‌گوید؛ پیش‌فرض‌ها کار می‌کنند. اگر به قالب‌بندی‌اش یا امکاناتی که ELP هنوز ندارد نیاز دارید آن را انتخاب کنید.

اگر هر دو در Mason نصب باشند (بعد از عوض کردن تنظیم)، دیگری اجرا نمی‌شود. قالب‌بندی با [erlfmt](https://github.com/WhatsApp/erlfmt) انجام می‌شود اگر روی PATH باشد (پکیج Mason ندارد: escript آن را با `rebar3 as release escriptize` بسازید، یا `{project_plugins, [erlfmt]}` را به `rebar.config` اضافه کنید و `rebar3 fmt` را اجرا کنید)؛ بدون آن Erlang LS قالب‌بندی می‌کند و ELP فایل را دست نمی‌زند. `<leader>R` در پروژه‌ای با `rebar.config` کارهای `rebar3 compile`، `rebar3 shell`، `rebar3 eunit`، `rebar3 ct` و `rebar3 dialyzer` را دارد، برای escript کار `escript <file>` و برای ماژولی بیرون از پروژه `erl <file>` (کامپایل ماژول و فراخوانی `main/0`). این بسته دیباگر ندارد: edb در Mason فقط برای OTP 27 ساخته شده و els_dap هم همراه Erlang LS کنار رفت. `:checkhealth codeart` می‌گوید کدام سرور در حال استفاده است و آیا `erl` و `rebar3` نصب‌اند.

### Clojure و Lispها {#clojure}

بستهٔ `clojure` برای فایل‌های Clojure، ClojureScript و EDN سرور [clojure-lsp](https://clojure-lsp.io/) را اجرا می‌کند (پکیج `clojure-lsp` در Mason که یک برنامهٔ native است): تکمیل، رفتن به تعریف، ارجاع‌ها، تغییر نام و refactorها به شکل code action، خطاهای [clj-kondo](https://github.com/clj-kondo/clj-kondo) و قالب‌بندی [cljfmt](https://github.com/weavejester/cljfmt) (فایل `.cljfmt.edn` پروژه را می‌خواند). پارسرهای treesitter برای Clojure، Common Lisp و Fennel هم نصب می‌شوند. نام‌های `lisp`، `fennel` و `fnl` همین بسته را انتخاب می‌کنند، پس `languages = { "fennel" }` هم کار می‌کند.

**REPL با Conjure.** [Conjure](https://github.com/Olical/conjure) کد را در یک REPL در حال اجرا اجرا می‌کند و نتیجه را در یک پنجرهٔ کوچک log کنار کدتان نشان می‌دهد. فقط به فایل‌های Clojure، Fennel و Common Lisp وصل می‌شود (نه Python، Lua و R که خودش هم پشتیبانی می‌کند). در پروژه یک nREPL اجرا کنید؛ Conjure از راه فایل `.nrepl-port` که سرور می‌نویسد وصل می‌شود:

- `<leader>R` دستور `lein repl` (پروژهٔ Leiningen) یا `clojure nREPL` (پروژهٔ `deps.edn`) را پیشنهاد می‌دهد. دومی nREPL را با [cider-nrepl](https://github.com/clojure-emacs/cider-nrepl) بالا می‌آورد تا تکمیل و مستندات Conjure کار کنند و لازم نیست در پروژه‌تان alias جدا بنویسید.
- **Fennel** فقط `fennel` را روی PATH می‌خواهد: Conjure در اولین ارزیابی خودش آن را اجرا می‌کند. **Common Lisp** به یک سرور Swank روی پورت 4005 وصل می‌شود. یکی را در Lisp خود بالا بیاورید، مثلاً در `sbcl` با Quicklisp: `(ql:quickload :swank)` و بعد `(swank:create-server :port 4005 :dont-close t)`. Conjure هنگام ارزیابی وصل می‌شود و `:ConjureConnect` دوباره وصل می‌کند.
- کلیدها روی local leader هستند (`\`، مگر این‌که `maplocalleader` را عوض کرده باشید):

| کلیدها | کارشان |
|--------|--------|
| `\ee` / `\er` | فرم زیر مکان‌نما / بیرونی‌ترین فرم («root») را اجرا می‌کند |
| `\eb` / `\ef` | بافر / یک فایل را اجرا می‌کند |
| `\E` | انتخاب (در حالت visual) یا یک motion را اجرا می‌کند |
| `\ew` | کلمهٔ زیر مکان‌نما را اجرا می‌کند |
| `\lg` / `\ls` / `\lv` | log را باز و بسته / در split / در split عمودی باز می‌کند |
| `\lr` | log را پاک می‌کند |

کلید `K` همان hover سرور زبان می‌ماند (جست‌وجوی مستندات خود Conjure خاموش است تا با آن تداخل نکند). تنظیمات Conjure در `config.conjure` می‌روند، بدون پیشوند `conjure#` (`conjure = { ["log#hud#enabled"] = false }` همان `vim.g["conjure#log#hud#enabled"]` است). برای Fennel یک فرایند `fennel` اجرا می‌شود؛ برای استفاده از [nfnl](https://github.com/Olical/nfnl) بنویسید `config.conjure = { ["filetype#fennel"] = "conjure.client.fennel.nfnl" }`.

**ویرایش ساختاری با nvim-paredit.** [nvim-paredit](https://github.com/julienvincent/nvim-paredit) کد را با treesitter به شکل فرم ویرایش می‌کند (خودش هرگز پرانتزها را متعادل نمی‌کند):

| کلیدها | کارشان |
|--------|--------|
| `>)` / `<)` | slurp / barf به جلو: عنصر بعدی را داخل می‌کشد یا آخرین عنصر را بیرون می‌اندازد |
| `<(` / `>(` | slurp / barf به عقب |
| `>e` / `<e` | عنصر را به راست / چپ می‌کشد |
| `>f` / `<f` | فرم را به راست / چپ می‌کشد |
| `\o` / `\O` | فرم / عنصر را raise می‌کند (جای والدش می‌نشیند) |
| `\@` | splice: پرانتزهای دور مکان‌نما را برمی‌دارد |
| `af` / `if`، `ae` / `ie` | text object: یک فرم، یک عنصر |

در بافرهای Lisp، کلیدهای `W`، `B` و `E` عنصر به عنصر حرکت می‌کنند و `(` / `)` به ابتدا و انتهای فرمِ دربرگیرنده می‌پرند. تنظیماتش در `config.nvim_paredit` می‌رود (مثلاً `nvim_paredit = { use_default_keys = false }`).

nvim-autopairs در بافرهای Lisp برای `'` و `` ` `` جفت نمی‌سازد، چون آن‌جا برای quote کردن کد هستند. `<leader>R` این‌ها را هم پیشنهاد می‌دهد: `lein run`، `lein test` و `lein uberjar`، `clojure -M <file>` برای اسکریپت بیرون از پروژهٔ Leiningen، `bb <file>` برای فایل `.bb`، `fennel <file>` و `sbcl --script <file>`. این بسته جز clojure-lsp چیزی از Mason لازم ندارد، اما REPL و کارها به [Clojure CLI](https://clojure.org/guides/install_clojure) یا [Leiningen](https://leiningen.org/) نیاز دارند و هر دو JDK می‌خواهند؛ `:checkhealth codeart` می‌گوید چه چیزی کم است. سرور زبان Fennel در بسته نیست (fennel-ls به LuaRocks نیاز دارد)؛ Fennel هایلایت، Conjure و paredit دارد.

**پوشه‌های کش.** clojure-lsp و clj-kondo کش خود را در پوشهٔ پروژه می‌نویسند: `.lsp/.cache/` و `.clj-kondo/.cache/` (به‌علاوهٔ پوشه‌هایی که clj-kondo از وابستگی‌ها به `.clj-kondo/` وارد می‌کند). کش‌ها را از git بیرون نگه دارید، ولی `.lsp/config.edn` و `.clj-kondo/config.edn` را اگر دارید نگه دارید، چون تنظیمات پروژهٔ شما هستند:

```gitignore
# clojure-lsp and clj-kondo caches
.lsp/.cache/
.clj-kondo/.cache/
.clj-kondo/*/
```

`language_packs.clojure.conjure = false` و `language_packs.clojure.paredit = false` این دو افزونه را خاموش می‌کنند.

### وب: بررسی `tsconfig.json` {#web}

در مونو‌ریپوها یا پروژه‌هایی با زنجیرهٔ `extends`، [tsconfig-lens.nvim](https://github.com/harukikuri/tsconfig-lens.nvim) نشان می‌دهد کدام `tsconfig.json` روی بافر JS/TS فعلی اعمال می‌شود. آن را به‌صورت اختیاری در `user/plugins/tsconfig-lens.lua` اضافه کنید:

```lua
return {
  "harukikuri/tsconfig-lens.nvim",
  ft = { "typescript", "typescriptreact", "javascript", "javascriptreact" },
  cmd = { "TsconfigLens" },
  opts = {},
}
```

### چارت‌های Helm {#helm}

بستهٔ `yaml` چارت‌های Helm را می‌شناسد: فایل‌های `.yaml` و `.tpl` داخل پوشهٔ `templates/` یک چارت (پوشه‌ای کنار `Chart.yaml`) و فایل `NOTES.txt` آن، به جای `yaml` نوع فایل `helm` می‌گیرند. در این فایل‌ها [helm_ls](https://github.com/mrjosh/helm-ls) عبارت‌های `{{ .Values.* }}`، `.Release`، `.Chart` و توابع قالب را تکمیل و بررسی می‌کند، توضیح hover و رفتن به تعریف در `values.yaml` دارد، و parser درخت‌نحو `helm` نحو قالب را رنگ‌آمیزی می‌کند. yamlls روی فایل‌های YAML ساده (`values.yaml`، `Chart.yaml`) می‌ماند، چون قالب‌های Go در آن فقط خطای اشتباه می‌سازند؛ helm_ls برای بخش‌های YAML یک قالب خودش yamlls را اجرا می‌کند.

`<leader>R` در یک چارت `helm lint` و `helm template .` را پیشنهاد می‌دهد؛ هر دو به برنامهٔ `helm` روی PATH نیاز دارند.

## تنظیمات شما اولویت دارند

بسته‌ها یک لایهٔ پایه‌اند و هر چه خودتان تنظیم کنید روی آن‌ها اعمال می‌شود:

- `config.conform.formatters_by_ft`: برای هر filetype که بنویسید، جای قالب‌بندهای بسته را می‌گیرد.
- `config.lint.linters_by_ft`: همین قاعده برای lintها.
- `config.lsp`: بعد از تنظیمات پیش‌فرض بسته‌ها اجرا می‌شود؛ پس `vim.lsp.config(...)` شما برنده است و `vim.lsp.enable("ruff", false)` یک سرور بسته را خاموش می‌کند.
- پیکربندی‌های اجرای دیباگر: بسته فقط برای filetypeهایی پیکربندی اضافه می‌کند که هنوز پیکربندی ندارند.

```lua
M.languages = { "python", "web" }

M.config = {
  conform = {
    formatters_by_ft = {
      python = { "black" }, -- به جای ruff format
    },
  },
}
```

## بسته‌های خودتان

یک فایل در پوشهٔ `user/languages/` بگذارید (مثلاً `~/.config/nvim/user/languages/ocaml.lua`). نام فایل همان نام بسته است. این پوشه هم مثل بقیهٔ `user/` از دید git نادیده گرفته می‌شود و `:CodeArtUpdate` به آن دست نمی‌زند. (CodeArt 2.7 و قبل‌تر بسته‌ها را از `languages/` کنار `init.lua` می‌خواند؛ 2.8 آن‌ها را منتقل می‌کند.)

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

فایلی هم‌نام یکی از بسته‌های همراه (مثلاً `user/languages/python.lua`) جای آن بسته را می‌گیرد.

بسته می‌تواند فیلد `run` هم داشته باشد: قالب‌های اجرا و ساخت که `:CodeArtRun` و `:CodeArtBuild` پیشنهاد می‌دهند؛ صفحهٔ [اجرا و ساخت پروژه](running.md) را ببینید. بستهٔ اصلی را از `lua/codeart/languages/` کپی کنید و هر چه لازم است تغییر دهید.

همهٔ بسته‌ها هنگام شروع بررسی می‌شوند. بسته‌ای که بارگذاری نشود یا فیلد نادرست داشته باشد کنار گذاشته می‌شود (یا بستهٔ همراه به جای آن استفاده می‌شود) و یک هشدار مشکلات را فهرست می‌کند. فهرست کامل فیلدها در [نسخهٔ انگلیسی همین صفحه](https://artart222.github.io/CodeArt/language-packs/#pack-fields) آمده است.
