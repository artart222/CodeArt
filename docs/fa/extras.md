# افزونه‌های اختیاری (Extras)

Extraها گروه‌های کوچکی از افزونه‌ها هستند که **به‌طور پیش‌فرض خاموش‌اند**. نصب پیش‌فرض CodeArt چه این صفحه را خوانده باشید چه نه، همان شکل و رفتار را دارد. وقتی یک گروه را روشن کنید افزونه‌ها و کلیدهایش اضافه می‌شوند؛ همهٔ افزونه‌های آن فقط با کلید یا دستور خودشان بارگذاری می‌شوند، پس تا از آن‌ها استفاده نکنید چیزی به زمان شروع اضافه نمی‌کنند.

```lua
M.config = {
  extras = {
    editing = true, -- flash، text objectهای treesitter، grug-far
    git = true,     -- diffview-plus
    ai = true,      -- codecompanion (صفحهٔ هوش مصنوعی)
    notebooks = true, -- jupytext، molten، quarto (صفحهٔ نوت‌بوک‌ها)
    minimap = true, -- xmap.nvim
  },
}
```

`:CodeArtSetup` هر پنج را در سؤال افزونه‌های اختیاری نشان می‌دهد. `:checkhealth codeart` می‌گوید کدام extra روشن است و کدام افزونه‌هایش نصب شده‌اند.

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
| notebooks | `jupytext`، `molten`، `quarto` |
| minimap | `xmap` |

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
