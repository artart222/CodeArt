local overseer = require("codeart.utils").safe_require("overseer")
if not overseer then
  return
end

local opts = {
  task_list = {
    direction = "bottom",
  },
}
local user = require("codeart.settings").config.overseer
if type(user) == "table" then
  opts = vim.tbl_deep_extend("force", opts, user)
end
overseer.setup(opts)

-- go.mod: overseer has no Go provider. `go test` stays on :CodeArtTest.
overseer.register_template({
  name = "go",
  cache_key = function(search)
    return vim.fs.find("go.mod", { upward = true, type = "file", path = search.dir })[1]
  end,
  generator = function(search, cb)
    if vim.fn.executable("go") == 0 then
      return 'Command "go" not found'
    end
    local gomod = vim.fs.find("go.mod", { upward = true, type = "file", path = search.dir })[1]
    if not gomod then
      return "No go.mod found"
    end
    local cwd = vim.fs.dirname(gomod)
    local ret = {}
    for _, c in ipairs({
      { args = { "build", "./..." }, tags = { "BUILD" } },
      { args = { "run", "." }, tags = { "RUN" } },
      { args = { "vet", "./..." } },
    }) do
      table.insert(ret, {
        name = "go " .. table.concat(c.args, " "),
        tags = c.tags,
        builder = function()
          return { cmd = vim.list_extend({ "go" }, c.args), cwd = cwd }
        end,
      })
    end
    cb(ret)
  end,
})

return overseer
