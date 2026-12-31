-- Opt-in extras (config.extras), all off by default. Turning a group on adds
-- its plugins and keys; disable_plugins.<flag> = true still drops one plugin
-- from a group that is on.
--
--   editing: flash.nvim (s / S), nvim-treesitter-textobjects, grug-far.nvim
--   git:     diffview-plus.nvim (<leader>gD, <leader>gH, <leader>gX)
--   ai:      codecompanion.nvim (<leader>aa chat, <leader>ai inline edit)
--   sidekick: sidekick.nvim (Copilot next edit suggestions, AI CLI terminal);
--            keys <leader>aA, <leader>as, ... and <Tab> in normal mode
--   notebooks: jupytext.nvim (.ipynb as text), molten-nvim (run cells in a
--            Jupyter kernel), quarto-nvim + otter.nvim (LSP in code cells);
--            keys under <leader>j (lua/codeart/notebooks.lua)
--   minimap: xmap.nvim, a code minimap beside the window (<leader>Mm)
--   android: Gradle tasks, devices, logcat and the emulator on <leader>A; no
--            plugin of its own (lua/codeart/android.lua)
--   vimtex:  VimTeX (SyncTeX forward and inverse search, conceal, text
--            objects, compile and view) for the tex pack, next to texlab
--   herald:  herald.nvim, a floating file name label in each window
--
-- Every plugin here is lazy-loaded on its keys or commands (herald.nvim on
-- VeryLazy), so an extra adds nothing to startup until it is used.
-- VimTeX is the exception: it is loaded
-- at startup when its extra is on, because VimTeX asks not to be lazy-loaded
-- (inverse search from the PDF viewer uses the global :VimtexInverseSearch).

local M = {}

-- Group -> disable_plugins flags of the plugins in it (in this order).
M.groups = {
  editing = { "flash", "treesitter_textobjects", "grug_far" },
  git = { "diffview" },
  ai = { "codecompanion" },
  sidekick = { "sidekick" },
  notebooks = { "jupytext", "molten", "quarto" },
  minimap = { "xmap" },
  android = {},
  vimtex = { "vimtex" },
  herald = { "herald" },
}
M.order = { "editing", "git", "ai", "sidekick", "notebooks", "minimap", "android", "vimtex", "herald" }

-- disable_plugins flag -> lazy.nvim plugin name (for health).
M.plugin_names = {
  flash = "flash.nvim",
  treesitter_textobjects = "nvim-treesitter-textobjects",
  grug_far = "grug-far.nvim",
  diffview = "diffview-plus.nvim",
  codecompanion = "codecompanion.nvim",
  sidekick = "sidekick.nvim",
  jupytext = "jupytext.nvim",
  molten = "molten-nvim",
  quarto = "quarto-nvim", -- brings otter.nvim
  xmap = "xmap.nvim",
  vimtex = "vimtex",
  herald = "herald.nvim",
}

local function settings()
  return require("codeart.settings")
end

---True when config.extras.<group> is on.
function M.on(group)
  local extras = settings().config.extras
  return type(extras) == "table" and extras[group] == true
end

---The group a disable_plugins flag belongs to.
function M.group_of(flag)
  for group, flags in pairs(M.groups) do
    if vim.tbl_contains(flags, flag) then
      return group
    end
  end
end

---True when the plugin behind `flag` should be on the plugin list.
function M.enabled(flag)
  local group = M.group_of(flag)
  return group ~= nil and M.on(group) and not settings().disable_plugins[flag]
end

-- flash.nvim: only s / S. f, t, F, T and / stay Vim's own (modes.char and
-- modes.search are turned off in lua/codeart/plugins/flash.lua).
function M.flash_keys()
  return {
    {
      "s",
      function()
        require("flash").jump()
      end,
      mode = { "n", "x", "o" },
      desc = "Flash jump",
    },
    {
      "S",
      function()
        require("flash").treesitter()
      end,
      mode = { "n", "x", "o" },
      desc = "Flash select a Treesitter node",
    },
  }
end

-- nvim-treesitter-textobjects (main branch: CodeArt sets the maps).
M.textobjects = {
  { "af", "@function.outer", "Around the function" },
  { "if", "@function.inner", "Inside the function" },
  { "ac", "@class.outer", "Around the class" },
  { "ic", "@class.inner", "Inside the class" },
  { "aa", "@parameter.outer", "Around the parameter" },
  { "ia", "@parameter.inner", "Inside the parameter" },
}
M.moves = {
  { "]f", "goto_next_start", "@function.outer", "Next function start" },
  { "[f", "goto_previous_start", "@function.outer", "Previous function start" },
  { "]c", "goto_next_start", "@class.outer", "Next class start" },
  { "[c", "goto_previous_start", "@class.outer", "Previous class start" },
}

