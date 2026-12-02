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
