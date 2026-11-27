-- Item groups dispatch through their action owners.
local glyphs = require("orbit.modules.icons.glyphs")
local M = {}

---Join a glyph and its text with the menu spacing.
---@param glyph string
---@param text string
---@return string
local function label(glyph, text)
  return glyph .. "  " .. text
end

---@class Orbit.MenuSource
---@field win integer
---@field buf integer

---@class Orbit.MenuTreeNode
---@field absolute_path string
---@field name string
---@field type string

---@class Orbit.MenuItem
---@field name string
---@field cmd? fun()
---@field rtxt? string
---@field hl? string
---@field keybind? string
---@field items? Orbit.MenuItem[]

---@param source Orbit.MenuSource
---@param action fun()
---@return fun()
local function deferred(source, action)
  return function()
    local runtime = require("orbit.modules.menu.runtime")
    runtime.close()
    vim.schedule(function()
      if
        not vim.api.nvim_win_is_valid(source.win)
        or not vim.api.nvim_buf_is_valid(source.buf)
        or vim.api.nvim_win_get_buf(source.win) ~= source.buf
      then
        return
      end

      local ok, err = pcall(function()
        vim.api.nvim_set_current_win(source.win)
        action()
      end)
      if not ok then
        vim.notify(tostring(err), vim.log.levels.ERROR, { title = "Context Menu" })
      end
    end)
  end
end

---@param source Orbit.MenuSource
---@return fun(glyph: string, text: string, lhs: string, hl?: string): Orbit.MenuItem
local function key_items(source)
  return function(glyph, text, lhs, hl)
    return {
      name = label(glyph, text),
      rtxt = lhs,
      hl = hl,
      cmd = deferred(source, function()
        local keys = lhs
          :gsub("<leader>", function()
            return vim.g.mapleader or "\\"
          end)
          :gsub("<localleader>", function()
            return vim.g.maplocalleader or "\\"
          end)
        vim.api.nvim_feedkeys(vim.keycode(keys), "m", false)
      end),
    }
  end
end

---@param source Orbit.MenuSource
---@return Orbit.MenuItem[]
function M.general(source)
  local config = assert(require("orbit").get_config())
  local item = key_items(source)
  return {
    item(glyphs.save, "Save File", config.modules.corekeys.save, "ExGreen"),
    item(glyphs.copy_file, "Copy Whole File", "<C-c>", "ExBlue"),
    item(glyphs.format, "Format File", config.modules.formatter.key, "ExYellow"),

    { name = "separator" },

    {
      name = label(glyphs.code, "Code"),
      keybind = "c",
      hl = "ExBlue",
      items = {
        item(glyphs.code_action, "Code Action", "<leader>ca", "ExYellow"),
        item(glyphs.rename, "Rename Symbol", "<leader>cr", "ExBlue"),
        item(glyphs.definition, "Go to Definition", "gd"),
        item(glyphs.declaration, "Go to Declaration", "gD"),
        item(glyphs.implementation, "Go to Implementation", "gI"),
        item(glyphs.type_definition, "Go to Type Definition", "gy"),
        item(glyphs.references, "Find References", "gR"),
        item(glyphs.line_diagnostics, "Show Diagnostic", "<leader>cd", "ExYellow"),
        item(glyphs.comment, "Toggle Comment", "<leader>/"),
      },
    },
    {
      name = label(glyphs.search, "Find"),
      keybind = "f",
      hl = "ExBlue",
      items = {
        item(glyphs.find_files, "Files", "<leader>ff"),
        item(glyphs.git_files, "Git Files", "<leader>fg"),
        item(glyphs.history, "Recent Files", "<leader>fr"),
        item(glyphs.buffer_list, "Buffers", "<leader>bb"),
        item(glyphs.buffer_lines, "Buffer Lines", "<leader>sb"),
        item(glyphs.grep, "Grep Files", "<leader>sg"),
        item(glyphs.workspace_diagnostics, "Diagnostics", "<leader>xx", "ExYellow"),
        item(glyphs.buffer_diagnostics, "Buffer Diagnostics", "<leader>xX", "ExYellow"),
        item(glyphs.config_file, "Config Files", "<leader>fc"),
      },
    },
    {
      name = label(glyphs.buffer, "Buffer"),
      keybind = "b",
      hl = "ExYellow",
      items = {
        item(glyphs.new_buffer, "New Buffer", "<leader>bn", "ExGreen"),
        item(glyphs.next_buffer, "Next Buffer", "<Tab>"),
        item(glyphs.previous_buffer, "Previous Buffer", "<S-Tab>"),
        item(glyphs.close_buffer, "Close Buffer", "<leader>bd", "ExRed"),
        item(glyphs.close_other_buffers, "Close Other Buffers", "<leader>bD", "ExRed"),
        item(glyphs.project_root, "Set Cwd to File Root", "<leader>fd"),
      },
    },
    {
      name = label(glyphs.terminal, "Terminal"),
      keybind = "t",
      hl = "ExGreen",
      items = {
        item(glyphs.terminal_horizontal, "New Horizontal Terminal", "<leader>th"),
        item(glyphs.terminal_vertical, "New Vertical Terminal", "<leader>tv"),
        item(glyphs.terminal_horizontal, "Toggle Horizontal Terminal", "<M-h>"),
        item(glyphs.terminal_vertical, "Toggle Vertical Terminal", "<M-v>"),
        item(glyphs.terminal_float, "Toggle Floating Terminal", "<M-i>"),
      },
    },
    {
      name = label(glyphs.ui, "Tools"),
      keybind = "u",
      hl = "ExYellow",
      items = {
        item(glyphs.dashboard, "Dashboard", "<leader>uD"),
        item(glyphs.notifications, "Notification History", "<leader>un"),
        item(glyphs.tools, "Hangar", config.modules.mason.hangar.key),
        item(glyphs.settings, "Settings", "<leader>uc"),
        item(glyphs.colorscheme, "Theme Picker", "<leader>ut", "ExBlue"),
        item(glyphs.reload, "Reload Theme", "<leader>ur"),
        item(glyphs.lazygit, "LazyGit", "<leader>gg", "ExGreen"),
      },
    },
  }
