# LSP، قالب‌بندی و Treesitter

!!! tip "بسته‌های زبان"
    سریع‌ترین راه برای راه انداختن یک زبان، یک [بستهٔ زبان](language-packs.md) است: `languages = { "python", "web", "lua" }` سرورها، قالب‌بندها، linterها، parserها و دیباگر را برای شما نصب و تنظیم می‌کند. این صفحه دربارهٔ تنظیم دستی است، روی بسته‌ها یا به‌جای آن‌ها.

## LSP {#lsp}

نصب یک سرور زبان (Mason + mason-lspconfig):

```vim
:LspInstall <server_or_filetype>
```

مثال‌ها: `:LspInstall lua_ls`، `:LspInstall pyright`.

برای رابط گرافیکی `:Mason` را باز کنید. این دستورها از یک نشست تازهٔ داشبورد هم کار می‌کنند (`LspInstall` / `LspUninstall` افزونهٔ mason-lspconfig را با تأخیر بارگذاری می‌کنند).

سرورها را در `user/settings.lua` تنظیم کنید:

```lua
M.config.lsp = function()
  -- vim.lsp.config("lua_ls", {})
  -- vim.lsp.enable("lua_ls")
end
```

کلیدهای LSP (`<leader>l…` و کلیدهای خود Neovim مثل `K`، `grn`، `gra` و ...) در صفحهٔ [کلیدهای میانبر](keymaps.md) آمده‌اند. `:checkhealth vim.lsp` (`<leader>li`) نشان می‌دهد کدام سرورها وصل‌اند.

### Inlay hint و code lens {#inlay-hints-and-code-lens}

Inlay hintها (نوع‌ها و نام پارامترها که داخل کد نشان داده می‌شوند) و code lens (کارهایی مثل «Run test» یا تعداد ارجاع‌ها بالای یک خط) برای سرورهایی که پشتیبانی می‌کنند به‌طور پیش‌فرض روشن‌اند. `<leader>lH` نمایش inlay hintها و `<leader>lC` نمایش code lens را در بافر فعلی روشن یا خاموش می‌کند؛ `<leader>lc` code lens خط مکان‌نما را اجرا می‌کند. `config.inlay_hints = { enabled = false }` و `config.code_lens = { enabled = false }` آن‌ها را همه‌جا خاموش می‌کنند ([پیکربندی](configuration.md) را ببینید).

### تغییر نام فایل‌ها {#renaming-files}

