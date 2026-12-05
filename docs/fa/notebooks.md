# نوت‌بوک‌ها

extra نوت‌بوک‌ها کار با نوت‌بوک‌های Jupyter را در Neovim ممکن می‌کند: فایل `.ipynb` را مثل کد خوانا باز می‌کنید، سلول‌هایش را در یک kernel جوپیتر اجرا می‌کنید و خروجی درست زیر سلول نشان داده می‌شود، و داخل سلول‌های کد از قابلیت‌های language server (تکمیل، diagnostic، hover) استفاده می‌کنید. این extra **به‌طور پیش‌فرض خاموش است**. وقتی خاموش است چیزی از آن نصب یا بارگذاری نمی‌شود.

| افزونه | کارکرد |
|--------|--------|
| [jupytext.nvim](https://github.com/GCBallesteros/jupytext.nvim) | فایل‌های `.ipynb` را (با دستور `jupytext`) به‌صورت متن باز می‌کند و هنگام ذخیره دوباره به نوت‌بوک برمی‌گرداند |
| [molten-nvim](https://github.com/benlubas/molten-nvim) | کد را در یک kernel جوپیتر اجرا می‌کند و خروجی را زیر سلول نشان می‌دهد (متن، یا تصویر وقتی ترمینالتان بتواند نشان بدهد) |
| [quarto-nvim](https://github.com/quarto-dev/quarto-nvim) و [otter.nvim](https://github.com/jmbuhr/otter.nvim) | LSP، تکمیل و diagnostic داخل سلول‌های کد در فایل‌های Markdown و Quarto |

## راه‌اندازی

پایتون ۳٫۱۰ یا جدیدتر لازم است. ابزارهای نوت‌بوک را در یک virtual environment نصب کنید تا از پایتون سیستم جدا بمانند:

```bash
python3 -m venv ~/.venvs/neovim
~/.venvs/neovim/bin/pip install pynvim jupyter_client ipykernel jupytext
```

بعد extra را روشن کنید و CodeArt را به همان پایتون وصل کنید:

```lua
-- user/settings.lua
M.config = {
  extras = { notebooks = true },
  notebooks = { python = "~/.venvs/neovim/bin/python" },
}
```

دو نکتهٔ دیگر:

- دستور `jupytext` باید در `PATH` باشد (یک برنامه است، نه فقط یک بستهٔ پایتون). یا `~/.venvs/neovim/bin` را به `PATH` اضافه کنید یا آن را جدا با `pipx install jupytext` نصب کنید.
- molten-nvim یک *remote plugin* است: Neovim فقط یک بار، هنگام نصب، از آن باخبر می‌شود (`:UpdateRemotePlugins` که CodeArt خودش اجرا می‌کند). اگر آن لحظه pynvim نصب نبوده باشد، CodeArt اولین باری که یک کلید نوت‌بوک را بزنید آن را اجرا می‌کند و می‌خواهد Neovim را دوباره باز کنید.

`:CodeArtSetup` هم می‌تواند extra را روشن کند. `:checkhealth codeart` را بزنید: بخش «Notebooks extra» پایتون، `pynvim`، `jupyter_client`، `ipykernel`، دستور `jupytext` و backend تصویر را بررسی می‌کند و برای هر مورد گم‌شده می‌گوید چه چیزی نصب کنید. نبودن یک مورد فقط هشدار است، هیچ‌وقت هنگام شروع خطا نمی‌دهد. `:checkhealth molten jupytext` بررسی‌های خود آن افزونه‌ها را اجرا می‌کند.

زبان‌های دیگر kernel جوپیتر خودشان را می‌خواهند، مثلاً IRkernel برای R یا IJulia برای Julia. `jupyter kernelspec list` نشان می‌دهد چه چیزی نصب است.

## باز کردن نوت‌بوک

فایل `.ipynb` را مثل هر فایل دیگری باز کنید. jupytext آن را به متن تبدیل می‌کند و ذخیره‌کردن دوباره همان نوت‌بوک را می‌سازد (خروجی‌ها و metadata نگه داشته می‌شوند).

`config.notebooks.format` شکل متنی را انتخاب می‌کند:

| فرمت | چه می‌بینید | سلول‌ها |
|------|-------------|---------|
| `"percent"` (پیش‌فرض) | یک اسکریپت به زبان نوت‌بوک | خط‌های `# %%` (برای سلول متنی `# %% [markdown]`) |
| `"markdown"` | Markdown | بلوک‌های کدِ حصاردار (fenced) |
| `"quarto"` | Markdown مخصوص Quarto (`.qmd`) | chunkهای `{python}`. jupytext برای این فرمت دستور `quarto` را می‌خواهد |

```lua
M.config = {
  extras = { notebooks = true },
  notebooks = { format = "markdown" },
}
```

اگر کنترل بیشتری می‌خواهید، `config.jupytext` به `setup()` افزونهٔ jupytext.nvim داده می‌شود و بر فرمت غلبه می‌کند (مثلاً `style = "light"`).

نکته‌ها:

- jupytext تا وقتی نوت‌بوک باز است نسخهٔ متنی را کنار آن می‌نویسد (`analysis.py` کنار `analysis.ipynb`) و با بستن بافر پاکش می‌کند. فایلی که از قبل با آن نام بوده باشد به‌عنوان نسخهٔ متنی خوانده می‌شود، پس کنار `analysis.ipynb` یک `analysis.py` بی‌ربط نگه ندارید.
- اگر دستور `jupytext` نباشد یا نتواند فایل را تبدیل کند، نوت‌بوک به‌صورت **JSON فقط‌خواندنی** با یک هشدار باز می‌شود، تا ذخیره‌کردن هرگز نتواند آن را با یک فایل خالی جایگزین کند.
- نوت‌بوک‌های بدون اطلاعات kernel و نوت‌بوک‌ها به زبان‌هایی که jupytext.nvim نمی‌شناسد، به‌جای خطا به‌صورت Python یا طبق `language_info` باز می‌شوند.

## اجرای سلول‌ها

همهٔ کلیدها با `<leader>j` شروع می‌شوند (Space و بعد `j`؛ which-key این گروه را «Notebook» نشان می‌دهد).

| کلید | حالت | کارکرد |
|------|------|--------|
| `<leader>ji` | normal | شروع یک kernel برای این بافر. kernel زبان بافر را انتخاب می‌کند (`python3`، `ir`، `julia`) و اگر انتخاب روشنی نباشد می‌پرسد |
| `<leader>jr` | normal | اجرای سلول زیر مکان‌نما |
| `<leader>jr` | visual | اجرای متن انتخاب‌شده |
| `<leader>jl` | normal | اجرای خط فعلی |
| `<leader>ja` | normal | اجرای همهٔ سلول‌ها از بالا به پایین (اول یک kernel شروع کنید) |
| `<leader>jR` | normal | اجرای دوبارهٔ سلول با کدی که الان دارد |
| `<leader>jo` | normal | نشان دادن خروجی سلول در یک پنجره و رفتن به آن |
| `<leader>jh` | normal | پنهان کردن پنجرهٔ خروجی |
| `<leader>jd` | normal | حذف خروجی سلول زیر مکان‌نما |
| `<leader>jk` | normal | قطع (interrupt) کردن kernel |
| `<leader>jn` / `<leader>jp` | normal | رفتن به سلول بعدی / قبلی |

چه چیزی سلول حساب می‌شود:

- در اسکریپت‌ها، هر چیزی بین دو خط `# %%` (برای زبان‌های دیگر `// %%`، `-- %%` و `% %%` هم کار می‌کنند). سلول‌های `# %% [markdown]` و `# %% [raw]` متن هستند و هرگز اجرا نمی‌شوند. اسکریپتی که نشانه ندارد یک سلول است.
- در فایل‌های Markdown و Quarto، یک بلوک کد حصاردار که زبان دارد (` ```python `، ` ```{python} `، `~~~r`). «اجرای همه» بلوک‌های هم‌زبان با سلول زیر مکان‌نما (یا اولین سلول) را اجرا می‌کند، پس chunk زبان R به kernel پایتون نمی‌رود.

خروجی به‌صورت virtual text زیر سلول می‌آید و تا وقتی سلول را دوباره اجرا یا حذف نکنید می‌ماند. اگر `<leader>ji` را نزده باشید، اولین اجرا در یک بافر می‌پرسد کدام kernel شروع شود. متغیرها در kernel می‌مانند، پس سلول‌ها می‌توانند از چیزهایی که سلول‌های قبلی ساخته‌اند استفاده کنند.

همهٔ دستورهای خود molten هم کار می‌کنند (`:MoltenInit`، `:MoltenInterrupt`، `:MoltenRestart`، `:MoltenSave`، `:MoltenExportOutput` و ...)؛ [README آن](https://github.com/benlubas/molten-nvim#usage) را ببینید.

### تصویرها {#images}

وقتی backend تصویر باشد نمودارها به‌صورت تصویر نشان داده می‌شوند، وگرنه به‌صورت متن:

- نمایشگر تصویر [snacks.nvim](https://github.com/folke/snacks.nvim) که CodeArt خودش دارد، وقتی ترمینالتان پروتکل گرافیکی kitty را پشتیبانی کند (kitty، Ghostty، WezTerm و چند ترمینال دیگر). ImageMagick (`magick`) برای بعضی فرمت‌ها کمک می‌کند؛
- [image.nvim](https://github.com/3rd/image.nvim) وقتی آن را به‌عنوان افزونهٔ خودتان اضافه کرده باشید (بخش «افزونه‌های شما» در صفحهٔ [پیکربندی](configuration.md#user-plugins)).

برای نگه داشتن خروجی متنی `config.molten = { image_provider = "none" }` را بگذارید. `:checkhealth codeart` می‌گوید کدام backend در کار است.

## فایل‌های Markdown و Quarto

در فایل‌های `.qmd` و در فایل‌های Markdown که بلوک کد `python`، `r` یا `julia` دارند، کدِ هر سلول از language serverهای همان زبان تکمیل، diagnostic، hover و رفتن به تعریف می‌گیرد (از راه otter.nvim). serverها را با بسته‌های زبان نصب کنید (مثلاً بستهٔ `python`). فایل‌های Markdown بدون چنین بلوک‌هایی دست نمی‌خورند و `config.notebooks.markdown = false` بخش Markdown را خاموش می‌کند.

`:QuartoPreview` پیش‌نمایش یک سند Quarto را نشان می‌دهد و دستور [`quarto`](https://quarto.org/docs/get-started/) را می‌خواهد. `:QuartoActivate` قابلیت‌های سلول را دستی در بافر فعلی روشن می‌کند.

## گزینه‌ها

```lua
M.config = {
  extras = { notebooks = true },
  notebooks = {
    format = "percent",   -- "percent"، "markdown" یا "quarto"
    markdown = true,      -- LSP در سلول‌های کد فایل‌های Markdown
    python = "",          -- پایتون دارای pynvim و jupyter_client؛ "" = انتخاب خود Neovim
  },
  -- گزینه‌های molten: متغیرهای molten_* بدون پیشوند
  molten = { output_win_max_height = 30, virt_text_output = false },
  -- گزینه‌های افزونه‌ها
  jupytext = {},
  quarto = {},
  otter = {},
}
```

CodeArt برای molten این‌ها را می‌گذارد: `auto_open_output = false`، `virt_text_output = true`، `wrap_output = true`، `output_win_max_height = 20` و `use_border_highlights = true`؛ هرچه در `config.molten` بگذارید غلبه می‌کند. `config.notebooks.python` مقدار `vim.g.python3_host_prog` را می‌گذارد که همهٔ افزونه‌های پایتونی Neovim از آن استفاده می‌کنند. اگر خودتان `vim.g.python3_host_prog` را گذاشته باشید، مال شما غلبه می‌کند.

برای نگه داشتن extra و حذف یک افزونه: `M.disable_plugins = { molten = true }`. پرچم‌ها `jupytext`، `molten` و `quarto` (quarto-nvim و otter.nvim) هستند. بدون molten کلیدهای `<leader>j` وجود ندارند.

## عیب‌یابی

- **«molten-nvim needs pynvim and jupyter_client, and ... does not have them»**: پایتونی که CodeArt پیدا کرده آن‌ها را ندارد. `config.notebooks.python` را مثل بالا روی `python` همان virtual environment بگذارید.
- **«was not registered with Neovim yet»**: یک بار Neovim را ببندید و دوباره باز کنید، بعد کلید را دوباره بزنید.
- **نوت‌بوک به‌صورت JSON باز می‌شود**: دستور `jupytext` را نصب کنید و در `PATH` بگذارید، بعد فایل را دوباره باز کنید. `jupytext --to py:percent file.ipynb` در ترمینال نشان می‌دهد تبدیل چرا شکست می‌خورد.
- **«Could not initialize kernel named ...»**: برای آن زبان kernel وجود ندارد. `jupyter kernelspec list` نصب‌شده‌ها را نشان می‌دهد؛ برای پایتون `pip install ipykernel` را در همان محیطی که `jupyter_client` هست بزنید.
- **تصویر نمی‌بینید**: بخش [تصویرها](#images) را ببینید. `:checkhealth codeart` backend را نشان می‌دهد.
