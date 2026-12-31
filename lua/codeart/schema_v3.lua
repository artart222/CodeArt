-- Schema v3 dual-read converter (v2.18.0 prep for CodeArt 3.0).
--
-- Lets users opt into `schema_version = 3` in user/settings.lua while keeping
-- every existing v2 consumer inside CodeArt working unchanged. Also provides
-- the inverse v2_to_v3() helper used by round-trip tests and future migration.

local M = {}

-- Exact 1-to-1 plugin toggle keys (old disable_plugins.<k> <-> plugins.enabled.<k>, inverted).
M.PLUGIN_ENABLED_KEYS = {
  "plenary",
  "nvim_web_devicons",
  "which_key",
  "snacks",
  "tokyonight",
  "nightfly",
  "moonfly",
  "nordic",
  "onedark",
  "catppuccin",
  "nvim_enfocado",
  "telescope",
  "telescope_fzf_native",
  "telescope_find_directories",
  "neo_tree",
  "outline",
  "trouble",
  "todo_comments",
  "scrollview",
  "lualine",
  "nvim_bufferline",
  "indent_blankline",
  "dashboard",
  "nvim_colorizer",
  "surround",
  "autopairs",
  "nvim_ts_autotag",
  "ts_comments",
  "vim_matchup",
  "toggleterm",
  "fugitive",
  "gitsigns",
  "blink_cmp",
  "luasnip",
  "friendly_snippets",
  "treesitter",
  "nvim_lspconfig",
  "mason",
  "mason_lspconfig",
  "conform",
  "lint",
  "schemastore",
  "nvim_dap",
  "nvim_dap_ui",
  "mason_nvim_dap",
  "neotest",
  "overseer",
}

-- Extra sub-plugin toggles: disable_plugins.<old> <-> extras.<extra>.<subkey> (inverted).
M.EXTRA_SUBPLUGINS = {
  flash = { extra = "editing", key = "flash" },
  treesitter_textobjects = { extra = "editing", key = "treesitter_textobjects" },
  grug_far = { extra = "editing", key = "grug_far" },
  diffview = { extra = "git", key = "diffview" },
  codecompanion = { extra = "ai", key = "codecompanion" },
  sidekick = { extra = "sidekick", key = "sidekick" },
  jupytext = { extra = "notebooks", key = "jupytext" },
  molten = { extra = "notebooks", key = "molten" },
  quarto = { extra = "notebooks", key = "quarto" },
  xmap = { extra = "minimap", key = "xmap" },
  vimtex = { extra = "vimtex", key = "vimtex" },
  herald = { extra = "herald", key = "herald" },
}

-- Extras list and option keys owned directly by extras.notebooks / extras.android.
M.EXTRAS = { "editing", "git", "ai", "sidekick", "minimap", "notebooks", "android", "vimtex", "herald" }
M.EXTRA_OPTION_KEYS = {
  vimtex = { "view_method" },
  herald = { "position", "filename_mode", "show_icons", "show_git_branch", "show_diagnostics", "skip_winbar" },
  notebooks = { "format", "markdown", "python" },
  android = {
    "sdk",
    "variant",
    "module",
    "package",
    "logcat_level",
    "logcat_max_lines",
    "gradle_tasks",
    "emulator_args",
  },
}

-- Free-form plugin setup() tables: config.<k> <-> plugins.opts.<k>.
M.PLUGIN_OPT_KEYS = {
  "better_escape",
  "blink",
  "bufferline",
  "catppuccin",
  "cmake_tools",
  "codecompanion",
  "colorizer",
  "conform",
  "conjure",
  "dapui",
  "dapview",
  "dashboard",
  "diffview",
  "easy_dotnet",
  "flash",
  "gitsigns",
  "grug_far",
  "indent_blankline",
  "intellij_lsp",
  "jupytext",
  "lint",
  "lspsaga",
  "lualine",
  "mason",
  "mason_dap_config",
  "mason_lspconfig",
  "molten",
  "neo_tree",
  "neotest",
  "nvim_paredit",
  "nvim_ts_autotag",
  "nvim_web_devicons",
  "onedark",
  "otter",
  "outline",
  "overseer",
  "quarto",
  "r_nvim",
  "resession",
  "roslyn",
  "rustaceanvim",
  "scrollview",
  "sidekick",
  "snacks",
  "spring_boot",
  "surround",
  "telescope",
  "todo_comments",
  "toggleterm",
  "tokyonight",
  "treesitter",
  "treesitter_textobjects",
  "trouble",
  "ts_comments",
  "vim_matchup",
  "which_key",
  "xmap",
}

-- Top-level sections in schema v3.
M.TOP_KEYS = {
  "schema_version",
  "plugins",
  "ui",
  "editor",
  "lsp",
  "debug",
  "languages",
  "extras",
  "keymaps",
  "hooks",
}

