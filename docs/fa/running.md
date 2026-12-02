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
| `go.mod` | `go build ./...`، `go run .`، `go vet ./...` (افزودهٔ CodeArt) |
| `Justfile`، `mise.toml`، `Taskfile.yml`، `Rakefile`، `mix.exs`، `composer.json`، `deno.json`، `tox.ini` | کارهای تعریف‌شده در آن‌ها |
| `.vscode/tasks.json` | همان کارهایی که VS Code اجرا می‌کند، با problem matcherهایشان |

### کدام کار build است

`:CodeArtBuild` کارهایی را برمی‌دارد که overseer به‌عنوان build علامت زده است (`cargo build`، `go build`، کارهای گروه `build` در VS Code). اگر چنین کاری نباشد به‌ترتیب دنبال `make all`، `make build` و بعد هر کاری که `build` در نامش دارد می‌گردد. اگر چیزی پیدا نشود همین را می‌گوید؛ `<leader>Rp` همچنان همهٔ کارها را نشان می‌دهد.

### پروژه‌ای که چیزی برای اجرا ندارد

اگر هیچ فایل پروژه‌ای پیدا نشود، `:CodeArtRun` پیام «No tasks to run» می‌دهد و بی‌صدا کاری نمی‌کند. یک Makefile یا اسکریپت `package.json` اضافه کنید، یا یک `.vscode/tasks.json` بنویسید.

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
