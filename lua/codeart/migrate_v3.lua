-- Schema v3 migration preview and serialization helpers.
--
-- Reuses lua/codeart/schema_v3.lua for all v2 <-> v3 mappings so there is a
-- single source of truth. Never writes files in preview mode (:CodeArtMigrateV3).

local M = {}

local v3 = require("codeart.schema_v3")

-- The four flags whose v2 defaults were inverted (`true` meant disabled/off).
M.INVERTED_DEFAULTS = {
  catppuccin = "plugins.enabled.catppuccin",
  smooth_scroll = "ui.smooth_scroll",
  better_escape = "editor.better_escape",
  lspsaga = "lsp.lspsaga",
}

-- Non-plugin disable_plugins.* flags that map outside plugins.enabled / extras.
local NON_PLUGIN_DP_MAP = {
  smooth_scroll = "ui.smooth_scroll",
  better_escape = "editor.better_escape",
  mkdir = "editor.mkdir_on_save",
  comment = "editor.comment_keymaps",
  resize = "editor.resize.enabled",
  signature_hint = "lsp.signature_hint.enabled",
  lsp_file_operations = "lsp.file_operations",
  lspsaga = "lsp.lspsaga",
}

-- v2 config.* keys handled directly by v2_to_v3() (outside plugins.opts.*).
local OWN_CONFIG_KEYS = {
  plugins_backend = true,
  colorscheme = true,
  picker = true,
  user_lualine_style = true,
  user_indent_blankline_style = true,
  statusline_hide = true,
  cursorline_hide = true,
  autoread = true,
  bigfile = true,
  multicursor = true,
  sessions = true,
  resize = true,
  inlay_hints = true,
  code_lens = true,
  signature_hint = true,
  lsp = true,
  debug = true,
  language_packs = true,
  extras = true,
  notebooks = true,
  android = true,
  vimtex = true,
  herald = true,
  other_configs = true,
}

local V2_TOP_KEYS = {
  languages = true,
  extra_which_keys = true,
  additional_plugins = true,
  disable_plugins = true,
  config = true,
}

local LUA_KEYWORDS = {
  ["and"] = true,
  ["break"] = true,
  ["do"] = true,
  ["else"] = true,
  ["elseif"] = true,
  ["end"] = true,
  ["false"] = true,
  ["for"] = true,
  ["function"] = true,
  ["goto"] = true,
  ["if"] = true,
  ["in"] = true,
  ["local"] = true,
  ["nil"] = true,
  ["not"] = true,
  ["or"] = true,
  ["repeat"] = true,
  ["return"] = true,
  ["then"] = true,
  ["true"] = true,
  ["until"] = true,
  ["while"] = true,
}

local KEY_ORDERS = {
  [""] = v3.TOP_KEYS,
  ["plugins"] = { "backend", "enabled", "opts", "extra" },
  ["ui"] = {
    "colorscheme",
    "picker",
    "smooth_scroll",
    "lualine_style",
    "indent_style",
    "statusline_hide",
    "cursorline_hide",
  },
  ["editor"] = {
    "autoread",
    "better_escape",
    "remote_tuning",
    "mkdir_on_save",
    "comment_keymaps",
    "bigfile",
    "multicursor",
    "sessions",
    "resize",
  },
  ["editor.bigfile"] = { "enabled", "notify", "size", "line_length" },
  ["editor.multicursor"] = { "enabled", "keys", "statusline", "statusline_icon" },
  ["editor.resize"] = { "enabled", "keys", "step_h", "step_v" },
  ["lsp"] = { "inlay_hints", "code_lens", "signature_hint", "file_operations", "lspsaga", "setup" },
  ["lsp.signature_hint"] = { "enabled", "prefix", "inline", "hl" },
  ["debug"] = { "launch_json", "filter_launch_json", "persistent_breakpoints", "auto_open_ui", "ui" },
  ["languages"] = { "enabled", "auto_install", "packs" },
  ["extras"] = v3.EXTRAS,
  ["keymaps"] = { "extra" },
  ["hooks"] = { "after" },
}

local function to_set(list)
  local s = {}
  for _, v in ipairs(list) do
    s[v] = true
  end
  return s
end

