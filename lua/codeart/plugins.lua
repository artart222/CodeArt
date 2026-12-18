local disable_plugins = require("codeart.settings").disable_plugins
local additional_plugins = require("codeart.settings").additional_plugins
local use_telescope = require("codeart.picker").backend() == "telescope"
local lazy_nvim_path = require("codeart.utils").lazy_nvim_path
local plugins_path = require("codeart.utils").plugins_path
local debug_ui = require("codeart.debug").ui()

-- The lazy.nvim commit in lazy-lock.json, so a fresh install gets the tested
-- version and :Lazy restore leaves lazy-lock.json unchanged.
local function locked_lazy_commit()
  local ok, lock = pcall(function()
    local lines = vim.fn.readfile(vim.fs.joinpath(vim.fn.stdpath("config"), "lazy-lock.json"))
    return vim.json.decode(table.concat(lines, "\n"))
  end)
  local entry = ok and type(lock) == "table" and lock["lazy.nvim"] or nil
  return type(entry) == "table" and type(entry.commit) == "string" and entry.commit or nil
end

if not vim.uv.fs_stat(lazy_nvim_path) then
  local commit = locked_lazy_commit()
  local cmd = { "git", "clone", "--filter=blob:none", "https://github.com/folke/lazy.nvim.git", lazy_nvim_path }
  if not commit then
    table.insert(cmd, 5, "--branch=stable")
  end
  local out = vim.fn.system(cmd)
  if vim.v.shell_error ~= 0 then
    vim.notify("Failed to clone lazy.nvim:\n" .. out, vim.log.levels.ERROR, { title = "CodeArt" })
    return
  end
  if commit then
    vim.fn.system({ "git", "-C", lazy_nvim_path, "checkout", "--quiet", commit })
  end
end
vim.opt.rtp:prepend(lazy_nvim_path)

