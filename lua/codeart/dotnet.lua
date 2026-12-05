-- Helpers for the .NET SDK. Used by the csharp pack when easy-dotnet.nvim
-- starts its server: mise, asdf and similar shims put a stub `dotnet` first
-- on PATH, and that server then cannot find the SDK unless DOTNET_ROOT
-- points at the real install.

local M = {}

---The .NET SDK install directory from `dotnet --list-sdks` output (the
---directory that contains `sdk/` and the `dotnet` muxer). When several
---SDKs are listed, the last one is used (the list is sorted by version).
---nil when the output has no usable path.
---@param output string
---@return string?
function M.root_from_list_sdks(output)
  local root
  for line in output:gmatch("[^\r\n]+") do
    local sdk = line:match("%[(.-)%]")
    if sdk and sdk ~= "" then
      root = vim.fs.dirname(sdk)
    end
  end
  return root
end

---Set vim.env.DOTNET_ROOT from `dotnet --list-sdks` when it is unset, so
---easy-dotnet's server can find the SDK behind a version-manager shim.
---Does nothing when DOTNET_ROOT is already set, `dotnet` is missing, or
---the path does not contain a `dotnet` muxer.
---@return string? the root that was set or already present
function M.ensure_root()
  local existing = vim.env.DOTNET_ROOT
  if existing and existing ~= "" then
    return existing
  end
  if vim.fn.executable("dotnet") ~= 1 then
    return nil
  end
  local out = vim.fn.system({ "dotnet", "--list-sdks" })
  if vim.v.shell_error ~= 0 then
    return nil
  end
  local root = M.root_from_list_sdks(out)
  if not root then
    return nil
  end
  local muxer = vim.fs.joinpath(root, vim.fn.has("win32") == 1 and "dotnet.exe" or "dotnet")
  if not vim.uv.fs_stat(muxer) then
    return nil
  end
  vim.env.DOTNET_ROOT = root
  return root
end

return M
