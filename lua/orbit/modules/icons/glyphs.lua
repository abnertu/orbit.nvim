-- Nerd Font glyphs by meaning. Each comment names the glyph in Nerd Fonts 3.4.0.
-- Reading a missing name raises an error, so a typo fails when its owner loads.

---@param glyphs table<string, string>
---@return table<string, string>
local function strict(glyphs)
  return setmetatable(glyphs, {
    __index = function(_, name)
      error("unknown glyph: " .. tostring(name), 2)
    end,
  })
end

return strict({
  autocmds = "󱐌", -- md-lightning_bolt_outline
  blame = "󰤵", -- md-account_search_outline
  breakpoint = "", -- cod-circle_filled
  breakpoint_condition = "", -- cod-debug_breakpoint_conditional
  buffer = "󰈔", -- md-file
  buffer_diagnostics = "󰳤", -- md-alert_box_outline
  buffer_lines = "󱎸", -- md-text_search
  buffer_list = "󰉹", -- md-format_list_bulleted
  close_buffer = "󰅘", -- md-close_box_outline
  close_other_buffers = "󰱞", -- md-close_box_multiple_outline
  code = "", -- fa-code
  code_action = "󰛩", -- md-lightbulb_on_outline
  colorscheme = "󰸌", -- md-palette_outline
  command_history = "󰞷", -- md-console_line
  commands = "󰆍", -- md-console
  comment = "󰆉", -- md-comment_text_outline
  config_file = "󱁼", -- md-file_cog_outline
  dashboard = "󰨝", -- md-view_dashboard_outline
  debug = "󰃤", -- md-bug
  debug_console = "", -- cod-debug_console
  debug_continue = "", -- cod-debug_continue
  debug_restart = "", -- cod-debug_restart
  debug_start = "", -- cod-debug_start
  debug_stop = "", -- cod-debug_stop
  debug_ui = "󰨝", -- md-view_dashboard_outline
  diagnostics = "󱖫", -- md-list_status
  dotnet = "󰌛", -- md-language_csharp
  encoding = "󰗊", -- md-translate
  file_tree = "󰙅", -- md-file_tree
  files = "󰉋", -- md-folder
  find_files = "󰱽", -- md-file_search_outline
  format = "󰉢", -- md-format_align_left
  git = "", -- dev-git
  git_branch = "󰘬", -- md-source_branch
  git_commit = "󰜘", -- md-source_commit
  git_diff = "󰢪", -- md-file_compare
  git_file_log = "󱋢", -- md-file_clock_outline
  git_files = "󱔘", -- md-file_document_multiple_outline
  git_line_log = "󰜛", -- md-source_commit_local
  git_stash = "󱈎", -- md-archive_outline
  git_status = "󰳏", -- md-source_repository
  grep = "󰍉", -- md-magnify
  grep_buffers = "󰮗", -- md-file_find_outline
  grep_word = "󱉶", -- md-magnify_scan
  harpoon_add = "󰃄", -- md-bookmark_plus_outline
  highlights = "󰸌", -- md-palette_outline
  history = "󰋚", -- md-history
  hunk = "", -- cod-diff
  icons = "󰇲", -- md-emoticon_outline
  jumps = "󰆷", -- md-debug_step_over
  keymaps = "󰥻", -- md-keyboard_outline
  lazygit = "󰊢", -- md-git
  line_diagnostics = "󰗖", -- md-alert_circle_outline
  line_endings = "󰓡", -- md-swap_horizontal
  location_list = "󰟙", -- md-map_marker_outline
  log = "󰧭", -- md-text_box_outline
  manual = "󱓷", -- md-book_open_variant
  markdown = "", -- dev-markdown
  markdown_preview = "󰽛", -- md-language_markdown_outline
  marks = "󰃃", -- md-bookmark_outline
  new_buffer = "󰻭", -- md-file_plus_outline
  new_file = "󰝒", -- md-file_plus
  notifications = "󰂜", -- md-bell_outline
  plugins = "󰩦", -- md-puzzle_outline
  preview = "󰛐", -- md-eye_outline
  project_root = "󱉮", -- md-folder_marker_outline
  projects = "󰮟", -- md-folder_star_outline
  quickfix = "󰝖", -- md-format_list_checks
  references = "󰌹", -- md-link_variant
  registers = "󰨸", -- md-clipboard_text_outline
  reload = "󰑐", -- md-refresh
  rename = "󰑕", -- md-rename_box
  reset = "󰕍", -- md-undo_variant
  resume = "󰦛", -- md-restore
  run_to_cursor = "", -- cod-debug_step_back
  save = "󰆓", -- md-content_save
  search = "", -- fa-magnifying_glass
  settings = "󰢻", -- md-cog_outline
  side_panel = "󰯌", -- md-view_split_vertical
  side_panels = "󱂪", -- md-dock_left
  snacks_highlights = "󱍜", -- md-palette_swatch_outline
  stage = "󰜄", -- md-plus_box_outline
  step_into = "", -- cod-debug_step_into
  step_out = "", -- cod-debug_step_out
  step_over = "", -- cod-debug_step_over
  symbols = "󰅩", -- md-code_braces
  terminal = "", -- dev-terminal
  terminal_horizontal = "󱂩", -- md-dock_bottom
  terminal_vertical = "󱂫", -- md-dock_right
  todo = "󰄵", -- md-checkbox_marked_outline
  todo_all = "󰄹", -- md-checkbox_multiple_marked_outline
  tools = "󰏖", -- md-package_variant
  ui = "󰙵", -- md-application_cog
  undo = "󰕌", -- md-undo
  watch = "󰛐", -- md-eye_outline
  workspace_diagnostics = "󰀪", -- md-alert_outline
})
