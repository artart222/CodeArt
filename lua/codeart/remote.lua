-- Remote-editing recipe (docs/remote.md): when CODEART_REMOTE is set, this
-- Neovim 0.13+ also adds built-in :connect ssh://, :connect menu discovery
-- via serverlist(), and :detach! (detachable sessions).
-- Neovim is the server behind SSH. It quits once the last UI disconnects
-- (:detach, closing the terminal, or a dropped client). The recipe also
-- starts the server as the command of an SSH session with a tty (`ssh -t`,
-- no nohup), so a dropped SSH session hangs up the pty and stops it too.
local M = {}

-- Low-latency defaults for remote sessions (docs/remote.md, "Slow links").
-- editor.remote_tuning in user/settings.lua: false turns them all off; a
-- table can turn off or change single parts.
M.tuning_defaults = {
  enabled = true,
  ttimeoutlen = 10, -- Esc arrives at once; 'timeoutlen' (which-key) is left alone
  smooth_scroll = false, -- snacks.nvim smooth scrolling and its animations
  better_escape = false, -- the jk / jj insert-mode chord, which waits for the next key
}

function M.active()
  local v = vim.env.CODEART_REMOTE
  return v ~= nil and v ~= "" and v ~= "0"
end

local function set(v)
  return v ~= nil and v ~= ""
end

---True in an SSH session (SSH_TTY / SSH_CONNECTION) or when the remote
---recipe set CODEART_REMOTE. Only used for latency tuning; the UILeave
---behavior below still depends on CODEART_REMOTE alone.
function M.detected()
  return M.active() or set(vim.env.SSH_TTY) or set(vim.env.SSH_CONNECTION)
end

---The tuning in effect for this session, or nil when this is not a remote
---session or the user turned tuning off.
---@return { ttimeoutlen: integer|false, smooth_scroll: boolean, better_escape: boolean }?
function M.tuning()
  if not M.detected() then
    return nil
  end
  local v3 = require("codeart.user_config").v3_values
  local user = type(v3) == "table" and type(v3.editor) == "table" and v3.editor.remote_tuning
  if user == false then
    return nil
  end
  local t = vim.deepcopy(M.tuning_defaults)
  if type(user) == "table" then
    if user.enabled == false then
      return nil
    end
    if user.ttimeoutlen == false or (type(user.ttimeoutlen) == "number" and user.ttimeoutlen >= 0) then
      t.ttimeoutlen = user.ttimeoutlen
    end
    if type(user.smooth_scroll) == "boolean" then
      t.smooth_scroll = user.smooth_scroll
    end
    if type(user.better_escape) == "boolean" then
      t.better_escape = user.better_escape
    end
  end
  return t
end

---Smooth scrolling is turned off by remote tuning in this session.
function M.smooth_scroll_off()
  local t = M.tuning()
  return t ~= nil and t.smooth_scroll == false
end

---better-escape.nvim is skipped by remote tuning in this session.
function M.better_escape_off()
  local t = M.tuning()
  return t ~= nil and t.better_escape == false
end

---Apply the option part of the tuning. Does nothing outside remote sessions.
function M.apply_tuning()
  local t = M.tuning()
  if not t then
    return
  end
  if type(t.ttimeoutlen) == "number" then
    vim.o.ttimeoutlen = t.ttimeoutlen
  end
  if t.smooth_scroll == false then
    -- snacks.nvim animations (smooth scrolling) off for this session.
    vim.g.snacks_animate = false
  end
end

function M.setup()
  M.apply_tuning()
  if not M.active() then
    return
  end
  vim.api.nvim_create_autocmd("UILeave", {
    group = vim.api.nvim_create_augroup("codeart_remote", { clear = true }),
    callback = function()
      -- Run here, not in vim.schedule: a dropped client can leave a
      -- hit-enter prompt that blocks scheduled work. nvim_list_uis()
      -- typically already omits the leaving UI.
      if #vim.api.nvim_list_uis() == 0 then
        pcall(vim.cmd, "silent! wall")
        vim.cmd("qa!")
      end
    end,
  })
end

return M
