-- Opt-in extras (config.extras), all off by default. Turning a group on adds
-- its plugins and keys; disable_plugins.<flag> = true still drops one plugin
-- from a group that is on.
--
--   editing: flash.nvim (s / S), nvim-treesitter-textobjects, grug-far.nvim
--   git:     diffview-plus.nvim (<leader>gD, <leader>gH, <leader>gX)
--
-- Every plugin here is lazy-loaded on its keys or commands, so an extra adds
-- nothing to startup until it is used.

local M = {}

-- Group -> disable_plugins flags of the plugins in it (in this order).
M.groups = {
  editing = { "flash", "treesitter_textobjects", "grug_far" },
  git = { "diffview" },
}
M.order = { "editing", "git" }

-- disable_plugins flag -> lazy.nvim plugin name (for health).
M.plugin_names = {
  flash = "flash.nvim",
  treesitter_textobjects = "nvim-treesitter-textobjects",
  grug_far = "grug-far.nvim",
  diffview = "diffview-plus.nvim",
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

---Merge config.<key> (a table) over `opts`.
function M.opts(key, opts)
  local user = settings().config[key]
  if type(user) == "table" then
    return vim.tbl_deep_extend("force", opts, user)
  end
  return opts
end

return M