-- Removed 2.3 compat keys mapped to their v3 replacement hints.
M.REMOVED_COMPAT = {
  ["disable_plugins.nord"] = "plugins.enabled.nordic",
  ["disable_plugins.truezen"] = "plugins.enabled.snacks",
  ["disable_plugins.neoscroll"] = "ui.smooth_scroll",
  ["disable_plugins.lsp_signature"] = "lsp.signature_hint.enabled",
  ["disable_plugins.vim_resize"] = "editor.resize.enabled",
  ["disable_plugins.ts_context_commentstring"] = "plugins.enabled.ts_comments",
  ["config.comment"] = "editor.comment_keymaps",
  ["config.ts_context_commentstring"] = "plugins.opts.ts_comments",
  ["config.true_zen"] = "plugins.opts.snacks",
  ["config.neoscroll"] = "plugins.opts.snacks.scroll",
  ["config.lsp_signature"] = "plugins.opts.blink.signature",
}

local EXTRA_SUBPLUGINS_BY_EXTRA = {}
for old_key, info in pairs(M.EXTRA_SUBPLUGINS) do
  EXTRA_SUBPLUGINS_BY_EXTRA[info.extra] = EXTRA_SUBPLUGINS_BY_EXTRA[info.extra] or {}
  EXTRA_SUBPLUGINS_BY_EXTRA[info.extra][info.key] = old_key
end
M.EXTRA_SUBPLUGINS_BY_EXTRA = EXTRA_SUBPLUGINS_BY_EXTRA

local function copy_table_fields(dst, src, keys)
  for _, k in ipairs(keys) do
    if src[k] ~= nil then
      dst[k] = vim.deepcopy(src[k])
    end
  end
end

function M.is_v3(user)
  return type(user) == "table" and user.schema_version == 3
end

