-- Notebooks extra (config.extras.notebooks): cells, keys and health.
--
--   jupytext.nvim  opens .ipynb files as a script (`# %%` cells) or as Quarto
--                  markdown, and writes them back
--   molten-nvim    runs code in a Jupyter kernel, output below the cell
--   quarto-nvim    LSP, completion and diagnostics inside code cells
--   otter.nvim     (a quarto-nvim dependency) does that work
--
-- The keys all start with <leader>j. Cells are found here, not by molten:
-- `# %%` markers (Python, R, Julia, ... as written by jupytext) and fenced
-- code blocks in Markdown and Quarto files. molten only gets a line range.

local M = {}

local TITLE = "CodeArt notebooks"

local function warn(msg)
  vim.notify(msg, vim.log.levels.WARN, { title = TITLE })
end

local function info(msg)
  vim.notify(msg, vim.log.levels.INFO, { title = TITLE })
end

local function settings()
  return require("codeart.settings")
end

---config.notebooks (format, markdown, python).
function M.opts()
  local o = settings().config.notebooks
  return type(o) == "table" and o or {}
end

---The jupytext.nvim options for config.notebooks.format; config.jupytext wins.
---  percent   a script with `# %%` cells (the notebook's language)
---  markdown  Markdown with the code in fences (.md)
---  quarto    Quarto markdown (.qmd, code in {python} chunks); jupytext needs
---            the quarto command for it
function M.jupytext_opts()
  local format = M.opts().format
  local base
  if format == "markdown" then
    base = { style = "markdown", output_extension = "md", force_ft = "markdown" }
  elseif format == "quarto" then
    base = { style = "quarto", output_extension = "qmd", force_ft = "quarto" }
  else
    base = { style = "percent", output_extension = "auto" }
  end
  local user = settings().config.jupytext
  return type(user) == "table" and vim.tbl_deep_extend("force", base, user) or base
end

---Show a notebook as read-only JSON, for when it cannot be converted. A
---buffer left empty would overwrite the notebook on :w.
function M.show_json(buf, file, why)
  local ok, lines = pcall(vim.fn.readfile, file)
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, ok and lines or {})
  vim.bo[buf].filetype = "json"
  vim.bo[buf].buftype = "nowrite"
  vim.bo[buf].modifiable = false
  vim.bo[buf].modified = false
  warn(why)
end

---jupytext.nvim reads the language from metadata.kernelspec and fails (with
---the buffer already emptied) on a notebook without a kernelspec or in a
---language it has no extension for. This reads the notebook more forgivingly:
---kernelspec, then language_info, then jupytext's main_language, then Python.
function M.patch_jupytext()
  local ok, utils = pcall(require, "jupytext.utils")
  if not ok then
    return
  end
  local extensions = { python = "py", julia = "jl", r = "r", bash = "sh", javascript = "js", typescript = "ts" }
  utils.get_ipynb_metadata = function(filename)
    local data
    local fd = io.open(filename, "r")
    if fd then
      local decoded, value = pcall(vim.json.decode, fd:read("a"))
      fd:close()
      data = decoded and value or nil
    end
    local meta = type(data) == "table" and type(data.metadata) == "table" and data.metadata or {}
    local kernelspec = type(meta.kernelspec) == "table" and meta.kernelspec or {}
    local lang_info = type(meta.language_info) == "table" and meta.language_info or {}
    local jt = type(meta.jupytext) == "table" and meta.jupytext or {}
    local language = kernelspec.language
    if language == nil and kernelspec.name == "python3" then
      language = "python"
    end
    language = language or lang_info.name or jt.main_language or "python"
    local ext = extensions[language:lower()]
    if not ext and type(lang_info.file_extension) == "string" then
      ext = lang_info.file_extension:gsub("^%.", "")
    end
    return { language = language:lower(), extension = ext or "py" }
  end
end

