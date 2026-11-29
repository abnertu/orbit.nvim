-- Apply the selected colorscheme and Orbit highlight overrides.
-- The runtime is inert until the colorscheme plugin starts it.
local M = {}

---@alias Orbit.ThemeRuntimeState {started: boolean, colorscheme?: string, background: string, highlights: boolean}

local group_name = "OrbitTheme"
local window_background_highlights = {
  "FloatFooter",
  "PmenuMatch",
  "SnacksPickerBoxTitle",
  "SnacksPickerInput",
  "SnacksPickerInputBorder",
  "SnacksPickerInputFooter",
  "SnacksPickerInputTitle",
}
local started = false
---@type Orbit.ThemeOptions?
local options

local palette = require("orbit.modules.theme.palette")
local mix = palette.mix
---@type Orbit.ThemePalette?
local active_palette
---@type string?
local palette_scheme
---@type string?
local palette_background
---@type string?
local palette_selection

---@param name? string
local function is_tokyonight(name)
  return name == "tokyonight-night" or name == "tokyonight"
end

---Return the active selection, which can be an alias of the loaded scheme.
---@return string?
function M.current_scheme()
  if palette_selection and palette_scheme == vim.g.colors_name then
    return palette_selection
  end

  return vim.g.colors_name
end

---@return Orbit.ThemePalette
function M.palette()
  if active_palette and palette_scheme == vim.g.colors_name then
    return vim.deepcopy(active_palette)
  end

  return palette.resolve()
end

---@param c Orbit.ThemePalette
---@return table<string, vim.api.keyset.highlight>
function M.groups(c)
  local term, program = vim.env.TERM or "", vim.env.TERM_PROGRAM or ""
  local curly = not not vim.g.neovide
    or vim.fn.has("gui_running") == 1
    or term:find("kitty", 1, true) ~= nil
    or ({ WezTerm = true, ["iTerm.app"] = true, ghostty = true })[program] == true
  local curl = { undercurl = curly, underline = not curly }
  local inherited = vim.tbl_extend(
    "force",
    require("orbit.modules.theme.editor")(c),
    require("orbit.modules.theme.plugins")(c),
    require("orbit.modules.theme.bars")(c)
  )
  local icons = require("orbit.modules.icons.colors")
  for _, color in ipairs(icons.names()) do
    inherited[icons.group(color)] =
      { fg = assert(c[color], "the palette has no icon color " .. color) }
  end
  return vim.tbl_extend("force", inherited, {
    ["@comment"] = { fg = c.grey_fg, italic = true },
    ["@comment.todo"] = { fg = c.grey, bg = c.green },
    Comment = { fg = c.light_grey, italic = true },
    IblChar = { fg = c.grey },
    IblScopeChar = { fg = c.purple },
    NvimTreeOpenedFolderName = { fg = c.green, bold = true },
    TreesitterContext = { link = "CursorLine" },
    LspInlayHint = { fg = mix(c.white, c.one_bg, 50), bg = c.one_bg, italic = true },
    active_context = { fg = c.blue },
    CmpGhostText = { link = "Comment", default = true },
    -- Each DAP sign state has its own color: set, conditional, rejected, log and stopped.
    DapBreakpointColor = { fg = c.red },
    DapStopped = { fg = c.green },
    DapStoppedLine = { bg = mix(c.green, c.black, 85) },
    DapBreakpoint = { fg = c.red },
    DapBreakpointCondition = { fg = c.yellow },
    DapBreakpointRejected = { fg = c.light_grey },
    DapLogPoint = { fg = c.blue },
    Underlined = { sp = 0x565f89, underline = true, undercurl = false },
    HangarCategoryActive = { fg = c.black, bg = c.green },
    HangarCategoryInactive = { fg = c.light_grey, bg = c.one_bg },
    NoiceCmdlineIcon = { fg = c.purple },
    NoiceCmdlinePopupBorder = { fg = c.green, bg = c.base16.base00 },
    NoiceCmdlinePopup = { bg = c.black },
    NoiceMini = { bg = c.black },
    NoiceCmdlinePopupBorderSearch = { fg = c.yellow, bg = c.base16.base00 },
    NoiceCmdlinePopupTitle = { fg = c.blue, bg = c.base16.base00 },
    NoicePopupBorder = { fg = c.blue, bg = c.base16.base00 },
    SnacksLazygitActiveBorder = { fg = c.purple, bold = true },
    SnacksPickerMatch = { fg = c.green, bold = true },
    SnacksPickerDir = { fg = c.blue },
    SnacksPickerPathHidden = { fg = c.blue },
    ExDarkBg = { bg = c.darker_black },
    ExDarkBorder = { fg = c.darker_black, bg = c.darker_black },
    ExBlack2Bg = { bg = c.black2 },
    ExBlack2Border = { fg = c.black2, bg = c.black2 },
    ExBlack2border = { fg = c.black2, bg = c.black2 },
    ExBlack3Bg = { bg = c.one_bg2 },
    ExBlack3Border = { fg = c.one_bg2, bg = c.one_bg2 },
    ExRed = { fg = c.red },
    ExYellow = { fg = c.yellow },
    ExBlue = { fg = c.blue },
    ExGreen = { fg = c.green },
    ExLightGrey = { fg = palette.lighten(c.grey, vim.o.background == "dark" and 35 or -35) },
    CommentFg = { fg = c.light_grey },
    DiagnosticUnderlineError = vim.tbl_extend("force", curl, { sp = c.red }),
    DiagnosticUnderlineWarn = vim.tbl_extend("force", curl, { sp = c.yellow }),
    DiagnosticUnderlineInfo = vim.tbl_extend("force", curl, { sp = c.green }),
    DiagnosticUnderlineHint = vim.tbl_extend("force", curl, { sp = c.purple }),
    DiagnosticVirtualTextError = { fg = c.red, bg = mix(c.red, c.black, 75) },
    DiagnosticVirtualTextWarn = { fg = c.yellow, bg = mix(c.yellow, c.black, 75) },
    DiagnosticVirtualTextInfo = { fg = c.green, bg = mix(c.green, c.black, 75) },
    DiagnosticVirtualTextHint = { fg = c.purple, bg = mix(c.purple, c.black, 75) },
  })
