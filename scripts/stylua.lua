-- Run the pinned StyLua. This file holds the only StyLua pin in this repository, so
-- a local check and CI use one version. The first run downloads the release archive.
-- Usage: nvim --headless -u NONE -l scripts/stylua.lua [StyLua arguments]
local VERSION = "2.6.0"
-- The musl builds need no loader of the host, so they also run on NixOS.
---@type table<string, {asset: string, sha256: string}>
local ASSETS = {
  ["linux-x86_64"] = {
    asset = "stylua-linux-x86_64-musl.zip",
    sha256 = "48ee7db28346f96f4bd545e190ab080a88a7b5a664e97649cf5d5c60426f402d",
  },
  ["linux-aarch64"] = {
    asset = "stylua-linux-aarch64-musl.zip",
    sha256 = "278495597e3827417f3af7b9ad38011ad4a5ec725503553160ab69b7301059bb",
  },
  ["windows-x86_64"] = {
    asset = "stylua-windows-x86_64.zip",
    sha256 = "fd13b4014e3b779c244bbc03f2c282e357f15bc526de6a6fa5ecbc447538313c",
  },
}

local windows = vim.fn.has("win32") == 1
-- A directory beside the cache of Neovim, not in it.
local cache = vim.fs.joinpath(vim.fs.dirname(vim.fn.stdpath("cache")), "orbit.nvim")
local directory = vim.fs.joinpath(cache, "stylua-" .. VERSION)
local binary = vim.fs.joinpath(directory, windows and "stylua.exe" or "stylua")

---@param argv string[]
local function run(argv)
  local result = vim.system(argv, { text = true, timeout = 300000 }):wait()
  assert(result.code == 0, table.concat(argv, " ") .. " failed: " .. tostring(result.stderr))
end

local function install()
  local platform = (windows and "windows" or vim.uv.os_uname().sysname:lower())
    .. "-"
    .. vim.uv.os_uname().machine:lower():gsub("^amd64$", "x86_64")
  local release = assert(ASSETS[platform], "no pinned StyLua for " .. platform)
  local work = directory .. "." .. vim.uv.os_getpid()
  local archive = vim.fs.joinpath(work, release.asset)
  assert(vim.fn.mkdir(work, "p") == 1, "cannot create " .. work)

  local ok, err = pcall(function()
    run({
      "curl",
      "--fail",
      "--location",
      "--silent",
      "--show-error",
      "--retry",
      "3",
      "--max-time",
      "60",
      "--output",
      archive,
      ("https://github.com/JohnnyMorganz/StyLua/releases/download/v%s/%s"):format(
        VERSION,
        release.asset
      ),
    })
    local file = assert(io.open(archive, "rb"))
    local content = file:read("*a")
    file:close()
    assert(vim.fn.sha256(content) == release.sha256, "StyLua archive checksum mismatch")

    -- The tar of Windows reads zip archives. GNU tar does not.
    run(windows and { "tar", "-xf", archive, "-C", work } or { "unzip", "-q", archive, "-d", work })
    assert(vim.uv.fs_unlink(archive))
    assert(vim.uv.fs_chmod(vim.fs.joinpath(work, vim.fs.basename(binary)), 493))

    -- The rename is last, so an interrupted run leaves no partial tool.
    local renamed, reason = vim.uv.fs_rename(work, directory)
    assert(renamed or vim.uv.fs_stat(binary), reason)
  end)
  vim.fn.delete(work, "rf")
  assert(ok, err)
end

if not vim.uv.fs_stat(binary) then
  install()
end

local argv = { binary }
vim.list_extend(argv, arg)
local result = vim.system(argv, { text = true }):wait()
io.stdout:write(result.stdout or "")
io.stderr:write(result.stderr or "")
os.exit(result.code)
