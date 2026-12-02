# دیباگ

CodeArt با [nvim-dap](https://github.com/mfussenegger/nvim-dap) و [nvim-dap-ui](https://github.com/rcarriga/nvim-dap-ui) دیباگ می‌کند. هر دو اولین بار که کلید دیباگ را بزنید بارگذاری می‌شوند، پس هزینه‌ای برای زمان شروع ندارند. دیباگرها از [بسته‌های زبان](language-packs.md) می‌آیند: بستهٔ یک زبان را روشن کنید تا دیباگر آن نصب و تنظیم شود.

## شروع سریع

1. فایلی از زبانی باز کنید که بسته‌اش روشن است (مثلاً یک فایل Python با `languages = { "python" }`).
2. مکان‌نما را روی یک خط ببرید و `<F9>` (یا `<leader>dbt`) را بزنید تا breakpoint گذاشته شود.
3. `<F5>` (یا `<leader>dc`) را بزنید و یک پیکربندی اجرا را انتخاب کنید.
4. با `<F10>` (step over)، `<F11>` (step into) و `<S-F11>` (step out) قدم بزنید. `<leader>du` رابط DAP را باز می‌کند و `<leader>de` عبارت زیر مکان‌نما یا متن انتخاب‌شده را ارزیابی می‌کند.
5. `<leader>dt` جلسه را متوقف می‌کند و `<leader>dl` آخرین پیکربندی را دوباره اجرا می‌کند.

همهٔ کلیدهای دیباگ در صفحهٔ [کلیدهای میانبر](keymaps.md) هستند.

برای دیباگ یک تست، مکان‌نما را داخل آن ببرید و `<leader>Td` (`:CodeArtTest debug`) را بزنید؛ neotest آن را با همان دیباگر اجرا می‌کند. صفحهٔ [اجرای تست‌ها](testing.md).

## برای هر زبان

| بسته | دیباگر | پیکربندی‌های اجرا |
|------|--------|-------------------|
| `python` | debugpy | اجرای فایل؛ اجرای فایل با آرگومان. اگر `$VIRTUAL_ENV`، `$CONDA_PREFIX`، `./.venv` یا `./venv` باشد از همان استفاده می‌کند |
| `web` | js-debug (`pwa-node`) | اجرای فایل با Node.js؛ اتصال به یک پروسهٔ Node.js |
| `lua` | local-lua-debugger | اجرای فایل Lua با luajit (یا lua) |
| `go` | delve | دیباگ پکیج؛ دیباگ فایل؛ دیباگ تست‌ها |
| `rust` | codelldb | مسیر برنامه را می‌پرسد (`target/debug/...`)؛ اول `cargo build` بزنید |
| `cpp` | codelldb | مسیر برنامه را می‌پرسد؛ با `-g` کامپایل کنید |
| `java` | java-debug از طریق jdtls | اجرای کلاس main؛ اول یک فایل `.java` باز کنید تا jdtls اجرا شود |
| `bash` | bash-debug-adapter | اجرای فایل (با mason-nvim-dap) |
| `csharp` | netcoredbg | مسیر `.dll` را می‌پرسد (با mason-nvim-dap)؛ اول `dotnet build` بزنید |
| `php` | php-debug-adapter (Xdebug) | گوش دادن به Xdebug (پورت 9003)؛ اجرای فایل با Xdebug. افزونهٔ Xdebug باید روی PHP نصب باشد |
| `zig` | codelldb | مسیر برنامه را می‌پرسد (`zig-out/bin/...`)؛ اول `zig build` بزنید |
| `ruby` | rdbg (gem debug) | اجرای فایل؛ اجرای فایل با bundle exec؛ RSpec فایل فعلی؛ اتصال به rdbg (پورت 12345) |
| `kotlin` | kotlin-debug-adapter | اجرای کلاس main (نامش را می‌پرسد، مثلاً `com.example.AppKt`)؛ اتصال (پورت 5005). اول با Gradle یا Maven بسازید |
| `powershell` | PowerShell Editor Services | اجرای فایل؛ اجرای فایل با آرگومان |
| `dart` | دیباگر خود SDK (`dart debug_adapter`، یا در پروژهٔ Flutter دستور `flutter debug_adapter`) | اجرای فایل (Dart)؛ اجرای برنامه (Flutter، `lib/main.dart`) |
| `elixir` | دیباگر ElixirLS (`mix_task`) | mix test؛ mix run |

پیکربندی‌هایی که خودتان برای یک filetype تعریف کنید (در `config.other_configs` یا فایل `.vscode/launch.json` پروژه) حفظ می‌شوند و بسته‌ها هیچ‌وقت آن‌ها را عوض نمی‌کنند.

## ساختن پیش از دیباگ

اگر نام یک task را در `preLaunchTask` بگذارید، پیش از شروع دیباگ اجرا می‌شود و دیباگ فقط وقتی شروع می‌شود که آن task موفق باشد. `postDebugTask` بعد از پایان دیباگ اجرا می‌شود. `"${defaultBuildTask}"` همان task ساخت پروژه است که `:CodeArtBuild` اجرا می‌کند (CMake، Cargo، `go build`، `dotnet build`، `zig build` و ...)؛ هر نام دیگری یکی از taskهای `<leader>R` است، مثل `"zig build"` یا `"cmake build"`. این taskها با [overseer.nvim](https://github.com/stevearc/overseer.nvim) اجرا می‌شوند (صفحهٔ [اجرا و ساخت پروژه](running.md))، پس خروجی‌شان در فهرست taskها (`<leader>Rl`) است.

در `.vscode/launch.json`:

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

یا در `config.other_configs`، با `preLaunchTask = "${defaultBuildTask}"` در همان پیکربندی. با `disable_plugins.overseer = true` این فیلدها نادیده گرفته می‌شوند.

## رفع مشکل

- **«Debug adapter didn't respond»**: دیباگر نصب نیست یا اجرا نشد. با `:CodeArtLanguages` ببینید چه چیزی کم است.
- **macOS اجازه می‌خواهد یا codelldb هنگام اجرا گیر می‌کند**: در System Settings ← Privacy & Security ← Developer Tools به ترمینال‌تان اجازه بدهید، یا یک بار `sudo DevToolsSecurity -enable` را اجرا کنید.