تغییر نام یا جابه‌جایی یک فایل در neo-tree به سرورهای زبان خبر داده می‌شود ([nvim-lsp-file-operations](https://github.com/antosha417/nvim-lsp-file-operations))، پس سرورهایی که پشتیبانی می‌کنند (vtsls، basedpyright، rust-analyzer، jdtls و ...) importها را به‌روز می‌کنند. `disable_plugins.lsp_file_operations = true` آن را خاموش می‌کند.

### سرورهایی که یک افزونه اجرا می‌کند {#servers-started-by-a-plugin}

rust-analyzer را rustaceanvim اجرا می‌کند، نه CodeArt یا mason-lspconfig؛ آن را با `config.rustaceanvim` تنظیم کنید ([بسته‌های زبان](language-packs.md) را ببینید). `:CodeArtLanguages` آن را به شکل `rust_analyzer (started by rustaceanvim)` نشان می‌دهد.

## قالب‌بندی {#formatting}

[conform.nvim](https://github.com/stevearc/conform.nvim) بافر را قالب‌بندی می‌کند. `<leader>r` در لحظه قالب‌بندی می‌کند (conform با LSP به‌عنوان جایگزین، یا فقط سرور زبان اگر conform خاموش باشد). پیش‌فرض‌های CodeArt قالب‌بندی هنگام ذخیره را با جایگزین LSP روشن می‌کنند. قالب‌بندها از [بسته‌های زبان](language-packs.md) شما می‌آیند؛ برای هر نوع فایل آن‌ها را اینجا اضافه یا جایگزین کنید:

```lua
M.config.conform = {
  format_on_save = {
    timeout_ms = 500,
    lsp_fallback = true,
  },
  formatters_by_ft = {
    lua = { "stylua" },
    python = { "black" },
  },
}
```

قالب‌بندها را با `:Mason` یا مدیر بستهٔ سیستم‌عامل نصب کنید. برای اینکه فقط با `<leader>r` قالب‌بندی شود، در `config.conform` مقدار `format_on_save = false` را بگذارید.

## Lint {#linting}

[nvim-lint](https://github.com/mfussenegger/nvim-lint) linterها را هنگام باز کردن بافر، ذخیرهٔ آن یا خروج از حالت insert اجرا می‌کند. جز آن‌هایی که [بسته‌های زبان](language-packs.md) اضافه می‌کنند (markdownlint-cli2، hadolint)، هیچ linterی تنظیم نشده است؛ مال خودتان را اینجا اضافه کنید:

```lua
M.config.lint = {
  linters_by_ft = {
    python = { "flake8" },
    sh = { "shellcheck" },
  },
}
```

نتیجهٔ lint مثل نتیجهٔ سرور زبان به شکل diagnostics نشان داده می‌شود.

## Treesitter {#treesitter}

CodeArt از nvim-treesitter روی شاخهٔ **`main`** استفاده می‌کند (Neovim 0.12 به بالا).

به **`tree-sitter` CLI نسخهٔ 0.26.1 یا بالاتر** روی `PATH` نیاز دارد (`tree-sitter-cli` را با مدیر بستهٔ سیستم‌عامل نصب کنید، نه با npm).

### نصب parserها {#install-parsers}

به‌صورت تعاملی:

```vim
:TSInstall lua
:TSUpdate
```

یا نصب خودکار در شروع (اختیاری؛ پیش‌فرضی همراه نیست):

```lua
M.config.treesitter = {
  ensure_installed = { "lua", "vim", "python" },
}
```

نصب تازه تا وقتی خودتان parser نصب نکنید **هیچ** parserی ندارد. Neovim ممکن است هنوز چند زبان را با parserهای همراه خودش رنگ‌آمیزی کند.

### سلامت {#health}

```vim
:checkhealth nvim-treesitter
```

## تا کردن کد (Folding) {#folding}

CodeArt از تا کردن داخلی Neovim بدون افزونهٔ اضافه استفاده می‌کند:

- **`foldtext = ""`** خط‌های تاشده را به‌جای متن ساده با رنگ‌آمیزی syntax نمایش می‌دهد، و `foldlevel = 99` فایل‌ها را به‌صورت بازشده باز می‌کند.
- **اولویت با LSP و جایگزین Tree-sitter:** هر وقت یک سرور زبان متصل از `textDocument/foldingRange` پشتیبانی کند، CodeArt پنجرهٔ آن بافر را به `vim.lsp.foldexpr()` تغییر می‌دهد. بافرهایی که سرورشان این قابلیت را ندارد روی `vim.treesitter.foldexpr()` می‌مانند، و با جدا شدن آخرین سرور پشتیبان، دوباره به Tree-sitter برمی‌گردند.
- **فایل‌های بزرگ:** بافرهایی که در [فایل‌های بزرگ](#big-files) شناسایی می‌شوند تا کردن کد را خاموش نگه می‌دارند (`foldmethod = "manual"` و `foldenable = false`)، حتی اگر بعداً سرور زبان به آن‌ها متصل شود.

کلیدهای استاندارد تا کردن کد در Neovim ‏(`za`، ‏`zc`، ‏`zo`، ‏`zM`، ‏`zR`) به‌طور پیش‌فرض کار می‌کنند.

## فایل‌های بزرگ {#big-files}

فایلی که بزرگ‌تر از ۱٫۵ مگابایت باشد، یا خط‌هایش به‌طور میانگین از ۱۰۰۰ نویسه بلندتر باشند (JavaScript فشرده‌شده، JSON تک‌خطی)، با خاموش بودن امکانات سنگین باز می‌شود تا Neovim روان بماند. CodeArt برای این کار از ماژول `bigfile` افزونهٔ snacks.nvim استفاده می‌کند. نوع فایل (filetype) بافر `bigfile` می‌شود و فقط در همان بافر:

- هیچ سرور زبانی شروع نمی‌شود (CodeArt سرورها را بر اساس filetype شروع می‌کند) و parser Tree-sitter بارگذاری نمی‌شود؛
- fold، راهنمای تورفتگی (indent guide)، پررنگ‌کردن جفت‌های مطابق (matchparen و vim-matchup) و تکمیل خودکار خاموش می‌شوند؛
- رنگ‌آمیزی معمولی syntax روشن می‌ماند و از filetype واقعی فایل استفاده می‌کند؛
- یک اعلان نام فایل را نشان می‌دهد.

فایل‌های دیگر تغییری نمی‌کنند. محدودیت‌ها و اعلان گزینه‌اند:

```lua
M.config = {
  bigfile = {
    enabled = true,   -- false: هیچ‌وقت امکانات را خاموش نکن
    notify = true,    -- false: بدون اعلان
    size = 1.5 * 1024 * 1024, -- بایت
    line_length = 1000,       -- میانگین نویسه در هر خط
  },
}
```

برای کار روی یک فایل بزرگ با همهٔ امکانات، `enabled = false` بگذارید، یا امکان را در همان بافر دوباره روشن کنید: `:set filetype=json` سرور زبان و Tree-sitter را به فایل برمی‌گرداند (ممکن است کند شود؛ fold و تکمیل خودکار در آن بافر خاموش می‌مانند).

snacks.nvim فقط فایلی را تشخیص می‌دهد که مسیرش با نام بافر یکی باشد؛ پس فایلی که از راه یک پوشهٔ symlink باز شود تشخیص داده نمی‌شود. snacks.nvim هنگام خواندن اولین فایل بارگذاری می‌شود (با `enabled = false` همچنان تنبل می‌ماند). گزینه‌های خود ماژول (مثلاً تابع `setup` دیگر) در `config.snacks.bigfile` می‌روند و روی گزینه‌های بالا ادغام می‌شوند.

## فایل‌های CSV و TSV {#csv-tsv}

Neovim فایل‌های ‏`.csv` و ‏`.tsv` را با filetypeهای `csv` و `tsv` باز می‌کند و رنگ‌آمیزی می‌کند، اما آن‌ها را به‌صورت متن ساده نشان می‌دهد و ردیف‌های بلند شکسته می‌شوند. چند دستور داخلی خواندن فایل‌های عریض را آسان‌تر می‌کند:

- ‏`:setlocal nowrap` شکستن خط‌ها را در این پنجره خاموش می‌کند تا هر ردیف در یک خط صفحه بماند.
- ‏`zl` / ‏`zh` پنجره را یک ستون به راست یا چپ می‌برند، و ‏`zL` / ‏`zH` آن را به اندازهٔ نیم صفحه جابه‌جا می‌کنند. حرکت مکان‌نما از لبهٔ پنجره هم صفحه را جابه‌جا می‌کند.
- وقتی مکان‌نما روی یک مقدار است، ‏`*` همان متن را در جاهای دیگر پیدا می‌کند و دنبال کردن مقدارهای یک ستون در طول فایل را آسان می‌کند.

فایل CSV یا TSV بزرگ‌تر از ۱٫۵ مگابایت، یا با خط‌هایی که میانگینشان از ۱۰۰۰ نویسه بیشتر است، یک [فایل بزرگ](#big-files) است: filetype آن `bigfile` می‌شود و امکانات سنگین خاموش می‌مانند. رنگ‌آمیزی `csv` یا `tsv` روشن می‌ماند.

### ستون‌های هم‌تراز با csvview.nvim

برای ستون‌هایی که زیر هم ردیف می‌شوند و ردیف سرصفحه (header) که بالای پنجره ثابت می‌ماند، [csvview.nvim](https://github.com/hat0uma/csvview.nvim) را به‌عنوان یکی از [افزونه‌های خودتان](configuration.md#user-plugins) اضافه کنید. این افزونه هم‌ترازی را با virtual text نمایش می‌دهد، پس خود فایل تغییر نمی‌کند، و شکستن خط‌ها را در بافرهایی که نمایش می‌دهد خاموش می‌کند. این مشخصه نمایش را برای فایل‌های `csv` و `tsv` روشن می‌کند:

```lua
-- user/plugins/csvview.lua
return {
  "hat0uma/csvview.nvim",
  ft = { "csv", "tsv" },
  cmd = { "CsvViewEnable", "CsvViewDisable", "CsvViewToggle" },
  opts = {},
  config = function(_, opts)
    require("csvview").setup(opts)
    local function enable(buf)
      -- Leave files that the big-file guard flagged as plain text.
      if vim.api.nvim_buf_is_valid(buf) and not vim.b[buf].codeart_bigfile then
        vim.api.nvim_buf_call(buf, function()
          vim.cmd.CsvViewEnable()
        end)
      end
    end
    vim.api.nvim_create_autocmd("FileType", {
      pattern = { "csv", "tsv" },
      callback = function(ev)
        enable(ev.buf)
      end,
    })
    -- The file that loaded the plugin has already fired FileType.
    if vim.tbl_contains({ "csv", "tsv" }, vim.bo.filetype) then
      enable(vim.api.nvim_get_current_buf())
    end
  end,
}
```

lazy.nvim افزونه را در اجرای بعدی Neovim نصب می‌کند. ‏`:CsvViewToggle` نمایش را در بافر جاری خاموش یا روشن می‌کند، و ‏`:CsvViewInfo` جداکننده و اندازه‌ای را که تشخیص داده نشان می‌دهد.

یک فایل CSV یا TSV بزرگ هم افزونه را بارگذاری می‌کند، چون Neovim پیش از آنکه [محافظ فایل‌های بزرگ](#big-files) filetype را به `bigfile` تغییر دهد، filetype را `csv` یا `tsv` قرار می‌دهد. این مشخصه نمایش را برای آن فایل‌ها روشن نمی‌کند تا سبک بمانند. اگر نمایش هم‌تراز را آنجا بخواهید، ‏`:CsvViewToggle` همچنان کار می‌کند، اما تجزیهٔ یک فایل خیلی بزرگ ممکن است کند باشد.

## مخزن‌های بزرگ و monorepoها {#large-repos}

[محافظ فایل‌های بزرگ](#big-files) یک فایل خیلی بزرگ را روان نگه می‌دارد. در یک مخزن بزرگ یا monorepo، بخش‌های کند معمولاً جای دیگری هستند: فهرست کردن فایل‌ها، درخت فایل و سرورهای زبان. آنچه CodeArt از قبل انجام می‌دهد و آنچه می‌توانید تغییر دهید:

- **پایش فایل‌ها (file watcher).** ‏neo-tree از پایشگر libuv خود استفاده نمی‌کند (`use_libuv_file_watcher = false`)، پس درخت همهٔ پوشه‌های یک مخزن بزرگ را زیر نظر نمی‌گیرد و هنگام استفاده تازه می‌شود. neo-tree همچنین فایل‌های نادیده‌گرفته‌شده در git، فایل‌های نقطه‌دار، `node_modules`، ‏`.cache` و `__pycache__` را پنهان می‌کند (`<C-h>` در درخت فایل‌های پنهان را نشان می‌دهد).
- **Pickerها.** جست‌وجوی فایل Telescope از `fd` با `--follow --exclude=.git` استفاده می‌کند و live grep از `rg` با `--hidden --glob=!.git/`، پس هر دو قواعد ignore شما را رعایت می‌کنند، به‌جز فایل‌های پنهان در live grep. ‏`<leader>fd` (یافتن پوشه‌ها) هم به `fd` نیاز دارد. اگر مخزن خیلی بزرگ است جست‌وجو را از یک زیرپوشه شروع کنید، یا یک picker را با `config.telescope` / `config.snacks.picker` محدود کنید.
- **سرورهای زبان.** CodeArt سرورها را بر اساس filetype اجرا می‌کند و ریشهٔ پروژه و ایندکس‌گذاری را به هر سرور و پیش‌فرض‌های nvim-lspconfig واگذار می‌کند. در یک monorepo، سرور ریشهٔ خود را نزدیک‌ترین فایل پروژه (`go.work` / `go.mod`، ‏`package.json` و ...) یا پوشه‌ای که Neovim در آن شروع شده قرار می‌دهد. Neovim را در زیرپروژه‌ای که روی آن کار می‌کنید شروع کنید تا سرور کمتر ایندکس کند. برای basedpyright، ‏`config.language_packs.python.extra_roots` پوشه‌های پروژهٔ دیگر را به یک workspace اضافه می‌کند ([Python](language-packs.md#python)). ‏`:LspInfo` ریشه‌ای را که سرور انتخاب کرده نشان می‌دهد.
- **فایل‌های بزرگ تولیدشده.** bundleهای فشرده و فایل‌های JSON بزرگ با خاموش بودن امکانات سنگین باز می‌شوند؛ محدودیت‌ها را در [فایل‌های بزرگ](#big-files) ببینید.
