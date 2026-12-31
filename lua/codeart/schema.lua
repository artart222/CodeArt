-- Which settings keys CodeArt knows about, so typos and old names in
-- user/settings.lua can be reported (see user_config.lua and health.lua).
--
-- Only CodeArt's own keys are checked. Tables that are passed straight to a
-- plugin's setup() (config.telescope, config.blink, ...), Lazy specs in
-- additional_plugins, which-key specs in extra_which_keys and the config.lsp
-- function are free-form and never checked inside.

local M = {}

-- Top-level keys of the settings table.
M.top = {
  extra_which_keys = "free",
  languages = "value", -- checked by lua/codeart/languages/init.lua
  disable_plugins = "flags", -- keys come from lua/codeart/defaults.lua
  additional_plugins = "free",
  config = "config",
}

-- config.<key>: "free" = plugin options (not checked inside), "own" = CodeArt
-- option table whose keys come from defaults.lua, "value" = a plain value,
-- list or function.
M.config = {
  -- Passed to a plugin's setup() (see docs/configuration.md).
  better_escape = "free",
  blink = "free",
  bufferline = "free",
  catppuccin = "free",
  colorizer = "free",
  conform = "free",
  dapui = "free",
  dapview = "free",
  dashboard = "free",
  diffview = "free",
  codecompanion = "free",
  easy_dotnet = "free",
  cmake_tools = "free",
  conjure = "free",
  nvim_paredit = "free",
  jupytext = "free",
  molten = "free",
  quarto = "free",
  xmap = "free",
  otter = "free",
  flash = "free",
  gitsigns = "free",
  grug_far = "free",
  indent_blankline = "free",
  lint = "free",
  lspsaga = "free",
  lualine = "free",
  mason = "free",
  mason_lspconfig = "free",
  mason_dap_config = "free",
  neotest = "free",
  neo_tree = "free",
  nvim_ts_autotag = "free",
  nvim_web_devicons = "free",
  onedark = "free",
  outline = "free",
  overseer = "free",
  resession = "free",
  roslyn = "free",
  r_nvim = "free",
  rustaceanvim = "free",
  scrollview = "free",
  sidekick = "free",
  snacks = "free",
  spring_boot = "free",
  intellij_lsp = "free",
  surround = "free",
  telescope = "free",
  todo_comments = "free",
  toggleterm = "free",
  tokyonight = "free",
  treesitter = "free",
  treesitter_textobjects = "free",
  trouble = "free",
  ts_comments = "free",
  vim_matchup = "free",
  which_key = "free",
  -- CodeArt's own.
  picker = "value",
  plugins_backend = "value",
  autoread = "value",
  colorscheme = "value",
  lsp = "value",
  other_configs = "value",
  user_lualine_style = "value",
  user_indent_blankline_style = "value",
  statusline_hide = "value",
  cursorline_hide = "value",
  signature_hint = "own",
  resize = "own",
  sessions = "own",
  extras = "own",
  notebooks = "own",
  android = "own",
  vimtex = "own",
  herald = "own",
  bigfile = "own",
  multicursor = "own",
  inlay_hints = "own",
  code_lens = "own",
  language_packs = "own",
  debug = "own",
}

-- Removed in CodeArt 3.0 (kept empty; replacement hints live in schema_v3.REMOVED_COMPAT).
M.compat = {
  disable_plugins = {},
  config = {},
}

-- Names removed in CodeArt 2.0 that are no longer read (CHANGELOG 2.0.0).
M.renamed = {
  disable_plugins = {
    nvim_tree = "neo_tree",
    null_ls = "conform` / `lint",
    nvim_cmp = "blink_cmp",
    kommentary = "comment",
    symbols_outline = "outline",
    -- cmp_* (cmp_buffer, cmp_path, ...) are matched in M.check.
  },
  config = {
    null_ls = "conform` / `lint",
    cmp = "blink",
    nvim_tree = "neo_tree",
  },
}