function M.v3_to_v2(v3)
  if type(v3) ~= "table" then
    return {}
  end

  local out = {}
  local disable = {}
  local config = {}

  if type(v3.plugins) == "table" then
    if v3.plugins.backend ~= nil then
      config.plugins_backend = v3.plugins.backend
    end
    if type(v3.plugins.enabled) == "table" then
      for _, key in ipairs(M.PLUGIN_ENABLED_KEYS) do
        if type(v3.plugins.enabled[key]) == "boolean" then
          disable[key] = not v3.plugins.enabled[key]
        end
      end
    end
    if type(v3.plugins.opts) == "table" then
      for _, key in ipairs(M.PLUGIN_OPT_KEYS) do
        if v3.plugins.opts[key] ~= nil then
          config[key] = vim.deepcopy(v3.plugins.opts[key])
        end
      end
    end
    if v3.plugins.extra ~= nil then
      out.additional_plugins = vim.deepcopy(v3.plugins.extra)
    end
  end

  if type(v3.ui) == "table" then
    if v3.ui.colorscheme ~= nil then
      config.colorscheme = v3.ui.colorscheme
    end
    if v3.ui.picker ~= nil then
      config.picker = v3.ui.picker
    end
    if type(v3.ui.smooth_scroll) == "boolean" then
      disable.smooth_scroll = not v3.ui.smooth_scroll
    end
    if v3.ui.lualine_style ~= nil then
      config.user_lualine_style = vim.deepcopy(v3.ui.lualine_style)
    end
    if v3.ui.indent_style ~= nil then
      config.user_indent_blankline_style = vim.deepcopy(v3.ui.indent_style)
    end
    if v3.ui.statusline_hide ~= nil then
      config.statusline_hide = vim.deepcopy(v3.ui.statusline_hide)
    end
    if v3.ui.cursorline_hide ~= nil then
      config.cursorline_hide = vim.deepcopy(v3.ui.cursorline_hide)
    end
  end

  if type(v3.editor) == "table" then
    if v3.editor.autoread ~= nil then
      config.autoread = v3.editor.autoread
    end
    if type(v3.editor.better_escape) == "boolean" then
      disable.better_escape = not v3.editor.better_escape
    end
    if type(v3.editor.mkdir_on_save) == "boolean" then
      disable.mkdir = not v3.editor.mkdir_on_save
    end
    if type(v3.editor.comment_keymaps) == "boolean" then
      disable.comment = not v3.editor.comment_keymaps
    end
    if v3.editor.bigfile ~= nil then
      config.bigfile = vim.deepcopy(v3.editor.bigfile)
    end
    if v3.editor.multicursor ~= nil then
      config.multicursor = vim.deepcopy(v3.editor.multicursor)
    end
    if v3.editor.sessions ~= nil then
      config.sessions = vim.deepcopy(v3.editor.sessions)
    end
    if type(v3.editor.resize) == "table" then
      if type(v3.editor.resize.enabled) == "boolean" then
        disable.resize = not v3.editor.resize.enabled
      end
      local r = {}
      copy_table_fields(r, v3.editor.resize, { "keys", "step_h", "step_v" })
      if next(r) ~= nil then
        config.resize = r
      end
    end
  end

  if type(v3.lsp) == "table" then
    if v3.lsp.inlay_hints ~= nil then
      config.inlay_hints = vim.deepcopy(v3.lsp.inlay_hints)
    end
    if v3.lsp.code_lens ~= nil then
      config.code_lens = vim.deepcopy(v3.lsp.code_lens)
    end
    if type(v3.lsp.signature_hint) == "table" then
      if type(v3.lsp.signature_hint.enabled) == "boolean" then
        disable.signature_hint = not v3.lsp.signature_hint.enabled
      end
      config.signature_hint = vim.deepcopy(v3.lsp.signature_hint)
    end
    if type(v3.lsp.file_operations) == "boolean" then
      disable.lsp_file_operations = not v3.lsp.file_operations
    end
    if type(v3.lsp.lspsaga) == "boolean" then
      disable.lspsaga = not v3.lsp.lspsaga
    end
    if v3.lsp.setup ~= nil then
      config.lsp = v3.lsp.setup
    end
  end

  if v3.debug ~= nil then
    config.debug = vim.deepcopy(v3.debug)
  end

  if type(v3.languages) == "table" then
    if v3.languages.enabled ~= nil then
      out.languages = vim.deepcopy(v3.languages.enabled)
    end
    local lp = {}
    if v3.languages.auto_install ~= nil then
      lp.auto_install = v3.languages.auto_install
    end
    if type(v3.languages.packs) == "table" then
      for pack, opts in pairs(v3.languages.packs) do
        if type(pack) == "string" then
          lp[pack] = vim.deepcopy(opts)
        end
      end
    end
    if next(lp) ~= nil then
      config.language_packs = lp
    end
  end

  if type(v3.extras) == "table" then
    local extras = {}
    for _, name in ipairs(M.EXTRAS) do
      local entry = v3.extras[name]
      if type(entry) == "boolean" then
        extras[name] = entry
      elseif type(entry) == "table" then
        if type(entry.enabled) == "boolean" then
          extras[name] = entry.enabled
        end
        local subplugins = EXTRA_SUBPLUGINS_BY_EXTRA[name] or {}
        for subkey, old_key in pairs(subplugins) do
          if type(entry[subkey]) == "boolean" then
            disable[old_key] = not entry[subkey]
          end
        end
        local opt_keys = M.EXTRA_OPTION_KEYS[name]
        if opt_keys then
          local opts = {}
          copy_table_fields(opts, entry, opt_keys)
          if next(opts) ~= nil then
            config[name] = opts
          end
        end
      end
    end
    if next(extras) ~= nil then
      config.extras = extras
    end
  end

  if type(v3.keymaps) == "table" and v3.keymaps.extra ~= nil then
    out.extra_which_keys = vim.deepcopy(v3.keymaps.extra)
  end

  if type(v3.hooks) == "table" and v3.hooks.after ~= nil then
    config.other_configs = v3.hooks.after
  end

  if next(disable) ~= nil then
    out.disable_plugins = disable
  end
  if next(config) ~= nil then
    out.config = config
  end

  return out
end