-- ---------------------------------------------------------------------------
-- Python and the programs behind the plugins
-- ---------------------------------------------------------------------------

M.install_hint = table.concat({
  "python3 -m venv ~/.venvs/neovim",
  "~/.venvs/neovim/bin/pip install pynvim jupyter_client ipykernel jupytext",
  'then set config.notebooks.python = "~/.venvs/neovim/bin/python" and put ~/.venvs/neovim/bin on your PATH (for jupytext)',
}, "\n")

---The Python Neovim's python3 provider uses (and molten runs in), or nil.
function M.python()
  local prog = vim.g.python3_host_prog
  if type(prog) == "string" and prog ~= "" then
    return vim.fn.expand(prog)
  end
  for _, name in ipairs({ "python3", "python" }) do
    local path = vim.fn.exepath(name)
    if path ~= "" then
      return path
    end
  end
  return nil
end

-- It also creates Jupyter's runtime directory, which kernels write their
-- connection file to and which a machine that never ran Jupyter lacks.
local PROBE = [[
import sys, json, importlib.util as u
try:
    import os
    from jupyter_core.paths import jupyter_runtime_dir
    os.makedirs(jupyter_runtime_dir(), exist_ok=True)
except Exception:
    pass
print(json.dumps({"version": list(sys.version_info[:3]),
                  "have": {m: u.find_spec(m) is not None for m in sys.argv[1:]}}))
]]

M.modules = { "pynvim", "jupyter_client", "ipykernel" }

local probed = {} -- python path -> result of a probe that found everything

---Ask `python` for its version and which of M.modules it can import.
---@return table|nil result { version = {major, minor, patch}, have = { [module] = boolean } }
function M.probe(python, fresh)
  if not fresh and probed[python] then
    return probed[python]
  end
  local args = vim.list_extend({ python, "-c", PROBE }, M.modules)
  local ok, res = pcall(function()
    return vim.system(args, { text = true }):wait(10000)
  end)
  if not ok or not res or res.code ~= 0 then
    return nil
  end
  local decoded, out = pcall(vim.json.decode, vim.trim(res.stdout or ""))
  if not decoded or type(out) ~= "table" then
    return nil
  end
  if out.have and out.have.pynvim and out.have.jupyter_client then
    probed[python] = out
  end
  return out
end

---Set the Python Neovim uses, from config.notebooks.python (never overrides
---a python3_host_prog you set yourself).
function M.apply_python()
  local py = M.opts().python
  if type(py) == "string" and py ~= "" and (vim.g.python3_host_prog or "") == "" then
    vim.g.python3_host_prog = vim.fn.expand(py)
  end
end

-- ---------------------------------------------------------------------------
-- molten
-- ---------------------------------------------------------------------------

-- molten-nvim reads vim.g.molten_* once, when it starts. config.molten is
-- merged over these (keys without the molten_ prefix).
M.molten_defaults = {
  auto_open_output = false, -- the output stays under the cell; <leader>jo opens it in a window
  virt_text_output = true,
  wrap_output = true,
  output_win_max_height = 20,
  use_border_highlights = true,
}

function M.apply_molten_options()
  local user = settings().config.molten
  local opts = vim.tbl_extend("force", M.molten_defaults, type(user) == "table" and user or {})
  for key, value in pairs(opts) do
    vim.g["molten_" .. key] = value
  end
end

---How molten shows images: the snacks.nvim image viewer when the terminal
---supports it, image.nvim when it is installed, otherwise "none" (text only).
---config.molten.image_provider wins.
function M.image_provider()
  local user = settings().config.molten
  if type(user) == "table" and user.image_provider then
    return user.image_provider
  end
  local utils = require("codeart.utils")
  if utils.is_plugin_installed("snacks.nvim") and not settings().disable_plugins.snacks then
    local ok, supported = pcall(function()
      require("snacks")
      return Snacks.image.supports_terminal()
    end)
    if ok and supported then
      return "snacks.nvim"
    end
  end
  if utils.is_plugin_installed("image.nvim") then
    return "image.nvim"
  end
  return "none"
