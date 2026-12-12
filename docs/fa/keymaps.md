# کلیدهای میانبر

کلید leader در CodeArt **Space** است. Space را بزنید و کمی صبر کنید تا [which-key](https://github.com/folke/which-key.nvim) گروه‌ها را نشان دهد؛ با زدن حرف هر گروه، کلیدهای آن گروه نمایش داده می‌شوند.

## گروه‌های leader

| کلید | گروه |
|------|------|
| `<leader>b` | بافرها: بافر جدید، بستن، جابه‌جایی، بزرگ‌نمایی (`<leader>bm`) و حالت تمرکز (`<leader>bz`) |
| `<leader>f` | جست‌وجو: فایل‌ها (`ff`)، پوشه‌ها (`fd`)، فایل‌های اخیر (`fo`)، جست‌وجوی متن (`fw`)، بافرها (`fb`)، راهنما (`fh`) و نشانه‌ها (`fB`) |
| `<leader>g` | git: تاریخچه، شاخه‌ها، وضعیت، و کار با hunkها (gitsigns)؛ با extra گیت: diff کل مخزن (`gD`)، تاریخچهٔ فایل (`gH`) و بستن (`gX`) |
| `<leader>l` | LSP: code action، مستندات، تغییر نام، diagnostics، رفتن به تعریف، روشن/خاموش کردن inlay hint (`lH`) و code lens (`lC`)، اجرای code lens (`lc`) و ... در فایل‌های Java، `<leader>lj` تولید کد و refactorهای jdtls را دارد ([بسته‌های زبان](language-packs.md#java)) |
| `<leader>n` | درخت فایل (neo-tree) |
| `<leader>t` | ترمینال (ToggleTerm) |
| `<leader>d` | دیباگ (DAP) |
| `<leader>T` | تست‌ها (neotest): نزدیک‌ترین تست (`Tn`)، فایل (`Tf`)، کل پروژه (`Ta`)، دیباگ تست (`Td`)، خلاصه (`Ts`) و ... ([اجرای تست‌ها](testing.md)) |
| `<leader>R` | اجرا و ساخت (overseer): اجرای دوبارهٔ آخرین کار (`Rr`)، انتخاب کار (`Rp`)، build (`Rb`)، فهرست کارها (`Rl`)، quickfix (`Rq`) و توقف (`RS`) ([اجرا و ساخت پروژه](running.md)) |
| `<leader>m` | CMake (در فایل‌های C، C++ و CMake یک پروژهٔ CMake، بستهٔ `cpp`): پیکربندی، ساخت، اجرا، دیباگ، و انتخاب preset و target ([C، C++ و CMake](language-packs.md#cpp)) |
| `<leader>s` | جلسه‌ها (فقط وقتی `config.sessions.enabled` روشن باشد): بارگذاری (`sl`)، ذخیره (`ss`)، انتخاب (`sp`) و حذف (`sd`) |
| `<leader>c` | تم‌ها: انتخاب تم (`cf`) و انتخاب با پیش‌نمایش زنده (`cp`) |
| `<leader>p` | مدیر افزونه‌ها (lazy.nvim) |
| `<leader>r` | قالب‌بندی بافر |
| `<leader>/` | توضیح (comment) کردن خط یا انتخاب |

## کلیدهای عمومی

| کلید | حالت | کارکرد |
|------|------|--------|
| `<A-h>` / `<A-j>` / `<A-k>` / `<A-l>` | Normal، Terminal | رفتن به پنجرهٔ چپ / پایین / بالا / راست |
| `<Tab>` / `<S-Tab>` | Normal | بافر بعدی / قبلی |
| `<C-Left>` / `<C-Right>` / `<C-Up>` / `<C-Down>` | Normal، Terminal | تغییر اندازهٔ پنجره‌ها |
| `<C-t>` | Normal، Insert | باز و بسته کردن ترمینال |
| `gcc` / `gc` | Normal / Visual | توضیح کردن خط یا انتخاب (قابلیت داخلی Neovim) |
| `gbc` / `gb` | Normal / Visual | توضیح بلوکی (مثل `/* */`) |

## چند مکان‌نما (multicursor) {#multicursor}

به‌طور پیش‌فرض خاموش است. با `config.multicursor = { enabled = true }` (نیازمند Neovim 0.13 یا بالاتر)، CodeArt دو کلید شبیه VS Code را روی [multicursor](https://neovim.io/doc/user/repeat.html#multicursor) داخلی Neovim اضافه می‌کند (`lua/codeart/multicursor.lua`، بدون افزونه):

| کلید | حالت | کارکرد |
|------|------|--------|
| `<C-n>` | Normal | انتخاب کلمهٔ زیر مکان‌نما (کلمهٔ کامل و حساس به بزرگی و کوچکی حروف)، مثل اولین Ctrl+D در VS Code |
| `<C-n>` | Visual | افزودن یک مکان‌نما در تطابق بعدیِ متن انتخاب‌شده و انتخاب آن؛ دوباره بزنید تا بعدی بیاید. از ابتدا می‌چرخد و تطابق‌هایی را که از قبل مکان‌نما دارند رد می‌کند |
| `<A-n>` | Normal، Visual | گذاشتن مکان‌نما روی همهٔ تطابق‌های کلمه یا انتخاب، مثل Ctrl+Shift+L در VS Code |

بعد از آن مثل همیشه ویرایش کنید (`c`، `d`، `I`، `A`، `.`): Neovim همان کار را در همهٔ مکان‌نماها تکرار می‌کند و `u` همه را یک‌جا برمی‌گرداند. `<Esc>` از Visual خارج می‌شود و مکان‌نماها می‌مانند، `<C-l>` آن‌ها را پاک می‌کند، `Q` در جای مکان‌نما یکی اضافه یا حذف می‌کند (`1Q` / `2Q` برای اجبار)، `]C` / `[C` بینشان می‌پرد و `gQ` آخرین‌ها را برمی‌گرداند. انتخابی که خودتان می‌کنید در هر جای متن تطابق پیدا می‌کند (`foo` در `foobar` هم هست)، اما کلمه‌ای که `<C-n>` در Normal انتخاب کرده فقط کلمهٔ کامل را پیدا می‌کند. حالت Visual باید charwise (`v`) باشد.

خود Neovim 0.13 رفتار `Q` و `v_Q` را عوض کرده است: حالا به‌جای تکرار آخرین ماکروی ضبط‌شده، multicursor اضافه می‌کنند. بقیهٔ multicursor داخلی: `zq{motion}` (مکان‌نما در هر نقطهٔ حرکت؛ `zqgn` روی همهٔ تطابق‌های آخرین جست‌وجو می‌گذارد)، `q=` (حالت follow: حرکت‌ها همهٔ مکان‌نماها را جابه‌جا می‌کنند) و `<C-LeftMouse>`. `:help multicursor` را ببینید. کلیدها قابل تغییرند (`config.multicursor.keys`، [چند مکان‌نما](configuration.md#multicursor))؛ `<C-d>` عمداً برای اسکرول نیم‌صفحهٔ Vim مانده است. در Neovim 0.12 کلیدها تعریف نمی‌شوند و `:checkhealth codeart` دلیلش را می‌گوید.

## کلیدهای افزونه‌های اختیاری

فقط وقتی extra مربوط روشن باشد ([افزونه‌های اختیاری](extras.md)):

| کلید | حالت | کارکرد |
|------|------|--------|
| `s` / `S` | Normal، Visual، Operator | پرش flash / انتخاب یک گرهٔ Treesitter (`f`، `t` و `/` دست نمی‌خورند) |
| `af` / `if`، `ac` / `ic`، `aa` / `ia` | Visual، Operator | text objectهای تابع، کلاس و پارامتر |
| `]f` / `[f`، `]c` / `[c` | Normal، Visual، Operator | تابع / کلاس بعدی و قبلی (در حالت diff، `]c` / `[c` همان کار خود Vim را می‌کنند) |
| `<leader>fr` | Normal، Visual | جست‌وجو و جایگزینی در پروژه (grug-far) |
| `<leader>ji` / `<leader>jr` / `<leader>jl` / `<leader>ja` | Normal (`jr` در Visual هم) | extra نوت‌بوک‌ها: شروع kernel / اجرای سلول (یا متن انتخاب‌شده) / اجرای خط / اجرای همهٔ سلول‌ها |
| `<leader>jR` / `<leader>jo` / `<leader>jh` / `<leader>jd` / `<leader>jk` | Normal | اجرای دوبارهٔ سلول / نشان دادن خروجی / پنهان کردن خروجی / حذف خروجی / قطع kernel |
| `<leader>jn` / `<leader>jp` | Normal | سلول بعدی / قبلی. جزئیات در صفحهٔ [نوت‌بوک‌ها](notebooks.md) |
| `<leader>Mm` / `<leader>Mf` / `<leader>Ms` / `<leader>Mr` | Normal | extra مینی‌مپ: باز و بسته کردن / رفتن به داخل مینی‌مپ / انتخاب نمادها / دوباره کشیدن |
| `<leader>Ag` / `<leader>Ab` / `<leader>Ai` / `<leader>Ar` / `<leader>At` | Normal | extra اندروید: انتخاب تسک Gradle / ساختن / نصب روی دستگاه / نصب و اجرای برنامه / تست‌های واحد |
| `<leader>Ad` / `<leader>Ae` / `<leader>Al` / `<leader>Ac` / `<leader>AI` | Normal | extra اندروید: انتخاب دستگاه / روشن کردن شبیه‌ساز / شروع و توقف logcat / پاک کردن logcat / اطلاعات SDK و پروژه. جزئیات در [افزونه‌های اختیاری](extras.md#android-extra) |

## کلیدهای LSP خود Neovim

Neovim 0.12 وقتی سرور زبان وصل می‌شود، این کلیدها را خودش تعریف می‌کند و CodeArt نگهشان می‌دارد: `K` (مستندات)، `grn` (تغییر نام)، `gra` (code action)، `grr` (ارجاع‌ها)، `gri` (پیاده‌سازی)، `grt` (تعریف نوع)، `gO` (نمادهای فایل)، `]d` / `[d` (diagnostic بعدی / قبلی) و `<C-w>d` (نمایش diagnostic زیر مکان‌نما).

فهرست کامل کلیدها، که مستقیماً از کلیدهای واقعی CodeArt ساخته می‌شود، در [صفحهٔ کلیدهای میانبر (انگلیسی)](https://artart222.github.io/CodeArt/keymaps/) است.
