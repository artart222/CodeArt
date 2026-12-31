-- :CodeArtSetup: a few questions that write user/settings.lua.
--
-- Questions (all through vim.ui.select, so they open in the picker CodeArt
-- uses for it: Telescope or snacks):
--   1. languages (pick several, then "Done")
--   2. theme (live preview while you move; the old theme comes back when
--      you cancel)
--   3. picker: Telescope or snacks
--   4. file tree: neo-tree or none
--   5. optional plugins (pick several, then "Done"), with neotest,
--      sessions (config.sessions.enabled), overseer and the opt-in extras
--      (config.extras.editing, config.extras.git, config.extras.ai, config.extras.notebooks,
--      config.extras.minimap, config.extras.android, config.extras.vimtex, config.extras.herald)
--   6. format on save
-- Then it shows the resulting user/settings.lua and writes it only when
-- you confirm. An existing file is copied to user/settings.lua.bak first,
-- and only the keys whose value changed are edited in place
-- (lua/codeart/setup/lua_edit.lua); the rest of the file stays as it is.
-- When a key cannot be edited in place, the changes go into a marked
-- CodeArtSetup block at the top of the file instead.
--
-- Cancelling any question changes nothing. It never runs on its own; the
-- dashboard only shows a hint while user/settings.lua is missing or still
-- the unedited example.

local M = {}

local edit = require("codeart.setup.lua_edit")

-- Optional plugins offered in question 5: disable_plugins key and label.
-- An entry with `setting` is a config switch instead (true when picked).
M.optional_plugins = {
  { key = "lspsaga", label = "lspsaga.nvim: LSP UI (finder, hover, code action menu, rename window)" },
  { key = "outline", label = "outline.nvim: symbols outline sidebar" },
  { key = "trouble", label = "trouble.nvim: diagnostics and references list" },
  { key = "toggleterm", label = "toggleterm.nvim: terminal windows" },
  { key = "gitsigns", label = "gitsigns.nvim: git changes in the sign column" },
  { key = "fugitive", label = "vim-fugitive: :Git commands" },
  { key = "todo_comments", label = "todo-comments.nvim: highlight TODO and FIXME" },
  { key = "nvim_colorizer", label = "nvim-colorizer: show color codes in color" },
  { key = "scrollview", label = "nvim-scrollview: scrollbar" },
  { key = "smooth_scroll", label = "smooth scrolling (snacks.nvim)" },
  { key = "better_escape", label = "better-escape.nvim: jk / jj to leave insert mode" },
  { key = "nvim_dap", label = "nvim-dap: debugging (with nvim-dap-ui)" },
  { key = "neotest", label = "neotest: run and debug tests (<leader>T)" },
  {
    key = "sessions",
    label = "sessions: save open files per folder on quit, load with <leader>sl",
    setting = { "config", "sessions", "enabled" },
  },
  { key = "overseer", label = "overseer.nvim: run and build project tasks (<leader>R, :CodeArtRun)" },
  {
    key = "extras_editing",
    label = "editing extra: flash jumps on s / S, treesitter text objects, grug-far search and replace",
    setting = { "config", "extras", "editing" },
  },
  {
    key = "extras_git",
    label = "git extra: diffview-plus (repo diff, file history, merge view on <leader>gD / <leader>gH)",
    setting = { "config", "extras", "git" },
  },
  {
    key = "extras_ai",
    label = "ai extra: codecompanion (LLM chat on <leader>aa, inline edits on <leader>ai)",
    setting = { "config", "extras", "ai" },
  },
  {
    key = "extras_notebooks",
    label = "notebooks extra: Jupyter notebooks (jupytext, molten cells on <leader>j, quarto + otter LSP in cells)",
    setting = { "config", "extras", "notebooks" },
  },
  {
    key = "extras_minimap",
    label = "minimap extra: xmap.nvim, a code minimap beside the window (<leader>Mm)",
    setting = { "config", "extras", "minimap" },
  },
  {
    key = "extras_android",
    label = "android extra: Gradle tasks, devices, logcat and the emulator for Android apps (<leader>A)",
    setting = { "config", "extras", "android" },
  },
  {
    key = "extras_vimtex",
    label = "vimtex extra: VimTeX, SyncTeX search, conceal, text objects, compile and view for LaTeX",
    setting = { "config", "extras", "vimtex" },
  },
  {
    key = "extras_herald",
    label = "herald extra: herald.nvim, a floating file name label in each window",
    setting = { "config", "extras", "herald" },
  },
}

