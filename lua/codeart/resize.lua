-- Edge-aware split resizing (replaces artart222/vim-resize).
--
-- Growing "towards" a neighbor moves the shared border. On the rightmost
-- (or bottom) window the same key grows the window the other way, matching
-- the old plugin. A single window is left unchanged horizontally.

local M = {}

local DEFAULTS = {
  -- "ctrl_arrows" (<C-Left/Right/Up/Down>) or "shift_hjkl" (the old maps).
  keys = "ctrl_arrows",
  step_h = 3,
  step_v = 1,
}

local config = vim.deepcopy(DEFAULTS)
local mapped = {} ---@type { mode: string, lhs: string }[]

local function current()
  return vim.fn.winnr()
end

local function is_leftmost()
  return vim.fn.winnr("h") == current()
end

local function is_rightmost()
  return vim.fn.winnr("l") == current()
end

local function is_topmost()
  return vim.fn.winnr("k") == current()
end

local function is_bottommost()
  return vim.fn.winnr("j") == current()
end

local function wincmd(count, key)
  count = math.max(1, tonumber(count) or 1)
  vim.cmd(count .. "wincmd " .. key)
end

function M.left(n)
  n = n or config.step_h
  if is_rightmost() then
    if not is_leftmost() then
      wincmd(n, ">")
    end
  else
    wincmd(n, "<")
  end
end

function M.right(n)
  n = n or config.step_h
  if is_rightmost() then
    if not is_leftmost() then
      wincmd(n, "<")
    end
  else
    wincmd(n, ">")
  end
end

function M.up(n)
  n = n or config.step_v
  if is_bottommost() then
    if is_topmost() then
      wincmd(n, "-")
    else
      wincmd(n, "+")
    end
  else
    wincmd(n, "-")
  end
end

function M.down(n)
  n = n or config.step_v
  if is_bottommost() then
    if is_topmost() then
      wincmd(n, "+")
    else
      wincmd(n, "-")
    end
  else
    wincmd(n, "+")
  end
end

function M.define_shims()
  if vim.g.loaded_codeart_resize_shims then
    return
  end
  vim.g.loaded_codeart_resize_shims = 1
  -- Keep :call ResizeLeft(3) (and friends) working for user configs and neo-tree.
  vim.cmd([[
    function! ResizeLeft(n) abort
      call luaeval('require("codeart.resize").left(_A)', a:n)
    endfunction
    function! ResizeRight(n) abort
      call luaeval('require("codeart.resize").right(_A)', a:n)
    endfunction
    function! ResizeUp(n) abort
      call luaeval('require("codeart.resize").up(_A)', a:n)
    endfunction
    function! ResizeDown(n) abort
      call luaeval('require("codeart.resize").down(_A)', a:n)
    endfunction
  ]])
end

local function clear_maps()
  for _, item in ipairs(mapped) do
    pcall(vim.keymap.del, item.mode, item.lhs)
  end
  mapped = {}
end

local function map(mode, lhs, fn)
  vim.keymap.set(mode, lhs, fn, { silent = true, noremap = true, desc = "Resize split" })
  mapped[#mapped + 1] = { mode = mode, lhs = lhs }
end

local KEYSETS = {
  ctrl_arrows = {
    left = "<C-Left>",
    right = "<C-Right>",
    up = "<C-Up>",
    down = "<C-Down>",
  },
  shift_hjkl = {
    left = "<S-h>",
    right = "<S-l>",
    up = "<S-k>",
    down = "<S-j>",
  },
}

function M.apply_maps()
  clear_maps()
  local keys = KEYSETS[config.keys] or KEYSETS.ctrl_arrows
  local step_h = config.step_h or 3
  local step_v = config.step_v or 1

  map("n", keys.left, function()
    M.left(step_h)
  end)
  map("n", keys.right, function()
    M.right(step_h)
  end)
  map("n", keys.up, function()
    M.up(step_v)
  end)
  map("n", keys.down, function()
    M.down(step_v)
  end)

  -- Terminal: leave insert, then resize (same as the old maps).
  local function tmap(lhs, fn)
    vim.keymap.set("t", lhs, function()
      vim.cmd("stopinsert")
      fn()
    end, { silent = true, noremap = true, desc = "Resize split" })
    mapped[#mapped + 1] = { mode = "t", lhs = lhs }
  end
  tmap(keys.left, function()
    M.left(step_h)
  end)
  tmap(keys.right, function()
    M.right(step_h)
  end)
  tmap(keys.up, function()
    M.up(step_v)
  end)
  tmap(keys.down, function()
    M.down(step_v)
  end)
end

---@param opts table|nil
---@param maps boolean|nil  when false, only config + shims (no keymaps)
function M.setup(opts, maps)
  if type(opts) == "table" then
    if type(opts.keys) == "string" and KEYSETS[opts.keys] then
      config.keys = opts.keys
    end
    if type(opts.step_h) == "number" then
      config.step_h = opts.step_h
    end
    if type(opts.step_v) == "number" then
      config.step_v = opts.step_v
    end
  end
  M.define_shims()
  if maps ~= false then
    M.apply_maps()
  end
end

M.config = config
M.defaults = DEFAULTS

-- Shims are available as soon as the module is required.
M.define_shims()

return M