---Levenshtein distance between two strings.
function M.distance(a, b)
  local la, lb = #a, #b
  if la == 0 then
    return lb
  end
  if lb == 0 then
    return la
  end
  local prev = {}
  for j = 0, lb do
    prev[j] = j
  end
  for i = 1, la do
    local cur = { [0] = i }
    local ca = a:sub(i, i)
    for j = 1, lb do
      local cost = ca == b:sub(j, j) and 0 or 1
      cur[j] = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
    end
    prev = cur
  end
  return prev[lb]
end

---Closest known key, or nil when nothing is close enough.
---@param key string
---@param known string[]
function M.suggest(key, known)
  local lower = key:lower()
  local best, best_d
  for _, k in ipairs(known) do
    local d = M.distance(lower, k:lower())
    if not best_d or d < best_d or (d == best_d and k < best) then
      best, best_d = k, d
    end
  end
  if best and best_d <= math.max(2, math.floor(#key / 3)) then
    return best
  end
  return nil
end

local function sorted_keys(t)
  local keys = {}
  for k in pairs(t) do
    if type(k) == "string" then
      keys[#keys + 1] = k
    end
  end
  table.sort(keys)
  return keys
end

---Check a user settings table (before merging) against the defaults.
---@param user table the table returned by user/settings.lua
---@param defaults? table lua/codeart/defaults.lua
---@return { path: string, message: string }[] issues sorted by path
function M.check(user, defaults)
  defaults = require("codeart.schema_v3").defaults_v2(defaults)
  local issues = {}
  if type(user) ~= "table" then
    return issues
  end
  if user.schema_version == 3 then
    return M.check_v3(user, defaults)
  end

  local function report(prefix, key, known, renamed_to)
    local path = prefix .. key
    local msg
    if renamed_to then
      msg = string.format("`%s` was renamed to `%s%s` in CodeArt 2.0 and is ignored", path, prefix, renamed_to)
    else
      msg = string.format("unknown setting `%s`", path)
      local s = M.suggest(key, known)
      if s then
        msg = msg .. string.format(" (did you mean `%s%s`?)", prefix, s)
      end
    end
    issues[#issues + 1] = { path = path, message = msg }
  end

  local function check_flat(tbl, prefix, known_map, compat, renamed)
    if type(tbl) ~= "table" then
      return
    end
    local known = sorted_keys(known_map)
    for _, key in ipairs(sorted_keys(tbl)) do
      if known_map[key] == nil and (compat or {})[key] == nil then
        local renamed_to = (renamed or {})[key]
        if not renamed_to and prefix == "disable_plugins." and key:match("^cmp_") then
          renamed_to = "blink_cmp"
        end
        report(prefix, key, known, renamed_to)
      end
    end
  end

  check_flat(user, "", M.top)
  check_flat(
    user.disable_plugins,
    "disable_plugins.",
    defaults.disable_plugins,
    M.compat.disable_plugins,
    M.renamed.disable_plugins
  )
  check_flat(user.config, "config.", M.config, M.compat.config, M.renamed.config)

  if type(user.config) == "table" then
    for _, key in ipairs(sorted_keys(M.config)) do
      if M.config[key] == "own" and type(defaults.config[key]) == "table" then
        check_flat(user.config[key], "config." .. key .. ".", defaults.config[key])
        -- One level down for option tables such as config.language_packs.csharp.
        local tbl = user.config[key]
        if type(tbl) == "table" then
          for _, sub in ipairs(sorted_keys(defaults.config[key])) do
            if type(defaults.config[key][sub]) == "table" then
              check_flat(tbl[sub], "config." .. key .. "." .. sub .. ".", defaults.config[key][sub])
            end
          end
        end
      end
    end
  end

  table.sort(issues, function(a, b)
    return a.path < b.path
  end)
  return issues
end

-- Expected Lua types, checked by M.types() (:checkhealth codeart). Keys not
-- listed here are not type-checked; "own" config tables are checked against
-- the type of each default value in lua/codeart/defaults.lua.
M.top_types = {
  extra_which_keys = { "table" },
  languages = { "table" },
  disable_plugins = { "table" },
  additional_plugins = { "table" },
  config = { "table" },
}

M.config_types = {
  picker = { "string" },
  plugins_backend = { "string" },
  autoread = { "boolean" },
  colorscheme = { "string" },
  lsp = { "function" },
  other_configs = { "function" },
  user_lualine_style = { "number", "table" },
  user_indent_blankline_style = { "number", "string", "table" },
  statusline_hide = { "table" },
  cursorline_hide = { "table" },
}

-- Values an option must be one of (checked by M.types() after the type).
M.language_pack_values = {
  csharp = { debugger = { "netcoredbg", "sharpdbg" } },
  erlang = { server = { "elp", "erlangls" } },
  lua = { lsp = { "lua_ls", "emmylua_ls" } },
  java = { lsp = { "jdtls", "intellij" } },
  kotlin = { lsp = { "kotlin_lsp", "intellij" } },
}

-- Values a config.<table>.<option> must be one of (checked by M.types() after
-- the type).
M.config_values = {
  debug = { ui = { "dap-ui", "dap-view" } },
}

local function type_ok(value, allowed)
  return vim.tbl_contains(allowed, type(value))
end

local function type_issue(path, value, allowed)
  return {
    path = path,
    message = string.format("`%s` should be a %s (got %s)", path, table.concat(allowed, " or "), type(value)),
  }
end

---Check the value types of a user settings table (before merging).
---@param user table the table returned by user/settings.lua
---@param defaults? table lua/codeart/defaults.lua
---@return { path: string, message: string }[] issues sorted by path
function M.types(user, defaults)
  defaults = require("codeart.schema_v3").defaults_v2(defaults)
  local issues = {}
  if type(user) ~= "table" then
    return issues
  end
  if user.schema_version == 3 then
    return M.types_v3(user, defaults)
  end
  local function add(path, value, allowed)
    if value ~= nil and not type_ok(value, allowed) then
      issues[#issues + 1] = type_issue(path, value, allowed)
      return false
    end
    return value ~= nil
  end

  for key, allowed in pairs(M.top_types) do
    add(key, user[key], allowed)
  end

  if type(user.languages) == "table" then
    for i, name in ipairs(user.languages) do
      add(string.format("languages[%d]", i), name, { "string" })
    end
  end

  if type(user.disable_plugins) == "table" then
    for key, value in pairs(user.disable_plugins) do
      if type(key) == "string" then
        add("disable_plugins." .. key, value, { "boolean" })
      end
    end
  end

  local config = user.config
  if type(config) == "table" and type(config.language_packs) == "table" then
    for pack, options in pairs(M.language_pack_values) do
      local mine = config.language_packs[pack]
      for option, values in pairs(options) do
        local value = type(mine) == "table" and mine[option] or nil
        if type(value) == "string" and not vim.tbl_contains(values, value) then
          local path = string.format("config.language_packs.%s.%s", pack, option)
          issues[#issues + 1] = {
            path = path,
            message = string.format(
              "`%s` should be %s (got %q)",
              path,
              table.concat(
                vim.tbl_map(function(v)
                  return string.format("%q", v)
                end, values),
                " or "
              ),
              value
            ),
          }
        end
      end
    end
  end
  if type(config) == "table" then
    for key, options in pairs(M.config_values) do
      local mine = config[key]
      for option, values in pairs(options) do
        local value = type(mine) == "table" and mine[option] or nil
        if type(value) == "string" and not vim.tbl_contains(values, value) then
          local path = string.format("config.%s.%s", key, option)
          issues[#issues + 1] = {
            path = path,
            message = string.format(
              "`%s` should be %s (got %q)",
              path,
              table.concat(
                vim.tbl_map(function(v)
                  return string.format("%q", v)
                end, values),
                " or "
              ),
              value
            ),
          }
        end
      end
    end
    for key, kind in pairs(M.config) do
      local value = config[key]
      if kind == "free" then
        add("config." .. key, value, { "table" })
      elseif kind == "own" then
        if add("config." .. key, value, { "table" }) and type(defaults.config[key]) == "table" then
          for sub, default in pairs(defaults.config[key]) do
            local path = "config." .. key .. "." .. sub
            if
              add(path, value[sub], { type(default) })
              and type(default) == "table"
              and type(value[sub]) == "table"
            then
              for k, d in pairs(default) do
                add(path .. "." .. k, value[sub][k], { type(d) })
              end
            end
          end
        end
      elseif M.config_types[key] then
        if add("config." .. key, value, M.config_types[key]) and type(value) == "table" then
          if key == "statusline_hide" or key == "cursorline_hide" then
            for i, ft in ipairs(value) do
              add(string.format("config.%s[%d]", key, i), ft, { "string" })
            end
          end
        end
      end
    end
  end

  table.sort(issues, function(a, b)
    return a.path < b.path
  end)
  return issues
end

local function list_to_set(list)
  local set = {}
  for _, v in ipairs(list) do
    set[v] = true
  end
  return set
end

function M.check_v3(user, defaults)
  defaults = require("codeart.schema_v3").defaults_v2(defaults)
  local v3 = require("codeart.schema_v3")
  local issues = {}
  if type(user) ~= "table" then
    return issues
  end

  local function report_unknown(prefix, key, known)
    local path = prefix .. key
    local compat = v3.REMOVED_COMPAT[path]
    if compat then
      issues[#issues + 1] = {
        path = path,
        message = string.format("`%s` is a removed 2.x key (use `%s`)", path, compat),
      }
      return
    end
    local msg = string.format("unknown setting `%s`", path)
    local s = M.suggest(key, known)
    if s then
      msg = msg .. string.format(" (did you mean `%s%s`?)", prefix, s)
    end
    issues[#issues + 1] = { path = path, message = msg }
  end

  local function check_keys(tbl, prefix, allowed_list)
    if type(tbl) ~= "table" then
      return
    end
    local allowed = list_to_set(allowed_list)
    for _, key in ipairs(sorted_keys(tbl)) do
      if not allowed[key] then
        report_unknown(prefix, key, allowed_list)
      end
    end
  end

  local v2_top_hints = {
    disable_plugins = "plugins.enabled",
    config = "ui / editor / lsp / debug / languages / extras / plugins.opts / hooks",
    additional_plugins = "plugins.extra",
    extra_which_keys = "keymaps.extra",
  }
  local top_allowed = list_to_set(v3.TOP_KEYS)
  for _, key in ipairs(sorted_keys(user)) do
    if not top_allowed[key] then
      if v2_top_hints[key] then
        issues[#issues + 1] = {
          path = key,
          message = string.format("`%s` is a v2 key in a schema_version = 3 table (use `%s`)", key, v2_top_hints[key]),
        }
      else
        report_unknown("", key, v3.TOP_KEYS)
      end
    end
  end

  if type(user.plugins) == "table" then
    check_keys(user.plugins, "plugins.", { "backend", "enabled", "opts", "extra" })
    check_keys(user.plugins.enabled, "plugins.enabled.", v3.PLUGIN_ENABLED_KEYS)
    check_keys(user.plugins.opts, "plugins.opts.", v3.PLUGIN_OPT_KEYS)
  end

  check_keys(user.ui, "ui.", {
    "colorscheme",
    "picker",
    "smooth_scroll",
    "lualine_style",
    "indent_style",
    "statusline_hide",
    "cursorline_hide",
  })

  if type(user.editor) == "table" then
    check_keys(user.editor, "editor.", {
      "autoread",
      "better_escape",
      "remote_tuning",
      "mkdir_on_save",
      "comment_keymaps",
      "bigfile",
      "multicursor",
      "sessions",
      "resize",
    })
    check_keys(user.editor.bigfile, "editor.bigfile.", sorted_keys(defaults.config.bigfile or {}))
    check_keys(user.editor.multicursor, "editor.multicursor.", sorted_keys(defaults.config.multicursor or {}))
    if type(user.editor.multicursor) == "table" then
      check_keys(
        user.editor.multicursor.keys,
        "editor.multicursor.keys.",
        sorted_keys((defaults.config.multicursor or {}).keys or {})
      )
    end
    check_keys(
      user.editor.remote_tuning,
      "editor.remote_tuning.",
      { "better_escape", "enabled", "smooth_scroll", "ttimeoutlen" }
    )
    check_keys(user.editor.sessions, "editor.sessions.", sorted_keys(defaults.config.sessions or {}))
    local resize_keys = sorted_keys(defaults.config.resize or {})
    resize_keys[#resize_keys + 1] = "enabled"
    table.sort(resize_keys)
    check_keys(user.editor.resize, "editor.resize.", resize_keys)
  end

  if type(user.lsp) == "table" then
    check_keys(
      user.lsp,
      "lsp.",
      { "inlay_hints", "code_lens", "signature_hint", "file_operations", "lspsaga", "setup" }
    )
    check_keys(user.lsp.inlay_hints, "lsp.inlay_hints.", sorted_keys(defaults.config.inlay_hints or {}))
    check_keys(user.lsp.code_lens, "lsp.code_lens.", sorted_keys(defaults.config.code_lens or {}))
    check_keys(user.lsp.signature_hint, "lsp.signature_hint.", sorted_keys(defaults.config.signature_hint or {}))
  end

  check_keys(user.debug, "debug.", sorted_keys(defaults.config.debug or {}))

  if type(user.languages) == "table" then
    check_keys(user.languages, "languages.", { "enabled", "auto_install", "packs" })
    if type(user.languages.packs) == "table" then
      local pack_names = {}
      for _, k in ipairs(sorted_keys(defaults.config.language_packs or {})) do
        if k ~= "auto_install" then
          pack_names[#pack_names + 1] = k
        end
      end
      check_keys(user.languages.packs, "languages.packs.", pack_names)
      for _, pack in ipairs(pack_names) do
        local dpack = defaults.config.language_packs[pack]
        if type(dpack) == "table" then
          check_keys(user.languages.packs[pack], "languages.packs." .. pack .. ".", sorted_keys(dpack))
        end
      end
    end
  end

  if type(user.extras) == "table" then
    check_keys(user.extras, "extras.", v3.EXTRAS)
    for _, name in ipairs(v3.EXTRAS) do
      local entry = user.extras[name]
      if type(entry) == "table" then
        local allowed = { "enabled" }
        local subs = v3.EXTRA_SUBPLUGINS_BY_EXTRA[name] or {}
        for subkey in pairs(subs) do
          allowed[#allowed + 1] = subkey
        end
        for _, optk in ipairs(v3.EXTRA_OPTION_KEYS[name] or {}) do
          allowed[#allowed + 1] = optk
        end
        table.sort(allowed)
        check_keys(entry, "extras." .. name .. ".", allowed)
      end
    end
  end

  check_keys(user.keymaps, "keymaps.", { "extra" })
  check_keys(user.hooks, "hooks.", { "after" })

  table.sort(issues, function(a, b)
    return a.path < b.path
  end)
  return issues
end

M.v3_enums = {
  ["plugins.backend"] = { "lazy", "vim_pack" },
  ["ui.picker"] = { "telescope", "snacks" },
  ["editor.resize.keys"] = { "ctrl_arrows", "shift_hjkl" },
  ["debug.ui"] = { "dap-ui", "dap-view" },
  ["extras.notebooks.format"] = { "percent", "markdown" },
  ["extras.herald.position"] = { "top_left", "top_center", "top_right", "bottom_left", "bottom_center", "bottom_right" },
  ["extras.herald.filename_mode"] = { "name", "relative", "absolute", "short_path" },
}

function M.types_v3(user, defaults)
  defaults = require("codeart.schema_v3").defaults_v2(defaults)
  local v3 = require("codeart.schema_v3")
  local issues = {}
  if type(user) ~= "table" then
    return issues
  end

  local function add(path, value, allowed)
    if value ~= nil and not type_ok(value, allowed) then
      issues[#issues + 1] = type_issue(path, value, allowed)
      return false
    end
    return value ~= nil
  end

  local function check_enum(path, value, allowed)
    if type(value) == "string" and not vim.tbl_contains(allowed, value) then
      issues[#issues + 1] = {
        path = path,
        message = string.format(
          "`%s` should be %s (got %q)",
          path,
          table.concat(
            vim.tbl_map(function(v)
              return string.format("%q", v)
            end, allowed),
            " or "
          ),
          value
        ),
      }
    end
  end

  for _, key in ipairs({ "plugins", "ui", "editor", "lsp", "debug", "languages", "extras", "keymaps", "hooks" }) do
    add(key, user[key], { "table" })
  end

  if type(user.plugins) == "table" then
    if add("plugins.backend", user.plugins.backend, { "string" }) then
      check_enum("plugins.backend", user.plugins.backend, M.v3_enums["plugins.backend"])
    end
    if add("plugins.enabled", user.plugins.enabled, { "table" }) then
      for k, v in pairs(user.plugins.enabled) do
        if type(k) == "string" then
          add("plugins.enabled." .. k, v, { "boolean" })
        end
      end
    end
    if add("plugins.opts", user.plugins.opts, { "table" }) then
      for k, v in pairs(user.plugins.opts) do
        if type(k) == "string" then
          add("plugins.opts." .. k, v, { "table" })
        end
      end
    end
    add("plugins.extra", user.plugins.extra, { "table" })
  end

  if type(user.ui) == "table" then
    add("ui.colorscheme", user.ui.colorscheme, { "string" })
    if add("ui.picker", user.ui.picker, { "string" }) then
      check_enum("ui.picker", user.ui.picker, M.v3_enums["ui.picker"])
    end
    add("ui.smooth_scroll", user.ui.smooth_scroll, { "boolean" })
    add("ui.lualine_style", user.ui.lualine_style, { "number", "table" })
    add("ui.indent_style", user.ui.indent_style, { "number", "string", "table" })
    if add("ui.statusline_hide", user.ui.statusline_hide, { "table" }) then
      for i, ft in ipairs(user.ui.statusline_hide) do
        add(string.format("ui.statusline_hide[%d]", i), ft, { "string" })
      end
    end
    if add("ui.cursorline_hide", user.ui.cursorline_hide, { "table" }) then
      for i, ft in ipairs(user.ui.cursorline_hide) do
        add(string.format("ui.cursorline_hide[%d]", i), ft, { "string" })
      end
    end
  end

  if type(user.editor) == "table" then
    add("editor.autoread", user.editor.autoread, { "boolean" })
    add("editor.better_escape", user.editor.better_escape, { "boolean" })
    if add("editor.remote_tuning", user.editor.remote_tuning, { "boolean", "table" }) then
      if type(user.editor.remote_tuning) == "table" then
        local rt = user.editor.remote_tuning
        add("editor.remote_tuning.enabled", rt.enabled, { "boolean" })
        add("editor.remote_tuning.ttimeoutlen", rt.ttimeoutlen, { "number", "boolean" })
        add("editor.remote_tuning.smooth_scroll", rt.smooth_scroll, { "boolean" })
        add("editor.remote_tuning.better_escape", rt.better_escape, { "boolean" })
      end
    end
    add("editor.mkdir_on_save", user.editor.mkdir_on_save, { "boolean" })
    add("editor.comment_keymaps", user.editor.comment_keymaps, { "boolean" })
    if add("editor.bigfile", user.editor.bigfile, { "table" }) then
      for k, d in pairs(defaults.config.bigfile or {}) do
        add("editor.bigfile." .. k, user.editor.bigfile[k], { type(d) })
      end
    end
    if add("editor.multicursor", user.editor.multicursor, { "table" }) then
      for k, d in pairs(defaults.config.multicursor or {}) do
        if add("editor.multicursor." .. k, user.editor.multicursor[k], { type(d) }) and type(d) == "table" then
          for sk, sd in pairs(d) do
            add("editor.multicursor." .. k .. "." .. sk, user.editor.multicursor[k][sk], { type(sd) })
          end
        end
      end
    end
    if add("editor.sessions", user.editor.sessions, { "table" }) then
      add("editor.sessions.enabled", user.editor.sessions.enabled, { "boolean" })
    end
    if add("editor.resize", user.editor.resize, { "table" }) then
      add("editor.resize.enabled", user.editor.resize.enabled, { "boolean" })
      if add("editor.resize.keys", user.editor.resize.keys, { "string" }) then
        check_enum("editor.resize.keys", user.editor.resize.keys, M.v3_enums["editor.resize.keys"])
      end
      add("editor.resize.step_h", user.editor.resize.step_h, { "number" })
      add("editor.resize.step_v", user.editor.resize.step_v, { "number" })
    end
  end

  if type(user.lsp) == "table" then
    if add("lsp.inlay_hints", user.lsp.inlay_hints, { "table" }) then
      add("lsp.inlay_hints.enabled", user.lsp.inlay_hints.enabled, { "boolean" })
    end
    if add("lsp.code_lens", user.lsp.code_lens, { "table" }) then
      add("lsp.code_lens.enabled", user.lsp.code_lens.enabled, { "boolean" })
    end
    if add("lsp.signature_hint", user.lsp.signature_hint, { "table" }) then
      for k, d in pairs(defaults.config.signature_hint or {}) do
        add("lsp.signature_hint." .. k, user.lsp.signature_hint[k], { type(d) })
      end
    end
    add("lsp.file_operations", user.lsp.file_operations, { "boolean" })
    add("lsp.lspsaga", user.lsp.lspsaga, { "boolean" })
    add("lsp.setup", user.lsp.setup, { "function" })
  end

  if type(user.debug) == "table" then
    for k, d in pairs(defaults.config.debug or {}) do
      add("debug." .. k, user.debug[k], { type(d) })
    end
    if type(user.debug.ui) == "string" then
      check_enum("debug.ui", user.debug.ui, M.v3_enums["debug.ui"])
    end
  end

  if type(user.languages) == "table" then
    if add("languages.enabled", user.languages.enabled, { "table" }) then
      for i, name in ipairs(user.languages.enabled) do
        add(string.format("languages.enabled[%d]", i), name, { "string" })
      end
    end
    add("languages.auto_install", user.languages.auto_install, { "boolean" })
    if add("languages.packs", user.languages.packs, { "table" }) then
      for pack, opts in pairs(user.languages.packs) do
        local dpack = (defaults.config.language_packs or {})[pack]
        if type(pack) == "string" and add("languages.packs." .. pack, opts, { "table" }) and type(dpack) == "table" then
          for sk, sd in pairs(dpack) do
            add("languages.packs." .. pack .. "." .. sk, opts[sk], { type(sd) })
          end
          local enums = M.language_pack_values[pack]
          if enums then
            for optk, allowed in pairs(enums) do
              check_enum("languages.packs." .. pack .. "." .. optk, opts[optk], allowed)
            end
          end
        end
      end
    end
  end

  if type(user.extras) == "table" then
    for _, name in ipairs(v3.EXTRAS) do
      local entry = user.extras[name]
      if add("extras." .. name, entry, { "boolean", "table" }) and type(entry) == "table" then
        add("extras." .. name .. ".enabled", entry.enabled, { "boolean" })
        local subs = v3.EXTRA_SUBPLUGINS_BY_EXTRA[name] or {}
        for subkey in pairs(subs) do
          add("extras." .. name .. "." .. subkey, entry[subkey], { "boolean" })
        end
        local dopts = defaults.config[name]
        if type(dopts) == "table" then
          for _, optk in ipairs(v3.EXTRA_OPTION_KEYS[name] or {}) do
            if dopts[optk] ~= nil then
              add("extras." .. name .. "." .. optk, entry[optk], { type(dopts[optk]) })
            end
          end
        end
        if name == "notebooks" and type(entry.format) == "string" then
          check_enum("extras.notebooks.format", entry.format, M.v3_enums["extras.notebooks.format"])
        end
        if name == "herald" then
          for _, optk in ipairs({ "position", "filename_mode" }) do
            check_enum("extras.herald." .. optk, entry[optk], M.v3_enums["extras.herald." .. optk])
          end
        end
      end
    end
  end

  if type(user.keymaps) == "table" then
    add("keymaps.extra", user.keymaps.extra, { "table" })
  end
  if type(user.hooks) == "table" then
    add("hooks.after", user.hooks.after, { "function" })
  end

  table.sort(issues, function(a, b)
    return a.path < b.path
  end)
  return issues
end

return M
