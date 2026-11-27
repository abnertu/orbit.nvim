return {
  {
    "<leader>uD",
    function()
      require("snacks").dashboard()
    end,
    desc = "Dashboard",
  },
  {
    "<leader>un",
    function()
      require("snacks").picker.notifications()
    end,
    desc = "Notification history",
  },

  -- find
  {
    "<leader>bd",
    function()
      require("orbit.modules.keymaps.buffer_actions").close_current()
    end,
    desc = "Close buffer",
  },
  {
    "<leader>bb",
    function()
      require("snacks").picker.buffers()
    end,
    desc = "Find buffers",
  },
  {
    "<leader>fc",
    function()
      require("snacks").picker.files({ cwd = vim.fn.stdpath("config") })
    end,
    desc = "Find config file",
  },
  {
    "<leader>ff",
    function()
      require("snacks").picker.files()
    end,
    desc = "Find files",
  },
  {
    "<leader>fg",
    function()
      require("snacks").picker.git_files()
    end,
    desc = "Find Git files",
  },
  {
    "<leader>fp",
    function()
      require("snacks").picker.projects()
    end,
    desc = "Projects",
  },
  {
    "<leader>fr",
    function()
      require("snacks").picker.recent()
    end,
    desc = "Recent files",
  },

  -- git
  {
    "<leader>gb",
    function()
      require("snacks").picker.git_branches()
    end,
    desc = "Git branches",
  },
  {
    "<leader>gl",
    function()
      require("snacks").picker.git_log()
    end,
    desc = "Git log",
  },
  {
    "<leader>gL",
    function()
      require("snacks").picker.git_log_line()
    end,
    desc = "Git log line",
  },
  {
    "<leader>gs",
    function()
      require("snacks").picker.git_status()
    end,
    desc = "Git status",
  },
  {
    "<leader>gS",
    function()
      require("snacks").picker.git_stash()
    end,
    desc = "Git stash",
  },
  {
    "<leader>gd",
    function()
      require("snacks").picker.git_diff()
    end,
    desc = "Git diff (hunks)",
  },
  {
    "<leader>gf",
    function()
      require("snacks").picker.git_log_file()
    end,
    desc = "Git log file",
  },

  -- grep
  {
    "<leader>sb",
    function()
      require("snacks").picker.lines()
    end,
    desc = "Buffer lines",
  },
  {
    "<leader>sB",
    function()
      require("snacks").picker.grep_buffers()
    end,
    desc = "Grep open buffers",
  },
  {
    "<leader>sg",
    function()
      require("snacks").picker.grep()
    end,
    desc = "Grep files",
  },
  {
    "<leader>sw",
    function()
      require("snacks").picker.grep_word()
    end,
    desc = "Grep selection or word",
    mode = { "n", "x" },
  },

  -- search
  {
    '<leader>s"',
    function()
      require("snacks").picker.registers()
    end,
    desc = "Registers",
  },
  {
    "<leader>s/",
    function()
      require("snacks").picker.search_history()
    end,
    desc = "Search history",
  },
  {
    "<leader>sa",
    function()
      require("snacks").picker.autocmds()
    end,
    desc = "Autocmds",
  },
  {
    "<leader>sc",
    function()
      require("snacks").picker.command_history()
    end,
    desc = "Command history",
  },
  {
    "<leader>sC",
    function()
      require("snacks").picker.commands()
    end,
    desc = "Commands",
  },
  {
    "<leader>sd",
    function()
      require("snacks").picker.diagnostics()
    end,
    desc = "Diagnostics",
  },
  {
    "<leader>sD",
    function()
      require("snacks").picker.diagnostics_buffer()
    end,
    desc = "Buffer diagnostics",
  },
  {
    "<leader>sh",
    function()
      require("snacks").picker.highlights()
    end,
    desc = "Highlights",
  },
  {
    "<leader>sH",
    function()
      require("snacks").picker.highlights({ pattern = "hl_group:^Snacks" })
    end,
    desc = "Snacks highlights",
  },
  {
    "<leader>si",
    function()
      require("snacks").picker.icons()
    end,
    desc = "Icons",
  },
  {
    "<leader>sj",
    function()
      require("snacks").picker.jumps()
    end,
    desc = "Jumps",
  },
  {
    "<leader>sk",
    function()
      require("snacks").picker.keymaps()
    end,
    desc = "Keymaps",
  },
  {
    "<leader>sl",
    function()
      require("snacks").picker.loclist()
    end,
    desc = "Location list",
  },
  {
    "<leader>s'",
    function()
      require("snacks").picker.marks()
    end,
    desc = "Marks",
  },
  {
    "<leader>sM",
    function()
      require("snacks").picker.man()
    end,
    desc = "Man pages",
  },
  {
    "<leader>sp",
    function()
      require("snacks").picker.lazy()
    end,
    desc = "Plugin specs",
  },
  {
    "<leader>sq",
    function()
      require("snacks").picker.qflist()
    end,
    desc = "Quickfix list",
  },
  {
    "<leader>sR",
    function()
      require("snacks").picker.resume()
    end,
    desc = "Resume picker",
  },
  {
    "<leader>su",
    function()
      require("snacks").picker.undo()
    end,
    desc = "Undo history",
  },

  -- other
  {
    "<leader>gg",
    function()
      require("snacks").lazygit()
    end,
    desc = "Lazygit",
  },
}