local PLUGIN_ENABLED_SET = to_set(v3.PLUGIN_ENABLED_KEYS)
local PLUGIN_OPT_SET = to_set(v3.PLUGIN_OPT_KEYS)

local function is_ident(s)
  return type(s) == "string" and s:match("^[A-Za-z_][A-Za-z0-9_]*$") ~= nil and not LUA_KEYWORDS[s]
end

local function format_key(k)
  if is_ident(k) then
    return k
  end
  if type(k) == "string" then
    return "[" .. string.format("%q", k) .. "]"
  end
  return "[" .. tostring(k) .. "]"
end

local function ordered_keys(tbl, path)
  local seen = {}
  local out = {}
  local preferred = KEY_ORDERS[path]
  if not preferred and path:match("^extras%.[^.]+$") then
    preferred = { "enabled" }
  end
  if preferred then
    for _, k in ipairs(preferred) do
      if tbl[k] ~= nil then
        out[#out + 1] = k
        seen[k] = true
      end
    end
  end
  local rest = {}
  for k in pairs(tbl) do
    if not seen[k] then
      rest[#rest + 1] = k
    end
  end
  table.sort(rest, function(a, b)
    local ta, tb = type(a), type(b)
    if ta ~= tb then
      return ta < tb
    end
    return tostring(a) < tostring(b)
  end)
  for _, k in ipairs(rest) do
    out[#out + 1] = k
  end
  return out
end

local function format_string(s)
  local q = string.format("%q", s)
  q = q:gsub("\\\n", "\\n")
  return q
end

local function format_number(n)
  if n ~= n then
    return "0/0"
  elseif n == math.huge then
    return "math.huge"
  elseif n == -math.huge then
    return "-math.huge"
  elseif math.floor(n) == n and math.abs(n) < 1e15 then
    return string.format("%d", n)
  end
  return tostring(n)
end

-- Extract the matching function(...) ... end literal starting at start_pos.
local function scan_function_literal(src, start_pos)
  local len = #src
  local i = start_pos
  local depth = 0
  local seen_first = false
  local prev_word = nil

  local function read_long_bracket(p)
    if src:sub(p, p) ~= "[" then
      return nil
    end
    local _, close_eq = src:find("^(=*)%[", p + 1)
    if not close_eq then
      return nil
    end
    local eqs = src:sub(p + 1, close_eq - 1)
    local close_pat = "%]" .. eqs .. "%]"
    local _, end_pos = src:find(close_pat, close_eq + 1)
    return end_pos or len
  end

  while i <= len do
    local ch = src:sub(i, i)
    if ch == "-" and src:sub(i + 1, i + 1) == "-" then
      local long_end = read_long_bracket(i + 2)
      if long_end then
        i = long_end + 1
      else
        local nl = src:find("\n", i + 2, true)
        i = nl and (nl + 1) or (len + 1)
      end
    elseif ch == '"' or ch == "'" then
      local quote = ch
      i = i + 1
      while i <= len do
        local c = src:sub(i, i)
        if c == "\\" then
          i = i + 2
        elseif c == quote then
          i = i + 1
          break
        else
          i = i + 1
        end
      end
    elseif ch == "[" then
      local long_end = read_long_bracket(i)
      if long_end then
        i = long_end + 1
      else
        i = i + 1
      end
    elseif ch:match("[A-Za-z_]") then
      local j = i + 1
      while j <= len and src:sub(j, j):match("[A-Za-z0-9_]") do
        j = j + 1
      end
      local word = src:sub(i, j - 1)
      if prev_word ~= "." and prev_word ~= ":" then
        if word == "function" then
          depth = depth + 1
          seen_first = true
        elseif word == "if" or word == "do" then
          depth = depth + 1
        elseif word == "end" then
          depth = depth - 1
          if seen_first and depth == 0 then
            return src:sub(start_pos, j - 1)
          end
        end
      end
      prev_word = word
      i = j
    elseif ch == "." or ch == ":" then
      prev_word = ch
      i = i + 1
    elseif ch:match("%s") then
      i = i + 1
    else
      prev_word = nil
      i = i + 1
    end
  end
  return nil
end

---Extract a function literal assigned to a named key in Lua source text.
---@param src string|nil
---@param patterns string[]
---@return string|nil
function M.extract_function_body(src, patterns)
  if type(src) ~= "string" or src == "" then
    return nil
  end
  for _, pat in ipairs(patterns) do
    local s, e = src:find(pat)
    if s then
      local fn_start = src:find("function%s*%(", e)
      if fn_start and fn_start - e <= 4 then
        local body = scan_function_literal(src, fn_start)
        if body then
          return body
        end
      end
    end
  end
  return nil
end

-- Split Lua source into tokens, dropping comments and whitespace.
-- Strings keep their decoded text so `["lsp"]` keys can be compared by name.
local function tokenize(src)
  local tokens = {}
  local len = #src
  local i = 1

  local function long_bracket_end(p)
    if src:sub(p, p) ~= "[" then
      return nil
    end
    local q = p + 1
    while src:sub(q, q) == "=" do
      q = q + 1
    end
    if src:sub(q, q) ~= "[" then
      return nil
    end
    local eq_end = q
    local eqs = src:sub(p + 1, eq_end - 1)
    local _, close_end = src:find("]" .. eqs .. "]", eq_end + 1, true)
    return close_end or len, eq_end
  end

  while i <= len do
    local ch = src:sub(i, i)
    if ch:match("%s") then
      i = i + 1
    elseif ch == "-" and src:sub(i + 1, i + 1) == "-" then
      local long_end = long_bracket_end(i + 2)
      if long_end then
        i = long_end + 1
      else
        local nl = src:find("\n", i + 2, true)
        i = nl and (nl + 1) or (len + 1)
      end
    elseif ch == '"' or ch == "'" then
      local j = i + 1
      local buf = {}
      while j <= len do
        local c = src:sub(j, j)
        if c == "\\" then
          buf[#buf + 1] = src:sub(j + 1, j + 1)
          j = j + 2
        elseif c == ch or c == "\n" then
          break
        else
          buf[#buf + 1] = c
          j = j + 1
        end
      end
      tokens[#tokens + 1] = { kind = "string", value = table.concat(buf), pos = i }
      i = (src:sub(j, j) == ch) and (j + 1) or j
    elseif ch == "[" and long_bracket_end(i) then
      local long_end, open_end = long_bracket_end(i)
      tokens[#tokens + 1] = { kind = "string", value = src:sub(open_end + 1, long_end - 1), pos = i }
      i = long_end + 1
    elseif ch:match("[A-Za-z_]") then
      local _, j = src:find("^[A-Za-z0-9_]+", i)
      tokens[#tokens + 1] = { kind = "name", value = src:sub(i, j), pos = i }
      i = j + 1
    elseif ch:match("%d") then
      local _, j = src:find("^[%w%.]+", i)
      tokens[#tokens + 1] = { kind = "number", value = src:sub(i, j), pos = i }
      i = j + 1
    else
      local two = src:sub(i, i + 1)
      if two == "==" or two == "~=" or two == "<=" or two == ">=" or two == ".." or two == "::" then
        tokens[#tokens + 1] = { kind = "sym", value = two, pos = i }
        i = i + 2
      else
        tokens[#tokens + 1] = { kind = "sym", value = ch, pos = i }
        i = i + 1
      end
    end
  end
  return tokens
end

local function is_sym(tok, value)
  return tok ~= nil and tok.kind == "sym" and tok.value == value
end

local function is_name(tok, value)
  return tok ~= nil and tok.kind == "name" and (value == nil or tok.value == value)
end

-- Read the assignment target ending right before tokens[eq] (`=`).
-- Returns the key chain (`M.config.lsp`, `["lsp"]`) or nil when there is none.
local function lhs_chain(tokens, eq)
  local parts = {}
  local k = eq - 1
  while k >= 1 do
    local tok = tokens[k]
    if is_name(tok) then
      table.insert(parts, 1, tok.value)
      if is_sym(tokens[k - 1], ".") then
        k = k - 2
      else
        break
      end
    elseif is_sym(tok, "]") and tokens[k - 1] and tokens[k - 1].kind == "string" and is_sym(tokens[k - 2], "[") then
      table.insert(parts, 1, tokens[k - 1].value)
      if is_sym(tokens[k - 3], ".") then
        k = k - 4
      else
        k = k - 3
        break
      end
    else
      break
    end
  end
  if #parts == 0 then
    return nil
  end
  return parts
end

---Collect every `key = function(...) ... end` assignment in Lua source, with the
---table path of the key. Comments and strings are ignored, so a nested key with
---the same name (e.g. `language_packs.lua.lsp`) is never confused with `config.lsp`.
---@param src string
---@return { path: string[], body: string }[]
local function collect_function_assignments(src)
  local tokens = tokenize(src)
  local found = {}
  -- Stack of table constructors; each entry is the path of that table.
  local stack = {}
  -- Path of the value currently being assigned (set right after `=`).
  local pending_path = nil
  local n = 1
  while n <= #tokens do
    local tok = tokens[n]
    if is_sym(tok, "{") then
      local parent = stack[#stack] or {}
      stack[#stack + 1] = pending_path or parent
      pending_path = nil
      n = n + 1
    elseif is_sym(tok, "}") then
      stack[#stack] = nil
      pending_path = nil
      n = n + 1
    elseif is_sym(tok, "=") then
      local chain = lhs_chain(tokens, n)
      local path = nil
      if chain then
        path = {}
        if #stack > 0 then
          for _, seg in ipairs(stack[#stack]) do
            path[#path + 1] = seg
          end
        end
        for _, seg in ipairs(chain) do
          path[#path + 1] = seg
        end
      end
      local nxt = tokens[n + 1]
      if path and is_name(nxt, "function") and is_sym(tokens[n + 2], "(") then
        local body = scan_function_literal(src, nxt.pos)
        if body then
          found[#found + 1] = { path = path, body = body }
          local stop = nxt.pos + #body - 1
          n = n + 1
          while n <= #tokens and tokens[n].pos <= stop do
            n = n + 1
          end
        else
          n = n + 1
        end
        pending_path = nil
      else
        pending_path = path
        n = n + 1
      end
    elseif is_name(tok, "function") then
      -- Function literal or definition that is not a plain key assignment
      -- (callback argument, `function M.x()`): skip its body.
      local body = scan_function_literal(src, tok.pos)
      if body then
        local stop = tok.pos + #body - 1
        n = n + 1
        while n <= #tokens and tokens[n].pos <= stop do
          n = n + 1
        end
      else
        n = n + 1
      end
      pending_path = nil
    else
      if is_sym(tok, ",") or is_sym(tok, ";") or is_sym(tok, "(") or is_sym(tok, ")") then
        pending_path = nil
      end
      n = n + 1
    end
  end
  return found
end

-- True when `path` is `target`, optionally prefixed by one module variable
-- (`M.config.lsp` matches `config.lsp`).
local function path_is(path, target)
  local offset
  if #path == #target then
    offset = 0
  elseif #path == #target + 1 then
    offset = 1
  else
    return false
  end
  for i, seg in ipairs(target) do
    if path[i + offset] ~= seg then
      return false
    end
  end
  return true
end

local function same_path(a, b)
  if #a ~= #b then
    return false
  end
  for i = 1, #a do
    if a[i] ~= b[i] then
      return false
    end
  end
  return true
end

---Find the function literal assigned to `target` (e.g. { "config", "lsp" }).
---When no assignment sits at that path (e.g. the table is built in a local and
---assigned later), fall back to the only function assigned to a key with the
---same name; if several exist, none is guessed.
---@param assignments { path: string[], body: string }[]
---@param target string[]
---@return string|nil
local function find_function_body(assignments, target)
  for _, a in ipairs(assignments) do
    if path_is(a.path, target) then
      return a.body
    end
  end
  local key = target[#target]
  local candidate = nil
  for _, a in ipairs(assignments) do
    if a.path[#a.path] == key then
      if candidate and not same_path(candidate.path, a.path) then
        return nil
      end
      candidate = candidate or a
    end
  end
  return candidate and candidate.body or nil
end

local function extract_known_functions(source_text, already_v3)
  local bodies = {}
  if type(source_text) ~= "string" or source_text == "" then
    return bodies
  end
  local assignments = collect_function_assignments(source_text)
  if already_v3 then
    bodies["lsp.setup"] = find_function_body(assignments, { "lsp", "setup" })
    bodies["hooks.after"] = find_function_body(assignments, { "hooks", "after" })
  else
    bodies["lsp.setup"] = find_function_body(assignments, { "config", "lsp" })
    bodies["hooks.after"] = find_function_body(assignments, { "config", "other_configs" })
  end
  return bodies
end

local function dedent_body(body, base_indent)
  local lines = vim.split(body, "\n", { plain = true })
  if #lines <= 1 then
    return body
  end
  local min_indent = nil
  for i = 2, #lines do
    local l = lines[i]
    if l:match("%S") then
      local ws = #(l:match("^(%s*)") or "")
      if min_indent == nil or ws < min_indent then
        min_indent = ws
      end
    end
  end
  min_indent = min_indent or 0
  local out = { lines[1] }
  for i = 2, #lines do
    local l = lines[i]
    if l:match("%S") then
      out[#out + 1] = base_indent .. l:sub(min_indent + 1)
    else
      out[#out + 1] = ""
    end
  end
  return table.concat(out, "\n")
end

local function collect_functions(tbl, prefix, out, bodies)
  if type(tbl) ~= "table" then
    return
  end
  local keys = ordered_keys(tbl, prefix)
  for _, k in ipairs(keys) do
    local val = tbl[k]
    local child = prefix == "" and tostring(k) or (prefix .. "." .. tostring(k))
    local tv = type(val)
    if tv == "function" then
      out[#out + 1] = {
        path = child,
        preserved = bodies[child] ~= nil,
      }
    elseif tv == "table" then
      collect_functions(val, child, out, bodies)
    end
  end
end

local function serialize_value(val, level, path, ctx)
  local t = type(val)
  if t == "boolean" then
    return val and "true" or "false"
  elseif t == "number" then
    return format_number(val)
  elseif t == "string" then
    return format_string(val)
  elseif t == "function" then
    local body = ctx.fn_bodies[path]
    if body then
      return dedent_body(body, string.rep("  ", level))
    end
    return "function() end --[[ TODO: copy body from original settings file ]]"
  elseif t == "table" then
    if next(val) == nil then
      return "{}"
    end
    local indent = string.rep("  ", level)
    local inner = string.rep("  ", level + 1)
    if vim.islist(val) then
      local simple = true
      for _, item in ipairs(val) do
        local it = type(item)
        if it == "table" or it == "function" then
          simple = false
          break
        end
      end
      if simple then
        local parts = {}
        for _, item in ipairs(val) do
          parts[#parts + 1] = serialize_value(item, level + 1, path, ctx)
        end
        local inline = "{ " .. table.concat(parts, ", ") .. " }"
        if #inline <= 80 then
          return inline
        end
      end
      local lines = { "{" }
      for i, item in ipairs(val) do
        lines[#lines + 1] = inner .. serialize_value(item, level + 1, path .. "[" .. i .. "]", ctx) .. ","
      end
      lines[#lines + 1] = indent .. "}"
      return table.concat(lines, "\n")
    else
      local lines = { "{" }
      for _, k in ipairs(ordered_keys(val, path)) do
        local child_path = path == "" and tostring(k) or (path .. "." .. tostring(k))
        lines[#lines + 1] = inner
          .. format_key(k)
          .. " = "
          .. serialize_value(val[k], level + 1, child_path, ctx)
          .. ","
      end
      lines[#lines + 1] = indent .. "}"
      return table.concat(lines, "\n")
    end
  end
  return "nil -- unsupported value type: " .. t
end

---Serialize a v3 settings table into formatted, valid Lua.
---@param v3_tbl table
---@param opts? { fn_bodies?: table<string, string>, type_annotation?: boolean }
---@return string
function M.serialize(v3_tbl, opts)
  opts = opts or {}
  local ctx = { fn_bodies = opts.fn_bodies or {} }
  local lines = {}
  if opts.type_annotation then
    lines[#lines + 1] = "---@type codeart.Settings"
  end
  lines[#lines + 1] = "return " .. serialize_value(v3_tbl, 0, "", ctx)
  return table.concat(lines, "\n") .. "\n"
end

local function dp_target(key)
  if PLUGIN_ENABLED_SET[key] then
    return "plugins.enabled." .. key
  end
  local sub = v3.EXTRA_SUBPLUGINS[key]
  if sub then
    return "extras." .. sub.extra .. "." .. sub.key
  end
  return NON_PLUGIN_DP_MAP[key]
end

local function sort_by_field(list, field)
  table.sort(list, function(a, b)
    return a[field] < b[field]
  end)
end

---Analyze a user settings table and produce conversion data for v3.
---@param user table|nil
---@param opts? { source_text?: string }
---@return table
function M.analyze(user, opts)
  opts = opts or {}
  user = type(user) == "table" and user or {}
  local already = v3.is_v3(user)
  local fn_bodies = extract_known_functions(opts.source_text, already)

  local result = {
    already_v3 = already,
    v3 = nil,
    removed = {},
    unmapped = {},
    inverted = {},
    functions = {},
    fn_bodies = fn_bodies,
    warnings = {},
  }

  if already then
    local normalized = { schema_version = 3 }
    for _, k in ipairs(v3.TOP_KEYS) do
      if k ~= "schema_version" and user[k] ~= nil then
        normalized[k] = type(user[k]) == "table" and vim.deepcopy(user[k]) or user[k]
      end
    end
    for k in pairs(user) do
      if not vim.tbl_contains(v3.TOP_KEYS, k) then
        result.unmapped[#result.unmapped + 1] = tostring(k)
      end
    end
    table.sort(result.unmapped)
    result.v3 = normalized
    collect_functions(normalized, "", result.functions, fn_bodies)
    return result
  end

  result.v3 = v3.v2_to_v3(user)

  for k in pairs(user) do
    if not V2_TOP_KEYS[k] then
      result.unmapped[#result.unmapped + 1] = tostring(k)
    end
  end

  if type(user.disable_plugins) == "table" then
    for k, val in pairs(user.disable_plugins) do
      local path = "disable_plugins." .. tostring(k)
      local compat_hint = v3.REMOVED_COMPAT[path]
      if compat_hint then
        result.removed[#result.removed + 1] = { old = path, hint = compat_hint }
      else
        local target = dp_target(k)
        if not target then
          result.unmapped[#result.unmapped + 1] = path
        elseif type(val) == "boolean" then
          result.inverted[#result.inverted + 1] = {
            old = path,
            old_val = val,
            new = target,
            new_val = not val,
            inverted_default = M.INVERTED_DEFAULTS[k] ~= nil,
          }
        end
      end
    end
  end

  if type(user.config) == "table" then
    for k in pairs(user.config) do
      local path = "config." .. tostring(k)
      local compat_hint = v3.REMOVED_COMPAT[path]
      if compat_hint then
        result.removed[#result.removed + 1] = { old = path, hint = compat_hint }
      elseif not OWN_CONFIG_KEYS[k] and not PLUGIN_OPT_SET[k] then
        result.unmapped[#result.unmapped + 1] = path
      end
    end
  end

  sort_by_field(result.removed, "old")
  table.sort(result.unmapped)
  sort_by_field(result.inverted, "old")
  collect_functions(result.v3, "", result.functions, fn_bodies)

  return result
end

local function build_header_lines(analysis, source_path)
  local lines = {
    "-- CodeArt schema v3 migration preview (dry run - no files written)",
    "-- Source: " .. (source_path and vim.fn.fnamemodify(source_path, ":~") or "(defaults / no file)"),
  }
  if analysis.already_v3 then
    lines[#lines + 1] = "-- Status: Already on schema_version = 3 (normalized preview)"
  else
    lines[#lines + 1] = "-- Status: Converted from v2 to schema_version = 3"
  end

  lines[#lines + 1] = "--"
  if #analysis.removed == 0 then
    lines[#lines + 1] = "-- Removed 2.3 compat keys: none"
  else
    lines[#lines + 1] = string.format("-- Removed 2.3 compat keys (%d):", #analysis.removed)
    for _, item in ipairs(analysis.removed) do
      lines[#lines + 1] = string.format("--   %s -> use %s", item.old, item.hint)
    end
  end

  if #analysis.unmapped == 0 then
    lines[#lines + 1] = "-- Unmapped / unknown keys: none"
  else
    lines[#lines + 1] = string.format("-- Unmapped / unknown keys (%d):", #analysis.unmapped)
    for _, key in ipairs(analysis.unmapped) do
      lines[#lines + 1] = "--   " .. key
    end
  end

  if #analysis.inverted == 0 then
    lines[#lines + 1] = "-- Inverted flags applied: none"
  else
    local default_count = 0
    for _, item in ipairs(analysis.inverted) do
      if item.inverted_default then
        default_count = default_count + 1
      end
    end
    local suffix = default_count > 0 and string.format(" (%d previously inverted default)", default_count) or ""
    lines[#lines + 1] = string.format("-- Inverted flags applied (%d)%s:", #analysis.inverted, suffix)
    for _, item in ipairs(analysis.inverted) do
      local tag = item.inverted_default and " [inverted default]" or ""
      lines[#lines + 1] = string.format(
        "--   %s = %s -> %s = %s%s",
        item.old,
        tostring(item.old_val),
        item.new,
        tostring(item.new_val),
        tag
      )
    end
  end

  local unpreserved = {}
  for _, fn in ipairs(analysis.functions) do
    if not fn.preserved then
      unpreserved[#unpreserved + 1] = fn.path
    end
  end
  if #unpreserved > 0 then
    lines[#lines + 1] = "--"
    lines[#lines + 1] = "-- Functions requiring manual copy (" .. table.concat(unpreserved, ", ") .. "):"
    lines[#lines + 1] = "--   Lua cannot serialize arbitrary closures; copy those bodies from your original file."
  end

  lines[#lines + 1] = ""
  return lines
end

---Render the full preview Lua text (header comment + serialized v3 table).
---@param user table|nil
---@param source_path? string
---@param source_text? string
---@return string text, table analysis
function M.render_preview(user, source_path, source_text)
  local analysis = M.analyze(user, { source_text = source_text })
  local header = build_header_lines(analysis, source_path)
  local body = M.serialize(analysis.v3, { fn_bodies = analysis.fn_bodies })
  return table.concat(header, "\n") .. body, analysis
end

---Render a clean v3 settings file suitable for writing by :CodeArtMigrateSettings.
---@param user table|nil
---@param source_path? string
---@param source_text? string
---@param backup_path? string
---@return string text, table analysis
function M.render_migration_file(user, source_path, source_text, backup_path)
  local analysis = M.analyze(user, { source_text = source_text })
  local lines = {
    "-- CodeArt user/settings.lua (migrated to schema v3)",
  }
  if backup_path then
    lines[#lines + 1] = "-- Original backed up to: " .. vim.fn.fnamemodify(backup_path, ":~")
  elseif source_path then
    lines[#lines + 1] = "-- Source: " .. vim.fn.fnamemodify(source_path, ":~")
  end
  if #analysis.removed > 0 then
    lines[#lines + 1] = "-- Removed 2.3 compat keys:"
    for _, item in ipairs(analysis.removed) do
      lines[#lines + 1] = string.format("--   %s -> use %s", item.old, item.hint)
    end
  end
  if #analysis.unmapped > 0 then
    lines[#lines + 1] = "-- Unmapped keys dropped (review backup if needed): " .. table.concat(analysis.unmapped, ", ")
  end
  lines[#lines + 1] = ""
  local body = M.serialize(analysis.v3, { fn_bodies = analysis.fn_bodies, type_annotation = true })
  return table.concat(lines, "\n") .. body, analysis
end

local function read_text(path)
  if type(path) ~= "string" then
    return nil
  end
  local fd = io.open(path, "rb")
  if not fd then
    return nil
  end
  local text = fd:read("*a")
  fd:close()
  return text
end

---Open a scratch buffer showing the user's current settings converted to v3.
---Writes no files.
---@return integer bufnr
function M.open_preview()
  local uc = require("codeart.user_config")
  local source_path = uc.source
  local user = uc.user or {}
  local source_text = read_text(source_path)
  local text, analysis = M.render_preview(user, source_path, source_text)

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].filetype = "lua"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(text, "\n", { plain = true }))
  vim.bo[buf].modifiable = false
  pcall(vim.api.nvim_buf_set_name, buf, "CodeArtMigrateV3")

  vim.cmd("vnew")
  vim.api.nvim_win_set_buf(0, buf)

  local msg = analysis.already_v3 and "Already using schema_version = 3; showing normalized preview (no files written)."
    or "Opened schema v3 migration preview in a scratch buffer (no files written)."
  vim.notify(msg, vim.log.levels.INFO, { title = "CodeArt" })
  return buf
end

return M
