-- Verify theme application, highlight ownership, rollback and persistence.
-- LuaLS cannot type these test doubles, fake plugin shapes or values that earlier assertions check.
---@diagnostic disable: duplicate-set-field, need-check-nil, param-type-mismatch
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)
local orbit = require("orbit")
local feature = require("orbit.modules.theme")
local runtime = require("orbit.modules.theme.runtime")
local commands = require("orbit.modules.commands")
local passed = 0
local function check(label, fn)
  local ok, err = xpcall(fn, debug.traceback)
  assert(ok, "FAIL " .. label .. "\n" .. tostring(err))
  passed = passed + 1
  print("PASS " .. label)
end

local function hl(name)
  return vim.api.nvim_get_hl(0, { name = name, link = false })
end

local directory = vim.fn.tempname() .. " theme settings"
vim.fn.mkdir(directory, "p")
local settings = directory .. "/settings.json"

check("setup is inert until the colorscheme plugin starts the runtime", function()
  orbit.setup({ modules = { theme = { colorscheme = "habamax" }, commands = { path = settings } } })
  assert(vim.g.colors_name == nil, "setup must not apply a scheme before plugin activation")
  local spec = feature.spec()[1]
  assert(spec[1] == "folke/tokyonight.nvim" and spec.lazy == false and spec.priority == 1000)
  assert(package.loaded.tokyonight == nil)
end)

check("plugin start applies the scheme and Orbit overrides", function()
  package.loaded.tokyonight = { setup = function() end }
  local spec = feature.spec()[1]
  spec.config(spec, spec.opts)
  package.loaded.tokyonight = nil
  assert(vim.g.colors_name == "habamax")
  assert(hl("FloatBorder").fg == hl("Function").fg, "FloatBorder must use the scheme's blue")
  assert(hl("DiagnosticUnderlineError").sp == hl("DiagnosticError").fg)
  assert(hl("SnacksPickerMatch").bold)
  assert(
    hl("CursorLineNr").fg == runtime.palette().white,
    "current line number must use Orbit's foreground"
  )
end)

