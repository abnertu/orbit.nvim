-- Exercise pinned Snacks dashboard, notifier, and picker behavior.
-- This test intentionally uses network and runs outside hermetic suites.
-- LuaLS cannot type these test doubles, fake plugin shapes or values that earlier assertions check.
---@diagnostic disable: need-check-nil, param-type-mismatch, return-type-mismatch
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)
local lock = dofile(root .. "/tests/support/live_lock.lua")
local directory = vim.fn.tempname() .. " live Snacks with spaces"
-- Messages printed while floats are open can abort headless Neovim.
-- Collect results and print them after every float has closed.
local results = {}

local function run(argv)
  local result = vim.system(argv, { text = true, timeout = 120000 }):wait()
  assert(
    result.code == 0,
    vim.inspect(argv) .. " failed: " .. tostring(result.stderr or result.stdout)
  )
  return result.stdout or ""
end

local ok, err = xpcall(function()
  lock.checkout("snacks.nvim", "folke/snacks.nvim", directory)
  vim.opt.rtp:prepend(directory)
  local theme_path = directory .. "/tokyonight"
  lock.checkout("tokyonight.nvim", "folke/tokyonight.nvim", theme_path)
  vim.opt.rtp:prepend(theme_path)
  -- Keep the default 'lines'. Before 0.13 (neovim c7c0f91990), `nvim -l` does not
  -- resize the screen grid for a new value, and drawing the status line aborts.
  vim.o.columns = 200

  -- Headless Neovim 0.12 can abort in au_cleanup when a tab line is shown
  -- while Snacks opens floating windows. The tab line has its own tests.
  require("orbit").setup({ modules = { tabline = { enabled = false } } })
  assert(package.loaded.snacks == nil, "root setup imported Snacks before Lazy activation")
  local theme = require("orbit.modules.theme").spec()[1]
  theme.config(theme, theme.opts)
  local spec = require("orbit.modules.snacks").spec()[1]
  spec.config(spec, spec.opts)

  -- The startup section reads Lazy statistics; Lazy is outside this boundary.
  package.loaded["lazy.stats"] = {
    stats = function()
      return { startuptime = 12.5, count = 3, loaded = 2 }
    end,
  }
  local header = vim.split(require("orbit.modules.snacks.header"), "\n")
  local layout = { width = 60, gap = 4 } -- The Snacks defaults.

  ---Open the dashboard with a history, and check each row of the rendered buffer.
  ---@param columns integer
  ---@param projects integer
  ---@param files integer Recent files, spread over the projects.
  local function check_dashboard(columns, projects, files)
    local label = ("%d columns, %d projects, %d files"):format(columns, projects, files)
    vim.o.columns = columns
    local history, needles = {}, {}
    for index = 1, files do
      local name = "orbit-project-" .. (index - 1) % projects
      local project = vim.fs.joinpath(directory, "history", label, name)
      if vim.fn.isdirectory(project) == 0 then
        assert(vim.fn.mkdir(project, "p") == 1)
        run({ "git", "init", project })
        needles[#needles + 1] = name
      end

      local file = "orbit-note-" .. index .. ".txt"
      history[index] = vim.fs.joinpath(project, file)
      needles[#needles + 1] = file
      assert(vim.fn.writefile({ "recent" }, history[index]) == 0)
    end

    vim.v.oldfiles = history
    vim.cmd("enew")
    Snacks.dashboard.open()
    assert(vim.wait(5000, function()
      return vim.bo.filetype == "snacks_dashboard"
    end, 20))
    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    local screen = label .. "\n" .. table.concat(lines, "\n")
    local stacked = columns < 2 * layout.width + layout.gap
    local width = stacked and layout.width or 2 * layout.width + layout.gap
    local pane = math.floor((columns - width) / 2) + (stacked and 0 or layout.width + layout.gap)

    -- Beside the header, the cells left of the second pane hold only its lines.
    local box, right, shown = {}, {}, {}
    for row, line in ipairs(lines) do
      local left = vim.trim(vim.fn.strcharpart(line, 0, pane))
      local text = vim.trim(vim.fn.strcharpart(line, pane))
      if stacked then
        left, text = text, text
      end

      local index = #shown + 1
      if left ~= "" and header[index] and left == vim.trim(header[index]) then
        shown[index] = row
        box.first, box.last = box.first or row, row
      else
        assert(
          stacked or left == "",
          ("row %d of the left pane holds %q\n%s"):format(row, left, screen)
        )
        if text ~= "" then
          right.first, right.last = right.first or row, row
        end
      end

      if not stacked and text ~= "" then
        right.first, right.last = right.first or row, row
      end
    end

    assert(#shown == #header, "the header is not complete\n" .. screen)
    vim.list_extend(needles, { "Find File", "New File", "Find Text", "Config", "Quit" })
    needles[#needles + 1] = "2/3 plugins"
    if files > 0 then
      vim.list_extend(needles, { "Recent Files", "Projects" })
    end

    local menu
    for _, needle in ipairs(needles) do
      local found = false
      for _, line in ipairs(lines) do
        local at = line:find(needle, 1, true)
        if at then
          found = true
          local column = vim.api.nvim_strwidth(line:sub(1, at - 1))
          assert(column >= pane, ("%s starts in column %d\n%s"):format(needle, column, screen))
          if needle == "Find File" then
            menu = column
          elseif needle == "New File" or needle == "Quit" then
            assert(column == menu, needle .. " is not below the first key\n" .. screen)
          end
        end
      end
      assert(found, "dashboard is missing " .. needle .. "\n" .. screen)
    end

    if stacked then
      assert(box.last < right.first, "the header is not above the keys\n" .. screen)
      return
    end

    local offset = (box.first + box.last - right.first - right.last) / 2
    local room = right.last - right.first - box.last + box.first
    assert(room < 0 or math.abs(offset) <= 1, ("%s rows off the center\n%s"):format(offset, screen))
    assert(room >= 0 or box.first == right.first, "a short list moved the header\n" .. screen)
    results[#results + 1] = ("  %s: header %d rows, sections %d rows"):format(
      label,
      box.last - box.first + 1,
      right.last - right.first + 1
    )
  end

  for _, columns in ipairs({ 200, 125, 100 }) do
    check_dashboard(columns, 0, 0)
    check_dashboard(columns, 1, 1)
    check_dashboard(columns, 1, 5)
    check_dashboard(columns, 5, 5)
  end

  vim.o.columns = 200
  results[#results + 1] = "PASS real Snacks dashboard renders header and sections"

  Snacks.notify("roslyn: -32000 request cancelled")
  Snacks.notify("Orbit notification kept")
  -- Filtered notifications stay in history but are never displayed.
  local function shown()
    local lines = {}
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_config(win).relative ~= "" then
        local buf = vim.api.nvim_win_get_buf(win)
        vim.list_extend(lines, vim.api.nvim_buf_get_lines(buf, 0, -1, false))
      end
    end

    return table.concat(lines, "\n")
  end
  assert(
    vim.wait(5000, function()
      return shown():find("Orbit notification kept", 1, true) ~= nil
    end, 20),
    "kept notification was not displayed"
  )
  assert(not shown():find("roslyn", 1, true), "ignored notification was displayed")
  Snacks.notifier.hide()
  assert(
    vim.wait(5000, function()
      return not shown():find("Orbit notification kept", 1, true)
    end, 20),
    "notification stayed visible after hide"
  )
  results[#results + 1] = "PASS real Snacks notifier filters ignored sources"

  -- Without an owner, list() falls back to handle order and hides the defect.
  local buffers = require("orbit.buffers")
  assert(buffers.attached("corekeys"), "corekeys did not attach the buffer order")
  local picks = directory .. "/orbit-picks"
  assert(vim.fn.mkdir(picks, "p") == 1)
  local names = { "pick-a.txt", "pick-b.txt" }
  local paths = {}
  for _, name in ipairs(names) do
    paths[name] = vim.fs.normalize(picks .. "/" .. name)
    assert(vim.fn.writefile({ name }, paths[name]) == 0)
  end

  -- Unlisted a and b exist in a-b handle order, so selecting b first
  -- separates selection order from handle order.
  local a, b = vim.fn.bufadd(paths["pick-a.txt"]), vim.fn.bufadd(paths["pick-b.txt"])
  assert(a < b)
  vim.cmd("enew")
  local function tiled()
    return #vim.tbl_filter(function(win)
      return vim.api.nvim_win_get_config(win).relative == ""
    end, vim.api.nvim_tabpage_list_wins(0))
  end
  local before = tiled()
  local picker = Snacks.picker.files({ cwd = picks })
  assert(
    vim.wait(10000, function()
      return picker:count() == #names and not picker:is_active() and picker.input.win:valid()
    end, 20),
    "files picker did not list the fixtures"
  )
  local function hl(name)
    return vim.api.nvim_get_hl(0, { name = name, link = false })
  end

  local function assert_background(window)
    assert(window:valid(), "picker window closed")
    local highlights = {}
    for pair in vim.gsplit(vim.wo[window.win].winhighlight, ",", { plain = true }) do
      local role, group = pair:match("^([^:]+):(.+)$")
      if role then
        highlights[role] = group
      end
    end

    local normal = hl("Normal")
    for _, role in ipairs({ "NormalFloat", "FloatBorder", "FloatTitle" }) do
      local group = assert(highlights[role], "picker window did not map " .. role)
      local highlight = hl(group)
      assert(
        normal.bg and highlight.bg == normal.bg,
        group .. " differs from the editor background"
      )
      if role ~= "NormalFloat" then
        assert(highlight.fg and highlight.fg ~= normal.bg, group .. " is not visible")
      end
    end
  end

  for _, window in ipairs({ picker.input.win, picker.list.win, picker.preview.win }) do
    assert_background(window)
  end
  vim.cmd.colorscheme("tokyonight-night")
  for _, window in ipairs({ picker.input.win, picker.list.win, picker.preview.win }) do
    assert_background(window)
  end
  results[#results + 1] =
    "PASS real Snacks picker windows match the editor before and after a reload"

  local items = {}
  for item in picker:iter() do
    items[vim.fs.basename(item.file)] = item
  end

  for _, name in ipairs({ "pick-b.txt", "pick-a.txt" }) do
    picker.list:select(items[name])
  end

  picker.list:view(items["pick-b.txt"].idx)
  vim.api.nvim_set_current_win(picker.input.win.win)
  vim.api.nvim_feedkeys(vim.keycode("<CR>"), "xt", false)
  assert(
    vim.wait(5000, function()
      return picker.closed and vim.api.nvim_get_current_buf() == b
    end, 20),
    "confirm did not enter pick-b.txt"
  )
  vim.wait(50)
  assert(vim.api.nvim_get_current_buf() == b, "confirm did not stay on pick-b.txt")
  assert(tiled() == before, "confirm changed the window count")
  local order = vim.tbl_filter(function(buffer)
    return vim.list_contains({ a, b }, buffer)
  end, buffers.list())
  assert(
    vim.deep_equal(order, { b, a }),
    "multi-select order " .. vim.inspect(order) .. ", want " .. vim.inspect({ b, a })
  )
  results[#results + 1] = "PASS real Snacks multi-select confirm lists every file in order"
end, debug.traceback)

-- Neovim can crash at exit while a picker float stays open.
if not ok and rawget(_G, "Snacks") then
  for _, picker in ipairs(Snacks.picker.get()) do
    picker:close()
  end
end

vim.fn.delete(directory, "rf")
for _, line in ipairs(results) do
  print(line)
end

assert(ok, tostring(err))
print("Pinned upstream Snacks integration tests passed.")