---Current on/off state of an optional plugin entry.
function M.plugin_on(p, settings)
  if p.setting then
    local t = settings
    for _, k in ipairs(p.setting) do
      t = type(t) == "table" and t[k] or nil
    end
    return t == true
  end
  return not (settings.disable_plugins or {})[p.key]
end

-- Plugins switched together with another key (nvim_dap brings its UI).
M.linked_plugins = {
  nvim_dap = { "nvim_dap_ui", "mason_nvim_dap" },
}

M.format_on_save = { timeout_ms = 500, lsp_fallback = true }

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "CodeArt" })
end

local function read_file(path)
  local fd = io.open(path, "rb")
  if not fd then
    return nil
  end
  local s = fd:read("*a")
  fd:close()
  return s
end

local function write_file(path, content)
  local fd, err = io.open(path, "wb")
  if not fd then
    return false, err
  end
  fd:write(content)
  fd:close()
  return true
end

---Used by a CodeArtSetup block: its values win over the rest of the file.
---@param user table|nil the table the file builds
---@param block table the CodeArtSetup block
function M.merge(user, block)
  return vim.tbl_deep_extend("force", type(user) == "table" and user or {}, block or {})
end

---True while user/settings.lua is missing or still the unedited example
---(the dashboard shows the :CodeArtSetup hint then).
function M.needs_setup()
  local uc = require("codeart.user_config")
  local content = read_file(uc.user_file)
  if not content then
    return true
  end
  local example = read_file(uc.example_file)
  return example ~= nil and content:gsub("\r\n", "\n") == example:gsub("\r\n", "\n")
end

------------------------------------------------------------------------------
-- Themes
------------------------------------------------------------------------------

