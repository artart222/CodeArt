# AI

The AI extra adds [CodeCompanion](https://github.com/olimorris/codecompanion.nvim): a chat buffer next to your code and inline edits, with the LLM you choose. It is **off by default**. With it off, nothing about CodeCompanion is installed or loaded, and with it on, nothing is sent anywhere until you open a chat or ask for an edit.

```lua
-- user/settings.lua
M.config = {
  extras = { ai = true },
  codecompanion = {
    interactions = {
      chat = { adapter = "anthropic" }, -- or "openai", "gemini", "deepseek", "mistral", ...
      inline = { adapter = "anthropic" },
    },
  },
}
```

Restart Neovim (or run `:Lazy install`). `:CodeArtSetup` can turn the extra on too, in the optional plugins question.

## Keys

| Keys | Mode | What it does |
|------|------|--------------|
| `<leader>aa` | normal | Open or hide the chat |
| `<leader>aa` | visual | Add the selection to the chat |
| `<leader>ai` | normal, visual | Inline edit: asks for a prompt, then changes the buffer (or the selection) in place. You accept or reject the change |

All of CodeCompanion's own commands work as well: `:CodeCompanionChat`, `:CodeCompanion <prompt>`, `:CodeCompanionActions` and `:CodeCompanionCmd`. In the chat buffer, `?` shows its keys.

## Choosing the LLM

CodeCompanion calls the service behind an *adapter*. Everything in `config.codecompanion` goes to `require("codecompanion").setup()`, so its [configuration docs](https://codecompanion.olimorris.dev/configuration/adapters-http) apply as they are.

- **An API key.** HTTP adapters read the key from an environment variable named after the provider, such as `ANTHROPIC_API_KEY`, `OPENAI_API_KEY` or `GEMINI_API_KEY`. Set it in your shell profile, not in `user/settings.lua`, so it stays out of your config files.
- **GitHub Copilot.** Without an adapter, CodeCompanion uses Copilot, which works once you have signed in with copilot.vim or copilot.lua. `:checkhealth codeart` warns when no adapter is set, so you know which one is in use.
- **An agent.** Adapters such as `claude_code`, `codex` and `gemini_cli` run a coding agent over the Agent Client Protocol in the chat buffer. Each needs its own setup; see [ACP adapters](https://codecompanion.olimorris.dev/configuration/adapters-acp).

### A local model

With [Ollama](https://ollama.com/) running on your machine, nothing leaves it:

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

Pull the model first (`ollama pull qwen3:8b`). Any model Ollama has works; smaller ones answer faster but edit less reliably.

## Checking it

`:checkhealth codeart` shows the AI extra in the Extras section: whether codecompanion.nvim is installed and which adapter the chat uses. `:checkhealth codecompanion` checks CodeCompanion's own requirements (curl, the yaml parser, which CodeArt installs when the extra first loads).

To keep the extra on but drop the plugin for a while: `M.disable_plugins = { codecompanion = true }`.

## sidekick.nvim {#sidekick}

[sidekick.nvim](https://github.com/folke/sidekick.nvim) adds two things: GitHub Copilot's **next edit suggestions** (NES: whole refactorings or multi-line changes anywhere in the file, shown as a diff you jump through and apply), and a **terminal for AI command-line tools** (Claude, Gemini, Codex, Copilot CLI, ...) that can get the current file, the selection or a prompt from a library. It needs Neovim 0.11.2 or newer, which CodeArt's Neovim 0.12 covers.

It is a separate opt-in extra, **off by default**, and works with or without the AI extra (CodeCompanion):

```lua
-- user/settings.lua
M.config = {
  extras = { sidekick = true },
}
```

Restart Neovim and run `:Lazy install`. `disable_plugins.sidekick = true` drops it again, and sidekick.nvim's options go in `config.sidekick`.

| Keys | Mode | What it does |
|------|------|--------------|
| `<Tab>` | insert | blink.cmp: the next snippet stop or item, then the next edit suggestion, then the usual `<Tab>` |

In normal mode `<Tab>` stays CodeArt's next buffer (bufferline), so sidekick does not map it.
| `<leader>aA` | normal | Show or hide the AI CLI terminal (CodeCompanion keeps `<leader>aa` and `<leader>ai`) |
| `<leader>as` | normal | Choose an AI CLI tool |
| `<leader>ad` | normal | Close the CLI session |
| `<leader>at` | normal, visual | Send "this" (the context under the cursor, or the selection) |
| `<leader>af` | normal | Send the file |
| `<leader>av` | visual | Send the selection |
| `<leader>ap` | normal, visual | Choose a prompt from the library |
| `<C-.>` | normal, terminal, insert, visual | Focus the AI CLI terminal |

`:Sidekick` has the same actions as commands.

- **Next edit suggestions** need the official `copilot-language-server`, enabled with `vim.lsp.enable("copilot")` (nvim-lspconfig ships its configuration), and a Copilot sign-in (`:LspCopilotSignIn`). CodeArt does not install or enable Copilot for you. Without it, the AI CLI terminal still works. `:checkhealth sidekick` and `:checkhealth codeart` say whether a Copilot server is enabled.
- The AI CLI tools are programs you install yourself; sidekick starts the ones it finds on `PATH`.

## Other AI plugins

CodeArt ships one AI plugin so that its keys, health and docs stay simple. Others work as your own plugins in `additional_plugins` (see [Extra plugins](configuration.md#extra-plugins)):

```lua
-- user/settings.lua: Copilot suggestions as you type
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
-- user/settings.lua: Claude Code in a terminal split, with your buffers as context
M.additional_plugins = {
  {
    "coder/claudecode.nvim",
    dependencies = { "folke/snacks.nvim" },
    cmd = { "ClaudeCode", "ClaudeCodeSend" },
    opts = {},
  },
}
```

Pick keys for them that do not clash with `<leader>aa` and `<leader>ai` if the AI extra is on too.

### Reviewing AI agent diffs (`agent-review.nvim`) {#agent-review}

If you use CLI coding agents (for example alongside the [sidekick extra](#sidekick)) and want a side-by-side diff view with inline comments you can hand back to the agent, add [agent-review.nvim](https://github.com/therestlesscat/agent-review.nvim) in `user/plugins/agent-review.lua`:

```lua
return {
  "therestlesscat/agent-review.nvim",
  cmd = { "AgentReview" },
  opts = {},
}
```
