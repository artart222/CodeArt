local diffview = require("codeart.utils").safe_require("diffview")
if not diffview then
  return
end

diffview.setup(require("codeart.extras").opts("diffview", {
  enhanced_diff_hl = true,
}))

return diffview