---Colorschemes to offer: those of the enabled theme plugins first (from the
---`colorscheme` field of their specs), then the ones on the runtimepath.
function M.themes()
  local list, seen = {}, {}
  local function add(name)
    if type(name) == "string" and name ~= "" and not seen[name] then
      seen[name] = true
      list[#list + 1] = name
    end
  end
  local ok, config = pcall(require, "lazy.core.config")
  if ok then
    local names = vim.tbl_keys(config.plugins)
    table.sort(names)
    for _, name in ipairs(names) do
      local cs = config.plugins[name].colorscheme
      for _, c in ipairs(type(cs) == "table" and cs or { cs }) do
        add(c)
      end
    end
  end
  for _, c in ipairs(vim.fn.getcompletion("", "color")) do
    add(c)
  end
  return list
end

---Apply a colorscheme; returns true on success.
function M.apply_theme(name)
  if not name then
    return false
  end
  return (pcall(vim.cmd.colorscheme, name))
end

---Theme picker with a live preview. `cb(name)` gets the choice or nil.
---Uses Telescope or snacks directly when a UI is attached (vim.ui.select
---cannot preview), else vim.ui.select followed by a "keep it?" question.
function M.select_theme(themes, current, select, cb)
  local before = vim.g.colors_name
  local function revert()
    if before and vim.g.colors_name ~= before then
      M.apply_theme(before)
    end
  end
  local finished = false
  local function finish(choice)
    if finished then
      return
    end
    finished = true
    if not choice then
      revert()
    end
    vim.schedule(function()
      cb(choice)
    end)
  end

  local backend = require("codeart.picker").backend()
  local has_ui = #vim.api.nvim_list_uis() > 0 and select == vim.ui.select
  local index = math.max(1, vim.fn.index(themes, current) + 1)

  if has_ui and backend == "snacks" then
    local ok, snacks = pcall(require, "snacks")
    if ok and snacks.picker then
      local items = {}
      for i, name in ipairs(themes) do
        items[i] = { text = name, name = name }
      end
      snacks.picker.pick({
        title = "CodeArt theme (preview while you move)",
        items = items,
        format = "text",
        layout = { preset = "select" },
        on_show = function(picker)
          picker.list:view(index)
        end,
        on_change = function(_, item)
          if item and not finished then
            M.apply_theme(item.name)
          end
        end,
        confirm = function(picker, item)
          local name = item and item.name
          if name then
            M.apply_theme(name)
          end
          -- finish() before close, so on_close does not cancel.
          finish(name)
          picker:close()
        end,
        on_close = function()
          finish(nil)
        end,
      })
      return
    end
  end

  if has_ui and backend == "telescope" then
    local ok = pcall(require, "telescope")
    if ok then
      local pickers = require("telescope.pickers")
      local finders = require("telescope.finders")
      local conf = require("telescope.config").values
      local actions = require("telescope.actions")
      local action_set = require("telescope.actions.set")
      local action_state = require("telescope.actions.state")
      pickers
        .new(require("telescope.themes").get_dropdown({}), {
          prompt_title = "CodeArt theme (preview while you move)",
          finder = finders.new_table({ results = themes }),
          sorter = conf.generic_sorter({}),
          default_selection_index = index,
          attach_mappings = function(bufnr)
            action_set.shift_selection:enhance({
              post = function()
                local entry = action_state.get_selected_entry()
                if entry then
                  M.apply_theme(entry[1])
                end
              end,
            })
            actions.select_default:replace(function()
              local entry = action_state.get_selected_entry()
              local name = entry and entry[1]
              if name then
                M.apply_theme(name)
              end
              -- finish() before close, so the close hook does not cancel.
              finish(name)
              actions.close(bufnr)
            end)
            actions.close:enhance({
              post = function()
                finish(nil)
              end,
            })
            return true
          end,
        })
        :find()
      return
    end
  end

  -- vim.ui.select: pick, preview, then keep it or choose again.
  local function ask()
    select(themes, { prompt = "CodeArt theme" }, function(choice)
      if not choice then
        return finish(nil)
      end
      if not M.apply_theme(choice) then
        notify("Could not load colorscheme " .. choice, vim.log.levels.WARN)
        return ask()
      end
      select({ "Yes, use " .. choice, "No, choose another theme" }, {
        prompt = "Keep the " .. choice .. " theme?",
      }, function(_, idx)
        if idx == 1 then
          finish(choice)
        elseif idx == 2 then
          revert()
          ask()
        else
          finish(nil)
        end
      end)
    end)
  end
  ask()
end

------------------------------------------------------------------------------
-- The questions
------------------------------------------------------------------------------

---Ask "pick several, then Done" with repeated selects.
---@param select function vim.ui.select
---@param prompt string
---@param items { key: string, label: string }[]
---@param selected table<string, boolean>
---@param cb fun(selected: table<string, boolean>|nil)
local function multi_select(select, prompt, items, selected, cb)
  local function names()
    local on = {}
    for _, item in ipairs(items) do
      if selected[item.key] then
        on[#on + 1] = item.key
      end
    end
    return on
  end
  local function ask()
    local choices = { { done = true } }
    vim.list_extend(choices, items)
    select(choices, {
      prompt = prompt .. " (pick to switch on or off, then Done)",
      format_item = function(item)
        if item.done then
          local on = names()
          return "Done (" .. (#on > 0 and table.concat(on, ", ") or "none") .. ")"
        end
        return (selected[item.key] and "[x] " or "[ ] ") .. item.label
      end,
    }, function(choice)
      if not choice then
        return cb(nil)
      end
      if choice.done then
        return cb(selected)
      end
      selected[choice.key] = not selected[choice.key]
      ask()
    end)
  end
  ask()
end

---One choice from labelled options; `cb(value)` (nil when cancelled).
local function single_select(select, prompt, options, current, cb)
  select(options, {
    prompt = prompt,
    format_item = function(o)
      return o.label .. (o.value == current and "  (current)" or "")
    end,
  }, function(choice)
    cb(choice and choice.value, choice ~= nil)
  end)
end

---The file the wizard writes and the settings it starts from.
local function context()
  local uc = require("codeart.user_config")
  local settings = package.loaded["codeart.settings"] or uc.values or uc.merge({})
  return uc, settings
end

---Compute the changes between the answers and the current settings.
---@return { path: string[], value: any, label: string }[]
function M.changes(answers, settings)
  local list = {}
  local function add(path, value, label)
    list[#list + 1] = { path = path, value = value, label = label }
  end
  local cfg = settings.config or {}
  local disable = settings.disable_plugins or {}

  local langs_before = answers.languages_before or settings.languages or {}
  if answers.languages and not vim.deep_equal(answers.languages, langs_before) then
    add({ "languages" }, answers.languages, "languages = " .. edit.serialize(answers.languages))
  end
  if answers.theme and answers.theme ~= (cfg.colorscheme or answers.theme_before) then
    add({ "config", "colorscheme" }, answers.theme, "theme = " .. answers.theme)
  end
  if answers.picker and answers.picker ~= (cfg.picker or "telescope") then
    add({ "config", "picker" }, answers.picker, "picker = " .. answers.picker)
  end
  if answers.file_tree ~= nil then
    local off = answers.file_tree == "none"
    if off ~= (disable.neo_tree == true) then
      add({ "disable_plugins", "neo_tree" }, off, "file tree = " .. answers.file_tree)
    end
  end
  if answers.plugins then
    for _, p in ipairs(M.optional_plugins) do
      local off = not answers.plugins[p.key]
      if p.setting then
        if (not off) ~= M.plugin_on(p, settings) then
          add(vim.deepcopy(p.setting), not off, p.key .. (off and " off" or " on"))
        end
      elseif off ~= (disable[p.key] == true) then
        add({ "disable_plugins", p.key }, off, p.key .. (off and " off" or " on"))
        for _, linked in ipairs(M.linked_plugins[p.key] or {}) do
          if off ~= (disable[linked] == true) then
            add({ "disable_plugins", linked }, off, linked .. (off and " off" or " on"))
          end
        end
      end
    end
  end
  if answers.format_on_save ~= nil then
    local now = type(cfg.conform) == "table" and cfg.conform.format_on_save
    local on = now ~= nil and now ~= false
    if answers.format_on_save ~= on then
      add(
        { "config", "conform", "format_on_save" },
        answers.format_on_save and vim.deepcopy(M.format_on_save) or false,
        "format on save " .. (answers.format_on_save and "on" or "off")
      )
    end
  end
  return list
end

---Value at `path` in a table.
local function get_path(t, path)
  for _, k in ipairs(path) do
    if type(t) ~= "table" then
      return nil
    end
    t = t[k]
  end
  return t
end

---Run a settings source and check that every change took effect.
local function verify(src, changes)
  local chunk, err = loadstring(src, "=user/settings.lua")
  if not chunk then
    return false, err
  end
  local ok, result = pcall(chunk)
  if not ok then
    return false, tostring(result)
  end
  for _, c in ipairs(changes) do
    if not vim.deep_equal(get_path(result, c.path), c.value) then
      return false, table.concat(c.path, ".") .. " did not take effect"
    end
  end
  return true
end

---New content for the settings file. Returns content, mode ("in_place" or
---"block") or nil and an error.
---@param src string current file content (or the example)
local function to_v3_change(c)
  local p = c.path
  if #p == 1 and p[1] == "languages" then
    return { path = { "languages", "enabled" }, value = c.value, label = c.label }
  elseif p[1] == "config" then
    if #p == 2 and p[2] == "colorscheme" then
      return { path = { "ui", "colorscheme" }, value = c.value, label = c.label }
    elseif #p == 2 and p[2] == "picker" then
      return { path = { "ui", "picker" }, value = c.value, label = c.label }
    elseif #p == 3 and p[2] == "sessions" and p[3] == "enabled" then
      return { path = { "editor", "sessions", "enabled" }, value = c.value, label = c.label }
    elseif #p == 3 and p[2] == "extras" then
      return { path = { "extras", p[3] }, value = c.value, label = c.label }
    elseif #p == 3 and p[2] == "conform" and p[3] == "format_on_save" then
      return { path = { "plugins", "opts", "conform", "format_on_save" }, value = c.value, label = c.label }
    end
  elseif p[1] == "disable_plugins" and #p == 2 then
    local k = p[2]
    local val = c.value
    if type(val) == "boolean" then
      val = not val
    end
    if k == "smooth_scroll" then
      return { path = { "ui", "smooth_scroll" }, value = val, label = c.label }
    elseif k == "better_escape" then
      return { path = { "editor", "better_escape" }, value = val, label = c.label }
    elseif k == "lspsaga" then
      return { path = { "lsp", "lspsaga" }, value = val, label = c.label }
    else
      return { path = { "plugins", "enabled", k }, value = val, label = c.label }
    end
  end
  return c
end

local function is_v3_source(src)
  local fn = loadstring(src)
  if not fn then
    return false
  end
  local ok, tbl = pcall(fn)
  return ok and require("codeart.schema_v3").is_v3(tbl)
end

---@param changes { path: string[], value: any }[]
function M.render(src, changes)
  local use_v3 = is_v3_source(src)
  local mapped = {}
  for i, c in ipairs(changes) do
    mapped[i] = use_v3 and to_v3_change(c) or c
  end
  changes = mapped
  local new, err = src, nil
  for _, c in ipairs(changes) do
    new, err = edit.set(new, c.path, c.value)
    if not new then
      break
    end
  end
  if new then
    local ok, why = verify(new, changes)
    if ok then
      return new, "in_place"
    end
    err = why
  end
  local values = {}
  for _, c in ipairs(changes) do
    local t = values
    for i = 1, #c.path - 1 do
      t[c.path[i]] = t[c.path[i]] or {}
      t = t[c.path[i]]
    end
    t[c.path[#c.path]] = c.value
  end
  local block, berr = edit.apply_block(src, values)
  if not block then
    return nil, "could not update the file: " .. tostring(err) .. "; " .. tostring(berr)
  end
  local ok, why = verify(block, changes)
  if not ok then
    return nil, "could not update the file: " .. tostring(why)
  end
  return block, "block", err
end

---Show `content` in a read-only preview window (UI only). Returns a closer.
local function show_preview(content, path)
  if #vim.api.nvim_list_uis() == 0 then
    return function() end
  end
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(content, "\n", { plain = true }))
  vim.bo[buf].filetype = "lua"
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"
  pcall(vim.api.nvim_buf_set_name, buf, path .. " (CodeArtSetup preview)")
  local prev = vim.api.nvim_get_current_win()
  vim.cmd("botright vsplit")
  local win = vim.api.nvim_get_current_win()
  vim.api.nvim_win_set_buf(win, buf)
  vim.api.nvim_set_current_win(prev)
  return function()
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end
end

---Start the wizard.
---@param opts? { select?: function, on_done?: fun(result: table) }
function M.run(opts)
  opts = opts or {}
  local select = opts.select or vim.ui.select
  local uc, settings = context()
  local answers = { theme_before = vim.g.colors_name }
  local function done(result)
    if opts.on_done then
      opts.on_done(result)
    end
    return result
  end
  local function cancel()
    if answers.theme_before and vim.g.colors_name ~= answers.theme_before then
      M.apply_theme(answers.theme_before)
    end
    notify("CodeArtSetup cancelled. Nothing was changed.")
    done({ status = "cancelled" })
  end

  local languages = require("codeart.languages")
  local pack_items = {}
  for _, name in ipairs(languages.available) do
    local pack = languages.get(name)
    local desc = pack and pack.description
    pack_items[#pack_items + 1] = { key = name, label = name .. (desc and desc ~= name and ("  " .. desc) or "") }
  end
  -- Start from the active packs (aliases such as "py" already resolved).
  answers.languages_before = vim.deepcopy(languages.names or {})
  local selected_langs = {}
  for _, name in ipairs(answers.languages_before) do
    selected_langs[name] = true
  end

  local function finish()
    local changes = M.changes(answers, settings)
    if #changes == 0 then
      notify("CodeArtSetup: your answers match your current settings, so nothing was changed.")
      return done({ status = "unchanged", changes = changes })
    end
    local exists = vim.uv.fs_stat(uc.user_file) ~= nil
    local src = read_file(uc.user_file) or read_file(uc.example_file) or "return {}\n"
    local content, mode, why = M.render(src, changes)
    if not content then
      notify("CodeArtSetup: " .. tostring(mode) .. ". Nothing was changed.", vim.log.levels.ERROR)
      return done({ status = "error", reason = mode })
    end
    local close_preview = show_preview(content, uc.user_file)
    local summary = vim.tbl_map(function(c)
      return c.label
    end, changes)
    select({ "Write user/settings.lua", "Cancel" }, {
      prompt = "Write these changes? " .. table.concat(summary, "; "),
    }, function(_, idx)
      close_preview()
      if idx ~= 1 then
        return cancel()
      end
      vim.fn.mkdir(uc.user_dir, "p")
      local backup
      if exists then
        backup = uc.user_file .. ".bak"
        local ok, err = write_file(backup, src)
        if not ok then
          notify("CodeArtSetup: could not write the backup " .. backup .. ": " .. tostring(err), vim.log.levels.ERROR)
          return done({ status = "error", reason = "backup failed" })
        end
      end
      local ok, err = write_file(uc.user_file, content)
      if not ok then
        notify("CodeArtSetup: could not write " .. uc.user_file .. ": " .. tostring(err), vim.log.levels.ERROR)
        return done({ status = "error", reason = "write failed" })
      end
      notify(
        "Wrote "
          .. vim.fn.fnamemodify(uc.user_file, ":~")
          .. (backup and (" (your old file is in " .. vim.fn.fnamemodify(backup, ":t") .. ")") or "")
          .. (mode == "block" and ".\nThe changes are in a CodeArtSetup block at the top of the file (" .. tostring(why) .. ")." or ".")
          .. "\nRestart Neovim to apply them."
      )
      done({ status = "written", content = content, backup = backup, mode = mode, changes = changes })
    end)
  end

  local function ask_format()
    local now = type(settings.config.conform) == "table" and settings.config.conform.format_on_save
    single_select(
      select,
      "Format files when you save them?",
      {
        { label = "Yes, format on save", value = true },
        { label = "No", value = false },
      },
      now ~= nil and now ~= false,
      function(value, picked)
        if not picked then
          return cancel()
        end
        answers.format_on_save = value
        finish()
      end
    )
  end

  local function ask_plugins()
    local on = {}
    for _, p in ipairs(M.optional_plugins) do
      on[p.key] = M.plugin_on(p, settings)
    end
    multi_select(select, "Optional plugins", M.optional_plugins, on, function(result)
      if not result then
        return cancel()
      end
      answers.plugins = result
      ask_format()
    end)
  end

  local function ask_tree()
    single_select(
      select,
      "File tree",
      {
        { label = "neo-tree (<leader>e)", value = "neo-tree" },
        { label = "None", value = "none" },
      },
      settings.disable_plugins.neo_tree and "none" or "neo-tree",
      function(value)
        if not value then
          return cancel()
        end
        answers.file_tree = value
        ask_plugins()
      end
    )
  end

  local function ask_picker()
    single_select(
      select,
      "Picker for finding files, text and more",
      {
        { label = "Telescope", value = "telescope" },
        { label = "snacks.nvim picker", value = "snacks" },
      },
      settings.config.picker or "telescope",
      function(value)
        if not value then
          return cancel()
        end
        answers.picker = value
        ask_tree()
      end
    )
  end

  local function ask_theme()
    local themes = M.themes()
    M.select_theme(themes, settings.config.colorscheme or vim.g.colors_name, select, function(name)
      if not name then
        return cancel()
      end
      answers.theme = name
      ask_picker()
    end)
  end

  multi_select(select, "Languages", pack_items, selected_langs, function(result)
    if not result then
      return cancel()
    end
    -- Keep the user's order for packs that stay, then the new ones.
    local list = {}
    for _, name in ipairs(answers.languages_before) do
      if result[name] and not vim.tbl_contains(list, name) then
        list[#list + 1] = name
      end
    end
    for _, item in ipairs(pack_items) do
      if result[item.key] and not vim.tbl_contains(list, item.key) then
        list[#list + 1] = item.key
      end
    end
    answers.languages = list
    ask_theme()
  end)
end

return M
