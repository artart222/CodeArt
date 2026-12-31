-- Default values for user/settings.lua (CodeArt v3 schema).
--
-- CodeArt deep-merges your user/settings.lua over this table. Do not edit this
-- file; put your changes in user/settings.lua (:CodeArtConfig).

---@type codeart.Settings
local M = {
  schema_version = 3,

  -- Plugin manager backend and plugin toggles/options.
  plugins = {
    -- "lazy" (default) or "vim_pack" (experimental opt-in, Neovim 0.12+).
    backend = "lazy",

    -- Positive booleans for core, theme, and tool plugins (true = enabled).
    enabled = {
      -- Core & libraries
      plenary = true,
      nvim_web_devicons = true,
      which_key = true,
      snacks = true, -- zen mode, buffer zoom, bigfile, optional picker/scroll

      -- Colorschemes (pick active one in ui.colorscheme)
      tokyonight = true,
      nightfly = true,
      moonfly = true,
      nordic = true,
      onedark = true,
      catppuccin = false, -- off by default
      nvim_enfocado = true,

      -- Picker & navigation
      telescope = true,
      telescope_fzf_native = true,
      telescope_find_directories = true,
      neo_tree = true,
      outline = true,
      trouble = true,
      todo_comments = true,
      scrollview = true,

      -- Editing & UI chrome
      lualine = true,
      nvim_bufferline = true,
      indent_blankline = true,
      dashboard = true,
      nvim_colorizer = true,
      surround = true,
      autopairs = true,
      nvim_ts_autotag = true,
      ts_comments = true,
      vim_matchup = true,
      toggleterm = true,

      -- Git
      fugitive = true,
      gitsigns = true,

      -- Completion, syntax & LSP tooling
      blink_cmp = true,
      luasnip = true,
      friendly_snippets = true,
      treesitter = true,
      nvim_lspconfig = true,
      mason = true,
      mason_lspconfig = true,
      conform = true,
      lint = true,
      schemastore = true,

      -- Debug, test & task runners
      nvim_dap = true,
      nvim_dap_ui = true,
      mason_nvim_dap = true,
      neotest = true,
      overseer = true,
    },

    -- Raw plugin setup() tables (merged into each plugin's default setup).
    opts = {
      conform = {
        format_on_save = {
          timeout_ms = 500,
          lsp_fallback = true,
        },
      },
    },

    -- Inline plugin specs. Prefer one file per spec in user/plugins/*.lua.
    extra = {
      {
        "Mofiqul/vscode.nvim",
        colorscheme = "vscode",
      },
    },
  },

  ui = {
    colorscheme = "enfocado",
    picker = "telescope", -- "telescope" | "snacks"
    smooth_scroll = false, -- snacks.nvim smooth scrolling
    statusline_hide = {
      "dashboard",
      "alpha",
      "TelescopePrompt",
      "TelescopeResults",
      "lazy",
      "lspinfo",
      "mason",
      "neo-tree",
      "neo-tree-popup",
    },
    cursorline_hide = {
      "dashboard",
      "alpha",
      "TelescopePrompt",
      "TelescopeResults",
      "lazy",
      "lspinfo",
      "mason",
      "neo-tree",
      "neo-tree-popup",
      "toggleterm",
      "dap-repl",
      "dapui_console",
    },
  },

  editor = {
    autoread = true, -- native fs-watcher on 0.13+; FocusGained/BufEnter fallback on 0.12
    better_escape = false,
    -- Low-latency defaults in SSH / remote sessions only (docs/remote.md,
    -- "Slow links"). false turns them off; a table changes single parts.
    remote_tuning = {
      enabled = true,
      ttimeoutlen = 10,
      smooth_scroll = false,
      better_escape = false,
    },
    mkdir_on_save = true,
    comment_keymaps = true,
    bigfile = {
      enabled = true,
      notify = true,
      size = 1.5 * 1024 * 1024,
      line_length = 1000,
    },
    multicursor = { -- active only on Neovim 0.13+
      enabled = false,
      keys = { next = "<C-n>", all = "<A-n>" },
      statusline = true,
      statusline_icon = "󰗧",
    },
    sessions = {
      enabled = false,
    },
    resize = {
      enabled = true,
      keys = "ctrl_arrows", -- "ctrl_arrows" | "shift_hjkl"
      step_h = 3,
      step_v = 1,
    },
  },

  lsp = {
    inlay_hints = { enabled = true },
    code_lens = { enabled = true },
    signature_hint = {
      enabled = true,
      prefix = "",
      inline = false,
      hl = "LspSignatureActiveParameter",
    },
    file_operations = true,
    lspsaga = false,
    setup = function() end,
  },

  debug = {
    launch_json = true,
    filter_launch_json = true,
    persistent_breakpoints = true,
    auto_open_ui = true,
    ui = "dap-ui", -- "dap-ui" | "dap-view"
  },

  languages = {
    enabled = { "lua" },
    auto_install = true,
    packs = {
      lua = { lsp = "lua_ls" }, -- "lua_ls" | "emmylua_ls"
      web = { chrome_url = "http://localhost:5173" },
      csharp = {
        razor = false,
        easy_dotnet = false,
        netcoredbg_arm64 = true,
        debugger = "netcoredbg", -- "netcoredbg" | "sharpdbg"
        xaml = false,
      },
      python = { extra_roots = {} },
      java = {
        spring = false,
        lsp = "jdtls", -- "jdtls" | "intellij_lsp"
        intellij_accept_eula = false,
      },
      kotlin = {
        lsp = "kotlin_lsp", -- "kotlin_lsp" | "intellij_lsp"
        intellij_accept_eula = false,
      },
      erlang = { server = "elp" }, -- "elp" | "erlangls"
      clojure = { conjure = true, paredit = true },
      cpp = { cmake = true },
      r = { r_nvim = true },
    },
  },

  -- Boolean shorthand (e.g. editing = true) turns all sub-plugins on;
  -- table form lets you override sub-plugins or options cleanly.
  extras = {
    editing = { enabled = false, flash = true, treesitter_textobjects = true, grug_far = true },
    git = { enabled = false, diffview = true },
    ai = { enabled = false, codecompanion = true },
    sidekick = { enabled = false, sidekick = true },
    minimap = { enabled = false, xmap = true },
    notebooks = {
      enabled = false,
      format = "percent", -- "percent" | "markdown"
      markdown = true,
      python = "",
      jupytext = true,
      molten = true,
      quarto = true,
    },
    android = {
      enabled = false,
      sdk = "",
      variant = "debug",
      module = "",
      package = "",
      logcat_level = "I",
      logcat_max_lines = 10000,
      gradle_tasks = {},
      emulator_args = {},
    },
    vimtex = {
      enabled = false,
      vimtex = true,
      view_method = "", -- "" = Skim on macOS, zathura on Linux, SumatraPDF on Windows (when installed)
    },
    herald = {
      enabled = false,
      herald = true,
      position = "top_right",
      filename_mode = "name",
      show_icons = true,
      show_git_branch = false,
      show_diagnostics = false,
      skip_winbar = true,
    },
  },

  keymaps = {
    extra = {},
  },

  hooks = {
    after = function() end,
  },
}

return M