end

---@param refresh? boolean
---@param requested_scheme? string
function M.apply_highlights(refresh, requested_scheme)
  if refresh or not active_palette or palette_scheme ~= vim.g.colors_name then
    local background = vim.o.background
    -- A background change reloads the resolved name, even for a selected alias.
    local background_reload = palette_selection
      and requested_scheme == palette_scheme
      and background ~= palette_background
    if not background_reload then
      palette_selection = is_tokyonight(requested_scheme) and requested_scheme or nil
    end

    active_palette, palette_scheme = palette.resolve(), vim.g.colors_name
    palette_background = background
  end

  local groups = M.groups(active_palette)
  local night = is_tokyonight(palette_scheme)
  if night then
    -- Preserve orbitvim's Tokyo Night Tree-sitter polish.
    groups["@punctuation.bracket"] = { fg = active_palette.purple }
    groups["@function.method.call"] = { fg = active_palette.red }
    groups["@function.call"] = { fg = active_palette.blue }
    groups["@variable.parameter"] = { fg = active_palette.orange }
    -- Readability tones from the Tokyo Night family. Palette fields stay
    -- unchanged because bars and plugin groups share them.
    local comment, gutter, separator = 0x737aa2, 0x5a6389, 0x3f4566
    groups.Comment = { fg = comment, italic = true }
    groups["@comment"] = { fg = comment, italic = true }
    groups.CommentFg = { fg = comment }
    groups.LineNr = { fg = gutter }
    groups.WinSeparator.fg = separator
    groups.Visual = { bg = 0x2d3b62 }
    groups.Folded = { fg = comment, bg = active_palette.black2 }
    groups.HangarCategoryInactive = { fg = 0x7880ab, bg = active_palette.one_bg }
  end

  if night or palette_selection then
    local info = active_palette.cyan
    if not night and vim.o.background == "light" then
      info = palette.lighten(info, -12)
      groups.FloatTitle.fg = palette.lighten(active_palette.blue, -12)
    end

    groups.DiagnosticInfo = { fg = info }
    groups.DiagnosticSignInfo = { link = "DiagnosticInfo" }
    groups.DiagnosticFloatingInfo = { link = "DiagnosticInfo" }
    groups.DiagnosticUnderlineInfo.sp = info
    groups.DiagnosticVirtualTextInfo = { fg = info, bg = mix(info, active_palette.black, 85) }
  end

  for name, spec in pairs(groups) do
    vim.api.nvim_set_hl(0, name, spec)
  end

  -- Resolve links after applying the base groups so matching links stay intact.
  local editor_background = active_palette.base16.base00
  for _, name in ipairs(window_background_highlights) do
    local highlight = vim.api.nvim_get_hl(0, { name = name, link = false, create = false })
    if highlight.bg and highlight.bg ~= editor_background then
      highlight.bg = editor_background
      -- Resolved get_hl attributes can be passed back to set_hl.
      ---@diagnostic disable-next-line: param-type-mismatch
      vim.api.nvim_set_hl(0, name, highlight)
    end
  end
