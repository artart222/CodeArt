# افزونه‌های اختیاری (Extras)

Extraها گروه‌های کوچکی از افزونه‌ها هستند که **به‌طور پیش‌فرض خاموش‌اند**. نصب پیش‌فرض CodeArt چه این صفحه را خوانده باشید چه نه، همان شکل و رفتار را دارد. وقتی یک گروه را روشن کنید افزونه‌ها و کلیدهایش اضافه می‌شوند؛ همهٔ افزونه‌های آن با کلید یا دستور خودشان بارگذاری می‌شوند (herald.nvim پس از شروع با `VeryLazy`)، پس تا از آن‌ها استفاده نکنید چیزی به زمان شروع اضافه نمی‌کنند. extra مربوط به VimTeX تنها استثناست: وقتی روشن باشد، VimTeX هنگام شروع بارگذاری می‌شود (پایین‌تر را ببینید).

```lua
M.config = {
  extras = {
    editing = true, -- flash، text objectهای treesitter، grug-far
    git = true,     -- diffview-plus
    ai = true,      -- codecompanion (صفحهٔ هوش مصنوعی)
    notebooks = true, -- jupytext، molten، quarto (صفحهٔ نوت‌بوک‌ها)
    minimap = true, -- xmap.nvim
    android = true, -- تسک‌های Gradle، دستگاه‌ها، logcat، شبیه‌ساز (بدون افزونه)
    vimtex = true,  -- ‏VimTeX برای LaTeX (‏SyncTeX، پنهان‌سازی، text objectها، کامپایل)
    herald = true,  -- herald.nvim: برچسب نام فایل در هر پنجره
  },
}
```

`:CodeArtSetup` هر هفت را در سؤال افزونه‌های اختیاری نشان می‌دهد. `:checkhealth codeart` می‌گوید کدام extra روشن است و کدام افزونه‌هایش نصب شده‌اند.

## Extra ویرایش

`config.extras.editing = true`

