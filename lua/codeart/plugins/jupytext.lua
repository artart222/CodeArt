local jupytext = require("codeart.utils").safe_require("jupytext")
if not jupytext then
  return
end

-- Opens .ipynb files as text with the jupytext command. When that cannot be
-- done (no jupytext command, or it fails on the file) jupytext.nvim leaves an
-- empty buffer, and a :w would then overwrite the notebook with nothing. So
-- the notebook opens as read-only JSON with a warning instead.
local notebooks = require("codeart.notebooks")
local opts = notebooks.jupytext_opts()
notebooks.patch_jupytext()

local group = vim.api.nvim_create_augroup("codeart-notebooks-jupytext", { clear = true })

---Runs after jupytext.nvim's own BufReadCmd: no write handler means it failed.
local function guard()
  vim.api.nvim_create_autocmd("BufReadCmd", {
    group = group,
    pattern = "*.ipynb",
    callback = function(ev)
      local handled = #vim.api.nvim_get_autocmds({ group = "jupytext-nvim", event = "BufWriteCmd", buffer = ev.buf })
        > 0
      if not handled then
        notebooks.show_json(
          ev.buf,
          ev.match,
          "jupytext could not convert this notebook, so it is shown as read-only JSON.\n"
            .. "Run `jupytext --to py:percent "
            .. vim.fn.fnamemodify(ev.match, ":t")
            .. "` in a terminal to see why."
        )
      end
    end,
  })
end

local function start()
  jupytext.setup(opts)
  guard()
end

if vim.fn.executable("jupytext") == 1 then
  start()
  return jupytext
end

vim.api.nvim_create_autocmd("BufReadCmd", {
  group = group,
  pattern = "*.ipynb",
  callback = function(ev)
    if vim.fn.executable("jupytext") == 1 then
      -- Installed since Neovim started: hand over to jupytext.nvim.
      vim.api.nvim_clear_autocmds({ group = group })
      start()
      vim.api.nvim_exec_autocmds("BufReadCmd", { buffer = ev.buf, modeline = false })
      return
    end
    notebooks.show_json(
      ev.buf,
      ev.match,
      "The jupytext command is not installed, so this notebook is shown as read-only JSON.\n"
        .. "pip install jupytext (or pipx install jupytext), put it on your PATH, and open the file again."
    )
  end,
})

return jupytext