end

---Reapply owned colors after a plugin installs unconditional fallback groups.
function M.refresh()
  if started and options and options.highlights then
    M.apply_highlights()
  end
end

local function sync_group()
  pcall(vim.api.nvim_del_augroup_by_name, group_name)
  if not (started and options and options.highlights) then
    return
  end

  local group = vim.api.nvim_create_augroup(group_name, { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = function(event)
      M.apply_highlights(true, event.match)
    end,
    desc = "Apply Orbit highlight overrides",
  })
end

---@param name string
---@return boolean
function M.apply(name)
  local ok, err = pcall(vim.cmd.colorscheme, name)
  if not ok then
    vim.notify("[theme] " .. tostring(err), vim.log.levels.WARN)
  elseif not (started and options and options.highlights) then
    palette_selection = nil
  end

  return ok
end

local function activate()
  sync_group()
  if not options then
    return
  end

  if M.current_scheme() ~= options.colorscheme then
    M.apply(options.colorscheme)
  elseif options.highlights then
    M.apply_highlights()
  end
end

---Start applying themes. Lazy calls this once from the colorscheme plugin.
function M.start()
  started = true
  options = options or require("orbit.modules.theme").current_options()
  activate()
end

---@param next_options Orbit.ThemeOptions
function M.update(next_options)
  local had_highlights = options ~= nil and options.highlights
  options = vim.deepcopy(next_options)
  if not started then
    return
  end

  activate()
  -- Reapplying the scheme removes overrides that are no longer wanted.
  local scheme = M.current_scheme()
  if had_highlights and not options.highlights and scheme then
    M.apply(scheme)
  end
end

---@return Orbit.ThemeRuntimeState
function M.capture()
  return {
    started = started,
    colorscheme = M.current_scheme(),
    background = vim.o.background,
    highlights = options ~= nil and options.highlights == true,
  }
end

---Undo a failed transaction: restore the previous scheme and observer.
---@param state Orbit.ThemeRuntimeState
function M.restore(state)
  local had_highlights = options ~= nil and options.highlights == true
  started = state.started
  options = require("orbit.modules.theme").current_options()
  sync_group()
  if not started or not state.colorscheme then
    return
  end

  local restore_background = is_tokyonight(state.colorscheme)
    and vim.o.background ~= state.background
  if restore_background then
    vim.o.background = state.background
  end

  if
    restore_background
    or M.current_scheme() ~= state.colorscheme
    or had_highlights ~= state.highlights
  then
    M.apply(state.colorscheme)
  end
end

---Persist a selected colorscheme to an existing settings file.
---@param name string
---@return boolean, string?
function M.persist(name)
  local path = require("orbit.modules.commands").path()
  return require("orbit.settings").update(path, { "modules", "theme", "colorscheme" }, name)
end

return M
