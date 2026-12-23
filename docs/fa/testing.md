# اجرای تست‌ها

CodeArt تست‌ها را از داخل ویرایشگر با [neotest](https://github.com/nvim-neotest/neotest) اجرا می‌کند. هر [بستهٔ زبان](language-packs.md) یک adapter برای neotest همراه دارد، پس تست‌های هر زبانی که روشن کنید بدون تنظیم اضافه کار می‌کنند. neotest فقط وقتی یکی از کلیدهای `<leader>T` را بزنید یا `:CodeArtTest` را اجرا کنید بارگذاری می‌شود، پس هزینه‌ای برای زمان شروع ندارد.

## شروع سریع

1. یک فایل تست باز کنید.
2. `<leader>Tn` تست زیر مکان‌نما را اجرا می‌کند و `<leader>Tf` همهٔ تست‌های فایل را.
3. کنار تست‌های موفق و ناموفق یک علامت و نتیجهٔ کوتاه در انتهای خط نشان داده می‌شود. `<leader>To` خروجی تست زیر مکان‌نما را نشان می‌دهد و `<leader>Ts` خلاصهٔ همهٔ تست‌های پروژه را باز می‌کند.

| کلید | دستور | کارکرد |
|------|-------|--------|
| `<leader>Tn` | `:CodeArtTest nearest` | اجرای تست زیر مکان‌نما (یا نزدیک‌ترین تست بالای آن) |
| `<leader>Tf` | `:CodeArtTest file` | اجرای همهٔ تست‌های این فایل |
| `<leader>Ta` | `:CodeArtTest project` | اجرای همهٔ تست‌های پروژه (پوشهٔ کاری) |
| `<leader>Tl` | `:CodeArtTest last` | اجرای دوبارهٔ آخرین تست |
| `<leader>Td` | `:CodeArtTest debug` | دیباگ نزدیک‌ترین تست (بخش «دیباگ یک تست» در پایین) |
| `<leader>Ts` | `:CodeArtTest summary` | باز و بسته کردن پنجرهٔ خلاصه |
| `<leader>To` | `:CodeArtTest output` | نمایش خروجی تست زیر مکان‌نما |
| `<leader>TO` | `:CodeArtTest panel` | باز و بسته کردن پنل خروجی (خروجی همهٔ اجراها) |
| `<leader>Tw` | `:CodeArtTest watch` | زیر نظر گرفتن فایل و اجرای دوبارهٔ تست‌هایش بعد از هر تغییر |
| `<leader>TS` | `:CodeArtTest stop` | متوقف کردن تست‌های در حال اجرا |

`:CodeArtTest` بدون آرگومان نزدیک‌ترین تست را اجرا می‌کند. دستور `:Neotest` خود neotest هم کار می‌کند. تست‌های ناموفق به‌صورت diagnostic هم در فایل دیده می‌شوند، پس با `<leader>lgj` / `<leader>lgk` بین آن‌ها جابه‌جا می‌شوید.

## برای هر زبان

| بسته | adapter | اجراکنندهٔ تست | پیش‌نیاز |
|------|---------|----------------|----------|
| `lua` | [neotest-plenary](https://github.com/nvim-neotest/neotest-plenary) | تست‌های `describe` / `it` در فایل‌های `*_spec.lua` با plenary.nvim | – (plenary.nvim از قبل نصب است). اگر پروژه `tests/minimal_init.lua` داشته باشد استفاده می‌شود |
| `python` | [neotest-python](https://github.com/nvim-neotest/neotest-python) | pytest، یا unittest اگر pytest نصب نباشد | Python؛ محیط مجازی پروژه (`VIRTUAL_ENV`، `CONDA_PREFIX`، `.venv`، `venv`) مثل دیباگر استفاده می‌شود |
| `go` | [neotest-golang](https://github.com/fredrikaverpil/neotest-golang) | `go test` | Go |
| `web` | [neotest-jest](https://github.com/nvim-neotest/neotest-jest) و [neotest-vitest](https://github.com/marilari88/neotest-vitest) | Jest یا Vitest از `node_modules` پروژه | Node.js و `npm install` در پروژه |
| `rust` | adapter افزونهٔ [rustaceanvim](https://github.com/mrcjkb/rustaceanvim) | `cargo test` از طریق rust-analyzer | cargo و rust-analyzer. تست‌ها بعد از اینکه rust-analyzer پروژه را بارگذاری کرد پیدا می‌شوند؛ اگر خلاصه درست بعد از باز کردن فایل خالی بود، فایل را ذخیره کنید |
| `cpp` | [neotest-ctest](https://github.com/orjangj/neotest-ctest) | CTest: تست‌های GoogleTest، Catch2، doctest و CppUTest که CMake ثبتشان کرده | CMake. بخش «C و C++» در پایین |
| `java` | [neotest-java](https://github.com/rcasia/neotest-java) | JUnit 5 | Java، jdtls در حال اجرا برای پروژه و یک بار `:NeotestJava setup` |
| `kotlin` | [neotest-kotlin](https://github.com/ajmal-amirzad/neotest-kotlin) | Gradle (`:module:test --tests ...`، یا `gradlew` پروژه اگر باشد) یا Maven (`-pl <module> -am`، یا `mvnw`): specهای Kotest 5 / 6، تست‌های kotlin.test و JUnit 4 / 5 / 6، نتیجه از گزارش‌های JUnit XML | JDK و Gradle یا Maven (یا wrapper پروژه). |
| `csharp` | [neotest-vstest](https://github.com/Nsidorenco/neotest-vstest) | سکوی تست .NET SDK (xUnit، NUnit، MSTest و ...) | .NET SDK (`dotnet`) |
| `php` | [neotest-phpunit](https://github.com/olimorris/neotest-phpunit) | PHPUnit (`vendor/bin/phpunit`) | PHP و `composer install` در پروژه |
| `ruby` | [neotest-rspec](https://github.com/olimorris/neotest-rspec) | RSpec (`*_spec.rb`)، در پروژهٔ Bundler با `bundle exec`. Minitest با کارهای Rakefile (`:CodeArtRun`) اجرا می‌شود | Ruby و `bundle install` در پروژه |
| `dart` | [neotest-dart](https://github.com/sidlatau/neotest-dart) | اگر Flutter نصب باشد `flutter test`، وگرنه `dart test` | SDK دارت یا فلاتر |
| `elixir` | [neotest-elixir](https://github.com/jfpedroza/neotest-elixir) | ExUnit (`mix test`) | Elixir |

بخش «Testing (neotest)» در `:checkhealth codeart` adapter هر بستهٔ فعال و وجود اجراکنندهٔ تست آن روی PATH را نشان می‌دهد.

### C و C++

- پروژه باید از CMake استفاده کند و تست‌هایش را ثبت کند، مثلاً با `gtest_discover_tests()` یا `catch_discover_tests()`.
- این adapter چیزی را build نمی‌کند؛ اول تست‌ها را build کنید (`cmake --build build`) و بعد اجرا کنید.
- فایل `CTestTestfile.cmake` باید حداکثر دو پوشه پایین‌تر از ریشهٔ پروژه باشد (مثلاً `build/` یا `build/Debug/`).
- پروژه‌های بدون CMake (Makefile ساده، Meson، Bazel) پشتیبانی نمی‌شوند.

### Java

بعد از روشن کردن بستهٔ Java یک بار `:NeotestJava setup` را اجرا کنید تا JUnit Console Launcher دانلود شود. اول یک فایل Java باز کنید تا jdtls اجرا شود؛ neotest-java مسیر کلاس‌ها را از آن می‌گیرد.

### Kotlin

neotest-kotlin تست‌ها را در فایل‌های `*Test.kt`، `*Tests.kt`، `*Spec.kt` و `*IT.kt` با Tree-sitter پیدا می‌کند: همهٔ سبک‌های spec در Kotest (هر تست تودرتو یا بلوک `context` جدا اجرا می‌شود)، `@Test` از kotlin.test، JUnit 4 و JUnit 5 / 6 (`@Nested`، `@ParameterizedTest`، `@DisplayName` و نام‌های داخل backtick). آن‌ها را با Gradle (هر ماژول با task خودش، DSL کاتلین و Groovy، configuration cache) یا Maven (فقط ماژول تست‌شده و وابستگی‌هایش؛ کلاس‌های `*IT` با Failsafe) اجرا می‌کند. خطاهای کامپایل به شکل diagnostic نشان داده می‌شوند و `<leader>Td` با nvim-dap دیباگ می‌کند. فقط فایل‌های `.kt` را می‌گیرد و neotest-java فایل‌های `.java` را نگه می‌دارد، پس پروژه‌ای با هر دو زبان با پک‌های `java` و `kotlin` کار می‌کند. نتیجه‌ها در پایان اجرا می‌آیند نه برای هر تست جدا؛ Android و Windows در خود پروژه تست نشده‌اند و Kotest 5 با Maven به Surefire 2.22 یا 3.6+ نیاز دارد. تنظیمات adapter در `config.neotest.adapter_options["neotest-kotlin"]` می‌رود (مثلاً `{ gradle = { args = { "--offline" } } }`). اجرای اول کند است چون Gradle daemon را بالا می‌آورد و کامپایل می‌کند.

### C#

نویسندهٔ neotest-dotnet (adapter قدیمی‌تر C#) دنبال نگه‌دارندهٔ جدید است و خودش neotest-vstest را پیشنهاد می‌کند؛ CodeArt هم از همین استفاده می‌کند. تنظیماتش در `vim.g.neotest_vstest` قرار می‌گیرد.

## دیباگ یک تست

`<leader>Td` نزدیک‌ترین تست را با دیباگر همان بسته اجرا می‌کند: debugpy (Python)، delve (Go)، codelldb (Rust و C/C++)، js-debug (JavaScript و TypeScript)، java-debug (Java) و netcoredbg (C#). به nvim-dap (که به‌طور پیش‌فرض روشن است) نیاز دارد. اول با `<F9>` یا `<leader>dbt` breakpoint بگذارید. صفحهٔ [دیباگ](debugging.md) را ببینید.

## تنظیمات

تنظیمات neotest در `config.neotest` قرار می‌گیرد و روی تنظیمات CodeArt ادغام می‌شود:

```lua
M.config = {
  neotest = {
    output = { open_on_run = true },
    -- تنظیمات adapter یک بسته، با نام ماژول آن
    adapter_options = {
      ["neotest-python"] = { runner = "unittest" },
      ["neotest-golang"] = { runner = "gotestsum" },
    },
  },
}
```

برای خاموش کردن neotest: `M.disable_plugins = { neotest = true }`. با این کار کلیدهای `<leader>T`، دستور `:CodeArtTest` و adapterها حذف می‌شوند.

در [بسته‌های خودتان](language-packs.md) هم می‌توانید با فیلدهای `test_plugins` و `test` یک adapter اضافه کنید؛ نمونه در [صفحهٔ Testing (انگلیسی)](https://artart222.github.io/CodeArt/testing/#adapters-in-your-own-packs) آمده است.
