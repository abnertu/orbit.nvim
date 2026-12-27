local glyphs = require("orbit.modules.icons.glyphs")
local M = {}
---@type Orbit.GitOptions?
local accepted

---@class Orbit.GitMarks # Marker text for unstaged changes.
---@field add? string @default("▎") # Added line marker.
---@field change? string @default("▎") # Changed line marker.
---@field delete? string @default("") # Deleted line marker.
---@field topdelete? string @default("") # Top-deleted line marker.
---@field changedelete? string @default("▎") # Changed-and-deleted marker.
---@field untracked? string @default("▎") # Untracked line marker.

---@class Orbit.GitStaged # Marker text for staged changes.
---@field add? string @default(" ") # Staged addition marker.
---@field change? string @default(" ") # Staged modification marker.
---@field delete? string @default(" ") # Staged deletion marker.
---@field topdelete? string @default("") # Staged top-deletion marker.
---@field changedelete? string @default("▎") # Staged changed-and-deleted marker.

---@class Orbit.GitOptions # Lazy gitsigns integration.
---@field enabled? boolean @default(true) @restart(true) # Include gitsigns in the plugin specs.
---@field marks? Orbit.GitMarks @default({}) @restart(true) # Unstaged change markers.
---@field staged? Orbit.GitStaged @default({}) @restart(true) # Staged change markers.

---@return Orbit.GitOptions?
function M.capture()
  return accepted and vim.deepcopy(accepted) or nil
end

---@param snapshot Orbit.GitOptions?
function M.restore(snapshot)
  accepted = snapshot and vim.deepcopy(snapshot) or nil
end

---@param opts? Orbit.GitOptions
function M.setup(opts)
  accepted = require("orbit.config").resolve_module("git", opts)
end

---@param marks Orbit.GitMarks|Orbit.GitStaged
---@return table<string, Gitsigns.SignConfig>
local function translate(marks)
  local signs = {}
  for name, text in pairs(marks) do
    signs[name] = { text = text }
  end

  return signs
end

---Return only the Lazy declaration; do not load gitsigns during setup.
---@return LazySpec
function M.spec()
  if not accepted or not accepted.enabled then
    return {}
  end

  local config = vim.deepcopy(accepted)
  return {
    {
      "lewis6991/gitsigns.nvim",
      event = "User FilePost",
      keys = {
        {
          "]h",
          function()
            require("gitsigns").nav_hunk("next")
          end,
          desc = "Next hunk",
        },
        {
          "[h",
          function()
            require("gitsigns").nav_hunk("prev")
          end,
          desc = "Previous hunk",
        },
        {
          "<leader>ghs",
          function()
            require("gitsigns").stage_hunk()
          end,
          desc = "Stage hunk",
          icon = glyphs.stage,
        },
        {
          "<leader>ghs",
          function()
            require("gitsigns").stage_hunk({ vim.fn.line("v"), vim.fn.line(".") })
          end,
          mode = "x",
          desc = "Stage hunk",
          icon = glyphs.stage,
        },
        {
          "<leader>ghr",
          function()
            require("gitsigns").reset_hunk()
          end,
          desc = "Reset hunk",
          icon = glyphs.reset,
        },
        {
          "<leader>ghr",
          function()
            require("gitsigns").reset_hunk({ vim.fn.line("v"), vim.fn.line(".") })
          end,
          mode = "x",
          desc = "Reset hunk",
          icon = glyphs.reset,
        },
        {
          "<leader>ghp",
          function()
            require("gitsigns").preview_hunk()
          end,
          desc = "Preview hunk",
          icon = glyphs.preview,
        },
        {
          "<leader>ghb",
          function()
            require("gitsigns").blame_line()
          end,
          desc = "Blame line",
          icon = glyphs.blame,
        },
      },
      ---@type Gitsigns.Config|{}
      opts = {
        signs = translate(config.marks),
        signs_staged = translate(config.staged),
        -- The gitsigns default has no border and covers the cursor line. The ends of
        -- longer buffer lines then look like a part of the preview.
        preview_config = { border = "rounded", row = 1 },
      },
    },
  }
end

return M
