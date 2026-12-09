# دیباگ

CodeArt با [nvim-dap](https://github.com/mfussenegger/nvim-dap) و [nvim-dap-ui](https://github.com/rcarriga/nvim-dap-ui) دیباگ می‌کند، یا اگر انتخابش کنید با [nvim-dap-view](https://github.com/igorlfs/nvim-dap-view) (بخش [انتخاب رابط](#choosing-the-ui)). هر کدام اولین بار که کلید دیباگ را بزنید بارگذاری می‌شوند، پس هزینه‌ای برای زمان شروع ندارند. دیباگرها از [بسته‌های زبان](language-packs.md) می‌آیند: بستهٔ یک زبان را روشن کنید تا دیباگر آن نصب و تنظیم شود.

## شروع سریع

1. فایلی از زبانی باز کنید که بسته‌اش روشن است (مثلاً یک فایل Python با `languages = { "python" }`).
2. مکان‌نما را روی یک خط ببرید و `<F9>` (یا `<leader>dbt`) را بزنید تا breakpoint گذاشته شود.
3. `<F5>` (یا `<leader>dc`) را بزنید و یک پیکربندی اجرا را انتخاب کنید.
4. رابط DAP با شروع جلسه باز می‌شود. با `<F10>` (step over)، `<F11>` (step into) و `<S-F11>` (step out) قدم بزنید. `<leader>du` رابط دیباگ را می‌بندد یا باز می‌کند و `<leader>de` عبارت زیر مکان‌نما یا متن انتخاب‌شده را ارزیابی می‌کند.
5. `<leader>dt` جلسه را متوقف می‌کند و `<leader>dl` آخرین پیکربندی را دوباره اجرا می‌کند.

همهٔ کلیدهای دیباگ در صفحهٔ [کلیدهای میانبر](keymaps.md) هستند.

برای دیباگ یک تست، مکان‌نما را داخل آن ببرید و `<leader>Td` (`:CodeArtTest debug`) را بزنید؛ neotest آن را با همان دیباگر اجرا می‌کند. صفحهٔ [اجرای تست‌ها](testing.md).

## برای هر زبان

| بسته | دیباگر | پیکربندی‌های اجرا |
|------|--------|-------------------|
| `python` | debugpy | اجرای فایل؛ اجرای فایل با آرگومان. اگر `$VIRTUAL_ENV`، `$CONDA_PREFIX`، `./.venv` یا `./venv` باشد از همان استفاده می‌کند |
| `web` | js-debug (`pwa-node` و `pwa-chrome`) | اجرای فایل با Node.js؛ اتصال به یک پروسهٔ Node.js؛ اجرای Chrome روی localhost؛ اتصال به Chrome (پورت 9222). فایل‌های `.vue` دو پیکربندی Chrome را می‌گیرند (بستهٔ `web` را همراه `vue` روشن کنید). بخش [فرانت‌اند در Chrome](#front-ends-in-chrome) را ببینید |
| `lua` | local-lua-debugger | اجرای فایل Lua با luajit (یا lua) |
| `go` | delve | دیباگ پکیج؛ دیباگ فایل؛ دیباگ تست‌ها |
| `rust` | codelldb | مسیر برنامه را می‌پرسد (`target/debug/...`)؛ اول `cargo build` بزنید |
| `cpp` | codelldb | مسیر برنامه را می‌پرسد؛ با `-g` کامپایل کنید |
| `java` | java-debug از طریق jdtls | اجرای کلاس main؛ اول یک فایل `.java` باز کنید تا jdtls اجرا شود |
| `bash` | bash-debug-adapter | اجرای فایل (با mason-nvim-dap) |
| `csharp` | netcoredbg | NetCoreDbg: Launch مسیر `.dll` را می‌پرسد (با mason-nvim-dap)؛ اول `dotnet build` بزنید. بخش [.NET](#net) را ببینید |
| `php` | php-debug-adapter (Xdebug) | گوش دادن به Xdebug (پورت 9003)؛ اجرای فایل با Xdebug. افزونهٔ Xdebug باید روی PHP نصب باشد |
| `zig` | codelldb | مسیر برنامه را می‌پرسد (`zig-out/bin/...`)؛ اول `zig build` بزنید |
| `swift` | lldb-dap (از toolchain؛ اگر نباشد codelldb) | مسیر برنامه را می‌پرسد (`.build/debug/...`)؛ اول `swift build` بزنید |
| `ruby` | rdbg (gem debug) | اجرای فایل؛ اجرای فایل با bundle exec؛ RSpec فایل فعلی؛ اتصال به rdbg (پورت 12345) |
| `kotlin` | kotlin-debug-adapter | اجرای کلاس main (نامش را می‌پرسد، مثلاً `com.example.AppKt`)؛ اتصال (پورت 5005). اول با Gradle یا Maven بسازید |
| `powershell` | PowerShell Editor Services | اجرای فایل؛ اجرای فایل با آرگومان |
| `dart` | دیباگر خود SDK (`dart debug_adapter`، یا در پروژهٔ Flutter دستور `flutter debug_adapter`) | اجرای فایل (Dart)؛ اجرای برنامه (Flutter، `lib/main.dart`) |
| `elixir` | دیباگر ElixirLS (`mix_task`) | mix test؛ mix run |

پیکربندی‌هایی که خودتان برای یک filetype تعریف کنید (در `config.other_configs` یا فایل `.vscode/launch.json` پروژه) حفظ می‌شوند و بسته‌ها هیچ‌وقت آن‌ها را عوض نمی‌کنند.

## launch.json، breakpointها و رابط DAP {#launch-json}

**`.vscode/launch.json`.** CodeArt فایل `launch.json` پوشهٔ کاری را می‌خواند، و اگر نبود، فایل نزدیک‌ترین پوشهٔ بالای فایلی که در آن هستید؛ پس پروژه‌ای که از یک پوشهٔ والد باز شده (یک monorepo یا `~/code`) هم پیکربندی‌هایش را دارد. `${workspaceFolder}` پوشه‌ای است که `.vscode` در آن است. `<F5>` فقط پیکربندی‌های زبان همان فایل را نشان می‌دهد (در فایلی که به هیچ‌کدام نمی‌خورد، مثل README، همه را)، و اگر فقط یکی باشد همان را اجرا می‌کند. کامنت در فایل مشکلی ندارد.

`type` هر پیکربندی VS Code با دیباگر متناظرش در CodeArt اجرا می‌شود، پس `launch.json`ای که برای VS Code نوشته شده بدون تغییر کار می‌کند:

| `type` در VS Code | اجرا با |
|-------------------|---------|
| `lldb` (CodeLLDB)، `cppdbg`، `cppvsdbg` (Microsoft C/C++) | codelldb. برای `cppdbg`، `environment` به `env` و `stopAtEntry` به `stopOnEntry` تبدیل می‌شود؛ فیلدهای مخصوص gdb (`MIMode`، `miDebuggerPath`، `setupCommands`) نادیده گرفته می‌شوند |
| `debugpy` | debugpy (`python`) |
| `go` | delve |
| `PowerShell` | PowerShell Editor Services |
| `lua-local` (Local Lua Debugger) | local-lua-debugger |
| `rdbg` | rdbg (`ruby`) |
| `node`، `chrome`، `msedge` | js-debug (`pwa-node`، `pwa-chrome`) |
| `dotnet` | netcoredbg (`coreclr`) |

`coreclr`، `python`، `java`، `kotlin`، `php`، `dart` و `mix_task` همین حالا همین نام‌ها را دارند. اگر خودتان دیباگری با یکی از این نام‌ها تنظیم کنید (مثلاً `cppdbg` با cpptools مایکروسافت)، همان استفاده می‌شود.

**breakpointها ذخیره می‌شوند.** breakpointها همراه شرط، تعداد برخورد و پیام log برای هر فایل نگه داشته می‌شوند و وقتی فایل را دوباره باز کنید برمی‌گردند، حتی در یک Neovim تازه. با ذخیرهٔ فایل، خط‌هایشان همراه ویرایش‌های شما جابه‌جا می‌شود. `<leader>dbx` (پاک کردن همهٔ breakpointها) همهٔ موارد ذخیره‌شده را فراموش می‌کند، حتی مال فایل‌هایی که باز نیستند. محل ذخیره `codeart/breakpoints.json` در پوشهٔ state نئوویم است (`:echo stdpath("state")`). باز کردن فایلی که breakpoint ذخیره‌شده دارد nvim-dap را بارگذاری می‌کند؛ بقیهٔ فایل‌ها نه.

**رابط DAP** با شروع هر جلسه باز می‌شود: متغیرها در سمت چپ (scopes، watches، call stack و breakpointها)، و خروجی برنامه (console) و REPL در پایین. بعد از پایان برنامه باز می‌ماند تا خروجی را بخوانید؛ `<leader>du` آن را می‌بندد. خطی که برنامه روی آن متوقف شده رنگی می‌شود (`DapStoppedLine`، پیوندخورده به `Visual`؛ برای تغییرش در color scheme خودتان تنظیمش کنید). برنامه‌هایی که دیباگر در ترمینال اجرا می‌کند در console رابط DAP اجرا می‌شوند.

پیش از 2.11، launch.json فقط از پوشهٔ کاری و فقط با نام‌های `type` شناخته‌شده برای nvim-dap خوانده می‌شد؛ breakpointها با خروج از بین می‌رفتند؛ رابط فقط با `<leader>du` باز می‌شد؛ و برنامه‌هایی که در ترمینال اجرا می‌شوند (مثلاً با codelldb) وقتی toggleterm.nvim روشن بود اجرا نمی‌شدند.

## انتخاب رابط {#choosing-the-ui}

nvim-dap-ui پیش‌فرض است، پس `config.dapui`، `disable_plugins.nvim_dap_ui`، `<leader>du` و `<leader>de` مثل قبل کار می‌کنند ([تعهد پایداری](stability.md)). از 2.14 می‌توانید به‌جای آن از [nvim-dap-view](https://github.com/igorlfs/nvim-dap-view) استفاده کنید؛ رابطی سبک‌تر که به‌جای چند پنل، یک پنجره است با یک winbar برای بخش‌هایش (watches، scopes، exceptions، breakpoints، threads، REPL و console):

```lua
-- user/settings.lua
return {
  config = {
    debug = { ui = "dap-view" }, -- "dap-ui" (پیش‌فرض) یا "dap-view"
    -- dapview = { windows = { size = 0.4 } }, -- گزینه‌های nvim-dap-view که با setup() آن ادغام می‌شوند
  },
}
```

فقط رابطی که انتخاب کرده‌اید نصب و بارگذاری می‌شود (بعد از تغییر، `:Lazy install` را بزنید؛ دیگری را `:Lazy clean` پاک می‌کند). کلیدها عوض نمی‌شوند:

| کلید | nvim-dap-ui | nvim-dap-view |
|------|-------------|---------------|
| `<leader>du` | `require("dapui").toggle()` | `require("dap-view").toggle()` |
| `<leader>de` (حالت normal و visual) | `require("dapui").eval()` | `require("dap-view").hover()`، پنجره‌ای شناور با مقدار |
| شروع جلسه (`config.debug.auto_open_ui`) | پنل‌ها باز می‌شوند | پنجره زیر کد باز می‌شود و بعد از پایان برنامه هم باز می‌ماند |

در nvim-dap-view داخل پنجره‌اش `g?` را بزنید تا کلیدهای همان بخش را ببینید، و با `:DapViewWatch` عبارت زیر مکان‌نما را زیر نظر بگیرید. خروجی برنامه در بخش `console` است. `disable_plugins.nvim_dap_ui = true` هر رابطی را که انتخاب شده خاموش می‌کند. `:checkhealth codeart` رابط فعال را نشان می‌دهد؛ مقدار ناشناختهٔ `config.debug.ui` همان‌جا گزارش می‌شود و به معنی nvim-dap-ui است.

## فرانت‌اند در Chrome {#front-ends-in-chrome}

بستهٔ `web` کد JavaScript و TypeScript را که در مرورگر اجرا می‌شود (React، Vue، Svelte، صفحه‌های ساده و ...) هم با همان js-debug دیباگ می‌کند، پس چیز دیگری لازم نیست نصب کنید. فقط Google Chrome (یا Chromium) باید نصب باشد؛ js-debug خودش آن را پیدا می‌کند.

1. سرور توسعه را مثل همیشه اجرا کنید (`npm run dev`، یا تسک `npm` در `<leader>R`).
2. در یک فایل `.ts`، `.tsx`، `.js`، `.jsx` یا `.vue` یک breakpoint بگذارید و `<F5>` را بزنید.
3. گزینهٔ **Launch Chrome against localhost** را انتخاب کنید. CodeArt یک پنجرهٔ تازهٔ Chrome روی صفحهٔ سرور توسعه باز می‌کند و روی breakpointها می‌ایستد. source mapهای Vite، webpack و ابزارهای مشابه کد bundle‌شده را به فایل‌های خودتان برمی‌گردانند؛ `webRoot` پوشهٔ پروژه است.

**Launch Chrome against localhost** به‌طور پیش‌فرض `http://localhost:5173` (سرور توسعهٔ Vite) را باز می‌کند. برای Create React App، Next.js یا پورت دیگر، آدرس را در `user/settings.lua` بنویسید:

```lua
M.config = {
  language_packs = {
    web = { chrome_url = "http://localhost:3000" },
  },
}
```

**Attach to Chrome (port 9222)** به Chromeی وصل می‌شود که خودتان با remote debugging باز کرده‌اید، مثلاً `google-chrome --remote-debugging-port=9222 --user-data-dir=/tmp/chrome-debug` (در macOS: `open -a "Google Chrome" --args --remote-debugging-port=9222 --user-data-dir=/tmp/chrome-debug`). با این روش پنجرهٔ مرورگر، تب‌ها و ورودهایش بین دو دیباگ می‌مانند.

برای Microsoft Edge یا مرورگری دیگر، یا آدرسی جدا برای هر پروژه، یک پیکربندی با `"type": "chrome"` (یا `"pwa-chrome"`) و `"runtimeExecutable"` برابر مسیر مرورگر در `.vscode/launch.json` بگذارید؛ CodeArt آن را مثل VS Code می‌خواند.

## .NET {#net}

بستهٔ `csharp` با [netcoredbg](https://github.com/Samsung/netcoredbg) دیباگ می‌کند (دیباگر متن‌باز .NET از سامسونگ؛ مجوز vsdbg مایکروسافت فقط برای Visual Studio و VS Code است). mason-nvim-dap آن را با نام adapter `coreclr` و یک پیکربندی به اسم **NetCoreDbg: Launch** ثبت می‌کند:

1. برنامه را با اطلاعات دیباگ بسازید: `dotnet build` (پیکربندی پیش‌فرض Debug)، یا `<leader>Rb` / `:CodeArtBuild`.
2. در یک فایل `.cs` یک breakpoint بگذارید و `<F5>` را بزنید.
3. **NetCoreDbg: Launch** را انتخاب کنید و مسیر برنامهٔ ساخته‌شده را بدهید، مثلاً `bin/Debug/net8.0/MyApp.dll` (فایل `.dll`، نه اجرایی native).

برای این‌که هر بار اول ساخته شود، یا برای تعیین آرگومان‌ها، متغیرهای محیطی و پوشهٔ کاری، یک `.vscode/launch.json` بسازید:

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

- **یک تست:** مکان‌نما را داخل آن بگذارید و `<leader>Td` را بزنید؛ neotest-vstest آن را زیر netcoredbg اجرا می‌کند.
- **ASP.NET Core و Blazor Server** مثل پروسه‌های معمولی .NET اجرا می‌شوند و به همین روش دیباگ می‌شوند (`ASPNETCORE_ENVIRONMENT` را مثل بالا تنظیم کنید). کد **Blazor WebAssembly** در مرورگر اجرا می‌شود و netcoredbg به آن دسترسی ندارد.
- **با [`easy_dotnet`](language-packs.md#csharp)** دستور `:Dotnet debug` پروژه و launch profile را (از `Properties/launchSettings.json`) انتخاب می‌کند، آن را می‌سازد و دیباگر را خودش اجرا می‌کند؛ easy-dotnet یک گزینهٔ خودش را هم به پیکربندی‌های `cs` اضافه می‌کند.
- **Apple silicon:** CodeArt نسخهٔ arm64 سامسونگ از netcoredbg را نصب می‌کند (بستهٔ خود Mason به نسخهٔ Intel اشاره می‌کند که برنامه‌های .NET SDK نسخهٔ arm64 را نمی‌تواند دیباگ کند و در نسخهٔ فعلی اصلاً وجود ندارد). این بسته از یک registry کوچک Mason در خود CodeArt (`lua/codeart/mason_registry/`) می‌آید که پیش از registry اصلی mason-org قرار می‌گیرد (ورودی arm64 فقط روی Apple silicon استفاده می‌شود)؛ `language_packs.csharp.netcoredbg_arm64 = false` آن را خاموش می‌کند و `config.mason.registries` خودتان جای آن را می‌گیرد. اگر netcoredbg را پیش از 2.11 نصب کرده‌اید و نسخهٔ Intel است، `:checkhealth codeart` هشدار می‌دهد: `:MasonUninstall netcoredbg` و بعد `:MasonInstall netcoredbg` را اجرا کنید. روی Macهای Intel و Linux همان بستهٔ Mason مثل قبل استفاده می‌شود.

### sharpdbg به جای netcoredbg {#sharpdbg}

[SharpDbg](https://github.com/MattParkerDev/sharpdbg) یک دیباگر جدیدتر برای .NET است که با C# نوشته شده (مقدارهای `DebuggerDisplay` و `DebuggerTypeProxy` را نشان می‌دهد، کاری که netcoredbg نمی‌کند). پیش‌فرض نیست و باید روشنش کنید:

```lua
M.config = {
  language_packs = {
    csharp = { debugger = "sharpdbg" }, -- پیش‌فرض: "netcoredbg"
  },
}
```

آن‌وقت Mason به جای netcoredbg بستهٔ `sharpdbg` را نصب می‌کند (یک ابزار .NET است: `dotnet` باید روی PATH باشد) و CodeArt آن را به عنوان adapter با نام `coreclr` ثبت می‌کند و با `sharpdbg --interpreter=vscode` اجرا می‌کند. هر چیزی که بالا آمد همان‌طور کار می‌کند: **SharpDbg: Launch** روی `<F5>` (همان مراحل؛ وقتی پیکربندی خود netcoredbg نصب نباشد نمایش داده می‌شود)، فایل‌های `.vscode/launch.json` با `"type": "coreclr"` (یا `"dotnet"`)، `<leader>Td` برای یک تست (neotest-vstest دیباگر را به پروسهٔ تست وصل می‌کند) و `:Dotnet debug` با `easy_dotnet` که CodeArt مقدار `debugger.engine` آن را `"sharpdbg"` می‌گذارد (easy-dotnet نسخهٔ خودش را همراه دارد؛ اگر `config.easy_dotnet.debugger` بگذارید مال شما برنده است و `debugger.bin_path` روی engine غلبه می‌کند). **روی macOS** دستور `:Dotnet debug` همان netcoredbg همراه easy-dotnet (یک نسخهٔ arm64) را نگه می‌دارد، چون sharpdbg همراه easy-dotnet آنجا با خطای "Attach to process … failed: Value does not fall within the expected range" متوقف می‌شود. `<F5>`، فایل launch.json و `<leader>Td` همچنان از sharpdbg استفاده می‌کنند.

سه نکته:

- **Mason از NuGet عقب است.** بستهٔ Mason هنگام نوشتن این متن 0.1.13 بود و NuGet 0.1.22 داشت. نسخهٔ جدیدتر را با `:MasonInstall sharpdbg@0.1.22` (یا هر نسخه‌ای که می‌خواهید) نصب کنید؛ CodeArt همان را که نصب است استفاده می‌کند. دیباگ یک تست با `<leader>Td` نسخهٔ 0.1.22 یا جدیدتر می‌خواهد: 0.1.13 به پروسهٔ تست وصل می‌شود ولی هیچ‌وقت متوقف نمی‌شود و تمام نمی‌شود، و `:checkhealth codeart` در این باره هشدار می‌دهد.
- **نسخه‌های 0.1.18 به بعد runtime نسخهٔ .NET 11 می‌خواهند** (نسخه‌های قبل‌تر روی runtimeهای قدیمی‌تر هم اجرا می‌شوند). `:checkhealth codeart` نسخهٔ نصب‌شده را نشان می‌دهد و اگر .NET 11 لازم باشد و نصب نباشد هشدار می‌دهد.
- **هنوز hot reload نیست:** SharpDbg قابلیت Edit and Continue ندارد. `dotnet watch` (در `<leader>R`) وقتی برنامه را بدون دیباگر اجرا می‌کنید باز هم برنامه‌های ASP.NET و Blazor را دوباره بارگذاری می‌کند.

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

## تنظیمات

| تنظیم | پیش‌فرض | اثر |
|-------|---------|-----|
| `config.debug.launch_json` | `true` | خواندن `.vscode/launch.json` از پوشهٔ کاری یا نزدیک‌ترین پوشهٔ بالای فایل، با نگاشت نام‌های `type` در VS Code به دیباگرهای CodeArt. `false` کار را به nvim-dap می‌سپارد (فقط پوشهٔ کاری) |
| `config.debug.filter_launch_json` | `true` | فقط پیکربندی‌های launch.json مربوط به زبان فایل (اگر هیچ‌کدام نخورد، همه) |
| `config.debug.persistent_breakpoints` | `true` | ذخیرهٔ breakpointها برای هر فایل و برگرداندن‌شان هنگام باز کردن فایل |
| `config.debug.auto_open_ui` | `true` | باز شدن رابط دیباگ با شروع هر جلسه |
| `config.debug.ui` | `"dap-ui"` | `"dap-ui"` (nvim-dap-ui) یا `"dap-view"` (nvim-dap-view، از 2.14)؛ بخش [انتخاب رابط](#choosing-the-ui) |
| `config.dapui` | | گزینه‌هایی که با `require("dapui").setup()` ادغام می‌شوند (مثلاً چیدمان) |
| `config.dapview` | | گزینه‌هایی که وقتی `config.debug.ui = "dap-view"` است با `require("dap-view").setup()` ادغام می‌شوند |

## رفع مشکل

- **«Debug adapter didn't respond»**: دیباگر نصب نیست یا اجرا نشد. با `:CodeArtLanguages` ببینید چه چیزی کم است.
- **macOS اجازه می‌خواهد یا codelldb هنگام اجرا گیر می‌کند**: در System Settings ← Privacy & Security ← Developer Tools به ترمینال‌تان اجازه بدهید، یا یک بار `sudo DevToolsSecurity -enable` را اجرا کنید.