| افزونه | چه چیزی می‌گیرید |
|--------|------------------|
| [flash.nvim](https://github.com/folke/flash.nvim) | `s` به هر جای صفحه می‌پرد: یک یا دو حرف تایپ کنید و بعد برچسب را. `S` یک گرهٔ Treesitter را انتخاب می‌کند (یک تابع، یک بلوک، یک آرگومان). هر دو در حالت normal، visual و operator-pending کار می‌کنند: در حالت visual کلید `s` انتخاب را تا برچسب گسترش می‌دهد و `gUs` + برچسب تا آن‌جا را بزرگ می‌کند. (`ds`، `cs` و `ys` مال nvim-surround می‌مانند.) |
| [nvim-treesitter-textobjects](https://github.com/nvim-treesitter/nvim-treesitter-textobjects) | Text objectها: `af` / `if` (تابع)، `ac` / `ic` (کلاس)، `aa` / `ia` (پارامتر)، مثلاً `dif`، `vac`، `cia`. حرکت: `]f` / `[f` (تابع بعدی / قبلی)، `]c` / `[c` (کلاس بعدی / قبلی). |
| [grug-far.nvim](https://github.com/MagicDuck/grug-far.nvim) | `<leader>fr` جست‌وجو و جایگزینی در کل پروژه را در یک بافر باز می‌کند (با ripgrep). `:GrugFar` هم همین کار را می‌کند. |

!!! warning "`s` و `S`"
    با روشن بودن extra ویرایش، `s` و `S` مال flash هستند. `s` خود Vim (حذف یک حرف و ورود به insert) همچنان `cl` است و `S` همان `cc`. **`f`، `t`، `F`، `T` و `/` تغییر نمی‌کنند**: حالت‌های flash برای آن‌ها خاموش است. اگر آن‌ها را می‌خواهید در `config.flash` روشنشان کنید (`modes = { char = { enabled = true } }`).

در حالت diff (`:Gvdiffsplit`، Diffview) کلیدهای `]c` و `[c` مثل خود Vim بین تغییرها جابه‌جا می‌شوند.

## Extra گیت

`config.extras.git = true`

[diffview-plus.nvim](https://github.com/dlyongemallo/diffview-plus.nvim) فورک نگه‌داری‌شدهٔ diffview.nvim است (نسخهٔ اصلی از ژوئن ۲۰۲۴ هیچ commitی نداشته). همان دستورها (`:DiffviewOpen`، `:DiffviewFileHistory` و ...) و همان ماژول Lua یعنی `diffview` را دارد.

| کلید | کارکرد |
|------|--------|
| `<leader>gD` | باز کردن یک تب با همهٔ تغییرهای مخزن، کنار هم، همراه با پنل فایل‌ها |
| `<leader>gH` | تاریخچهٔ فایل فعلی، یک commit در هر مرحله |
| `<leader>gX` | بستن Diffview |

وقتی merge یا rebase به تداخل (conflict) خورده باشد، `:DiffviewOpen` نمای merge سه‌طرفه نشان می‌دهد (نسخهٔ شما، نتیجه، نسخهٔ دیگر). بقیهٔ ابزارهای گیت دست نمی‌خورند: gitsigns (`<leader>gd` همین فایل را diff می‌کند و hunkها روی `<leader>g` هستند)، vim-fugitive (`:Git`) و lazygit (`<leader>tl`).

## Extra هوش مصنوعی

`config.extras.ai = true`

[CodeCompanion](https://github.com/olimorris/codecompanion.nvim): بافر گفت‌وگو روی `<leader>aa` (در حالت visual متن انتخاب‌شده را اضافه می‌کند) و ویرایش مستقیم روی `<leader>ai`، با مدلی که در `config.codecompanion` تعیین می‌کنید؛ مدل محلی با Ollama هم ممکن است. برای انتخاب مدل صفحهٔ [هوش مصنوعی](ai.md) را ببینید.

## Extra مربوط به sidekick

`config.extras.sidekick = true`

[sidekick.nvim](https://github.com/folke/sidekick.nvim): پیشنهادهای ویرایش بعدی GitHub Copilot و یک ترمینال برای ابزارهای هوش مصنوعی خط فرمان، کنار CodeCompanion. به‌طور پیش‌فرض خاموش و جدا از extra هوش مصنوعی است. کلیدها و راه‌اندازی: [هوش مصنوعی](ai.md#sidekick).

## Extra نوت‌بوک‌ها

`config.extras.notebooks = true`

نوت‌بوک‌های Jupyter در Neovim: [jupytext.nvim](https://github.com/GCBallesteros/jupytext.nvim) فایل‌های `.ipynb` را به‌صورت متن باز می‌کند، [molten-nvim](https://github.com/benlubas/molten-nvim) سلول‌ها را در یک kernel جوپیتر اجرا می‌کند و خروجی را زیر سلول می‌گذارد (`<leader>jr` سلول را اجرا می‌کند)، و [quarto-nvim](https://github.com/quarto-dev/quarto-nvim) همراه [otter.nvim](https://github.com/jmbuhr/otter.nvim) به سلول‌های کد در فایل‌های Markdown و Quarto language server زبانشان را می‌دهد. ابزارهای پایتونی لازم دارد که CodeArt نمی‌تواند برایتان نصب کند؛ `:checkhealth codeart` می‌گوید چه چیزی کم است. صفحهٔ [نوت‌بوک‌ها](notebooks.md) را ببینید.

## Extra مینی‌مپ

`config.extras.minimap = true`

[xmap.nvim](https://github.com/ivantokar/xmap.nvim) یک مینی‌مپ به سبک Xcode است: پنجره‌ای باریک کنار پنجرهٔ فعلی با نسخهٔ فشردهٔ بافر، نمادهای Treesitter با آیکون (تابع، کلاس، سرتیتر، نشانه‌های `TODO`) و فاصلهٔ هر خط تا مکان‌نما به بالا یا پایین. بین پنجره‌ها همراهتان می‌آید و از رنگ‌های colorscheme شما استفاده می‌کند.

| کلید | کارکرد |
|------|--------|
| `<leader>Mm` | باز و بسته کردن مینی‌مپ (`:XmapToggle`) |
| `<leader>Mf` | رفتن به داخل مینی‌مپ: با حرکت‌های معمول جابه‌جا شوید، `<CR>` به آن خط می‌پرد و `q` می‌بندد |
| `<leader>Ms` | انتخاب نوع نمادهایی که نشان می‌دهد، فقط برای همین نشست (`:XmapSymbols`) |
| `<leader>Mr` | دوباره کشیدن آن (`:XmapRefresh`) |

کلیدهای خود xmap (`<leader>mm` / `<leader>mf` / `<leader>ms`) خاموش‌اند، چون `<leader>m` گروه CMake بستهٔ `cpp` است. مینی‌مپ برای filetypeهایی کار می‌کند که برایشان قاعدهٔ نماد دارد: Lua، Markdown، C، C++، Rust، Swift، TypeScript و TSX. در بافرهای دیگر کلید کاری نمی‌کند؛ با افزودن filetype به `config.xmap.filetypes` آنجا هم مینی‌مپ ساده (بدون نماد) می‌گیرید. گزینه‌ها در `config.xmap` قرار می‌گیرند (مثلاً `width`، `side = "left"`، `auto_open = true`)؛ README آن را ببینید.

## Extra اندروید {#android-extra}

`config.extras.android = true`

ساختن، نصب، اجرا و دیدن لاگ برنامه‌های اندروید بدون بیرون رفتن از Neovim. افزونه‌ای پشتش نیست: تسک‌های Gradle با [overseer.nvim](https://github.com/stevearc/overseer.nvim) اجرا می‌شوند (اگر overseer خاموش باشد در یک ترمینال پایین صفحه) و `adb` و شبیه‌ساز مستقیم اجرا می‌شوند. تا کلیدی نزنید چیزی بارگذاری نمی‌شود.

| کلید | کارکرد |
|------|--------|
| `<leader>Ag` | انتخاب یک تسک Gradle: `assembleDebug`، `installDebug`، `test`، `connectedAndroidTest`، `lint`، `clean`، `bundleRelease`، تسک‌های `config.android.gradle_tasks` یا هر تسک دیگری که تایپ کنید |
| `<leader>Ab` | ساختن variant (`assembleDebug`) |
| `<leader>Ai` | نصب variant روی دستگاه (`installDebug`) |
| `<leader>Ar` | نصب و بعد اجرای activity اصلی برنامه |
| `<leader>At` | تست‌های واحد (`gradle test`) |
| `<leader>Ad` | انتخاب دستگاه از `adb devices` (یا روشن کردن شبیه‌ساز از همان‌جا) |
| `<leader>Ae` | روشن کردن شبیه‌ساز: AVDها را از `emulator -list-avds` نشان می‌دهد |
| `<leader>Al` | logcat برنامه: شروعش می‌کند، و اگر در حال اجراست متوقفش می‌کند |
| `<leader>Ac` | پاک کردن بافر logcat |
| `<leader>AI` | آنچه CodeArt پیدا کرده: SDK، `adb`، `emulator`، پروژه، ماژول برنامه، application id و دستگاه |

`:CodeArtAndroid` همین کارها را از خط فرمان انجام می‌دهد: `gradle [task ...]`، `build`، `install`، `run`، `test`، `devices`، `emulator [avd]`، `logcat [level]`، `stop`، `clear` و `info`، با تکمیل خودکار برای کارها، تسک‌ها، سطح‌ها و نام AVDها. تسک‌های Gradle در `<leader>Rp` هم با نام `android: <task>` کنار تسک‌های Gradle بستهٔ `java` هستند، پس `<leader>Rr` دوباره اجرایشان می‌کند. در پروژه‌های اندروید بستهٔ `java` تسک `gradle run` را نشان نمی‌دهد، چون آنجا معنایی ندارد.

**SDK.** CodeArt به این ترتیب دنبالش می‌گردد: `config.android.sdk`، `ANDROID_HOME`، `ANDROID_SDK_ROOT`، `sdk.dir` در `local.properties` پروژه (که Android Studio می‌نویسد)، و بعد جایی که Android Studio نصبش می‌کند (`~/Library/Android/sdk` در macOS، `~/Android/Sdk` در لینوکس، `%LOCALAPPDATA%\Android\Sdk` در ویندوز). `adb` از پوشهٔ `platform-tools/` و شبیه‌ساز از `emulator/` داخل آن برداشته می‌شوند، وگرنه از `PATH`. اگر یکی نباشد، کلید می‌گوید کدام متغیر را تنظیم کنید یا کدام بستهٔ SDK را نصب کنید، و `:checkhealth codeart` بخشی به نام «Android extra» دارد: SDK، `adb`، شبیه‌ساز و AVDهایش، JDK ای که Gradle استفاده می‌کند (اگر نباشد JDK خود Android Studio را پیشنهاد می‌دهد) و پروژهٔ پوشهٔ جاری.

**پروژه** پوشه‌ای است که `settings.gradle(.kts)` (یا `gradlew`) دارد و بالای فایل جاری است، به شرطی که یک فایل build در همان پوشه یا یک پوشه پایین‌تر یک افزونهٔ اندروید را اعمال کند (`com.android.application`، `com.android.library`، ...، و aliasهای version catalog مثل `alias(libs.plugins.android.application)`). `./gradlew` پروژه استفاده می‌شود، وگرنه `gradle` روی `PATH`.

**دستگاه.** دستگاهی که با `<leader>Ad` انتخاب می‌کنید تا وقتی وصل است استفاده می‌شود؛ اگر فقط یک دستگاه وصل باشد بدون پرسیدن همان استفاده می‌شود. Gradle آن را به‌صورت `ANDROID_SERIAL` می‌گیرد، پس `installDebug` و `connectedAndroidTest` روی همان دستگاه اجرا می‌شوند، و `adb` به‌صورت `-s <serial>`. شبیه‌سازی که با `<leader>Ae` روشن می‌کنید، وقتی کامل بالا آمد دستگاه می‌شود. قالب‌های `android: <task>` در `<leader>Rp` (و `<leader>Rr`) هم پیش از شروع تسکی که به دستگاه نیاز دارد (`install...`، `uninstall...`، `connected...`) دستگاه را به همین روش بررسی می‌کنند: دستگاه انتخاب‌شده تا وقتی وصل است، وگرنه تنها دستگاه وصل، وگرنه انتخابگر. اگر انتخابگر را لغو کنید، تسک شروع نمی‌شود.

**Logcat** در یک پنجرهٔ پایین صفحه باز می‌شود و فقط خط‌های برنامهٔ شما را نشان می‌دهد: شناسهٔ پردازش‌های application id (از `applicationId`، وگرنه `namespace` در فایل build ماژول برنامه، وگرنه `package` در manifest) که بعد از هر بار اجرای دوباره هم از روی خط‌های «Start proc» در ActivityManager دنبال می‌شود. با ۱۰۰۰ خط آخر شروع می‌کند، پس crash چند لحظه قبل هم دیده می‌شود. خطاها و هشدارها رنگی‌اند؛ `q` پنجره را می‌بندد و `<C-c>` یا `<leader>Al` آن را متوقف می‌کند. `:CodeArtAndroid logcat W` یک بار از سطح هشدار به بالا شروعش می‌کند.

```lua
M.config = {
  extras = { android = true },
  android = {
    sdk = "",              -- "" = ANDROID_HOME، ANDROID_SDK_ROOT، local.properties، پوشهٔ معمول
    variant = "debug",     -- برای <leader>Ab / Ai / Ar: "release"، "freeDebug"، ...
    module = "",           -- ماژول برنامه؛ "" = "app" یا اولین ماژول application
    package = "",          -- application id برای اجرا و logcat؛ "" = خواندن از فایل build
    logcat_level = "I",    -- پایین‌ترین سطحی که logcat نشان می‌دهد: V، D، I، W، E یا F
    logcat_max_lines = 10000,
    gradle_tasks = { "dependencies" }, -- تسک‌های بیشتر برای <leader>Ag
    emulator_args = { "-no-snapshot-load" }, -- به `emulator -avd <name>` اضافه می‌شود
  },
}
```

اگر `module` را تنظیم کنید، تسک‌های variant به شکل `:<module>:assembleDebug` و مانند آن اجرا می‌شوند. اگر build دیباگ `applicationIdSuffix` دارد، `package` را تنظیم کنید (مثلاً `"com.example.app.debug"`): CodeArt مقدار `applicationId` را می‌خواند ولی پسوند را نه.

برای تکمیل کد و diagnostic در کدهای اندروید، بسته‌های `kotlin` و `java` را به `languages` اضافه کنید (`:checkhealth codeart` یادآوری می‌کند). سرورهای زبان آن‌ها روی کد Kotlin و Java کار می‌کنند، ولی کلاس‌های SDK اندروید را مثل Android Studio نمی‌شناسند و پیش‌نمایش layout یا resource هم ندارند.

## Extra مربوط به VimTeX {#vimtex-extra}

```lua
return {
  schema_version = 3,
  extras = { vimtex = true },
}
```

‏[VimTeX](https://github.com/NvimTeX/vimtex) (نسخهٔ ۳، که اکنون در سازمان NvimTeX در GitHub است) ابزارهای ویرایش LaTeX را به بستهٔ `tex` اضافه می‌کند: جست‌وجوی رفت و برگشتی SyncTeX با نمایشگر PDF، پنهان‌سازی (conceal) فرمول‌ها و فرمان‌ها، text objectها و فرمان‌هایی برای محیط‌ها، فرمان‌ها و جداکننده‌ها (`die`، `cse` و ...)، فهرست مطالب، و کامپایل و نمایش از داخل Neovim. در بافرهای `tex`، `plaintex` و `bib` کار می‌کند.

texlab سرور زبان می‌ماند و تکمیل کد هم از texlab و از طریق blink.cmp انجام می‌شود: CodeArt تکمیل کد خود VimTeX را خاموش می‌کند (`g:vimtex_complete_enabled = 0`)، پس VimTeX مقدار `omnifunc` را در بافرهای tex عوض نمی‌کند. مستندات VimTeX می‌گوید تعارض شناخته‌شده‌ای میان texlab و VimTeX نیست.

برخلاف extraهای دیگر، وقتی این extra روشن باشد VimTeX هنگام شروع بارگذاری می‌شود، نه با یک کلید یا فرمان. خود VimTeX این را می‌خواهد: افزونهٔ filetype است و فقط برای فایل‌های tex بارگذاری می‌شود، و جست‌وجوی برگشتی از نمایشگر PDF فرمان سراسری `:VimtexInverseSearch` را اجرا می‌کند که با lazy-load شدن خراب می‌شود. وقتی extra خاموش باشد، VimTeX در فهرست افزونه‌ها نیست و چیزی تغییر نمی‌کند.

کلیدهای VimTeX پیشوند خودشان را دارند، `<localleader>l` (`<localleader>` به‌طور پیش‌فرض `\` است)، پس با کلیدهای `<leader>` در CodeArt تداخل ندارند:

| کلید | کارکرد |
|------|--------|
| `<localleader>ll` | کامپایل (latexmk، پیوسته) |
| `<localleader>lv` | نمایش PDF (جست‌وجوی رو به جلو) |
| `<localleader>lr` | جست‌وجوی برگشتی: نشان دادن جای مکان‌نما در PDF |
| `<localleader>le` | نمایش خطاها (quickfix) |
| `<localleader>lt` | فهرست مطالب |
| `<localleader>lk` / `<localleader>lc` | توقف کامپایل / پاک کردن فایل‌های کمکی |
| `die`، `cse`، `dsc` و ... | text objectها و تغییر محیط‌ها، فرمان‌ها و جداکننده‌ها |

نمایشگر PDF برای هر سیستم انتخاب می‌شود، فقط اگر نصب باشد: در macOS برنامهٔ Skim، در لینوکس zathura، و در ویندوز SumatraPDF که VimTeX وقتی روی `PATH` باشد خودش به‌طور پیش‌فرض از آن استفاده می‌کند. اگر هیچ‌کدام نباشد، نمایشگر پیش‌فرض VimTeX می‌ماند (`open` در macOS و `xdg-open` در لینوکس). برای انتخاب نمایشگر دیگر `extras.vimtex.view_method` را تنظیم کنید (یکی از مقدارهای `g:vimtex_view_method`، مثلاً `"sioyek"` یا `"general"`):

```lua
return {
  schema_version = 3,
  extras = { vimtex = { enabled = true, view_method = "sioyek" } },
}
```

بقیهٔ گزینه‌های VimTeX متغیرهای `vim.g.vimtex_*` هستند؛ آن‌ها را در `hooks.after` تنظیم کنید که بعد از راه‌اندازی افزونه‌ها و پیش از خوانده شدن فایل tex اجرا می‌شود. اگر آنجا `vim.g.vimtex_view_method` یا `vim.g.vimtex_complete_enabled` را تنظیم کنید، جای انتخاب CodeArt را می‌گیرد. جست‌وجوی برگشتی یک تنظیم یک‌باره در نمایشگر PDF لازم دارد؛ `:h vimtex-synctex-inverse-search` را ببینید.

VimTeX به Neovim 0.12.4 یا جدیدتر نیاز دارد و کامپایل به یک توزیع TeX همراه با latexmk.

## Extra مربوط به herald {#herald-extra}

```lua
return {
  schema_version = 3,
  extras = { herald = true },
}
```

[herald.nvim](https://github.com/lesnik2u/herald.nvim) (با مجوز MIT) یک برچسب شناور کوچک شامل آیکون و نام فایل در گوشهٔ بالا سمت راست هر پنجره نمایش می‌دهد و تشخیص پنجره‌های تقسیم‌شده را آسان‌تر می‌کند. این افزونه پس از شروع، با رویداد `VeryLazy` بارگذاری می‌شود و کلید جدیدی اضافه نمی‌کند. پس از تغییر تنظیمات، Neovim را دوباره اجرا کنید؛ برای نصب اولیهٔ افزونه `:Lazy install` را اجرا کنید.

نوار وضعیت سراسری CodeArt (‏lualine) نام فایل، شاخهٔ Git و diagnostics پنجرهٔ فعال را نشان می‌دهد و bufferline همهٔ بافرهای باز را در بالا فهرست می‌کند. به‌طور پیش‌فرض، برچسب‌های herald فقط آیکون و نام فایل را نمایش می‌دهند و شاخهٔ Git، diagnostics، وضعیت تغییرات ذخیره‌نشده یا فقط‌خواندنی را تکرار نمی‌کنند. نام فایل، محتوای هر پنجرهٔ تقسیم‌شده، از جمله پنجره‌های غیرفعال، را مشخص می‌کند. با گزینه‌های زیر می‌توانید شاخهٔ Git یا diagnostics را اضافه کنید. herald نوار وضعیت یا bufferline را تغییر نمی‌دهد.

CodeArt به‌طور پیش‌فرض winbar ندارد (`symbol_in_winbar` در lspsaga خاموش است). اگر پنجره‌ای winbar داشته باشد، مثلاً چون winbar مربوط به lspsaga را فعال کرده‌اید، herald برچسب آن بافر را پنهان می‌کند، مشروط به اینکه همهٔ پنجره‌هایی که آن بافر را نشان می‌دهند winbar داشته باشند. برای نمایش برچسب در این حالت هم `skip_winbar = false` را تنظیم کنید. برچسب‌ها در داشبورد، بافرهای بدون نام، نوارهای کناری افزونه‌ها مانند neo-tree و پنجره‌های باریک‌تر از ۱۵ ستون نیز نمایش داده نمی‌شوند. برچسب دو ستون در سمت راست برای نوار پیمایش خالی می‌گذارد.

`:Herald toggle` برچسب‌ها را پنهان یا آشکار می‌کند؛ دستورهای `:Herald hide`، `:Herald show` و `:Herald refresh` نیز در دسترس‌اند.

| گزینه | پیش‌فرض | مقادیر |
|-------|---------|--------|
| `position` | `"top_right"` | `top_left`، `top_center`، `top_right`، `bottom_left`، `bottom_center`، `bottom_right` |
| `filename_mode` | `"name"` | `name`، `relative`، `absolute`، `short_path` |
| `show_icons` | `true` | از nvim-web-devicons استفاده می‌کند؛ اگر آن افزونه غیرفعال باشد آیکونی نمایش داده نمی‌شود |
| `show_git_branch` | `false` | شاخهٔ Git را از gitsigns.nvim اضافه می‌کند |
| `show_diagnostics` | `false` | تعداد diagnostics را اضافه می‌کند |
| `skip_winbar` | `true` | طبق توضیح بالا، وقتی پنجره‌های بافر winbar داشته باشند برچسب‌ها را پنهان می‌کند |

```lua
return {
  schema_version = 3,
  extras = {
    herald = {
      enabled = true,
      position = "bottom_right",
      filename_mode = "short_path",
      show_git_branch = true,
      show_diagnostics = false,
    },
  },
}
```

در تنظیمات نسخهٔ ۲، آن را با `config.extras.herald = true` روشن کنید و همین گزینه‌ها را در `config.herald` قرار دهید. مهاجرت به نسخهٔ ۳ این تنظیمات را حفظ می‌کند.

herald.nvim به Neovim 0.9 یا جدیدتر نیاز دارد؛ خود CodeArt به Neovim 0.12 یا جدیدتر نیاز دارد.

## خاموش کردن یک افزونه

هر افزونهٔ یک extra یک پرچم در `disable_plugins` هم دارد. مقدار `true` فقط همان افزونه را حذف می‌کند و بقیهٔ extra روشن می‌ماند:

```lua
M.config = { extras = { editing = true } }
M.disable_plugins = {
  flash = true, -- text objectها و grug-far بمانند، s / S دست نخورد
}
```

| Extra | پرچم‌ها |
|-------|---------|
| editing | `flash`، `treesitter_textobjects`، `grug_far` |
| git | `diffview` |
| ai | `codecompanion` |
| sidekick | `sidekick` |
| notebooks | `jupytext`، `molten`، `quarto` |
| minimap | `xmap` |
| android | ندارد (بدون افزونه) |
| vimtex | `vimtex` |
| herald | `herald` |

## گزینه‌های افزونه‌ها

گزینه‌ها در setup هر افزونه ادغام می‌شوند: `config.flash`، `config.treesitter_textobjects`، `config.grug_far`، `config.diffview`، `config.codecompanion`، `config.jupytext`، `config.molten`، `config.quarto`، `config.otter` و `config.xmap`. extra نوت‌بوک‌ها جدول خودش را هم دارد: `config.notebooks` (بخش [گزینه‌ها](notebooks.md) را ببینید).

```lua
M.config = {
  extras = { git = true },
  diffview = {
    view = { merge_tool = { layout = "diff3_mixed" } },
  },
}
```

## چیزهایی که در extraها نیستند

این‌ها را هم پرسیده‌اند. به‌عنوان افزونهٔ خودتان به‌خوبی کار می‌کنند (بخش «افزونه‌های اضافه» در صفحهٔ [پیکربندی](configuration.md)):

- **neogit**: رابط گیت به سبک Magit. CodeArt برای این کار lazygit و fugitive را دارد؛ neogit می‌تواند برای diffهایش از diffview-plus استفاده کند.
- **codediff.nvim**: نمایشگر diff به سبک VS Code. تازه است و یک فایل اجرایی کامپایل‌شده دانلود می‌کند.
- **افزونه‌های دیگر هوش مصنوعی** (copilot.lua، claudecode.nvim): نمونه‌ها در صفحهٔ [هوش مصنوعی](ai.md).