end

---@param source Orbit.MenuSource
---@return Orbit.MenuItem[]
function M.tree(source)
  local winid = source.win
  ---@param glyph string
  ---@param text string
  ---@param lhs string
  ---@param action fun()
  ---@param hl? string
  ---@return Orbit.MenuItem
  local function action_item(glyph, text, lhs, action, hl)
    return { name = label(glyph, text), rtxt = lhs, hl = hl, cmd = deferred(source, action) }
  end
  local api = require("nvim-tree.api")
  local node = vim.api.nvim_win_call(winid, api.tree.get_node_under_cursor)

  ---@param action fun(node: Orbit.MenuTreeNode)
  ---@return fun()
  local function node_action(action)
    return function()
      assert(node, "No tree node under the clicked cursor")
      action(node)
    end
  end

  return {
    action_item(glyphs.open, "Open", "o", node_action(api.node.open.edit), "ExGreen"),
    action_item(
      glyphs.open_preview,
      "Open Preview",
      "<Tab>",
      node_action(api.node.open.preview),
      "ExBlue"
    ),
    action_item(
      glyphs.split_vertical,
      "Open in Vertical Split",
      "<C-v>",
      node_action(api.node.open.vertical)
    ),
    action_item(
      glyphs.split_horizontal,
      "Open in Horizontal Split",
      "<C-x>",
      node_action(api.node.open.horizontal)
    ),
    action_item(glyphs.new_tab, "Open in New Tab", "<C-t>", node_action(api.node.open.tab)),

    { name = "separator" },

    action_item(
      glyphs.create,
      "Create File or Directory",
      "a",
      node_action(api.fs.create),
      "ExGreen"
    ),
    action_item(glyphs.rename, "Rename", "r", node_action(api.fs.rename), "ExYellow"),
    action_item(
      glyphs.rename,
      "Rename without Extension",
      "e",
      node_action(api.fs.rename_basename),
      "ExYellow"
    ),
    action_item(glyphs.trash, "Trash", "D", node_action(api.fs.trash), "ExRed"),
    action_item(glyphs.delete, "Delete", "d", node_action(api.fs.remove), "ExRed"),

    { name = "separator" },

    {
      name = label(glyphs.clipboard, "Clipboard"),
      keybind = "c",
      hl = "ExBlue",
      items = {
        action_item(glyphs.cut, "Cut", "x", node_action(api.fs.cut), "ExYellow"),
        action_item(glyphs.copy, "Copy", "c", node_action(api.fs.copy.node), "ExBlue"),
        action_item(glyphs.paste, "Paste", "p", node_action(api.fs.paste), "ExGreen"),
        action_item(glyphs.move, "Move", "gp", node_action(api.fs.move), "ExYellow"),
      },
    },
    {
      name = label(glyphs.copy_path, "Copy Path"),
      keybind = "y",
      hl = "ExBlue",
      items = {
        action_item(glyphs.filename, "Filename", "y", node_action(api.fs.copy.filename)),
        action_item(glyphs.filename, "Basename", "ge", node_action(api.fs.copy.basename)),
        action_item(glyphs.path, "Relative Path", "Y", node_action(api.fs.copy.relative_path)),
        action_item(glyphs.path, "Absolute Path", "gy", node_action(api.fs.copy.absolute_path)),
      },
    },
    {
      name = label(glyphs.tree, "Tree"),
      keybind = "t",
      hl = "ExYellow",
      items = {
        action_item(glyphs.reload, "Refresh", "R", api.tree.reload, "ExGreen"),
        action_item(glyphs.collapse, "Collapse All", "W", api.tree.collapse_all),
        action_item(glyphs.expand, "Expand All", "E", node_action(api.tree.expand_all)),
        action_item(
          glyphs.dotfiles,
          "Toggle Dotfiles",
          "H",
          api.filter.dotfiles.toggle,
          "ExYellow"
        ),
        action_item(glyphs.help, "Help", "g?", api.tree.toggle_help, "ExBlue"),
        action_item(glyphs.close, "Close", "q", api.tree.close, "ExRed"),
      },
    },
  }
end

return M
