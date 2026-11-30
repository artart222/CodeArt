-- CodeArt comment keymaps on top of Neovim's built-in commenting (gc/gcc):
-- gco/gcO/gcA add a comment below/above/at the end of the line, <leader>/
-- toggles comments, and gb/gbc toggle block comments (codeart.block_comment).
local M = {}

local block = require("codeart.block_comment")

---Keys that insert a comment using the commentstring at the cursor line.
---`cmd` is "o", "O" or "A". Returned as an expr mapping, so `.` repeats it.
local function insert_comment(cmd)
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local line = vim.api.nvim_get_current_line()
  local l, r = block.split(block.commentstring(row, #line:match("^%s*")))
  if not l then
    return ""
  end
  local keys = cmd .. ((cmd == "A" and line:match("%S")) and " " or "") .. l .. " "
  if r ~= "" then
    keys = keys .. " " .. r .. string.rep("<C-g>U<Left>", vim.fn.strchars(r) + 1)
  end
  -- Escape "<" in markers such as "<!--" so they are not read as key codes.
  return (keys:gsub("<(%W)", "<lt>%1"))
end

function M.setup()
  local map = vim.keymap.set
  for cmd, desc in pairs({ o = "below", O = "above", A = "at end of line" }) do
    map("n", "gc" .. cmd, function()
      return insert_comment(cmd)
    end, { expr = true, desc = "Add comment " .. desc })
  end
  map("n", "<leader>/", "gcc", { remap = true, desc = "Comment line" })
  map("x", "<leader>/", "gc", { remap = true, desc = "Comment selection" })
  map({ "n", "x" }, "gb", block.operator, { expr = true, desc = "Block comment" })
  map("n", "gbc", function()
    return block.operator() .. "_"
  end, { expr = true, desc = "Block comment line" })
end

return M
