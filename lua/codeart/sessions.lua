-- Sessions with resession.nvim (config.sessions.enabled = true).
--
-- When you quit, the open files, windows and tabs are saved under the
-- working directory's name (resession's "dirsession" folder in
-- stdpath("data")), but only when a file is open. Nothing is loaded on its
-- own; :CodeArtSession load or <leader>sl brings the session for the current
-- directory back.

local M = {}

M.dir = "dirsession"
M.order = { "load", "save", "pick", "delete" }

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "CodeArt" })
end

function M.enabled()
  local s = require("codeart.settings").config.sessions
  return type(s) == "table" and s.enabled == true
end

---True when a listed buffer shows a real file (worth saving).
function M.has_files()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if
      vim.bo[buf].buflisted
      and vim.bo[buf].buftype == ""
      and vim.api.nvim_buf_get_name(buf) ~= ""
      and vim.fn.filereadable(vim.api.nvim_buf_get_name(buf)) == 1
    then
      return true
    end
  end
  return false
end

-- The session is named after the working directory. resession turns "\\"
-- and ":" into "_" but not "/", and getcwd() follows 'shellslash' on Windows
-- (on by default in Neovim 0.13 when 'shell' is PowerShell or a Unix shell),
-- so use "\\" there: one flat file per folder, the same name as before.
local function name()
  local cwd = vim.fn.getcwd()
  if vim.fn.has("win32") == 1 then
    cwd = cwd:gsub("/", "\\")
  end
  return cwd
end

---True when the current directory has a saved session.
function M.exists()
  local file = require("resession.util").get_session_file(name(), M.dir)
  return vim.uv.fs_stat(file) ~= nil
end

M.actions = {
  save = function()
    require("resession").save(name(), { dir = M.dir, notify = false })
    notify("Session saved for " .. vim.fn.fnamemodify(name(), ":~"))
  end,
  load = function()
    if not M.exists() then
      notify("No session for " .. vim.fn.fnamemodify(name(), ":~") .. " yet.", vim.log.levels.WARN)
      return
    end
    require("resession").load(name(), { dir = M.dir })
  end,
  pick = function()
    -- resession asks which session with vim.ui.select.
    require("resession").load(nil, { dir = M.dir })
  end,
  delete = function()
    if not M.exists() then
      notify("No session for " .. vim.fn.fnamemodify(name(), ":~") .. ".", vim.log.levels.WARN)
      return
    end
    require("resession").delete(name(), { dir = M.dir, notify = false })
    notify("Session deleted for " .. vim.fn.fnamemodify(name(), ":~"))
  end,
}

M.maps = {
  { "<leader>sl", "load", "Load the session for this folder" },
  { "<leader>ss", "save", "Save the session for this folder" },
  { "<leader>sp", "pick", "Pick a session to load" },
  { "<leader>sd", "delete", "Delete the session for this folder" },
}

function M.run(action)
  action = vim.trim(action or "")
  if action == "" then
    action = "load"
  end
  local fn = M.actions[action]
  if not fn then
    notify(
      string.format("Unknown :CodeArtSession action %q. Use one of: %s.", action, table.concat(M.order, ", ")),
      vim.log.levels.WARN
    )
    return
  end
  fn()
end

---lazy.nvim key specs for resession.nvim.
function M.keys()
  return vim.tbl_map(function(m)
    return {
      m[1],
      function()
        M.run(m[2])
      end,
      desc = m[3],
    }
  end, M.maps)
end

---:CodeArtSession and the save-on-quit autocmd (from the resession spec's
---init, so resession itself loads only when used).
function M.setup()
  vim.api.nvim_create_user_command("CodeArtSession", function(opts)
    M.run(opts.args)
  end, {
    nargs = "?",
    complete = function(lead)
      return vim.tbl_filter(function(a)
        return a:find(lead, 1, true) == 1
      end, M.order)
    end,
    desc = "Sessions: " .. table.concat(M.order, ", "),
  })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = vim.api.nvim_create_augroup("CodeArtSessions", { clear = true }),
    callback = function()
      if M.has_files() then
        pcall(function()
          require("resession").save(name(), { dir = M.dir, notify = false })
        end)
      end
    end,
  })
end

return M