check("overrides survive a later colorscheme change", function()
  vim.cmd.colorscheme("lunaperche")
  assert(hl("FloatBorder").fg == runtime.palette().blue)
  assert(hl("SnacksPickerMatch").bold)
  assert(#vim.api.nvim_get_autocmds({ group = "OrbitTheme" }) == 1)
end)

check("reapplying highlights never derives a new palette from Orbit overrides", function()
  local before = runtime.palette()
  for _ = 1, 3 do
    runtime.apply_highlights()
  end

  assert(vim.deep_equal(runtime.palette(), before), "repeated highlights changed the palette")
  assert(hl("DiagnosticInfo").fg == before.green and hl("DiagnosticHint").fg == before.purple)
  assert(hl("OrbitStFill").bg == before.statusline_bg)
  assert(hl("OrbitTbActive").bg ~= hl("OrbitTbInactive").bg)
end)

check("diagnostic underlines follow terminal undercurl support", function()
  local term, program = vim.env.TERM, vim.env.TERM_PROGRAM
  vim.env.TERM, vim.env.TERM_PROGRAM = "xterm", ""
  runtime.apply_highlights()
  local plain = hl("DiagnosticUnderlineError")
  assert(plain.underline and not plain.undercurl)
  vim.env.TERM = "xterm-kitty"
  runtime.apply_highlights()
  local curved = hl("DiagnosticUnderlineError")
  assert(curved.undercurl and not curved.underline)
  vim.env.TERM, vim.env.TERM_PROGRAM = term, program
  runtime.apply_highlights()
end)

check("changing the configured scheme applies it once", function()
  orbit.setup({ modules = { theme = { colorscheme = "desert" }, commands = { path = settings } } })
  assert(vim.g.colors_name == "desert")
  assert(#vim.api.nvim_get_autocmds({ group = "OrbitTheme" }) == 1)
end)

check("later module failure restores the previous scheme", function()
  local accepted = orbit.get_config()
  local prior = commands.setup
  commands.setup = function()
    error("injected theme rollback")
  end
  local ok, err = pcall(orbit.setup, {
    modules = {
      theme = { colorscheme = "habamax" },
      commands = { path = settings, name = "OrbitThemeFail" },
    },
  })
  commands.setup = prior
  assert(not ok and tostring(err):find("injected theme rollback", 1, true))
  assert(vim.g.colors_name == "desert", "rollback must restore the prior scheme")
  assert(vim.deep_equal(orbit.get_config(), accepted))
end)

check("disabling overrides removes the observer and the override values", function()
  orbit.setup({
    modules = {
      theme = { colorscheme = "desert", highlights = false },
      commands = { path = settings },
    },
  })
  assert(not pcall(vim.api.nvim_get_autocmds, { group = "OrbitTheme" }))
  assert(not hl("SnacksPickerMatch").bold, "scheme reload must clear Orbit overrides")
  orbit.setup({ modules = { theme = { colorscheme = "desert" }, commands = { path = settings } } })
  assert(hl("SnacksPickerMatch").bold)
end)

check("an unknown scheme warns and keeps the current scheme", function()
  local notify, warned = vim.notify, nil
  vim.notify = function(message)
    warned = message
  end
  orbit.setup({
    modules = {
      theme = { colorscheme = "orbit-missing-scheme" },
      commands = { path = settings },
    },
  })
  vim.notify = notify
  assert(warned and warned:find("orbit-missing-scheme", 1, true))
  assert(vim.g.colors_name == "desert")
  orbit.setup({ modules = { theme = { colorscheme = "desert" }, commands = { path = settings } } })
end)

check("saving a selection requires an existing settings file", function()
  local saved, err = runtime.persist("habamax")
  assert(not saved and err:find("open settings", 1, true))
  assert(vim.uv.fs_stat(settings) == nil, "persisting must not create settings")
end)

check("selection saves to existing settings and keeps other values", function()
  assert(
    vim.fn.writefile({ '{"$schema": "x", "modules": {"editor": {"shiftwidth": 4}}}' }, settings)
      == 0
  )
  local select, notify = vim.ui.select, vim.notify
  vim.ui.select = function(_, _, callback)
    callback("habamax")
  end
  vim.notify = function() end
  require("orbit.modules.keymaps.theme").select()
  vim.ui.select, vim.notify = select, notify
  assert(vim.g.colors_name == "habamax")
  local saved = vim.json.decode(table.concat(vim.fn.readfile(settings), "\n"))
  assert(saved.modules.theme.colorscheme == "habamax")
  assert(saved.modules.editor.shiftwidth == 4 and saved["$schema"] == "x")
  local loaded = require("orbit.settings").read(settings)
  assert(loaded.modules.theme.colorscheme == "habamax")
end)

check("invalid saves leave the settings file unchanged", function()
  local before = table.concat(vim.fn.readfile(settings, "b"), "\n")
  local ok, err =
    require("orbit.settings").update(settings, { "modules", "theme", "colorscheme" }, "")
  assert(not ok and tostring(err):find("colorscheme", 1, true))
  assert(table.concat(vim.fn.readfile(settings, "b"), "\n") == before)
  assert(#vim.fn.glob(directory .. "/*.tmp", false, true) == 0, "temporary file leaked")
end)

local colors = directory .. "/colors"
vim.fn.mkdir(colors, "p")
for scheme, resolved in pairs({
  ["tokyonight-night"] = "tokyonight-night",
  tokyonight = "tokyonight-moon",
  ["tokyonight-moon"] = "tokyonight-moon",
}) do
  vim.fn.writefile({
    "highlight clear",
    "set background=dark",
    "let g:colors_name = '" .. resolved .. "'",
    "highlight Normal guifg=#d6d9fb guibg=#212034",
    "highlight String guifg=#a9e68a",
    "highlight Special guifg=#66bbff",
    "highlight WhichKeyNormal guibg=#303044",
    "highlight PmenuMatch guifg=#66bbff guibg=#303044",
  }, colors .. "/" .. scheme .. ".vim")
end
vim.opt.rtp:prepend(directory)

local function with_tokyonight(assert_highlights)
  local opts = { modules = { theme = { colorscheme = "habamax" }, commands = { path = settings } } }
  orbit.setup(opts)
  opts.modules.theme.colorscheme = "tokyonight-night"
  orbit.setup(opts)
  assert(vim.g.colors_name == "tokyonight-night")
  assert_highlights()

  vim.cmd.colorscheme("habamax")
  vim.cmd.colorscheme("tokyonight")
  assert(vim.g.colors_name == "tokyonight-moon")
  assert_highlights()
  runtime.refresh()
  assert_highlights()
end

check("Tokyo Night distinguishes the current line, modified tabs and completion matches", function()
  with_tokyonight(function()
    local current_line, line = hl("CursorLineNr"), hl("LineNr")
    assert(
      current_line.fg and line.fg and current_line.fg ~= line.fg and current_line.bg == nil,
      "the current line number needs its own foreground without a background"
    )

    local modified, clean = hl("OrbitTbInactiveModified").fg, hl("OrbitTbInactive").fg
    local active_modified = hl("OrbitTbActiveModified").fg
    assert(
      modified and clean and active_modified and modified ~= clean and modified ~= active_modified,
      "an inactive modified tab must look different from a clean or active modified tab"
    )

    local match, label = hl("BlinkCmpLabelMatch"), hl("BlinkCmpLabel")
    assert(
      match.bold and match.fg and label.fg and match.fg ~= label.fg,
      "completion matches need emphasis within their label"
    )
  end)
end)

local function luminance(color)
  local function channel(shift)
    local value = bit.band(bit.rshift(color, shift), 0xff) / 255
    if value <= 0.04045 then
      return value / 12.92
    end

    return ((value + 0.055) / 1.055) ^ 2.4
  end

  return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
end

local function contrast(first, second)
  local a, b = luminance(first), luminance(second)
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
end

local function assert_info_highlights(colored_underline)
  local info = hl("DiagnosticInfo").fg
  assert(info, "information diagnostics need a foreground")
  for _, name in ipairs({
    "String",
    "@string",
    "Added",
    "DiagnosticError",
    "DiagnosticWarn",
    "DiagnosticHint",
  }) do
    local foreground = hl(name).fg
    assert(foreground and foreground ~= info, "information diagnostics must differ from " .. name)
  end

  assert(hl("DiagnosticSignInfo").fg == info, "the information sign must use the same accent")
  assert(hl("DiagnosticFloatingInfo").fg == info, "the information float must use the same accent")
  local text = hl("DiagnosticVirtualTextInfo")
  assert(text.fg == info, "information virtual text must use the same accent")
  assert(text.bg and contrast(info, text.bg) >= 4.5, "information virtual text must stay readable")

  local underline = hl("DiagnosticUnderlineInfo")
  if colored_underline then
    assert(underline.undercurl and not underline.underline and underline.sp == info)
  else
    assert(underline.underline and not underline.undercurl)
  end
end

check("Tokyo Night gives information diagnostics a distinct readable accent", function()
  local term, program = vim.env.TERM, vim.env.TERM_PROGRAM
  vim.env.TERM_PROGRAM = ""
  for _, terminal in ipairs({ "xterm-kitty", "xterm" }) do
    vim.env.TERM = terminal
    with_tokyonight(function()
      assert_info_highlights(terminal == "xterm-kitty")
    end)
  end
  vim.env.TERM, vim.env.TERM_PROGRAM = term, program
end)

local function assert_float_highlights()
  local normal, float, title = hl("Normal"), hl("NormalFloat"), hl("FloatTitle")
  local border = hl("FloatBorder")
  assert(
    normal.bg and float.bg == normal.bg and border.bg == normal.bg and title.bg == normal.bg,
    "the float, border and title must share the editor background"
  )
  assert(hl("WhichKeyNormal").bg == normal.bg, "which-key must use the editor background")
  assert(border.fg and border.fg ~= normal.bg, "the float border must remain visible")
  assert(
    float.fg == nil and normal.fg and contrast(normal.fg, float.bg) >= 4.5,
    "the float must inherit readable editor text"
  )
  assert(title.fg and contrast(title.fg, float.bg) >= 4.5, "the float title must stay readable")
end

check("Tokyo Night floats share the editor background and keep readable text", function()
  with_tokyonight(assert_float_highlights)
end)

check("native popup menu text uses the editor background and keeps a visible selection", function()
  with_tokyonight(function()
    local background = assert(hl("Normal").bg)
    assert(hl("Pmenu").bg == background, "popup menu uses a separate background")
    assert(hl("PmenuMatch").bg == background, "popup match text uses a separate background")
    local selected = hl("PmenuSel")
    assert(selected.bg and selected.bg ~= background, "the selected item must remain distinct")
  end)
end)

check("the theme reload shortcut keeps the Tokyo Night alias overrides", function()
  vim.cmd.colorscheme("tokyonight")
  local reload = vim.fn.maparg(" ur", "n", false, true).callback
  assert(type(reload) == "function")
  reload()
  assert(vim.g.colors_name == "tokyonight-moon")
  assert(hl("DiagnosticInfo").fg ~= hl("String").fg, "reload must keep the alias accent")
  assert_float_highlights()
end)

check(
  "Tokyo Night keeps readable highlights when the selection resolves to its light variant",
  function()
    local highlights = {
      "highlight clear",
      "set background=light",
      "let g:colors_name = 'tokyonight-day'",
      "highlight Normal guifg=#385bba guibg=#e3e4ec",
      "highlight String guifg=#586e30",
      "highlight Special guifg=#1e8293",
      "highlight Function guifg=#317bea",
    }
    local term, program = vim.env.TERM, vim.env.TERM_PROGRAM
    vim.env.TERM, vim.env.TERM_PROGRAM = "xterm", ""
    vim.fn.writefile(highlights, colors .. "/tokyonight-day.vim")
    vim.fn.writefile({
      "if &background ==# 'light'",
      "  runtime colors/tokyonight-day.vim",
      "else",
      "  runtime colors/tokyonight-night.vim",
      "  let g:colors_name = 'tokyonight-moon'",
      "endif",
    }, colors .. "/tokyonight.vim")
    vim.fn.writefile({ "runtime colors/tokyonight.vim" }, colors .. "/tokyonight-moon.vim")
    vim.o.background = "light"
    assert(vim.g.colors_name == "tokyonight-day")
    assert_info_highlights(false)
    assert_float_highlights()

    vim.cmd.colorscheme("tokyonight")
    assert(vim.g.colors_name == "tokyonight-day")
    assert_info_highlights(false)
    assert_float_highlights()
    vim.env.TERM, vim.env.TERM_PROGRAM = term, program
  end
)

check("failed setup restores the Tokyo Night alias and its previous background", function()
  vim.o.background = "dark"
  vim.cmd.colorscheme("tokyonight")
  assert(vim.g.colors_name == "tokyonight-moon" and vim.o.background == "dark")
  local setup = commands.setup
  commands.setup = function()
    assert(vim.g.colors_name == "tokyonight-day" and vim.o.background == "light")
    error("injected background rollback")
  end
  local ok, err = pcall(orbit.setup, {
    modules = { theme = { colorscheme = "tokyonight-day" }, commands = { name = "OrbitDayFail" } },
  })
  commands.setup = setup
  assert(not ok and tostring(err):find("injected background rollback", 1, true), tostring(err))
  assert(vim.g.colors_name == "tokyonight-moon" and vim.o.background == "dark")
  assert(hl("DiagnosticInfo").fg ~= hl("String").fg)
  assert_float_highlights()
end)

vim.opt.rtp:remove(directory)
vim.fn.delete(directory, "rf")
print(string.format("%d theme tests passed.", passed))