local plugins = {
  {
    "nvim-lua/plenary.nvim",
    enabled = not disable_plugins.plenary,
  },

  -- Color schemes
  {
    "folke/tokyonight.nvim",
    colorscheme = {
      "tokyonight",
      "tokyonight-night",
      "tokyonight-storm",
      "tokyonight-moon",
      "tokyonight-day",
    },
    config = function()
      require("codeart.plugins.tokyonight")
    end,
    enabled = not disable_plugins.tokyonight,
  },
  {
    "bluz71/vim-nightfly-guicolors",
    colorscheme = "nightfly",
    enabled = not disable_plugins.nightfly,
  },
  {
    "bluz71/vim-moonfly-colors",
    colorscheme = "moonfly",
    enabled = not disable_plugins.moonfly,
  },
  {
    "AlexvZyl/nordic.nvim",
    colorscheme = "nordic",
    enabled = not disable_plugins.nordic,
  },
  {
    "navarasu/onedark.nvim",
    colorscheme = "onedark",
    config = function()
      require("codeart.plugins.onedark")
    end,
    enabled = not disable_plugins.onedark,
  },
  {
    "catppuccin/nvim",
    name = "catppuccin",
    colorscheme = {
      "catppuccin",
      "catppuccin-latte",
      "catppuccin-frappe",
      "catppuccin-macchiato",
      "catppuccin-mocha",
    },
    config = function()
      require("codeart.plugins.catppuccin")
    end,
    enabled = not disable_plugins.catppuccin,
  },
  {
    "artart222/nvim-enfocado",
    lazy = false,
    priority = 1000,
    colorscheme = "enfocado",
    config = function()
      require("codeart.plugins.enfocado")
    end,
    enabled = not disable_plugins.nvim_enfocado,
  },

  {
    "folke/snacks.nvim",
    -- Lazy-load on zen keymaps or the deprecated TZ* commands. When smooth
    -- scrolling is on, also load on VeryLazy so scroll is ready before the
    -- first WinScrolled. Zen is on by default; scroll stays off.
    -- config.bigfile (on by default) also loads it on BufReadPre: the
    -- "bigfile" filetype rule has to exist before Neovim picks the filetype
    -- of the first file.
    lazy = true,
    event = (function()
      local events = {}
      if not disable_plugins.smooth_scroll then
        events[#events + 1] = "VeryLazy"
      end
      if require("codeart.bigfile").enabled() then
        events[#events + 1] = "BufReadPre"
      end
      return #events > 0 and events or nil
    end)(),
    keys = {
      {
        "<leader>bm",
        function()
          require("snacks").zen.zoom()
        end,
        desc = "Zoom the current buffer",
      },
      {
        "<leader>bz",
        function()
          require("snacks").zen()
        end,
        desc = "Zen mode",
      },
    },
    init = function()
      local function deprecate_tz(fn)
        return function()
          require("codeart.compat").notify_once(
            "tz-commands-deprecated",
            "CodeArt 2.3 replaced true-zen.nvim with snacks.nvim.\n"
              .. ":TZFocus, :TZAtaraxis, :TZNarrow and :TZMinimalist are deprecated.\n"
              .. "Use <leader>bm (zoom / maximize) or <leader>bz (zen mode) instead."
          )
          require("snacks")
          fn()
        end
      end
      vim.api.nvim_create_user_command(
        "TZFocus",
        deprecate_tz(function()
          Snacks.zen.zoom()
        end),
        {}
      )
      for _, cmd in ipairs({ "TZAtaraxis", "TZNarrow", "TZMinimalist" }) do
        vim.api.nvim_create_user_command(
          cmd,
          deprecate_tz(function()
            Snacks.zen()
          end),
          {}
        )
      end
    end,
    config = function()
      require("codeart.plugins.snacks")
    end,
    enabled = not disable_plugins.snacks,
  },

  {
    "lukas-reineke/indent-blankline.nvim",
    event = { "BufAdd", "BufRead", "BufNewFile" },
    cmd = {
      "IBLEnable",
      "IBLDisable",
      "IBLToggle",
      "IBLEnableScope",
      "IBLDisableScope",
      "IBLToggleScope",
    },
    config = function()
      require("codeart.plugins.indent-blankline")
    end,
    enabled = not disable_plugins.indent_blankline,
  },

  {
    "nvim-tree/nvim-web-devicons",
    config = function()
      require("codeart.plugins.nvim-web-devicons")
    end,
    enabled = not disable_plugins.nvim_web_devicons,
  },

  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    cmd = "Neotree",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "MunifTanjim/nui.nvim",
        -- Renaming or moving a file in the tree asks the language servers to
        -- update the imports (willRenameFiles / didRenameFiles).
      not disable_plugins.lsp_file_operations and "antosha417/nvim-lsp-file-operations" or nil,
    },
    config = function()
      require("codeart.plugins.neo-tree")
    end,
    enabled = not disable_plugins.neo_tree,
  },
  {
    "antosha417/nvim-lsp-file-operations",
    config = function()
      require("lsp-file-operations").setup()
    end,
    enabled = not disable_plugins.lsp_file_operations,
  },

  {
    "akinsho/bufferline.nvim",
    event = { "BufAdd", "BufRead", "BufNewFile" },
    cmd = {
      "BufferLineCloseLeft",
      "BufferLineCloseRight",
      "BufferLineCycleNext",
      "BufferLineCyclePrev",
      "BufferLineGoToBuffer",
      "BufferLineGroupClose",
      "BufferLineGroupToggle",
      "BufferLineMoveNext",
      "BufferLineMovePrev",
      "BufferLinePick",
      "BufferLinePickClose",
      "BufferLineSortByDirectory",
      "BufferLineSortByExtension",
      "BufferLineSortByRelativeDirectory",
      "BufferLineTogglePin",
    },
    config = function()
      require("codeart.plugins.bufferline")
    end,
    enabled = not disable_plugins.nvim_bufferline,
  },

  {
    "nvim-lualine/lualine.nvim",
    event = { "BufAdd", "BufRead", "BufNewFile" },
    config = function()
      require("codeart.plugins.lualine.lualine")
    end,
    enabled = not disable_plugins.lualine,
  },

  {
    "max397574/better-escape.nvim",
    event = "InsertEnter",
    config = function()
      require("codeart.plugins.better-escape")
    end,
    enabled = not disable_plugins.better_escape,
  },

  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      require("codeart.plugins.treesitter")
    end,
    enabled = not disable_plugins.treesitter,
  },

  {
    "NvChad/nvim-colorizer.lua",
    event = { "BufAdd", "BufRead", "BufNewFile" },
    cmd = {
      "ColorizerAttachToBuffer",
      "ColorizerDetachFromBuffer",
      "ColorizerReloadAllBuffers",
      "ColorizerToggle",
    },
    config = function()
      require("codeart.plugins.colorizer")
    end,
    enabled = not disable_plugins.nvim_colorizer,
  },

  {
    "nvimdev/dashboard-nvim",
    cmd = { "Dashboard" },
    config = function()
      require("codeart.plugins.dashboard")
    end,
    enabled = not disable_plugins.dashboard,
  },

  {
    "nvim-telescope/telescope.nvim",
    cmd = "Telescope",
    dependencies = {
      "nvim-telescope/telescope-fzf-native.nvim",
      "artart222/telescope_find_directories",
    },
    config = function()
      require("codeart.plugins.telescope")
    end,
    -- config.picker = "snacks" uses the snacks.nvim picker instead.
    enabled = not disable_plugins.telescope and use_telescope,
  },
  {
    "nvim-telescope/telescope-fzf-native.nvim",
    build = "make",
    enabled = not disable_plugins.telescope_fzf_native and use_telescope,
  },
  {
    "artart222/telescope_find_directories",
    enabled = not disable_plugins.telescope_find_directories and use_telescope,
  },

  {
    "mason-org/mason.nvim",
    build = ":MasonUpdate",
    cmd = { "Mason", "MasonInstall", "MasonLog", "MasonUninstall", "MasonUninstallAll", "MasonUpdate" },
    config = function()
      require("codeart.plugins.mason")
    end,
    enabled = not disable_plugins.mason,
  },
  {
    "mason-org/mason-lspconfig.nvim",
    dependencies = { "mason-org/mason.nvim", "neovim/nvim-lspconfig" },
    cmd = { "LspInstall", "LspUninstall" },
    config = function()
      require("codeart.plugins.mason_lspconfig")
    end,
    enabled = not disable_plugins.mason_lspconfig,
  },
  {
    "neovim/nvim-lspconfig",
    event = { "BufAdd", "BufRead", "BufNewFile" },
    dependencies = { "mason-org/mason-lspconfig.nvim", "mason-org/mason.nvim" },
    config = function()
      require("codeart.plugins.lsp.lsp")
    end,
    enabled = not disable_plugins.nvim_lspconfig,
  },

  {
    "stevearc/conform.nvim",
    event = { "BufAdd", "BufReadPre", "BufNewFile" },
    config = function()
      require("codeart.plugins.conform")
    end,
    enabled = not disable_plugins.conform,
  },
  {
    "mfussenegger/nvim-lint",
    event = { "BufAdd", "BufReadPre", "BufNewFile" },
    config = function()
      require("codeart.plugins.lint")
    end,
    enabled = not disable_plugins.lint,
  },

  {
    "akinsho/toggleterm.nvim",
    cmd = "ToggleTerm",
    config = function()
      require("codeart.plugins.toggleterm")
    end,
    enabled = not disable_plugins.toggleterm,
  },

  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    keys = {
      {
        "<leader>?",
        function()
          require("which-key").show({ global = false })
        end,
        desc = "Buffer-local key maps (which-key)",
      },
    },
    config = function()
      require("codeart.plugins.which-key")
    end,
    enabled = not disable_plugins.which_key,
  },

  {
    "nvimdev/lspsaga.nvim",
    event = "LspAttach",
    config = function()
      require("codeart.plugins.lspsaga")
    end,
    enabled = not disable_plugins.lspsaga,
  },
  {
    "hedyhli/outline.nvim",
    cmd = { "Outline", "OutlineOpen", "OutlineClose", "OutlineToggle" },
    config = function()
      require("codeart.plugins.outline")
    end,
    enabled = not disable_plugins.outline,
  },
  {
    "folke/trouble.nvim",
    cmd = "Trouble",
    config = function()
      require("codeart.plugins.trouble")
    end,
    enabled = not disable_plugins.trouble,
  },

  {
    "L3MON4D3/LuaSnip",
    version = "v2.*",
    dependencies = { "rafamadriz/friendly-snippets" },
    config = function()
      require("luasnip.loaders.from_vscode").lazy_load()
      require("luasnip.loaders.from_snipmate").lazy_load()
    end,
    enabled = not disable_plugins.luasnip,
  },
  {
    "rafamadriz/friendly-snippets",
    enabled = not disable_plugins.friendly_snippets,
  },
  {
    "saghen/blink.cmp",
    version = "1.*",
    event = { "InsertEnter", "CmdlineEnter" },
    dependencies = { "L3MON4D3/LuaSnip", "rafamadriz/friendly-snippets" },
    opts = function()
      return require("codeart.plugins.blink")
    end,
    enabled = not disable_plugins.blink_cmp,
  },

  {
    "lewis6991/gitsigns.nvim",
    event = { "BufAdd", "BufRead", "BufNewFile" },
    cmd = "Gitsigns",
    config = function()
      require("codeart.plugins.gitsigns")
    end,
    enabled = not disable_plugins.gitsigns,
  },
  {
    "tpope/vim-fugitive",
    cmd = "Git",
    config = function()
      require("codeart.utils").warn_missing_executable(
        "git",
        "vim-fugitive: `git` was not found on PATH.\n" .. "Install git so :Git and related commands work."
      )
    end,
    enabled = not disable_plugins.fugitive,
  },

  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    config = function()
      require("codeart.plugins.autopairs")
    end,
    enabled = not disable_plugins.autopairs,
  },
  {
    "kylechui/nvim-surround",
    event = "VeryLazy",
    config = function()
      require("codeart.plugins.surround")
    end,
    enabled = not disable_plugins.surround,
  },

  {
    "windwp/nvim-ts-autotag",
    ft = {
      "html",
      "javascript",
      "typescript",
      "javascriptreact",
      "typescriptreact",
      "svelte",
      "vue",
      "tsx",
      "jsx",
      "rescript",
      "xml",
      "php",
      "markdown",
      "glimmer",
      "handlebars",
      "hbs",
    },
    config = function()
      require("codeart.plugins.nvim-ts-autotag")
    end,
    enabled = not disable_plugins.nvim_ts_autotag,
  },

  {
    "mfussenegger/nvim-dap",
    -- The debug UI is nvim-dap-ui, or nvim-dap-view with config.debug.ui.
    dependencies = { "jay-babu/mason-nvim-dap.nvim", debug_ui == "dap-view" and "nvim-dap-view" or "nvim-dap-ui" },
    keys = {
      { "<leader>dc", mode = "n" },
      { "<leader>db", mode = "n" },
      { "<leader>du", mode = "n" },
      -- The IDE function keys (mapped in which-key.lua) also load nvim-dap.
      { "<F5>", mode = "n" },
      { "<F9>", mode = "n" },
      { "<F10>", mode = "n" },
      { "<F11>", mode = "n" },
      { "<S-F11>", mode = "n" },
    },
    -- Saved breakpoints come back when their file opens (this loads
    -- nvim-dap only for files that have some).
    init = function()
      require("codeart.debug").init()
    end,
    config = function()
      require("codeart.plugins.dap")
    end,
    enabled = not disable_plugins.nvim_dap,
  },
  {
    "jay-babu/mason-nvim-dap.nvim",
    config = function()
      require("codeart.plugins.mason-nvim-dap")
    end,
    enabled = not disable_plugins.mason_nvim_dap,
  },
  {
    "rcarriga/nvim-dap-ui",
    dependencies = { "nvim-neotest/nvim-nio" },
    keys = { { "<leader>du", mode = "n" } },
    config = function()
      require("codeart.plugins.dapui")
    end,
    enabled = not disable_plugins.nvim_dap_ui and debug_ui == "dap-ui",
  },
  -- config.debug.ui = "dap-view": nvim-dap-view instead of nvim-dap-ui, which
  -- is then not installed or loaded. disable_plugins.nvim_dap_ui turns off
  -- whichever of the two is selected.
  {
    "igorlfs/nvim-dap-view",
    version = "1.*",
    keys = { { "<leader>du", mode = "n" } },
    config = function()
      require("codeart.plugins.dapview")
    end,
    enabled = not disable_plugins.nvim_dap_ui and debug_ui == "dap-view",
  },

  -- Tests: the language packs add the adapters (lua/codeart/languages/).
  {
    "nvim-neotest/neotest",
    dependencies = { "nvim-neotest/nvim-nio", "nvim-lua/plenary.nvim" },
    cmd = { "Neotest" },
    keys = require("codeart.testing").keys(),
    init = function()
      require("codeart.testing").create_command()
    end,
    config = function()
      require("codeart.plugins.neotest")
    end,
    enabled = not disable_plugins.neotest,
  },

  -- Run and build project tasks: :CodeArtRun, :CodeArtBuild, <leader>R.
  {
    "stevearc/overseer.nvim",
    cmd = { "OverseerRun", "OverseerToggle", "OverseerOpen", "OverseerShell", "OverseerTaskAction" },
    keys = require("codeart.run").keys(),
    init = function()
      require("codeart.run").create_commands()
    end,
    config = function()
      require("codeart.plugins.overseer")
    end,
    enabled = require("codeart.run").enabled(),
  },

  -- Editing extra (config.extras.editing, off by default).
  {
    "folke/flash.nvim",
    keys = require("codeart.extras").flash_keys(),
    config = function()
      require("codeart.plugins.flash")
    end,
    enabled = require("codeart.extras").enabled("flash"),
  },
  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    keys = require("codeart.extras").textobject_keys(),
    config = function()
      require("codeart.plugins.treesitter-textobjects")
    end,
    enabled = require("codeart.extras").enabled("treesitter_textobjects"),
  },
  {
    "MagicDuck/grug-far.nvim",
    cmd = { "GrugFar", "GrugFarWithin" },
    keys = require("codeart.extras").grug_far_keys(),
    config = function()
      require("codeart.plugins.grug-far")
    end,
    enabled = require("codeart.extras").enabled("grug_far"),
  },

  -- Git extra (config.extras.git, off by default).
  {
    "dlyongemallo/diffview-plus.nvim",
    cmd = require("codeart.extras").diffview_cmds,
    keys = require("codeart.extras").diffview_keys(),
    config = function()
      require("codeart.plugins.diffview")
    end,
    enabled = require("codeart.extras").enabled("diffview"),
  },

  -- AI extra (config.extras.ai, off by default).
  {
    "olimorris/codecompanion.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = require("codeart.extras").ai_cmds,
    keys = require("codeart.extras").ai_keys(),
    config = function()
      require("codeart.plugins.codecompanion")
    end,
    enabled = require("codeart.extras").enabled("codecompanion"),
  },

  -- sidekick.nvim (config.extras.sidekick, off by default): Copilot next edit
  -- suggestions and a terminal for AI command-line tools (docs/ai.md#sidekick).
  {
    "folke/sidekick.nvim",
    keys = require("codeart.extras").sidekick_keys(),
    opts = function()
      return require("codeart.extras").opts("sidekick", {})
    end,
    enabled = require("codeart.extras").enabled("sidekick"),
  },

  -- Minimap extra (config.extras.minimap, off by default): <leader>M.
  {
    "ivantokar/xmap.nvim",
    cmd = require("codeart.extras").xmap_cmds,
    keys = require("codeart.extras").minimap_keys(),
    config = function()
      require("codeart.plugins.xmap")
    end,
    enabled = require("codeart.extras").enabled("xmap"),
  },

  -- Notebooks extra (config.extras.notebooks, off by default). The keys are
  -- <leader>j... (lua/codeart/notebooks.lua).
  {
    "GCBallesteros/jupytext.nvim",
    -- Reading a notebook needs the plugin's BufReadCmd, so it loads on it.
    event = "BufReadCmd *.ipynb",
    config = function()
      require("codeart.plugins.jupytext")
    end,
    enabled = require("codeart.extras").enabled("jupytext"),
  },
  {
    "benlubas/molten-nvim",
    -- A remote plugin: :UpdateRemotePlugins registers it (it needs pynvim;
    -- the notebooks keys register it later when pynvim was not there yet).
    build = ":UpdateRemotePlugins",
    keys = require("codeart.extras").notebooks_keys(),
    init = function()
      require("codeart.notebooks").apply_python()
      require("codeart.notebooks").apply_molten_options()
    end,
    config = function()
      require("codeart.plugins.molten")
    end,
    enabled = require("codeart.extras").enabled("molten"),
  },
  {
    "quarto-dev/quarto-nvim",
    dependencies = { "jmbuhr/otter.nvim", "nvim-treesitter/nvim-treesitter" },
    ft = "quarto",
    cmd = require("codeart.extras").quarto_cmds,
    init = function()
      require("codeart.notebooks").setup_markdown()
    end,
    config = function()
      require("codeart.plugins.quarto")
    end,
    enabled = require("codeart.extras").enabled("quarto"),
  },

  -- Sessions, saved when you quit and loaded only by hand (config.sessions).
  {
    "stevearc/resession.nvim",
    keys = require("codeart.sessions").keys(),
    init = function()
      require("codeart.sessions").setup()
    end,
    config = function()
      require("codeart.plugins.resession")
    end,
    enabled = require("codeart.sessions").enabled(),
  },

  {
    "dstein64/nvim-scrollview",
    event = { "BufAdd", "BufRead", "BufNewFile" },
    config = function()
      require("codeart.plugins.nvim-scroll")
    end,
    enabled = not disable_plugins.scrollview,
  },
  {
    "folke/todo-comments.nvim",
    event = { "BufAdd", "BufRead", "BufNewFile" },
    config = function()
      require("codeart.plugins.todo-comments")
    end,
    enabled = not disable_plugins.todo_comments,
  },

  -- Treesitter-aware commentstrings for Neovim's built-in gc/gcc (and CodeArt's gb/gbc).
  {
    "folke/ts-comments.nvim",
    event = { "BufReadPost", "BufNewFile" },
    config = function()
      require("codeart.plugins.ts-comments")
    end,
    enabled = not disable_plugins.ts_comments,
  },

  {
    "andymass/vim-matchup",
    event = { "BufAdd", "BufRead", "BufNewFile" },
    config = function()
      require("codeart.plugins.matchup")
    end,
    enabled = not disable_plugins.vim_matchup,
  },
}

