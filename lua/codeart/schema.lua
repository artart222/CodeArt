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
  bigfile = "own",
  multicursor = "own",
  inlay_hints = "own",
  code_lens = "own",
  language_packs = "own",
  debug = "own",
}

-- Old names that lua/codeart/compat.lua still reads (with its own one-time
-- notice), so they are not reported as unknown here.
M.compat = {
  disable_plugins = {
    nord = "nordic",
    truezen = "snacks",
    neoscroll = "smooth_scroll",
    lsp_signature = "signature_hint",
    vim_resize = "resize",
    ts_context_commentstring = "ts_comments",
  },
  config = {
    comment = false,
    ts_context_commentstring = "ts_comments",
    true_zen = "snacks",
    neoscroll = "snacks.scroll",
    lsp_signature = "blink.signature",
  },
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
  defaults = defaults or require("codeart.defaults")
  local issues = {}
  if type(user) ~= "table" then
    return issues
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
  defaults = defaults or require("codeart.defaults")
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

return M
