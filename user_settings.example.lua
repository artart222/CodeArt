-- Your CodeArt settings (schema v3).
--
-- Everything in this file is deep-merged over lua/codeart/defaults.lua, so you
-- only need to keep the options you change. Open this file with :CodeArtConfig.
-- Run :CodeArtMigrateV3 to preview a v2 file converted to v3, or
-- :CodeArtMigrateSettings to rewrite it in place with a backup.
--
-- Your own files live in user/ (git-ignored, safe across updates):
--   user/settings.lua    this file
--   user/plugins/*.lua   extra plugin specs
--   user/languages/*.lua custom language packs
--   user/keymaps.lua     extra keymaps (runs after CodeArt setup)
--   user/autocmds.lua    extra autocmds (runs after user/keymaps.lua)

---@type codeart.Settings
local M = {
  schema_version = 3,

  plugins = {
    -- backend = "lazy", -- "lazy" (default) or "vim_pack" (experimental)
    enabled = {
      -- catppuccin = false,
      -- neo_tree = true,
    },
    opts = {
      -- Merge into conform.nvim setup.
      conform = {
        format_on_save = {
          timeout_ms = 500,
          lsp_fallback = true,
        },
      },
      -- lint = { linters_by_ft = { python = { "ruff" } } },
      -- treesitter = { ensure_installed = { "lua", "vim" } },
    },
    -- Inline plugin specs (prefer user/plugins/*.lua for larger setups).
    extra = {
      {
        "Mofiqul/vscode.nvim",
        colorscheme = "vscode",
      },
    },
  },

  ui = {
    colorscheme = "enfocado",
    -- picker = "telescope", -- "telescope" | "snacks"
    -- smooth_scroll = false,
  },

  editor = {
    -- autoread = true,
    -- better_escape = false,
    -- remote_tuning = false, -- keep local behavior in SSH / remote sessions (docs/remote.md, Slow links)
    -- sessions = { enabled = false },
    -- resize = { enabled = true, keys = "ctrl_arrows", step_h = 3, step_v = 1 },
  },

  lsp = {
    -- inlay_hints = { enabled = true },
    -- code_lens = { enabled = true },
    -- lspsaga = false,
    setup = function()
      -- vim.lsp.config("lua_ls", {})
      -- vim.lsp.enable("lua_ls")
    end,
  },

  languages = {
    -- Default is { "lua" }; setting this replaces the list.
    -- enabled = { "lua", "python", "web" },
    -- auto_install = true,
  },

  extras = {
    -- editing = true, -- or { enabled = true, flash = false }
    -- git = false,
    -- ai = false,
    -- sidekick = false,
    -- minimap = false,
    -- notebooks = { enabled = false, format = "percent" },
    -- android = { enabled = false },
    -- vimtex = false, -- or { enabled = true, view_method = "skim" }
    -- herald = false, -- or { enabled = true, position = "bottom_right" }
  },

  keymaps = {
    -- extra = {},
  },

  hooks = {
    after = function() end,
  },
}

return M