end

local function set_image_provider()
  local user = settings().config.molten
  if type(user) == "table" and user.image_provider then
    return
  end
  vim.g.molten_image_provider = M.image_provider()
end

---Check that molten can run before a key uses it. Missing pieces give one
---warning that says what to install, never an error.
---@return boolean
function M.ready()
  local python = M.python()
  if not python then
    warn("Python 3 was not found, and molten-nvim needs it (3.10 or newer).\n" .. M.install_hint)
    return false
  end
  local probe = M.probe(python)
  if not probe then
    warn("Could not run " .. python .. ".\nSet config.notebooks.python to a working Python.\n" .. M.install_hint)
    return false
  end
  local missing = {}
  for _, mod in ipairs({ "pynvim", "jupyter_client" }) do
    if not probe.have[mod] then
      missing[#missing + 1] = mod
    end
  end
  if #missing > 0 then
    warn(
      string.format("%s needs %s, and %s does not have them.\n", "molten-nvim", table.concat(missing, " and "), python)
        .. M.install_hint
    )
    return false
  end
  if vim.fn.exists(":MoltenInit") ~= 2 then
    -- The remote plugin is registered by :UpdateRemotePlugins, which only
    -- works once pynvim is installed.
    pcall(vim.cmd, "UpdateRemotePlugins")
    warn("molten-nvim was not registered with Neovim yet. I ran :UpdateRemotePlugins: restart Neovim and try again.")
    return false
  end
  set_image_provider()
  return true
end

-- ---------------------------------------------------------------------------
-- Cells
-- ---------------------------------------------------------------------------

local FENCED = { markdown = true, quarto = true, rmd = true }
local PERCENT = "^%s*[#/%-;%%]+%s*%%%%(.*)$" -- `# %%`, `// %%`, `-- %%`, `% %%`

local function blank(line)
  return line:match("^%s*$") ~= nil
end

---Fill first/last (the code, without blank lines around it) of a cell.
local function trim(lines, cell, from, to)
  while from <= to and blank(lines[from]) do
    from = from + 1
  end
  while to >= from and blank(lines[to]) do
    to = to - 1
  end
  cell.first, cell.last = from, to
  cell.code = cell.code and from <= to
  return cell
end

local function percent_cells(lines)
  local cells = {}
  local current = { start = 1, lo = 1, code = true }
  local function close(upto)
    if current then
      current.hi = upto
      table.insert(cells, trim(lines, current, current.lo + (current.marker and 1 or 0), upto))
    end
  end
  for i, line in ipairs(lines) do
    local rest = line:match(PERCENT)
    if rest then
      close(i - 1)
      local text = rest:lower()
      local prose = text:find("%[markdown%]") or text:find("%[md%]") or text:find("%[raw%]")
      current = { start = i, lo = i, marker = true, code = not prose }
    end
  end
  close(#lines)
  -- Before the first marker there is a cell only when it holds code: not
  -- when it is empty or only comments (jupytext's header).
  local first = cells[1]
  if first and not first.marker then
    local has_code = false
    for i = first.first, first.last do
      if not lines[i]:match("^%s*[#/%-;%%]") then
        has_code = true
        break
      end
    end
    first.code = first.code and has_code
    if not first.code then
      table.remove(cells, 1)
    end
  end
  return cells
end

local function fenced_cells(lines)
  local cells = {}
  local i = 1
  while i <= #lines do
    local fence, info = lines[i]:match("^%s*([`~][`~][`~]+)%s*(.*)$")
    local char = fence and fence:sub(1, 1)
    if
      fence
      and fence:match("^" .. (char == "`" and "`" or "~") .. "+$")
      and not (char == "`" and info:find("`", 1, true))
    then
      local close = i + 1
      while close <= #lines do
        local closing = lines[close]:match("^%s*([`~]+)%s*$")
        if closing and closing:sub(1, 1) == char and #closing >= #fence then
          break
        end
        close = close + 1
      end
      local lang = info:match("^{?%s*%.?([%w_%+%-#]+)")
      table.insert(
        cells,
        trim(
          lines,
          { start = i, lo = i, hi = math.min(close, #lines), code = lang ~= nil, lang = lang },
          i + 1,
          close - 1
        )
      )
      i = close
    end
    i = i + 1
  end
  return cells
end

---The cells of a buffer, in order. Each has start (the marker or fence line),
---lo..hi (all its lines), first..last (the code, without blank lines), code
---(false for a Markdown cell or one without code) and lang (fenced cells).
---@return table[]
function M.cells(buf)
  buf = buf or 0
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  if FENCED[vim.bo[buf].filetype] then
    return fenced_cells(lines)
  end
  return percent_cells(lines)
end

---The cell that holds `line`, or nil.
function M.cell_at(cells, line)
  for _, cell in ipairs(cells) do
    if line >= cell.lo and line <= cell.hi then
      return cell
    end
  end
end

-- ---------------------------------------------------------------------------
-- Commands behind the keys
-- ---------------------------------------------------------------------------

local function cursor_line()
  return vim.api.nvim_win_get_cursor(0)[1]
end

local function evaluate(cell)
  vim.fn.MoltenEvaluateRange(cell.first, cell.last)
end

local function has_kernel()
  local ok, kernels = pcall(vim.fn.MoltenRunningKernels, true)
  return ok and type(kernels) == "table" and #kernels > 0
end

---Run the cell under the cursor.
function M.run_cell()
  if not M.ready() then
    return
  end
  local cell = M.cell_at(M.cells(0), cursor_line())
  if not cell or not cell.code then
    info("No code cell under the cursor")
    return
  end
  evaluate(cell)
end

---Run every code cell (in a Markdown or Quarto file: those in the language of
---the cell under the cursor, or of the first one).
function M.run_all()
  if not M.ready() then
    return
  end
  if not has_kernel() then
    warn("No kernel is running for this buffer. Start one with <leader>ji, then run all again.")
    return
  end
  local cells = M.cells(0)
  local here = M.cell_at(cells, cursor_line())
  local lang = here and here.lang
  local ran = 0
  for _, cell in ipairs(cells) do
    if cell.code then
      lang = lang or cell.lang
      if cell.lang == nil or cell.lang == lang then
        evaluate(cell)
        ran = ran + 1
      end
    end
  end
  if ran == 0 then
    info("No code cells found")
  end
end

---Run the current line.
function M.run_line()
  if M.ready() then
    vim.cmd("MoltenEvaluateLine")
  end
end

---Run the visual selection.
function M.run_selection()
  if not M.ready() then
    return
  end
  -- Leave visual mode first so '< and '> are set; molten reads them.
  vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
  vim.cmd("MoltenEvaluateVisual")
end

---Run the cell again (molten's active cell, with the code as it is now).
function M.rerun()
  if M.ready() then
    vim.cmd("MoltenReevaluateCell")
  end
end

-- Kernel name prefix by language.
local KERNELS = { python = "python3", py = "python3", r = "ir", julia = "julia" }

---The language of the buffer: the code cell's, in a Markdown or Quarto file.
local function buffer_language()
  local ft = vim.bo.filetype
  if not FENCED[ft] then
    return ft
  end
  local cells = M.cells(0)
  local here = M.cell_at(cells, cursor_line())
  if here and here.lang then
    return here.lang
  end
  for _, cell in ipairs(cells) do
    if cell.code and cell.lang then
      return cell.lang
    end
  end
  return ft
end

---Start a kernel for this buffer: the one for its language when there is
---one, otherwise ask.
function M.init_kernel()
  if not M.ready() then
    return
  end
  local want = KERNELS[buffer_language():lower()]
  local pick
  if want then
    for _, kernel in ipairs(vim.fn.MoltenAvailableKernels()) do
      if kernel:sub(1, #want) == want then
        pick = kernel
        break
      end
    end
  end
  vim.cmd("MoltenInit" .. (pick and (" " .. pick) or ""))
end

function M.show_output()
  if M.ready() then
    vim.cmd("noautocmd MoltenEnterOutput")
  end
end

function M.hide_output()
  if M.ready() then
    vim.cmd("MoltenHideOutput")
  end
end

function M.interrupt()
  if M.ready() then
    vim.cmd("MoltenInterrupt")
  end
end

function M.delete_output()
  if M.ready() then
    vim.cmd("MoltenDelete")
  end
end

---Jump to the next (dir = 1) or previous (dir = -1) cell.
function M.goto_cell(dir)
  local line = cursor_line()
  local target
  for _, cell in ipairs(M.cells(0)) do
    if dir > 0 and cell.start > line then
      target = cell.start
      break
    elseif dir < 0 and cell.start < line then
      target = cell.start
    end
  end
  if not target then
    info(dir > 0 and "No next cell" or "No previous cell")
    return
  end
  vim.cmd("normal! m'")
  vim.api.nvim_win_set_cursor(0, { target, 0 })
end

-- ---------------------------------------------------------------------------
-- Keys (the lazy.nvim keys of the molten-nvim spec) and the which-key group
-- ---------------------------------------------------------------------------

M.prefix = "<leader>j"

M.key_list = {
  { "i", "init_kernel", "Notebook: start a kernel" },
  { "r", "run_cell", "Notebook: run the cell" },
  { "l", "run_line", "Notebook: run the line" },
  { "a", "run_all", "Notebook: run all cells" },
  { "R", "rerun", "Notebook: run the cell again" },
  { "o", "show_output", "Notebook: show (enter) the output" },
  { "h", "hide_output", "Notebook: hide the output" },
  { "d", "delete_output", "Notebook: delete the cell's output" },
  { "k", "interrupt", "Notebook: interrupt the kernel" },
  { "n", "goto_next", "Notebook: next cell" },
  { "p", "goto_prev", "Notebook: previous cell" },
}

function M.goto_next()
  M.goto_cell(1)
end

function M.goto_prev()
  M.goto_cell(-1)
end

function M.keys()
  local keys = {}
  for _, k in ipairs(M.key_list) do
    table.insert(keys, {
      M.prefix .. k[1],
      function()
        M[k[2]]()
      end,
      desc = k[3],
    })
  end
  table.insert(keys, {
    M.prefix .. "r",
    function()
      M.run_selection()
    end,
    mode = "x",
    desc = "Notebook: run the selection",
  })
  return keys
end

-- ---------------------------------------------------------------------------
-- Markdown files with notebook code
-- ---------------------------------------------------------------------------

local NOTEBOOK_LANGS = { python = true, py = true, r = true, julia = true }

---True when the Markdown buffer has a fenced block in a notebook language.
function M.markdown_has_code(buf)
  for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, 5000, false)) do
    local lang = line:match("^%s*[`~][`~][`~]+%s*{?%s*%.?([%w_]+)")
    if lang and NOTEBOOK_LANGS[lang:lower()] then
      return true
    end
  end
  return false
end

---Turn LSP in code cells on for a Markdown buffer (quarto buffers do it
---themselves). Plain ``` fences count here, not only {python} chunks.
function M.activate_markdown(buf)
  if not vim.api.nvim_buf_is_valid(buf) or not M.markdown_has_code(buf) then
    return
  end
  vim.api.nvim_buf_call(buf, function()
    require("lazy").load({ plugins = { "quarto-nvim" } })
    local cfg = QuartoConfig and QuartoConfig.lspFeatures
    if not cfg or not cfg.enabled then
      return
    end
    local old = cfg.chunks
    cfg.chunks = "all"
    pcall(require("quarto").activate)
    cfg.chunks = old
  end)
end

---Called from the quarto-nvim spec's init: the Markdown autocommand.
function M.setup_markdown()
  if M.opts().markdown == false then
    return
  end
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("codeart-notebooks-markdown", { clear = true }),
    pattern = "markdown",
    callback = function(ev)
      vim.schedule(function()
        M.activate_markdown(ev.buf)
      end)
    end,
  })
end

-- ---------------------------------------------------------------------------
-- :checkhealth codeart
-- ---------------------------------------------------------------------------

---The "Notebooks extra" section of :checkhealth codeart (only when it is on).
function M.health()
  local health = vim.health
  health.start("Notebooks extra")
  local python = M.python()
  if not python then
    health.warn("python3 was not found; molten-nvim needs Python 3.10 or newer", {
      "Install Python 3, then use a virtual environment for the notebook tools:",
      M.install_hint,
    })
  else
    local probe = M.probe(python, true)
    if not probe then
      health.warn("Could not run " .. python, { "Set config.notebooks.python to a working Python", M.install_hint })
    else
      local v = probe.version
      local text = string.format("%d.%d.%d", v[1], v[2], v[3])
      if v[1] > 3 or (v[1] == 3 and v[2] >= 10) then
        health.ok(string.format("Python %s (%s)", text, vim.fn.fnamemodify(python, ":~")))
      else
        health.warn(string.format("Python %s is too old for molten-nvim (3.10 or newer)", text), { M.install_hint })
      end
      for _, mod in ipairs({ "pynvim", "jupyter_client" }) do
        if probe.have[mod] then
          health.ok(mod .. " is installed")
        else
          health.warn(
            mod .. " is missing in " .. vim.fn.fnamemodify(python, ":~") .. "; molten-nvim cannot run cells",
            { "Install it in a virtual environment (a system Python often refuses pip install):", M.install_hint }
          )
        end
      end
      if probe.have.ipykernel then
        health.ok("ipykernel is installed (a Python kernel is available)")
      else
        health.warn("ipykernel is missing, so there is no Python kernel to run cells in", {
          "pip install ipykernel in the same environment as jupyter_client",
          "Other languages need their own Jupyter kernel (for example IRkernel for R)",
        })
      end
    end
  end

  if vim.fn.executable("jupytext") == 1 then
    health.ok("jupytext: " .. (vim.fn.system({ "jupytext", "--version" }):gsub("%s+$", "")))
  else
    health.warn("the jupytext command is missing, so .ipynb files open as read-only JSON", {
      "pip install jupytext (or pipx install jupytext), and make sure the jupytext command is on your PATH",
    })
  end

  local utils = require("codeart.utils")
  if utils.is_plugin_installed("molten-nvim") then
    if vim.fn.exists(":MoltenInit") == 2 then
      health.ok("molten-nvim is registered with Neovim (remote plugin)")
    else
      health.warn("molten-nvim is not registered as a remote plugin", {
        "Install pynvim, then run :UpdateRemotePlugins and restart Neovim",
      })
    end
  end

  local provider = M.image_provider()
  if provider == "none" then
    health.info(
      "Images: no image backend, so output is text only. Use a terminal with the kitty graphics protocol "
        .. "(kitty, Ghostty, WezTerm) for snacks.nvim images, or add image.nvim"
    )
  else
    health.ok("Images: molten shows plots with " .. provider)
  end

  if vim.fn.executable("quarto") == 1 then
    health.ok("quarto command found (:QuartoPreview works)")
  else
    health.info("quarto command not found; only :QuartoPreview needs it (https://quarto.org/docs/get-started/)")
  end
  health.info("More checks: :checkhealth molten jupytext")
end

return M
