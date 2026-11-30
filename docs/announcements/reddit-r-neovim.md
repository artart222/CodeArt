<!--
Draft r/neovim post for the CodeArt <VERSION> release. Not part of the docs
site (excluded in mkdocs.yml) and not synced to the wiki.

Before posting, replace <VERSION> with the release tag, check that the docs
site is live and that the GIF link works (it points at main).
-->

# r/neovim post: CodeArt <VERSION>

## Title options

1. CodeArt <VERSION>: my Neovim config now needs fewer plugins, has a docs site, and is easy to try with NVIM_APPNAME
2. CodeArt <VERSION>: a settings file updates can't conflict with, built-in replacements for 7 plugins, and new docs
3. I cleaned up my Neovim distro, CodeArt: 7 plugins replaced by built-ins or snacks.nvim, now with docs

Flair: **Plugin** (or **Discussion** if the mods prefer that for configs/distros; check the sidebar rules first).

## Body (Reddit markdown, paste as-is)

```markdown
Hi r/neovim! I maintain [CodeArt](https://github.com/artart222/CodeArt), a Lua Neovim config/distro I've been working on for a few years. <VERSION> is out, and it's mostly a cleanup release, so I thought I'd share what changed and why.

Demo GIF (30 s): https://raw.githubusercontent.com/artart222/CodeArt/main/docs/assets/demo.gif

**What it is**

A ready-to-use setup for Neovim 0.12+: lazy.nvim, blink.cmp, Mason + nvim-lspconfig, conform.nvim and nvim-lint, nvim-treesitter (`main` branch), neo-tree, Telescope, bufferline/lualine, which-key, gitsigns, toggleterm, nvim-dap, and a handful of themes (Enfocado by default, plus Tokyonight, Nightfly, Moonfly, Nordic, Onedark and Catppuccin). Every plugin can be turned off with one flag.

**What's new**

- **Your settings live in one file, `codeart_settings.lua`.** It's git-ignored and deep-merged over the defaults, so it only holds what you change and `:CodeArtUpdate` (`git pull --ff-only` + `:Lazy sync`) never conflicts with it. If you edited the old `lua/user_settings.lua`, CodeArt offers to migrate it.
- **Fewer plugins.** Seven were replaced by Neovim built-ins, small built-in modules, or snacks.nvim:
  - Comment.nvim + nvim-ts-context-commentstring → built-in `gc`/`gcc` + ts-comments.nvim, plus CodeArt's own `gco`/`gcO`/`gcA` and `gb`/`gbc` block comments
  - true-zen.nvim → snacks.nvim zen/zoom
  - neoscroll.nvim → snacks.nvim scroll (still off by default)
  - lsp_signature.nvim → blink.cmp signature help + a small built-in end-of-line hint for the parameter you're typing
  - vim-resize → a built-in edge-aware resize module (now on `<C-arrows>`, so `H`/`J`/`K`/`L` are stock Vim again)
  - mkdir.nvim → a built-in autocmd
  - nord.nvim was also swapped for nordic.nvim.
- **Old settings keep working.** Renamed flags (`truezen`, `neoscroll`, `lsp_signature`, `vim_resize`, `nord`, ...) are mapped onto the new ones, with a one-time notice that tells you what changed.
- **Docs site:** https://artart222.github.io/CodeArt/ (install, every option, every key map, a migration guide, troubleshooting).
- CI now tests on the minimum supported Neovim (0.12.0) and the latest stable.

**Try it without touching your config**

    git clone https://github.com/artart222/CodeArt ~/.config/codeart
    NVIM_APPNAME=codeart nvim

It gets its own config/data/state/cache folders; delete `~/.config/codeart` and `~/.local/{share,state}/codeart` plus `~/.cache/codeart` to remove it. You need `tree-sitter-cli` ≥ 0.26.1, ripgrep, fd and a Nerd Font.

**Known rough edges**

- On macOS, Ctrl+Left/Right switch Spaces by default, so the new resize keys need that shortcut turned off (or `config.resize.keys = "shift_hjkl"` for the old maps).
- With blink.cmp on, `<C-k>` in insert mode toggles the signature window, which takes over digraphs.

Feedback and issues are very welcome, especially from people coming from other distros: what would make you keep (or drop) a config like this?

Repo: https://github.com/artart222/CodeArt · Docs: https://artart222.github.io/CodeArt/ · Changelog: https://github.com/artart222/CodeArt/blob/main/CHANGELOG.md
```

## Posting tips

- **Release first.** Push, tag <VERSION>, publish the GitHub release and make sure the docs site and the GIF URL load before posting.
- **Flair and rules.** Read the current r/neovim rules in the sidebar before posting (self-promotion and flair rules change); pick the flair they ask for, usually "Plugin" for configs/distros.
- **Media.** Markdown image links don't render in Reddit text posts (the body above links the GIF instead). Either make it an image/video post with the GIF (convert to MP4 for better quality) and put the text in the first comment, or keep a text post and link the GIF.
- **Timing.** Weekday mornings in US Eastern time (about 14:00–17:00 UTC; roughly 17:30–20:30 Tehran time) get the most eyes on r/neovim. Avoid weekends and Friday evenings.
- **Stay around for the first 2–3 hours** and answer every comment. Expect "why not just use LazyVim/kickstart?" Answer it honestly (different defaults, one settings file, everything toggleable) instead of arguing.
- **Don't cross-post the same day.** If it goes well, r/vim or a Neovim Discord can follow later.
- Thank people who report bugs and link the fix commit/issue in a reply.