function M.textobject_keys()
  local keys = {}
  for _, t in ipairs(M.textobjects) do
    table.insert(keys, {
      t[1],
      function()
        require("nvim-treesitter-textobjects.select").select_textobject(t[2], "textobjects")
      end,
      mode = { "x", "o" },
      desc = t[3],
    })
  end
  for _, m in ipairs(M.moves) do
    local builtin = m[1] -- ]c / [c move between changes in diff mode
    table.insert(keys, {
      m[1],
      function()
        if vim.wo.diff and (builtin == "]c" or builtin == "[c") then
          return vim.cmd.normal({ vim.v.count1 .. builtin, bang = true })
        end
        require("nvim-treesitter-textobjects.move")[m[2]](m[3], "textobjects")
      end,
      mode = { "n", "x", "o" },
      desc = m[4],
    })
  end
  return keys
end

function M.grug_far_keys()
  return {
    {
      "<leader>fr",
      function()
        require("grug-far").open()
      end,
      desc = "Search and replace in the project",
    },
  }
end

-- diffview-plus.nvim (the maintained fork of diffview.nvim, same commands
-- and `diffview` module). <leader>gd stays gitsigns' diff of this file.
function M.diffview_keys()
  return {
    { "<leader>gD", "<Cmd>DiffviewOpen<CR>", desc = "Diffview: changes in the repo" },
    { "<leader>gH", "<Cmd>DiffviewFileHistory %<CR>", desc = "Diffview: history of this file" },
    { "<leader>gX", "<Cmd>DiffviewClose<CR>", desc = "Diffview: close" },
  }
end

M.diffview_cmds = {
  "DiffviewOpen",
  "DiffviewClose",
  "DiffviewToggle",
  "DiffviewFileHistory",
  "DiffviewDiffFiles",
  "DiffviewMergeFiles",
  "DiffviewDiffDirs",
  "DiffviewFocusFiles",
  "DiffviewToggleFiles",
  "DiffviewRefresh",
  "DiffviewLog",
}

-- codecompanion.nvim (AI extra). In visual mode <leader>aa adds the
-- selection to the chat and <leader>ai edits the selection.
function M.ai_keys()
  return {
    { "<leader>aa", "<Cmd>CodeCompanionChat Toggle<CR>", desc = "AI: chat" },
    { "<leader>aa", "<Cmd>CodeCompanionChat Add<CR>", mode = "x", desc = "AI: add the selection to the chat" },
    { "<leader>ai", ":CodeCompanion<CR>", mode = { "n", "x" }, desc = "AI: inline edit (asks for a prompt)" },
  }
end

M.ai_cmds = { "CodeCompanion", "CodeCompanionChat", "CodeCompanionActions", "CodeCompanionCmd" }

---True when the AI extra has an adapter set in config.codecompanion (without
---one codecompanion uses GitHub Copilot).
function M.ai_adapter()
  local cc = settings().config.codecompanion
  local i = type(cc) == "table" and (cc.interactions or cc.strategies) or nil
  local chat = type(i) == "table" and i.chat or nil
  local adapter = type(chat) == "table" and chat.adapter or nil
  if type(adapter) == "table" then
    adapter = adapter.name
  end
  return type(adapter) == "string" and adapter or nil
end

-- sidekick.nvim. CodeCompanion keeps <leader>aa and <leader>ai, so the CLI
-- terminal toggles on <leader>aA; the other keys are sidekick's own. Normal
-- mode <Tab> stays CodeArt's next buffer (bufferline), so next edit
-- suggestions are reached with <Tab> in insert mode:
-- blink.cmp's <Tab> does the same (lua/codeart/plugins/blink.lua).
function M.sidekick_keys()
  return {
    {
      "<C-.>",
      function()
        require("sidekick.cli").focus()
      end,
      mode = { "n", "t", "i", "x" },
      desc = "AI CLI: focus the terminal",
    },
    {
      "<leader>aA",
      function()
        require("sidekick.cli").toggle()
      end,
      desc = "AI CLI: show or hide the terminal",
    },
    {
      "<leader>as",
      function()
        require("sidekick.cli").select()
      end,
      desc = "AI CLI: choose a tool",
    },
    {
      "<leader>ad",
      function()
        require("sidekick.cli").close()
      end,
      desc = "AI CLI: close the session",
    },
    {
      "<leader>at",
      function()
        require("sidekick.cli").send({ msg = "{this}" })
      end,
      mode = { "n", "x" },
      desc = "AI CLI: send this",
    },
    {
      "<leader>af",
      function()
        require("sidekick.cli").send({ msg = "{file}" })
      end,
      desc = "AI CLI: send the file",
    },
    {
      "<leader>av",
      function()
        require("sidekick.cli").send({ msg = "{selection}" })
      end,
      mode = "x",
      desc = "AI CLI: send the selection",
    },
    {
      "<leader>ap",
      function()
        require("sidekick.cli").prompt()
      end,
      mode = { "n", "x" },
      desc = "AI CLI: choose a prompt",
    },
  }
end

-- Notebooks extra (see lua/codeart/notebooks.lua for the keys and the cells).
function M.notebooks_keys()
  return require("codeart.notebooks").keys()
end

M.molten_cmds = {
  "MoltenInit",
  "MoltenInfo",
  "MoltenEvaluateLine",
  "MoltenEvaluateVisual",
  "MoltenEvaluateOperator",
  "MoltenReevaluateCell",
  "MoltenShowOutput",
  "MoltenHideOutput",
  "MoltenEnterOutput",
  "MoltenInterrupt",
  "MoltenRestart",
  "MoltenDelete",
  "MoltenDeinit",
  "MoltenNext",
  "MoltenPrev",
}

M.quarto_cmds = {
  "QuartoPreview",
  "QuartoPreviewNoWatch",
  "QuartoClosePreview",
  "QuartoActivate",
  "QuartoSend",
  "QuartoSendAbove",
  "QuartoSendBelow",
  "QuartoSendAll",
  "QuartoSendLine",
  "QuartoSendRange",
  "QuartoHelp",
}

-- xmap.nvim (minimap extra). Its own <leader>mm / <leader>mf / <leader>ms
-- would land in the cpp pack's CMake group (<leader>m), so CodeArt turns
-- them off and puts the minimap under <leader>M.
M.minimap_prefix = "<leader>M"

function M.minimap_keys()
  local p = M.minimap_prefix
  return {
    { p .. "m", "<Cmd>XmapToggle<CR>", desc = "Minimap: toggle" },
    { p .. "f", "<Cmd>XmapFocus<CR>", desc = "Minimap: focus (<CR> jumps, q closes)" },
    { p .. "s", "<Cmd>XmapSymbols<CR>", desc = "Minimap: choose the symbols it shows" },
    { p .. "r", "<Cmd>XmapRefresh<CR>", desc = "Minimap: refresh" },
  }
end

M.xmap_cmds = { "XmapToggle", "XmapOpen", "XmapClose", "XmapRefresh", "XmapFocus", "XmapDiagnose", "XmapSymbols" }

-- VimTeX (vimtex extra). Runs in the plugin spec's init, before VimTeX's
-- filetype plugin reads its options.
local function skim_installed()
  for _, dir in ipairs({ "/Applications/Skim.app", vim.fn.expand("~/Applications/Skim.app") }) do
    if vim.fn.isdirectory(dir) == 1 then
      return true
    end
  end
  return false
end

---The PDF viewer method VimTeX gets: config.vimtex.view_method when set,
---else Skim on macOS when Skim is installed, zathura on Linux when it is on
---PATH, and nil to keep VimTeX's default (on Windows its general viewer is
---SumatraPDF when that is on PATH).
function M.vimtex_view_method()
  local opts = settings().config.vimtex
  local chosen = type(opts) == "table" and opts.view_method or nil
  if type(chosen) == "string" and chosen ~= "" then
    return chosen
  end
  if vim.fn.has("macunix") == 1 then
    return skim_installed() and "skim" or nil
  end
  if vim.fn.has("win32") == 0 and vim.fn.has("linux") == 1 and vim.fn.executable("zathura") == 1 then
    return "zathura"
  end
  return nil
end

function M.vimtex_init()
  -- texlab (through blink.cmp) stays the completion; VimTeX would otherwise
  -- set its own 'omnifunc' in tex buffers.
  if vim.g.vimtex_complete_enabled == nil then
    vim.g.vimtex_complete_enabled = 0
  end
  if vim.g.vimtex_view_method == nil then
    local method = M.vimtex_view_method()
    if method then
      vim.g.vimtex_view_method = method
    end
  end
end

---Merge config.<key> (a table) over `opts`.
function M.opts(key, opts)
  local user = settings().config[key]
  if type(user) == "table" then
    return vim.tbl_deep_extend("force", opts, user)
  end
  return opts
end

return M
