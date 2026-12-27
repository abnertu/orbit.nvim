local M = {}
local wrapped = false

---Return how many bytes of `line` fit into `width` cells, with the best break last.
---@param line string
---@param width integer
---@return integer
local function break_at(line, width)
  -- The first character always fits, so each step takes text from the line.
  local cells, stop, blank, mark = 0, 1 + vim.str_utf_end(line, 1), nil, nil
  for _, start in ipairs(vim.str_utf_pos(line)) do
    local char = line:sub(start, start + vim.str_utf_end(line, start))
    cells = cells + vim.fn.strdisplaywidth(char, cells)
    if char:match("%s") then
      -- A blank at the edge may hang over: it does not reach the next row.
      blank = start
    end

    if cells > width then
      break
    end

    stop = start + #char - 1
    if char:match("^[/\\.,:;]$") then
      mark = stop
    end
  end

  -- Only a word that is wider than the row breaks at a mark or at the edge.
  local lead = #line:match("^%s*")
  if blank and blank > lead then
    return blank
  end

  return mark and mark > lead and mark or stop
end

---Break each line that is wider than `width` cells between its words.
---@param lines string[]
---@param width integer
---@return string[]
local function wrap(lines, width)
  local rows = {}
  for _, line in ipairs(lines) do
    while vim.fn.strdisplaywidth(line) > width do
      local stop = break_at(line, width)
      rows[#rows + 1] = (line:sub(1, stop):gsub("%s+$", ""))
      line = line:sub(stop + 1):gsub("^%s+", "")
    end

    rows[#rows + 1] = line
  end

  return rows
end

---Render a notice as the compact style does, with line breaks between words.
---Snacks computes the window height from the cell count of each line, so
---'linebreak' would hide the last rows. Lines that already fit keep it exact.
---@type snacks.notifier.render
function M.render_notice(buffer, notice, context)
  local notifier = context.notifier
  notifier:get_render("compact")(buffer, notice, context)
  local limit = notifier.opts.width.max
  limit = math.floor(limit < 1 and vim.o.columns * limit or limit)
  -- Snacks adds one blank cell on each side.
  local width = math.max(limit - 2, 1)
  local lines = vim.api.nvim_buf_get_lines(buffer, 0, -1, false)
  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, wrap(lines, width))
end

---Put the header in the middle of the sections of pane 2. The recent files and
---the projects set the height of that pane, so no fixed padding fits.
---@param dashboard snacks.dashboard.Class
---@param beside snacks.dashboard.Section[]
---@return snacks.dashboard.Item[]
function M.center_header(dashboard, beside)
  local layout = dashboard.opts
  local header = layout.preset.header
  local items = dashboard:resolve(vim.deepcopy(beside))
  local rows = 0
  for _, item in ipairs(items) do
    rows = rows + (item.hidden and 0 or #dashboard:format(item))
  end

  local above = math.floor((rows - #vim.split(header, "\n")) / 2)
  -- Snacks does not fill the rows of upper padding, and the second pane then
  -- starts at the left edge of the first one. Blank header rows are filled.
  local text = ("\n"):rep(above) .. header
  local padding = 0 ---@type integer|integer[]
  if dashboard:size().width < 2 * layout.width + layout.pane_gap then
    -- Snacks stacks the panes, so the header stands above the sections.
    -- Padding is { below, above }.
    text, padding = header, { 6, 4 }
  end

  table.insert(items, 1, { header = text, align = "center", padding = padding })
  return items
end

---@param opts snacks.Config
function M.setup(opts)
  local snacks = require("snacks")
  if opts.dashboard and opts.dashboard.enabled then
    vim.api.nvim_create_autocmd("User", {
      group = vim.api.nvim_create_augroup("OrbitSnacksStartup", { clear = true }),
      pattern = "LazyVimStarted",
      once = true,
      callback = function()
        vim.schedule(function()
          local dashboard = package.loaded["snacks.dashboard"]
          if dashboard then
            dashboard.update()
          end
        end)
      end,
      desc = "Refresh dashboard startup statistics after Lazy's UI timing completes",
    })
  end

  if not wrapped then
    local redraw = snacks.util.redraw_range
    assert(type(redraw) == "function", "Snacks redraw_range API is missing")
    snacks.util.redraw_range = function(...)
      local ok, err = pcall(redraw, ...)
      if not ok and not tostring(err):match("Invalid window id: %d+") then
        error("Snacks redraw failed: " .. tostring(err), 0)
      end
    end
    wrapped = true
  end

  snacks.setup(opts)
end

return M
