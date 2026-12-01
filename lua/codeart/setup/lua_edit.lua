-- Change values in a Lua settings file in place, keeping everything else
-- (comments, order, functions, your own keys) as it is. Used by :CodeArtSetup.
--
-- The file is parsed with Neovim's bundled Lua treesitter parser. Supported
-- shapes (both used by CodeArt's docs and user_settings.example.lua):
--
--   return { languages = { ... }, config = { picker = "snacks" } }
--
--   local M = {}            -- or local M = { ... }
--   M.config = { ... }
--   return M
--
-- A value is replaced where it is written; a missing key is added to the
-- table it belongs to (or as `M.key = ...` before `return M`). When a path
-- goes through something that is not a table constructor (a function call, a
-- variable), M.set() fails and the caller falls back to a managed block
-- (M.apply_block), which overrides those keys at load time.

local M = {}

M.BLOCK_START = "-- >>> CodeArtSetup: written by :CodeArtSetup. These values override the rest of this file. >>>"
M.BLOCK_END = "-- <<< CodeArtSetup <<<"
M.BLOCK_VAR = "codeart_setup"

------------------------------------------------------------------------------
-- Serializing values
------------------------------------------------------------------------------

local function is_identifier(k)
  return type(k) == "string" and k:match("^[%a_][%w_]*$") ~= nil
end

local function sorted_keys(t)
  local keys = vim.tbl_keys(t)
  table.sort(keys, function(a, b)
    return tostring(a) < tostring(b)
  end)
  return keys
end

---Lua source for a value (strings, numbers, booleans, lists and tables).
---@param value any
---@param indent? string indentation of the line the value starts on
---@return string
function M.serialize(value, indent)
  indent = indent or ""
  local t = type(value)
  if t == "string" then
    return string.format("%q", value)
  elseif t == "number" or t == "boolean" or t == "nil" then
    return tostring(value)
  elseif t ~= "table" then
    error("cannot write a " .. t .. " to a settings file")
  end
  if next(value) == nil then
    return "{}"
  end
  if vim.islist(value) then
    local parts = {}
    for _, v in ipairs(value) do
      parts[#parts + 1] = M.serialize(v, indent)
    end
    local one_line = "{ " .. table.concat(parts, ", ") .. " }"
    if #one_line + #indent <= 100 then
      return one_line
    end
    return "{\n" .. indent .. "  " .. table.concat(parts, ",\n" .. indent .. "  ") .. ",\n" .. indent .. "}"
  end
  local lines = {}
  for _, k in ipairs(sorted_keys(value)) do
    local key = is_identifier(k) and k or ("[" .. M.serialize(k) .. "]")
    lines[#lines + 1] = indent .. "  " .. key .. " = " .. M.serialize(value[k], indent .. "  ") .. ","
  end
  return "{\n" .. table.concat(lines, "\n") .. "\n" .. indent .. "}"
end

------------------------------------------------------------------------------
-- Treesitter helpers
------------------------------------------------------------------------------

local function parse(src)
  local ok, parser = pcall(vim.treesitter.get_string_parser, src, "lua")
  if not ok then
    return nil, "the Lua treesitter parser is not available"
  end
  local tree = parser:parse()[1]
  local root = tree:root()
  if root:has_error() then
    return nil, "the file has a syntax error"
  end
  return root
end

local function text(node, src)
  return vim.treesitter.get_node_text(node, src)
end

local function start_byte(node)
  return select(3, node:start())
end

local function end_byte(node)
  return select(3, node:end_())
end

---Key name of a table field (`key = v` or `["key"] = v`), or nil.
local function field_key(field, src)
  local name = field:field("name")[1]
  if not name then
    return nil
  end
  if name:type() == "identifier" then
    return text(name, src)
  elseif name:type() == "string" then
    local content = name:field("content")[1]
    return content and text(content, src) or ""
  end
  return nil
end

---Last field named `key` in a table_constructor, and its value node.
local function find_field(tbl, key, src)
  local found_field, found_value
  for child in tbl:iter_children() do
    if child:type() == "field" and field_key(child, src) == key then
      found_field, found_value = child, child:field("value")[1]
    end
  end
  return found_field, found_value
end

---The top-level `return` statement and its first expression.
local function find_return(root)
  local ret
  for child in root:iter_children() do
    if child:type() == "return_statement" then
      ret = child
    end
  end
  if not ret then
    return nil
  end
  for child in ret:iter_children() do
    if child:type() == "expression_list" then
      return ret, child:named_child(0)
    end
  end
  return ret, nil
end

---How the settings table is built. Returns
---  { kind = "table", node = table_constructor }
---  { kind = "var", name = "M", base = table_constructor?, assigns = { key = value node }, ret = return_statement }
---or nil and a reason.
local function resolve_root(root, src)
  local ret, expr = find_return(root)
  if not ret or not expr then
    return nil, "the file does not end with `return { ... }` or `return M`"
  end
  if expr:type() == "table_constructor" then
    return { kind = "table", node = expr, ret = ret }
  end
  if expr:type() ~= "identifier" then
    return nil, "the file returns `" .. text(expr, src) .. "`, not a table"
  end
  local name = text(expr, src)
  local info = { kind = "var", name = name, assigns = {}, ret = ret }
  for stmt in root:iter_children() do
    local assign = stmt
    local is_local = stmt:type() == "variable_declaration"
    if is_local then
      assign = stmt:named_child(0)
    end
    if assign and assign:type() == "assignment_statement" then
      local vars = assign:named_child(0)
      local values = assign:named_child(1)
      local target = vars and vars:named_child(0)
      local value = values and values:named_child(0)
      if target and value then
        if target:type() == "identifier" and text(target, src) == name then
          if value:type() ~= "table_constructor" then
            return nil, "`" .. name .. "` is not built from a table"
          end
          info.base, info.assigns = value, {}
        elseif
          target:type() == "dot_index_expression"
          and target:field("table")[1]
          and text(target:field("table")[1], src) == name
        then
          local key = target:field("field")[1]
          if key then
            info.assigns[text(key, src)] = value
          end
        end
      end
    end
  end
  if not info.base and vim.tbl_isempty(info.assigns) then
    return nil, "could not find where `" .. name .. "` is built"
  end
  return info
end

---Indentation (leading whitespace) of the line `byte` is on.
local function line_indent(src, byte)
  local line_start = byte
  while line_start > 0 and src:sub(line_start, line_start) ~= "\n" do
    line_start = line_start - 1
  end
  return src:sub(line_start + 1):match("^[ \t]*")
end

local function splice(src, from, to, replacement)
  return src:sub(1, from) .. replacement .. src:sub(to + 1)
end

---Insert `key = value` into a table_constructor.
local function insert_field(src, tbl, key, value)
  local open_row = select(1, tbl:start())
  local close_row = select(1, tbl:end_())
  local close = end_byte(tbl) - 1 -- byte offset (0-based) of "}"
  local last
  for child in tbl:iter_children() do
    if child:type() == "field" then
      last = child
    end
  end
  local key_src = is_identifier(key) and key or ("[" .. M.serialize(key) .. "]")
  if open_row == close_row then
    -- One line: { } or { a = 1 }
    local inner = vim.trim(src:sub(start_byte(tbl) + 2, close))
    local indent = line_indent(src, start_byte(tbl))
    local entry = key_src .. " = " .. M.serialize(value, indent)
    if inner == "" then
      return splice(src, start_byte(tbl), end_byte(tbl), "{ " .. entry .. " }")
    end
    local sep = inner:sub(-1) == "," and " " or ", "
    return splice(src, start_byte(tbl), end_byte(tbl), "{ " .. inner .. sep .. entry .. " }")
  end
  local closing_indent = line_indent(src, close)
  local indent = last and line_indent(src, start_byte(last)) or (closing_indent .. "  ")
  local entry = indent .. key_src .. " = " .. M.serialize(value, indent) .. ","
  if last then
    -- After the last field (and its comma, if any).
    local after = end_byte(last)
    local has_comma = src:sub(after + 1):match("^%s*[,;]") ~= nil
    local insert_at = after
    local prefix = has_comma and "" or ","
    if has_comma then
      insert_at = after + #src:sub(after + 1):match("^%s*[,;]")
    end
    -- Keep a trailing comment on that line in place.
    local rest = src:sub(insert_at + 1):match("^[^\n]*")
    if rest:match("^%s*%-%-") then
      insert_at = insert_at + #rest
    end
    return splice(src, insert_at, insert_at, prefix .. "\n" .. entry)
  end
  -- Empty multi-line table: before the closing brace's line.
  local line_start = close - #closing_indent
  return splice(src, line_start, line_start, entry .. "\n")
end

---Set `path` (e.g. { "config", "picker" }) to `value` in `src`.
---@param src string
---@param path string[]
---@param value any
---@return string? new_src, string? error
function M.set(src, path, value)
  local root, err = parse(src)
  if not root then
    return nil, err
  end
  local info
  info, err = resolve_root(root, src)
  if not info then
    return nil, err
  end

  local function nest(rest)
    local v = value
    for i = #rest, 1, -1 do
      v = { [rest[i]] = v }
    end
    return v
  end

  local tbl = info.node
  local start = 1
  if info.kind == "var" then
    local first = path[1]
    local assigned = info.assigns[first]
    if assigned then
      if #path == 1 then
        local indent = line_indent(src, start_byte(assigned))
        return splice(src, start_byte(assigned), end_byte(assigned), M.serialize(value, indent))
      end
      if assigned:type() ~= "table_constructor" then
        return nil, string.format("`%s.%s` is not a plain table", info.name, first)
      end
      tbl, start = assigned, 2
    elseif info.base and find_field(info.base, first, src) then
      tbl = info.base
    else
      -- New `M.key = value` right before `return M`.
      local at = start_byte(info.ret)
      local indent = line_indent(src, at)
      local entry = info.name
        .. "."
        .. first
        .. " = "
        .. M.serialize(#path == 1 and value or nest({ unpack(path, 2) }), indent)
      return splice(src, at, at, entry .. "\n\n" .. indent)
    end
  end

  for i = start, #path do
    local key = path[i]
    local _, val = find_field(tbl, key, src)
    if not val then
      return insert_field(src, tbl, key, i == #path and value or nest({ unpack(path, i + 1) }))
    end
    if i == #path then
      local indent = line_indent(src, start_byte(val))
      return splice(src, start_byte(val), end_byte(val), M.serialize(value, indent))
    end
    if val:type() ~= "table_constructor" then
      return nil, string.format("`%s` is not a plain table", table.concat(path, ".", 1, i))
    end
    tbl = val
  end
  return src
end

------------------------------------------------------------------------------
-- Managed block fallback
------------------------------------------------------------------------------

---Remove an existing CodeArtSetup block; returns the source and its values.
local function strip_block(src)
  local s = src:find(M.BLOCK_START, 1, true)
  if not s then
    return src, nil
  end
  local e = src:find(M.BLOCK_END, s, true)
  if not e then
    return src, nil
  end
  local block = src:sub(s, e + #M.BLOCK_END)
  local body = block:match("local " .. M.BLOCK_VAR .. " = (.*)\n" .. vim.pesc(M.BLOCK_END))
  local values
  if body then
    local chunk = loadstring("return " .. body)
    local ok, v = pcall(chunk or function() end)
    values = ok and type(v) == "table" and v or nil
  end
  local after = e + #M.BLOCK_END
  if src:sub(after, after) == "\n" then
    after = after + 1
  end
  return src:sub(1, s - 1) .. src:sub(after), values
end

---Write `values` (a nested table of settings) as a managed block at the top
---of `src` and make the file's `return` merge it in, so the block wins.
---@param src string
---@param values table
---@return string? new_src, string? error
function M.apply_block(src, values)
  local rest, old = strip_block(src)
  values = vim.tbl_deep_extend("force", old or {}, values)
  local block = M.BLOCK_START
    .. "\nlocal "
    .. M.BLOCK_VAR
    .. " = "
    .. M.serialize(values)
    .. "\n"
    .. M.BLOCK_END
    .. "\n"
  local merge = 'require("codeart.setup").merge'
  if rest:find(merge, 1, true) then
    return block .. rest
  end
  local root, err = parse(rest)
  if not root then
    return nil, err
  end
  local ret, expr = find_return(root)
  if not ret then
    return block .. rest .. "\nreturn " .. M.BLOCK_VAR .. "\n"
  end
  if not expr then
    return nil, "the file has an empty `return`"
  end
  local new =
    splice(rest, start_byte(expr), end_byte(expr), merge .. "(" .. text(expr, rest) .. ", " .. M.BLOCK_VAR .. ")")
  return block .. new
end

---Values of a CodeArtSetup block in `src`, or nil.
function M.read_block(src)
  return select(2, strip_block(src))
end

return M
