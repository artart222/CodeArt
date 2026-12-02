-- neotest: adapters from the active language packs, then config.neotest.
local neotest = require("codeart.utils").safe_require("neotest")
if not neotest then
  return
end

local function notify(msg)
  vim.notify(msg, vim.log.levels.WARN, { title = "CodeArt" })
end

local adapters = {}
for _, entry in ipairs(require("codeart.languages").get_tools().test) do
  local ok, result = pcall(entry.adapter)
  if not ok then
    notify(string.format("The %s pack's test adapter failed to load:\n%s", entry.name, tostring(result)))
  elseif type(result) == "table" and vim.islist(result) then
    vim.list_extend(adapters, result)
  elseif result then
    adapters[#adapters + 1] = result
  end
end

local opts = {
  adapters = adapters,
  -- Results next to the tests, not in a window that opens on its own.
  status = { virtual_text = true, signs = true },
  output = { open_on_run = false },
  quickfix = { enabled = true, open = false },
  floating = { border = "single" },
}

-- config.neotest is merged over these; its `adapters` are added to the
-- pack adapters instead of replacing them.
local user = vim.deepcopy(require("codeart.settings").config.neotest or {})
local extra = user.adapters
user.adapters = nil
user.adapter_options = nil -- read by the packs (languages/util.lua)
opts = vim.tbl_deep_extend("force", opts, user)
if type(extra) == "table" then
  vim.list_extend(opts.adapters, extra)
end

neotest.setup(opts)

return neotest
