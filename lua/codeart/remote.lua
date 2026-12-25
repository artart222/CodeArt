-- Remote-editing recipe (docs/remote.md): when CODEART_REMOTE is set, this
-- Neovim 0.13+ also adds built-in :connect ssh://, :connect menu discovery
-- via serverlist(), and :detach! (detachable sessions).
-- Neovim is the server behind SSH. It quits once the last UI disconnects
-- (:detach, closing the terminal, or a dropped client). The recipe also
-- starts the server as the command of an SSH session with a tty (`ssh -t`,
-- no nohup), so a dropped SSH session hangs up the pty and stops it too.
local M = {}

function M.active()
  local v = vim.env.CODEART_REMOTE
  return v ~= nil and v ~= "" and v ~= "0"
end

function M.setup()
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
