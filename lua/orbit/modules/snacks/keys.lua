local glyphs = require("orbit.modules.icons.glyphs")
return {
  {
    "<leader>uD",
    function()
      require("snacks").dashboard()
    end,
    desc = "Dashboard",
    icon = glyphs.dashboard,
  },
  {
    "<leader>un",
    function()
      require("snacks").picker.notifications()
    end,
    desc = "Notification history",
    icon = glyphs.notifications,
  },

  -- find
  {
    "<leader>bb",
    function()
      require("snacks").picker.buffers()
    end,
    desc = "Find buffers",
    icon = glyphs.buffer_list,
  },
  {
    "<leader>fc",
    function()
      require("snacks").picker.files({ cwd = vim.fn.stdpath("config") })
    end,
    desc = "Find config file",
    icon = glyphs.config_file,
  },
  {
    "<leader>ff",
    function()
      require("snacks").picker.files()
    end,
    desc = "Find files",
    icon = glyphs.find_files,
  },
  {
    "<leader>fg",
    function()
      require("snacks").picker.git_files()
    end,
    desc = "Find Git files",
    icon = glyphs.git_files,
  },
  {
    "<leader>fp",
    function()
      require("snacks").picker.projects()
    end,
    desc = "Projects",
    icon = glyphs.projects,
  },
  {
    "<leader>fr",
    function()
      require("snacks").picker.recent()
    end,
    desc = "Recent files",
    icon = glyphs.history,
  },

  -- git
  {
    "<leader>gb",
    function()
      require("snacks").picker.git_branches()
    end,
    desc = "Git branches",
    icon = glyphs.git_branch,
  },
  {
    "<leader>gl",
    function()
      require("snacks").picker.git_log()
    end,
    desc = "Git log",
    icon = glyphs.git_commit,
  },
  {
    "<leader>gL",
    function()
      require("snacks").picker.git_log_line()
    end,
    desc = "Git log line",
    icon = glyphs.git_line_log,
  },
  {
    "<leader>gs",
    function()
      require("snacks").picker.git_status()
    end,
    desc = "Git status",
    icon = glyphs.git_status,
  },
  {
    "<leader>gS",
    function()
      require("snacks").picker.git_stash()
    end,
    desc = "Git stash",
    icon = glyphs.git_stash,
  },
  {
    "<leader>gd",
    function()
      require("snacks").picker.git_diff()
    end,
    desc = "Git diff (hunks)",
    icon = glyphs.git_diff,
  },
  {
    "<leader>gf",
    function()
      require("snacks").picker.git_log_file()
    end,
    desc = "Git log file",
    icon = glyphs.git_file_log,
  },

  -- grep
  {
    "<leader>sb",
    function()
      require("snacks").picker.lines()
    end,
    desc = "Buffer lines",
    icon = glyphs.buffer_lines,
  },
  {
    "<leader>sB",
    function()
      require("snacks").picker.grep_buffers()
    end,
    desc = "Grep open buffers",
    icon = glyphs.grep_buffers,
  },
  {
    "<leader>sg",
    function()
      require("snacks").picker.grep()
    end,
    desc = "Grep files",
    icon = glyphs.grep,
  },
  {
    "<leader>sw",
    function()
      require("snacks").picker.grep_word()
    end,
    desc = "Grep selection or word",
    icon = glyphs.grep_word,
    mode = { "n", "x" },
  },

  -- search
  {
    '<leader>s"',
    function()
      require("snacks").picker.registers()
    end,
    desc = "Registers",
    icon = glyphs.registers,
  },
  {
    "<leader>s/",
    function()
      require("snacks").picker.search_history()
    end,
    desc = "Search history",
    icon = glyphs.history,
  },
  {
    "<leader>sa",
    function()
      require("snacks").picker.autocmds()
    end,
    desc = "Autocmds",
    icon = glyphs.autocmds,
  },
  {
    "<leader>sc",
    function()
      require("snacks").picker.command_history()
    end,
    desc = "Command history",
    icon = glyphs.command_history,
  },
  {
    "<leader>sC",
    function()
      require("snacks").picker.commands()
    end,
    desc = "Commands",
    icon = glyphs.commands,
  },
  {
    "<leader>sh",
    function()
      require("snacks").picker.highlights()
    end,
    desc = "Highlights",
    icon = glyphs.highlights,
  },
  {
    "<leader>sH",
    function()
      require("snacks").picker.highlights({ pattern = "hl_group:^Snacks" })
    end,
    desc = "Snacks highlights",
    icon = glyphs.snacks_highlights,
  },
  {
    "<leader>si",
    function()
      require("snacks").picker.icons()
    end,
    desc = "Icons",
    icon = glyphs.icons,
  },
  {
    "<leader>sj",
    function()
      require("snacks").picker.jumps()
    end,
    desc = "Jumps",
    icon = glyphs.jumps,
  },
  {
    "<leader>sk",
    function()
      require("snacks").picker.keymaps()
    end,
    desc = "Keymaps",
    icon = glyphs.keymaps,
  },
  {
    "<leader>s'",
    function()
      require("snacks").picker.marks()
    end,
    desc = "Marks",
    icon = glyphs.marks,
  },
  {
    "<leader>sM",
    function()
      require("snacks").picker.man()
    end,
    desc = "Man pages",
    icon = glyphs.manual,
  },
  {
    "<leader>sp",
    function()
      require("snacks").picker.lazy()
    end,
    desc = "Plugin specs",
    icon = glyphs.plugins,
  },
  {
    "<leader>sR",
    function()
      require("snacks").picker.resume()
    end,
    desc = "Resume picker",
    icon = glyphs.resume,
  },
  {
    "<leader>su",
    function()
      require("snacks").picker.undo()
    end,
    desc = "Undo history",
    icon = glyphs.undo,
  },

  -- other
  {
    "<leader>gg",
    function()
      require("snacks").lazygit()
    end,
    desc = "Lazygit",
    icon = glyphs.lazygit,
  },
}
