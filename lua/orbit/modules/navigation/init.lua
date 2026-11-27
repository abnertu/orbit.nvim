local glyphs = require("orbit.modules.icons.glyphs")
local M = {}
---@type Orbit.NavigationOptions?
local accepted
local subscribed = false

---@class Orbit.NavigationOptions # Oil and nvim-tree file explorers.
---@field enabled? boolean @default(true) @restart(true) # Enable explorer integrations.
---@field oil? boolean @default(true) @restart(true) # Enable Oil floating explorer.
---@field tree? boolean @default(true) @restart(true) # Enable nvim-tree.
---@field delete_to_trash? boolean @default(true) @restart(true) # Move Oil deletions to trash.
---@field tree_width? integer @default(40) @minimum(10) @maximum(200) @restart(true) # Tree window width.
---@field sync_root? boolean @default(true) @restart(true) # Synchronize tree root with cwd.
---@field harpoon? boolean @default(true) @restart(true) # Enable Harpoon buffer navigation.
---@field harpoon_short_path_length? integer @default(8) @minimum(1) @maximum(128) @restart(true) # Harpoon display path segment limit.

---@return Orbit.NavigationOptions?
function M.capture()
  return accepted and vim.deepcopy(accepted) or nil
end

---@param snapshot Orbit.NavigationOptions?
function M.restore(snapshot)
  accepted = snapshot and vim.deepcopy(snapshot) or nil
end

---@param opts? Orbit.NavigationOptions
function M.setup(opts)
  accepted = require("orbit.config").resolve_module("navigation", opts)
end

---@param c Orbit.NavigationOptions
---@return oil.SetupOpts
local function oil_options(c)
  return {
    default_file_explorer = false,
    delete_to_trash = c.delete_to_trash,
    keymaps = {
      ["<C-h>"] = false,
      ["<C-l>"] = false,
      ["<C-p>"] = false,
      ["-"] = false,
      ["s"] = { "<cmd>write<CR>", mode = "n", desc = "Apply changes" },
      ["R"] = "actions.refresh",
      ["H"] = "actions.toggle_hidden",
      ["."] = "actions.cd",
      ["<BS>"] = "actions.parent",
      [";"] = { ":", mode = "n", desc = "Enter command mode" },
    },
    float = {
      max_width = 0.9,
      max_height = 0.9,
      border = "rounded",
      preview_split = "right",
    },
  }
end

-- Resize keys act on the tree only; elsewhere the keys keep their meaning.
---@param buffer integer
local function tree_attach(buffer)
  local api = require("nvim-tree.api")
  api.map.on_attach.default(buffer)
  vim.keymap.set("n", "<C-Right>", function()
    api.tree.resize({ relative = 5 })
  end, { buffer = buffer, silent = true, desc = "Widen file tree" })
  vim.keymap.set("n", "<C-Left>", function()
    api.tree.resize({ relative = -5 })
  end, { buffer = buffer, silent = true, desc = "Shrink file tree" })
end

---@param c Orbit.NavigationOptions
---@return nvim_tree.config
local function tree_options(c)
  local windows = vim.fn.has("win32") == 1
  return {
    filesystem_watchers = { enable = not windows },
    auto_reload_on_write = false,
    reload_on_bufenter = false,
    filters = { dotfiles = false },
    disable_netrw = true,
    hijack_cursor = true,
    sync_root_with_cwd = c.sync_root,
    update_focused_file = { enable = true, update_root = { enable = false } },
    view = { width = c.tree_width, preserve_window_proportions = true, signcolumn = "no" },
    renderer = {
      root_folder_label = false,
      highlight_git = "all",
      highlight_diagnostics = "all",
      indent_markers = { enable = true },
      icons = {
        glyphs = {
          default = "󰈚",
          folder = {
            default = "",
            empty = "",
            empty_open = "",
            open = "",
            symlink = "",
          },
          git = { unstaged = "󰄱", staged = "󰱒", unmerged = "" },
        },
        diagnostics_placement = "right_align",
      },
    },
    diagnostics = {
      enable = true,
      icons = { error = " ", warning = " ", hint = " ", info = " " },
    },
    git = { enable = false, timeout = 200 },
    on_attach = tree_attach,
  }
end

---@param opts nvim_tree.config
local function setup_tree(opts)
  require("nvim-tree").setup(opts)
  local watching = opts.filesystem_watchers.enable
  local refresh = require("orbit.modules.navigation.tree_refresh")
  if not watching then
    refresh.attach()
  end

  if subscribed then
    return
  end

  local api = require("nvim-tree.api")
  api.events.subscribe(api.events.Event.FileCreated, function()
    vim.api.nvim_exec_autocmds("User", { pattern = "CreateFile", modeline = false })
  end)
  if not watching then
    api.events.subscribe(api.events.Event.TreeOpen, refresh.request)
  end

  subscribed = true
end

---@return LazySpec
function M.spec()
  if not accepted or not accepted.enabled then
    return {}
  end

  local c = vim.deepcopy(accepted)
  ---@type LazySpec
  local specs = {}
  if c.oil then
    specs[#specs + 1] = {
      "stevearc/oil.nvim",
      cmd = "Oil",
      event = "VeryLazy",
      keys = {
        {
          "-",
          function()
            require("oil").toggle_float(nil, { preview = {} })
          end,
          desc = "Toggle Oil float",
        },
      },
      opts = oil_options(c),
    }
  end

  if c.tree then
    specs[#specs + 1] = {
      "nvim-tree/nvim-tree.lua",
      keys = {
        { "<C-n>", "<cmd>NvimTreeToggle<CR>", desc = "Toggle file tree" },
        {
          "<leader>fe",
          "<cmd>NvimTreeFocus<CR>",
          desc = "Focus file tree",
          icon = glyphs.file_tree,
        },
        {
          "<leader>fn",
          function()
            require("nvim-tree.api").fs.create()
          end,
          desc = "New file in tree",
          icon = glyphs.new_file,
        },
      },
      opts = tree_options(c),
      ---@param _ LazyPlugin
      ---@param opts nvim_tree.config
      config = function(_, opts)
        setup_tree(opts)
      end,
    }
  end

  if c.harpoon then
    specs[#specs + 1] = {
      "Orbit-Lua/harpoon",
      branch = "harpoon2",
      dependencies = { "nvim-lua/plenary.nvim" },
      keys = {
        {
          "<C-e>",
          function()
            local h = require("harpoon")
            h.ui:toggle_quick_menu(h:list())
          end,
          desc = "Harpoon menu",
        },
        {
          "<M-S-p>",
          function()
            require("harpoon"):list():prev()
          end,
          desc = "Previous Harpoon item",
        },
        {
          "<M-S-n>",
          function()
            require("harpoon"):list():next()
          end,
          desc = "Next Harpoon item",
        },
        {
          "<leader>ba",
          function()
            require("harpoon"):list():add()
          end,
          desc = "Add buffer to Harpoon",
          icon = glyphs.harpoon_add,
        },
      },
      config = function()
        require("orbit.modules.navigation.harpoon").setup(c.harpoon_short_path_length)
      end,
    }
  end

  return specs
end

return M