function M.v2_to_v3(v2)
  if type(v2) ~= "table" then
    return { schema_version = 3 }
  end

  local dp = type(v2.disable_plugins) == "table" and v2.disable_plugins or {}
  local cfg = type(v2.config) == "table" and v2.config or {}

  local out = {
    schema_version = 3,
  }

  local plugins = {}
  if cfg.plugins_backend ~= nil then
    plugins.backend = cfg.plugins_backend
  end
  local enabled = {}
  for _, key in ipairs(M.PLUGIN_ENABLED_KEYS) do
    if type(dp[key]) == "boolean" then
      enabled[key] = not dp[key]
    end
  end
  if next(enabled) ~= nil then
    plugins.enabled = enabled
  end
  local opts = {}
  for _, key in ipairs(M.PLUGIN_OPT_KEYS) do
    if cfg[key] ~= nil then
      opts[key] = vim.deepcopy(cfg[key])
    end
  end
  if next(opts) ~= nil then
    plugins.opts = opts
  end
  if v2.additional_plugins ~= nil then
    plugins.extra = vim.deepcopy(v2.additional_plugins)
  end
  if next(plugins) ~= nil then
    out.plugins = plugins
  end

  local ui = {}
  if cfg.colorscheme ~= nil then
    ui.colorscheme = cfg.colorscheme
  end
  if cfg.picker ~= nil then
    ui.picker = cfg.picker
  end
  if type(dp.smooth_scroll) == "boolean" then
    ui.smooth_scroll = not dp.smooth_scroll
  end
  if cfg.user_lualine_style ~= nil then
    ui.lualine_style = vim.deepcopy(cfg.user_lualine_style)
  end
  if cfg.user_indent_blankline_style ~= nil then
    ui.indent_style = vim.deepcopy(cfg.user_indent_blankline_style)
  end
  if cfg.statusline_hide ~= nil then
    ui.statusline_hide = vim.deepcopy(cfg.statusline_hide)
  end
  if cfg.cursorline_hide ~= nil then
    ui.cursorline_hide = vim.deepcopy(cfg.cursorline_hide)
  end
  if next(ui) ~= nil then
    out.ui = ui
  end

  local editor = {}
  if cfg.autoread ~= nil then
    editor.autoread = cfg.autoread
  end
  if type(dp.better_escape) == "boolean" then
    editor.better_escape = not dp.better_escape
  end
  if type(dp.mkdir) == "boolean" then
    editor.mkdir_on_save = not dp.mkdir
  end
  if type(dp.comment) == "boolean" then
    editor.comment_keymaps = not dp.comment
  end
  if cfg.bigfile ~= nil then
    editor.bigfile = vim.deepcopy(cfg.bigfile)
  end
  if cfg.multicursor ~= nil then
    editor.multicursor = vim.deepcopy(cfg.multicursor)
  end
  if cfg.sessions ~= nil then
    editor.sessions = vim.deepcopy(cfg.sessions)
  end
  if type(dp.resize) == "boolean" or type(cfg.resize) == "table" then
    local r = type(cfg.resize) == "table" and vim.deepcopy(cfg.resize) or {}
    if type(dp.resize) == "boolean" then
      r.enabled = not dp.resize
    end
    editor.resize = r
  end
  if next(editor) ~= nil then
    out.editor = editor
  end

  local lsp = {}
  if cfg.inlay_hints ~= nil then
    lsp.inlay_hints = vim.deepcopy(cfg.inlay_hints)
  end
  if cfg.code_lens ~= nil then
    lsp.code_lens = vim.deepcopy(cfg.code_lens)
  end
  if type(dp.signature_hint) == "boolean" or type(cfg.signature_hint) == "table" then
    local sh = type(cfg.signature_hint) == "table" and vim.deepcopy(cfg.signature_hint) or {}
    if type(dp.signature_hint) == "boolean" then
      sh.enabled = not dp.signature_hint
    end
    lsp.signature_hint = sh
  end
  if type(dp.lsp_file_operations) == "boolean" then
    lsp.file_operations = not dp.lsp_file_operations
  end
  if type(dp.lspsaga) == "boolean" then
    lsp.lspsaga = not dp.lspsaga
  end
  if cfg.lsp ~= nil then
    lsp.setup = cfg.lsp
  end
  if next(lsp) ~= nil then
    out.lsp = lsp
  end

  if cfg.debug ~= nil then
    out.debug = vim.deepcopy(cfg.debug)
  end

  local languages = {}
  if v2.languages ~= nil then
    languages.enabled = vim.deepcopy(v2.languages)
  end
  if type(cfg.language_packs) == "table" then
    if cfg.language_packs.auto_install ~= nil then
      languages.auto_install = cfg.language_packs.auto_install
    end
    local packs = {}
    for k, v in pairs(cfg.language_packs) do
      if type(k) == "string" and k ~= "auto_install" then
        packs[k] = vim.deepcopy(v)
      end
    end
    if next(packs) ~= nil then
      languages.packs = packs
    end
  end
  if next(languages) ~= nil then
    out.languages = languages
  end

  local extras = {}
  local cfg_extras = type(cfg.extras) == "table" and cfg.extras or {}
  for _, name in ipairs(M.EXTRAS) do
    local entry = {}
    if type(cfg_extras[name]) == "boolean" then
      entry.enabled = cfg_extras[name]
    end
    local subplugins = EXTRA_SUBPLUGINS_BY_EXTRA[name] or {}
    for subkey, old_key in pairs(subplugins) do
      if type(dp[old_key]) == "boolean" then
        entry[subkey] = not dp[old_key]
      end
    end
    local opt_keys = M.EXTRA_OPTION_KEYS[name]
    if opt_keys and type(cfg[name]) == "table" then
      copy_table_fields(entry, cfg[name], opt_keys)
    end
    if next(entry) ~= nil then
      extras[name] = entry
    end
  end
  if next(extras) ~= nil then
    out.extras = extras
  end

  if v2.extra_which_keys ~= nil then
    out.keymaps = { extra = vim.deepcopy(v2.extra_which_keys) }
  end

  if cfg.other_configs ~= nil then
    out.hooks = { after = cfg.other_configs }
  end

  return out
end

function M.defaults_v2(defaults)
  defaults = defaults or require("codeart.defaults")
  if M.is_v3(defaults) then
    return M.v3_to_v2(defaults)
  end
  return defaults
end

return M