local lazy_config = {
  root = plugins_path,
  defaults = {
    lazy = true,
  },
  git = {
    timeout = 300,
  },
  ui = {
    border = "single",
  },
  performance = {
    cache = {
      enabled = true,
    },
    rtp = {
      disabled_plugins = {
        "2html_plugin",
        "gzip",
        "matchit",
        "rrhelper",
        "netrw",
        "netrwPlugin",
        "netrwSettings",
        "netrwFileHandlers",
        "dir", -- Neovim 0.13 built-in directory browser
        "zip",
        "zipPlugin",
        "tar",
        "tarPlugin",
        "getscript",
        "getscriptPlugin",
        "vimball",
        "vimballPlugin",
        "logipat",
        "spellfile_plugin",
      },
    },
  },
}

-- Plugins from the language packs (rustaceanvim, neotest adapters, ...).
vim.list_extend(plugins, require("codeart.languages").plugin_specs(not disable_plugins.neotest))

for _, plugin in pairs(additional_plugins) do
  table.insert(plugins, plugin)
end

-- user/plugins/*.lua: new plugins, or specs lazy.nvim merges into the
-- built-in ones above (same plugin name).
vim.list_extend(plugins, require("codeart.user_config").plugin_specs())

require("lazy").setup(plugins, lazy_config)

-- vim.ui.select (code actions, ...) uses config.picker when it can.
require("codeart.picker").setup_ui_select()
