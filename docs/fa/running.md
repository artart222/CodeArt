# اجرا و ساخت پروژه

CodeArt کارهای (task) پروژهٔ شما را با [overseer.nvim](https://github.com/stevearc/overseer.nvim) از داخل ویرایشگر اجرا می‌کند: ساختن (build)، اجرا کردن، یا هر اسکریپتی که پروژه از قبل تعریف کرده است. overseer فقط وقتی یکی از کلیدهای `<leader>R` را بزنید یا `:CodeArtRun` / `:CodeArtBuild` را اجرا کنید بارگذاری می‌شود، پس هزینه‌ای برای زمان شروع ندارد.

تست‌ها جدا هستند و روی `<leader>T` و `:CodeArtTest` می‌مانند (صفحهٔ [اجرای تست‌ها](testing.md)).

## شروع سریع

1. یک فایل از پروژه را باز کنید (یا با `:cd` به پوشهٔ آن بروید).
2. `<leader>Rb` پروژه را می‌سازد. CodeArt کار build را پیدا می‌کند (مثلاً `make all`، `npm run build`، `cargo build` یا `go build ./...`) و اگر چند گزینه باشد از شما می‌پرسد.
3. خروجی در فهرست کارهای overseer در پایین صفحه باز می‌شود و مکان‌نما سر جایش می‌ماند.
4. `<leader>Rr` همان کار را دوباره اجرا می‌کند.

| کلید | دستور | کارکرد |
|------|-------|--------|
| `<leader>Rr` | `:CodeArtRun` | اجرای دوبارهٔ آخرین کار، یا انتخاب یک کار اگر هنوز چیزی اجرا نشده |
| `<leader>Rp` | `:CodeArtRun pick` | انتخاب از میان همهٔ کارهای پیدا شده در پروژه |
| `<leader>Rb` | `:CodeArtBuild` | اجرای کار build |
| `<leader>Rl` | `:CodeArtRun list` | باز و بسته کردن فهرست کارها (خروجی، وضعیت، اجرای دوباره و توقف) |
| `<leader>Rq` | `:CodeArtRun quickfix` | فرستادن خروجی آخرین کار به فهرست quickfix (با `'errorformat'`) |
| `<leader>RS` | `:CodeArtRun stop` | متوقف کردن آخرین کار اگر هنوز در حال اجراست |

`:CodeArtRun last` آخرین کار را دوباره اجرا می‌کند و اگر کاری نباشد همین را می‌گوید. دستورهای خود overseer (`:OverseerRun`، `:OverseerToggle`، `:OverseerShell` و ...) هم کار می‌کنند.

## چه چیزهایی پیدا می‌شود

کارها از پوشهٔ فایل فعلی به سمت بالا جست‌وجو می‌شوند (یا از پوشهٔ کاری، اگر فایلی باز نباشد).

| فایل پروژه | کارها |
|------------|-------|
| `Makefile` | همهٔ targetهای make (`make all`، `make build` و ...) |
| `package.json` | همهٔ اسکریپت‌ها، با npm، yarn، pnpm یا bun (بسته به lock file پروژه) |
| `Cargo.toml` | `cargo build`، `cargo run`، `cargo check`، `cargo test`، `cargo clean` و ... |
| `Justfile`، `mise.toml`، `Taskfile.yml`، `Rakefile`، `mix.exs`، `composer.json`، `deno.json`، `tox.ini` | کارهای تعریف‌شده در آن‌ها |
| `.vscode/tasks.json` | همان کارهایی که VS Code اجرا می‌کند، با problem matcherهایشان |

هر [بستهٔ زبان](language-packs.md) هم قالب‌های (template) خودش را اضافه می‌کند (فیلد `run` بسته). این قالب‌ها چه بسته در `languages` باشد چه نباشد پیشنهاد می‌شوند و هر کدام فقط وقتی برنامه‌اش نصب باشد دیده می‌شود:

| بسته | از روی | کارها |
|------|--------|-------|
| `cpp` | `CMakeLists.txt` (بیرونی‌ترین) | `cmake build` (اول `build/` را با `compile_commands.json` برای clangd پیکربندی می‌کند)، `cmake configure`، `ctest`، `cmake clean`. presetها و targetها: `<leader>m` ([CMake](language-packs.md#cpp)) |
| `cpp` | فایل `.c` / `.cpp` بیرون از پروژهٔ CMake یا Make | `build and run <file>` (`cc` / `c++` یا gcc / clang) |
| `csharp` | `*.sln`، `*.slnx`، `*.csproj` | `dotnet build`، `dotnet run` و `dotnet watch` (کنار یک `.csproj`؛ `watch` برنامه‌های ASP.NET و Blazor را با هر ذخیره دوباره بارگذاری می‌کند)، `dotnet test`، `dotnet clean` |
| `java` | `pom.xml` | `mvn compile`، `mvn package`، `mvn test`، `mvn clean` (اگر پروژه `./mvnw` داشته باشد با آن) |
| `java` | `settings.gradle(.kts)`، `build.gradle(.kts)`، `gradlew` | `gradle build`، `gradle run`، `gradle test`، `gradle clean` (اگر پروژه `./gradlew` داشته باشد با آن) |
| `java` | پروژهٔ Spring Boot (`spring-boot` در `pom.xml` / `build.gradle(.kts)`) | `mvn spring-boot:run`، `mvn spring-boot:test-run`، `gradle bootRun`، `gradle bootTestRun` |
| `java` | فایل `.java` بیرون از پروژهٔ Maven یا Gradle | `java <file>` |
| `python` | فایل `.py` | `python <file>` با `.venv` / `venv` پروژه (یا `$VIRTUAL_ENV`)، یا `uv run` در پروژهٔ uv |
| `python` | `uv.lock`، `requirements.txt`، `pyproject.toml` / `setup.py`، `manage.py` | `uv sync`، `pip install -r requirements.txt`، `pip install -e .`، `manage.py runserver` |
| `go` | `go.mod` | `go build ./...`، `go run .`، `go test ./...`، `go vet ./...`؛ بیرون از ماژول `go run <file>` |
| `rust` | فایل `.rs` بیرون از پروژهٔ Cargo | `build and run <file>` (rustc) |
| `web` | فایل `.js` / `.ts`؛ `tsconfig.json` | `node <file>` (Node.js 22.18 به بعد TypeScript را هم اجرا می‌کند)؛ `tsc --noEmit` اگر TypeScript در پروژه نصب باشد |
| `lua` | فایل `.lua`؛ `stylua.toml`، `.busted`، `*.rockspec` | `nvim -l <file>`، `lua <file>`؛ `stylua --check .`، `busted`، `luarocks make` |
| `bash` | اسکریپت shell | `bash <file>`، `shellcheck <file>` |
| `docker` | `Dockerfile`؛ `compose.yaml` / `docker-compose.yml` | `docker build`، `hadolint Dockerfile`؛ `docker compose up`، `docker compose down` |
| `markdown` | `mkdocs.yml` یا `zensical.toml`؛ فایل `.md` | `mkdocs build`، `mkdocs serve` (فقط با `mkdocs.yml`)؛ `zensical build`، `zensical serve`؛ `pandoc <file> to HTML` |
| `toml` | فایل `.toml`؛ `taplo.toml` | `taplo check <file>`؛ `taplo fmt --check` |
| `yaml` | فایل `.yaml`؛ `.github/workflows/`؛ `Chart.yaml` | `yamllint <file>`؛ `actionlint`؛ `helm lint`، `helm template` |
| `sql` | فایل `.sql` | `sqruff lint <file>`، `sqlite3 :memory: < <file>`؛ اگر `$DATABASE_URL` یا `$PGDATABASE` تعریف شده باشد `psql -f <file>` |
| `php` | فایل `.php`؛ `composer.json`، `phpunit.xml`، `phpstan.neon`، `artisan` | `php <file>`؛ `composer install`، `phpunit` و `phpstan analyse` (از `vendor/bin`)، `php artisan serve` |
| `zig` | `build.zig`؛ فایل `.zig` | `zig build`، `zig build run`، `zig build test`؛ `zig run <file>` (بیرون از پروژهٔ `build.zig`)، `zig test <file>` |
| `swift` | `Package.swift`؛ فایل `.swift` | `swift build`، `swift run`، `swift test`؛ `swift <file>` (بیرون از package) |
| `ruby` | فایل `.rb`؛ `Gemfile`، `.rspec`، `bin/rails` | `ruby <file>`؛ `bundle install`، `rspec` (در پروژهٔ Bundler با `bundle exec`)، `rails server`. کارهای Rakefile را خود overseer می‌آورد |
| `kotlin` | فایل `.kt` / `.kts` بیرون از پروژهٔ Gradle یا Maven | `kotlinc <file>` (کامپایل و اجرا؛ فایل `.kts` به شکل اسکریپت اجرا می‌شود). پروژه‌های Gradle و Maven کارهای بستهٔ `java` را می‌گیرند |
| `terraform` | پوشه‌ای با فایل‌های `.tf` | `terraform init`، `terraform validate`، `terraform plan`، `terraform fmt -check -recursive` (اگر فقط OpenTofu نصب باشد با `tofu`) |
| `powershell` | فایل `.ps1`؛ فایل `*.Tests.ps1` | `pwsh <file>`؛ `Invoke-Pester` (Pester 5) |
| `vue` | `package.json` با `vue-tsc` نصب‌شده | `vue-tsc --noEmit`. اسکریپت‌های پروژه (`vite`، `vite build` و ...) از `package.json` می‌آیند |
| `dart` | `pubspec.yaml`؛ فایل `.dart` بیرون از پروژه | `dart pub get`، `dart run`، `dart test`، `dart analyze` (اگر `pubspec.yaml` از Flutter استفاده کند نسخهٔ `flutter` آن‌ها)؛ `dart run <file>` |
| `tex` | فایل `.tex`؛ فایل `.typ` | `latexmk -pdf <file>`، `latexmk -c` (بدون latexmk دستور `tectonic <file>`)؛ `typst compile <file>`، `typst watch <file>` (با typst CLI) |
| `nix` | `flake.nix`؛ `default.nix`؛ فایل `.nix` | `nix build`، `nix run`، `nix flake check`، `nix flake update`؛ `nix-build` (بدون flake)؛ `nix eval <file>` |
| `r` | `DESCRIPTION` (بستهٔ R)؛ فایل `.R`؛ فایل `.Rmd` | `R CMD INSTALL .`، `R CMD build .`، `testthat::test_local()` (با پوشهٔ `tests/testthat`)؛ `Rscript <file>`؛ `rmarkdown::render()` |
| `clojure` | `project.clj`؛ `deps.edn`؛ فایل `.clj` / `.bb` / `.fnl` / `.lisp` | `lein run`، `lein test`، `lein repl` (یک nREPL برای Conjure)، `lein uberjar`؛ `clojure nREPL` (با cider-nrepl برای Conjure) در پروژهٔ `deps.edn`؛ `clojure -M <file>` (بیرون از پروژهٔ Leiningen)، `bb <file>`، `fennel <file>`، `sbcl --script <file>` |
| `erlang` | `rebar.config`؛ یک escript؛ فایل `.erl` بیرون از پروژهٔ rebar3 | `rebar3 compile`، `rebar3 shell`، `rebar3 eunit`، `rebar3 ct`، `rebar3 dialyzer`؛ `escript <file>`؛ `erl <file>` (کامپایل ماژول و فراخوانی `main/0`) |
| `elixir` | فایل `.exs`، یا فایل `.ex` بیرون از پروژهٔ Mix | `elixir <file>`. پروژه‌های Mix همهٔ کارهای `mix` (`mix test`، `mix phx.server` و ...) را از overseer می‌گیرند |

کاری که برای یک فایل است فایلش را به خاطر می‌سپارد: `<leader>Rr` حتی بعد از رفتن به بافر دیگر همان را دوباره اجرا می‌کند.

### قالب‌ها در بسته‌های خودتان

یک بسته در `user/languages/` هم می‌تواند قالب داشته باشد:

```lua
-- user/languages/ocaml.lua
return {
  description = "OCaml",
  filetypes = { "ocaml" },
  run = {
    { name = "dune build", root = { "dune-project" }, cmd = { "dune", "build" }, tags = { "BUILD" } },
    { name = "ocaml $FILE", filetypes = { "ocaml" }, cmd = { "ocaml", "$FILE" }, tags = { "RUN" } },
  },
}
```

فیلدها: `name` (نام در فهرست)، `cmd` (فهرست، رشته‌ای که shell اجرا می‌کند، یا `function(ctx)`؛ `$FILE` فایل فعلی، `$STEM` همان مسیر بدون پسوند، `$ROOT` پوشهٔ پروژه و `$DIRNAME` نام آن)، `root` (نام فایل‌ها یا پوشه‌هایی که پروژه را نشان می‌دهند، با glob مثل `*.csproj`، یا یک تابع)، `outermost`، `filetypes`، `when`، `needs` (برنامه‌هایی که باید نصب باشند)، `cwd` (`"root"` یا `"file"`) و `tags` (`BUILD` همان است که `:CodeArtBuild` اجرا می‌کند). جدول کامل در [صفحهٔ انگلیسی](https://artart222.github.io/CodeArt/running/) آمده است.

برای اجرای چند دستور پشت سر هم، به‌جای نوشتن `a && b` از `cmd` مقدار `require("codeart.languages.util").chain({ cmd1, cmd2 })` را برگردانید: هر آرگومان را برای همان shell که taskها را اجرا می‌کند نقل‌قول می‌کند و در اولین خطا می‌ایستد، حتی در Windows PowerShell 5.1 که `&&` ندارد (`a; if ($?) { b }`). در ویندوز CodeArt اگر `pwsh` نصب باشد taskها را با آن اجرا می‌کند و وگرنه با Windows PowerShell.

### کدام کار build است

`:CodeArtBuild` کارهایی را برمی‌دارد که به‌عنوان build علامت خورده‌اند (`cargo build`، `cmake build`، `dotnet build`، `mvn compile`، `gradle build`، `go build`، `uv sync`، `pip install -r requirements.txt`، `mkdocs build`، `zensical build`، کارهای گروه `build` در VS Code). اگر چنین کاری نباشد به‌ترتیب دنبال `make all`، `make build` و بعد هر کاری که `build` در نامش دارد می‌گردد. اگر چیزی پیدا نشود همین را می‌گوید؛ `<leader>Rp` همچنان همهٔ کارها را نشان می‌دهد.

### پروژه‌ای که چیزی برای اجرا ندارد

اگر هیچ فایل پروژه‌ای پیدا نشود، `:CodeArtRun` پیام «No tasks to run» می‌دهد و بی‌صدا کاری نمی‌کند. یک Makefile یا اسکریپت `package.json` اضافه کنید، یک `.vscode/tasks.json` بنویسید، یا در یکی از بسته‌های خودتان قالب بگذارید (بالا).

## گزینه‌ها

گزینه‌های overseer در `config.overseer` قرار می‌گیرند و روی تنظیمات CodeArt ادغام می‌شوند (فهرست کارها پایین صفحه باز می‌شود):

```lua
M.config = {
  overseer = {
    task_list = { direction = "right" },
  },
}
```

برای خاموش کردن کامل این بخش (بدون کلیدهای `<leader>R` و بدون `:CodeArtRun`):

```lua
M.disable_plugins = {
  overseer = true,
}
```

`:CodeArtSetup` هم در سؤال افزونه‌های اختیاری آن را روشن یا خاموش می‌کند.
