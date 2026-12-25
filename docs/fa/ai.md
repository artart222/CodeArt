# هوش مصنوعی

extra هوش مصنوعی افزونهٔ [CodeCompanion](https://github.com/olimorris/codecompanion.nvim) را اضافه می‌کند: یک بافر گفت‌وگو کنار کدتان و ویرایش مستقیم کد، با همان مدل زبانی (LLM) که خودتان انتخاب می‌کنید. این extra **به‌طور پیش‌فرض خاموش است**. وقتی خاموش است چیزی از CodeCompanion نصب یا بارگذاری نمی‌شود، و وقتی روشن است تا گفت‌وگویی باز نکنید یا ویرایشی نخواهید، چیزی به جایی فرستاده نمی‌شود.

```lua
-- user/settings.lua
M.config = {
  extras = { ai = true },
  codecompanion = {
    interactions = {
      chat = { adapter = "anthropic" }, -- یا "openai"، "gemini"، "deepseek"، "mistral" و ...
      inline = { adapter = "anthropic" },
    },
  },
}
```

Neovim را دوباره باز کنید (یا `:Lazy install` را بزنید). `:CodeArtSetup` هم در سؤال افزونه‌های اختیاری می‌تواند این extra را روشن کند.

## کلیدها

| کلید | حالت | کارکرد |
|------|------|--------|
| `<leader>aa` | normal | باز یا پنهان کردن گفت‌وگو |
| `<leader>aa` | visual | افزودن متن انتخاب‌شده به گفت‌وگو |
| `<leader>ai` | normal و visual | ویرایش مستقیم: یک دستور می‌پرسد و بعد بافر (یا بخش انتخاب‌شده) را همان‌جا تغییر می‌دهد. تغییر را خودتان می‌پذیرید یا رد می‌کنید |

دستورهای خود CodeCompanion هم کار می‌کنند: `:CodeCompanionChat`، `:CodeCompanion <prompt>`، `:CodeCompanionActions` و `:CodeCompanionCmd`. در بافر گفت‌وگو کلید `?` کلیدهایش را نشان می‌دهد.

## انتخاب مدل

CodeCompanion از راه یک *adapter* به سرویس وصل می‌شود. هر چه در `config.codecompanion` بگذارید به `require("codecompanion").setup()` می‌رسد، پس [مستندات پیکربندی](https://codecompanion.olimorris.dev/configuration/adapters-http) خودش همان‌طور که هست به کار می‌آید.

- **کلید API.** adapterهای HTTP کلید را از یک متغیر محیطی به نام همان سرویس می‌خوانند، مثل `ANTHROPIC_API_KEY`، `OPENAI_API_KEY` یا `GEMINI_API_KEY`. آن را در پروفایل shell بگذارید، نه در `user/settings.lua`، تا در فایل‌های پیکربندی‌تان نباشد.
- **GitHub Copilot.** اگر adapter تعیین نکنید، CodeCompanion از Copilot استفاده می‌کند؛ کافی است با copilot.vim یا copilot.lua وارد شده باشید. `:checkhealth codeart` وقتی adapter تعیین نشده هشدار می‌دهد تا بدانید کدام استفاده می‌شود.
- **یک agent.** adapterهایی مثل `claude_code`، `codex` و `gemini_cli` یک agent برنامه‌نویسی را با Agent Client Protocol در بافر گفت‌وگو اجرا می‌کنند. هر کدام راه‌اندازی خودش را دارد؛ صفحهٔ [adapterهای ACP](https://codecompanion.olimorris.dev/configuration/adapters-acp) را ببینید.

### مدل محلی

اگر [Ollama](https://ollama.com/) روی سیستم خودتان اجرا شود، چیزی از آن بیرون نمی‌رود:

```lua
M.config = {
  extras = { ai = true },
  codecompanion = {
    interactions = {
      chat = { adapter = { name = "ollama", model = "qwen3:8b" } },
      inline = { adapter = { name = "ollama", model = "qwen3:8b" } },
    },
  },
}
```

اول مدل را بگیرید (`ollama pull qwen3:8b`). هر مدلی که Ollama دارد کار می‌کند؛ مدل‌های کوچک‌تر سریع‌تر جواب می‌دهند ولی ویرایش‌هایشان کمتر قابل اعتماد است.

## بررسی

`:checkhealth codeart` در بخش Extras نشان می‌دهد که codecompanion.nvim نصب است یا نه و گفت‌وگو از کدام adapter استفاده می‌کند. `:checkhealth codecompanion` نیازهای خود CodeCompanion را بررسی می‌کند (curl و پارسر yaml که CodeArt بار اولی که extra بارگذاری شود نصبش می‌کند).

برای این‌که extra روشن بماند ولی افزونه مدتی کنار برود: `M.disable_plugins = { codecompanion = true }`.

## ‏sidekick.nvim {#sidekick}

‏[sidekick.nvim](https://github.com/folke/sidekick.nvim) دو چیز اضافه می‌کند: **پیشنهادهای ویرایش بعدی** GitHub Copilot (NES: refactoring کامل یا تغییرهای چندخطی در هر جای فایل، که به‌صورت diff نشان داده می‌شوند و می‌توانید بین آن‌ها جابه‌جا شوید و اعمالشان کنید)، و یک **ترمینال برای ابزارهای هوش مصنوعی خط فرمان** (Claude، Gemini، Codex، Copilot CLI و ...) که می‌تواند فایل جاری، متن انتخاب‌شده یا یک prompt از کتابخانه را بگیرد. به Neovim 0.11.2 یا تازه‌تر نیاز دارد که Neovim 0.12 مورد نیاز CodeArt آن را پوشش می‌دهد.

این یک extra اختیاری جداگانه است، به‌طور **پیش‌فرض خاموش**، و با یا بدون extra هوش مصنوعی (CodeCompanion) کار می‌کند:

```lua
-- user/settings.lua
M.config = {
  extras = { sidekick = true },
}
```

Neovim را دوباره اجرا کنید و `:Lazy install` را بزنید. `disable_plugins.sidekick = true` آن را دوباره حذف می‌کند و گزینه‌های sidekick.nvim در `config.sidekick` قرار می‌گیرند.

| کلیدها | حالت | کار |
|------|------|--------------|
| `<Tab>` | insert | ‏blink.cmp: توقف بعدی snippet یا مورد بعدی، سپس پیشنهاد ویرایش بعدی، سپس `<Tab>` معمولی |

در حالت normal، `<Tab>` همان رفتن به بافر بعدی CodeArt (bufferline) می‌ماند، پس sidekick آن را تغییر نمی‌دهد.
| `<leader>aA` | normal | نشان دادن یا پنهان کردن ترمینال AI CLI (‏CodeCompanion کلیدهای `<leader>aa` و `<leader>ai` را نگه می‌دارد) |
| `<leader>as` | normal | انتخاب یک ابزار AI CLI |
| `<leader>ad` | normal | بستن نشست CLI |
| `<leader>at` | normal، visual | فرستادن «این» (context زیر مکان‌نما یا متن انتخاب‌شده) |
| `<leader>af` | normal | فرستادن فایل |
| `<leader>av` | visual | فرستادن متن انتخاب‌شده |
| `<leader>ap` | normal، visual | انتخاب یک prompt از کتابخانه |
| `<C-.>` | normal، terminal، insert، visual | رفتن به ترمینال AI CLI |

‏`:Sidekick` همین کارها را به‌صورت دستور دارد.

- **پیشنهادهای ویرایش بعدی** به `copilot-language-server` رسمی نیاز دارند که با `vim.lsp.enable("copilot")` فعال شود (پیکربندی آن همراه nvim-lspconfig است)، و به ورود به Copilot (`:LspCopilotSignIn`). CodeArt خودش Copilot را نصب یا فعال نمی‌کند. بدون آن، ترمینال AI CLI همچنان کار می‌کند. `:checkhealth sidekick` و `:checkhealth codeart` می‌گویند آیا سرور Copilot فعال است.
- ابزارهای AI CLI برنامه‌هایی هستند که خودتان نصب می‌کنید؛ sidekick آن‌هایی را که روی `PATH` پیدا کند اجرا می‌کند.

## افزونه‌های دیگر هوش مصنوعی

CodeArt فقط یک افزونهٔ هوش مصنوعی دارد تا کلیدها، health و مستنداتش ساده بمانند. بقیه به‌عنوان افزونهٔ خودتان در `additional_plugins` کار می‌کنند (بخش «افزونه‌های اضافه» در صفحهٔ [پیکربندی](configuration.md)):

```lua
-- user/settings.lua: پیشنهادهای Copilot هنگام تایپ
M.additional_plugins = {
  {
    "zbirenbaum/copilot.lua",
    cmd = "Copilot",
    event = "InsertEnter",
    opts = { suggestion = { auto_trigger = true } },
  },
}
```

```lua
-- user/settings.lua: Claude Code در یک ترمینال کناری، با بافرهای شما به‌عنوان زمینه
M.additional_plugins = {
  {
    "coder/claudecode.nvim",
    dependencies = { "folke/snacks.nvim" },
    cmd = { "ClaudeCode", "ClaudeCodeSend" },
    opts = {},
  },
}
```

اگر extra هوش مصنوعی هم روشن است، برای این‌ها کلیدهایی انتخاب کنید که با `<leader>aa` و `<leader>ai` تداخل نداشته باشند.

### بازبینی diff ایجنت‌های هوش مصنوعی (`agent-review.nvim`) {#agent-review}

اگر از ایجنت‌های خط فرمان (مثلاً کنار [extra سایدکیک](#sidekick)) استفاده می‌کنید و یک نمای diff کنار هم با یادداشت‌های درون‌خطی می‌خواهید تا به ایجنت برگردانید، [agent-review.nvim](https://github.com/therestlesscat/agent-review.nvim) را در `user/plugins/agent-review.lua` اضافه کنید:

```lua
return {
  "therestlesscat/agent-review.nvim",
  cmd = { "AgentReview" },
  opts = {},
}
```
