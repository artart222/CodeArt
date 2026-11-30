-- Maps settings of plugins that CodeArt replaced onto their successors, with a
-- one-time notice when the user explicitly relied on the removed plugin.
local M = {}

function M.notify_once(key, msg)
  local dir = vim.fs.joinpath(vim.fn.stdpath("state"), "codeart", "notices")
  local marker = vim.fs.joinpath(dir, key)
  if vim.uv.fs_stat(marker) then
    return
  end
  vim.fn.mkdir(dir, "p")
  local fd = io.open(marker, "w")
  if fd then
    fd:write(os.date("%Y-%m-%d %H:%M:%S") .. "\n")
    fd:close()
  end
  vim.schedule(function()
    vim.notify(msg, vim.log.levels.WARN, { title = "CodeArt" })
  end)
end

---@param values table merged settings (modified in place)
---@param user table the user's own settings file, before merging
function M.apply(values, user)
  local disable = values.disable_plugins
  local user_disable = type(user.disable_plugins) == "table" and user.disable_plugins or {}
  local user_config = type(user.config) == "table" and user.config or {}

  -- 2.3: Comment.nvim + nvim-ts-context-commentstring -> built-in gc/gcc + ts-comments.nvim.
  if user_disable.comment == true or user_config.comment ~= nil then
    if user_disable.comment == true and user_disable.ts_comments == nil then
      disable.ts_comments = true
    end
    M.notify_once(
      "comment-nvim-removed",
      "CodeArt 2.3 replaced Comment.nvim with Neovim's built-in commenting (gc/gcc).\n"
        .. "`disable_plugins.comment = true` now turns off CodeArt's comment keymaps "
        .. "(gco, gcO, gcA, gb, gbc, <leader>/) and ts-comments.nvim; built-in gc/gcc stay.\n"
        .. "`config.comment` (Comment.nvim options) is no longer used."
    )
  end
  if user_disable.ts_context_commentstring == true or user_config.ts_context_commentstring ~= nil then
    if user_disable.ts_context_commentstring == true and user_disable.ts_comments == nil then
      disable.ts_comments = true
    end
    M.notify_once(
      "ts-context-commentstring-removed",
      "CodeArt 2.3 replaced nvim-ts-context-commentstring with ts-comments.nvim.\n"
        .. "Use `disable_plugins.ts_comments` and `config.ts_comments` instead of the "
        .. "`ts_context_commentstring` settings."
    )
  end
  disable.ts_context_commentstring = nil

  -- 2.3: shaunsingh/nord.nvim -> AlexvZyl/nordic.nvim (colors/nord.lua maps the
  -- `nord` colorscheme name). The old flag carries over unless nordic is set.
  if user_disable.nord ~= nil and user_disable.nordic == nil then
    disable.nordic = user_disable.nord
  end
  if user_disable.nord == true then
    M.notify_once(
      "nord-flag-renamed",
      "CodeArt 2.3 replaced nord.nvim with nordic.nvim.\n"
        .. "`disable_plugins.nord` is now `disable_plugins.nordic`; your setting was applied to nordic."
    )
  end
  disable.nord = nil

  -- 2.3: true-zen.nvim -> snacks.nvim (zen + zoom). The old flag carries over
  -- unless snacks is set. config.true_zen is no longer used.
  if user_disable.truezen ~= nil and user_disable.snacks == nil then
    disable.snacks = user_disable.truezen
  end
  if user_disable.truezen == true then
    M.notify_once(
      "truezen-flag-renamed",
      "CodeArt 2.3 replaced true-zen.nvim with snacks.nvim (zen/zoom).\n"
        .. "`disable_plugins.truezen` is now `disable_plugins.snacks`; your setting was applied to snacks."
    )
  end
  if user_config.true_zen ~= nil then
    M.notify_once(
      "truezen-config-removed",
      "CodeArt 2.3 replaced true-zen.nvim with snacks.nvim.\n"
        .. "`config.true_zen` is no longer used. Use `config.snacks` for snacks.nvim options."
    )
  end
  disable.truezen = nil

  -- 2.3: neoscroll.nvim -> snacks.nvim scroll (off by default, same as before).
  -- The old flag carries over unless smooth_scroll is set. The legacy default
  -- is neoscroll = true (disabled); only notify when the user opted in.
  if user_disable.neoscroll ~= nil and user_disable.smooth_scroll == nil then
    disable.smooth_scroll = user_disable.neoscroll
  end
  if user_disable.neoscroll == false then
    M.notify_once(
      "neoscroll-flag-renamed",
      "CodeArt 2.3 replaced neoscroll.nvim with the scroll module of snacks.nvim.\n"
        .. "`disable_plugins.neoscroll` is now `disable_plugins.smooth_scroll`; "
        .. "your setting was applied (smooth scrolling stays on)."
    )
  end
  if user_config.neoscroll ~= nil then
    M.notify_once(
      "neoscroll-config-removed",
      "CodeArt 2.3 replaced neoscroll.nvim with snacks.nvim scroll.\n"
        .. "`config.neoscroll` is no longer used. Use `config.snacks.scroll` for "
        .. "scroll options (including `hide_cursor`)."
    )
  end
  disable.neoscroll = nil

  -- 2.3: lsp_signature.nvim -> blink.cmp signature + built-in parameter hint.
  -- The default was on (lsp_signature = false). Only notify when the user
  -- turned the plugin off, or when they set config.lsp_signature.
  if user_disable.lsp_signature ~= nil and user_disable.signature_hint == nil then
    disable.signature_hint = user_disable.lsp_signature
  end
  if user_disable.lsp_signature == true then
    -- They opted out of the signature UI: also turn off blink's float unless
    -- they already set config.blink.signature.enabled.
    local user_blink = type(user_config.blink) == "table" and user_config.blink or {}
    local user_sig = type(user_blink.signature) == "table" and user_blink.signature or {}
    if user_sig.enabled == nil then
      values.config.blink = values.config.blink or {}
      values.config.blink.signature = values.config.blink.signature or {}
      values.config.blink.signature.enabled = false
    end
    M.notify_once(
      "lsp-signature-flag-renamed",
      "CodeArt 2.3 replaced lsp_signature.nvim with blink.cmp signature help\n"
        .. "and a built-in end-of-line parameter hint.\n"
        .. "`disable_plugins.lsp_signature` is now `disable_plugins.signature_hint` "
        .. "(blink signature is also off); your setting was applied."
    )
  end
  if user_config.lsp_signature ~= nil then
    M.notify_once(
      "lsp-signature-config-removed",
      "CodeArt 2.3 replaced lsp_signature.nvim with blink.cmp signature help\n"
        .. "and a built-in parameter hint.\n"
        .. "`config.lsp_signature` is no longer used. Use `config.blink.signature` "
        .. "for the floating signature window and `config.signature_hint` for the "
        .. "end-of-line hint."
    )
  end
  disable.lsp_signature = nil

  -- 2.3: artart222/vim-resize -> built-in edge-aware resize maps.
  -- The default was on (vim_resize = false). Only notify when the user
  -- turned the plugin off.
  if user_disable.vim_resize ~= nil and user_disable.resize == nil then
    disable.resize = user_disable.vim_resize
  end
  if user_disable.vim_resize == true then
    M.notify_once(
      "vim-resize-flag-renamed",
      "CodeArt 2.3 replaced vim-resize with a built-in resize module.\n"
        .. "`disable_plugins.vim_resize` is now `disable_plugins.resize`; "
        .. "your setting was applied (resize maps stay off). "
        .. "The default keys are now <C-Left/Right/Up/Down>; set "
        .. '`config.resize.keys = "shift_hjkl"` for the old Shift+h/j/k/l maps.'
    )
  end
  disable.vim_resize = nil
end

return M
