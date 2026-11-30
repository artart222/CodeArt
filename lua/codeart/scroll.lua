-- Cursor-hide wrapper for snacks.nvim scroll animations.
--
-- snacks.scroll has no hide_cursor option or User events. We hook
-- Snacks.animate.add for ids that start with "scroll" (scroll_<win> and
-- scroll_repeat_<win>), hide the cursor like neoscroll did, and restore it
-- when the animation finishes, is replaced, or is stopped.

local M = {}

local HL = "CodeArtHiddenCursor"
local HIDDEN = "a:" .. HL

local saved_guicursor ---@type string|nil
local hide_count = 0
local hooked = false

local function can_hide()
  return vim.o.termguicolors and vim.o.guicursor ~= ""
end

local function define_hl()
  vim.api.nvim_set_hl(0, HL, { reverse = true, blend = 100 })
end

local function hide()
  if not can_hide() then
    return
  end
  hide_count = hide_count + 1
  if hide_count == 1 then
    if vim.o.guicursor ~= HIDDEN then
      saved_guicursor = vim.o.guicursor
      vim.o.guicursor = HIDDEN
    end
  end
end

local function unhide()
  if hide_count == 0 then
    return
  end
  hide_count = hide_count - 1
  if hide_count == 0 then
    if saved_guicursor and vim.o.guicursor == HIDDEN then
      vim.o.guicursor = saved_guicursor
    end
    saved_guicursor = nil
  end
end

local function unhide_all()
  if hide_count == 0 and vim.o.guicursor ~= HIDDEN then
    return
  end
  hide_count = 0
  if saved_guicursor and (vim.o.guicursor == HIDDEN or vim.o.guicursor == "") then
    vim.o.guicursor = saved_guicursor
  elseif vim.o.guicursor == HIDDEN then
    -- Last-resort restore if we lost the saved value.
    vim.o.guicursor = "n-v-c-sm:block,i-ci-ve:ver25,r-cr-o:hor20"
  end
  saved_guicursor = nil
end

local function hook_animate()
  if hooked then
    return
  end
  hooked = true
  local animate = Snacks.animate
  local orig_add = animate.add
  animate.add = function(from, to, cb, opts)
    local id = opts and opts.id
    local is_scroll = type(id) == "string" and id:find("^scroll") ~= nil
    if not is_scroll then
      return orig_add(from, to, cb, opts)
    end

    hide()
    local finished = false
    local function finish()
      if finished then
        return
      end
      finished = true
      unhide()
    end

    local anim = orig_add(from, to, function(value, ctx)
      cb(value, ctx)
      if ctx.done then
        finish()
      end
    end, opts)

    if anim and anim.stop then
      local orig_stop = anim.stop
      function anim:stop(...)
        orig_stop(self, ...)
        finish()
      end
    end

    return anim
  end
end

---@param scroll_opts table snacks.scroll config (after CodeArt defaults + user merge)
function M.setup(scroll_opts)
  local hide_cursor = true
  if type(scroll_opts) == "table" and scroll_opts.hide_cursor == false then
    hide_cursor = false
  end
  if not hide_cursor then
    return
  end

  define_hl()
  hook_animate()

  local group = vim.api.nvim_create_augroup("CodeArtScrollCursor", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = define_hl,
  })
  -- guicursor is global, so always restore when leaving a window or Neovim.
  vim.api.nvim_create_autocmd({ "WinLeave", "VimLeave" }, {
    group = group,
    callback = unhide_all,
  })
end

return M
