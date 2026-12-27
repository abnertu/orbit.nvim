; Orbit notes replace the upstream Markdown highlights query.
;
; Copied from runtime/queries/markdown/highlights.scm of Neovim, revision
; 8ba047e33fe3a10765c593c810d54b5e3bb906e9. nvim-treesitter has the same file
; at revision 692b051b09935653befdb8f7ba8afdb640adf17b.
; Copyright Neovim contributors. All rights reserved.
; Licensed under the Apache License, Version 2.0. See APACHE-2.0-LICENSE.
; That file credits its own origin as: From MDeiml/tree-sitter-markdown & Helix
;
; Changes by orbit.nvim: code fences and language labels are not concealed, the
; fence delimiter has the capture @punctuation.delimiter, and the commented-out
; bullet conceals are removed.
(setext_heading
  (paragraph) @markup.heading.1
  (setext_h1_underline) @markup.heading.1)

(setext_heading
  (paragraph) @markup.heading.2
  (setext_h2_underline) @markup.heading.2)

(atx_heading
  (atx_h1_marker)) @markup.heading.1

(atx_heading
  (atx_h2_marker)) @markup.heading.2

(atx_heading
  (atx_h3_marker)) @markup.heading.3

(atx_heading
  (atx_h4_marker)) @markup.heading.4

(atx_heading
  (atx_h5_marker)) @markup.heading.5

(atx_heading
  (atx_h6_marker)) @markup.heading.6

(info_string) @label

(pipe_table_header
  (pipe_table_cell) @markup.heading)

(pipe_table_header
  "|" @punctuation.special)

(pipe_table_row
  "|" @punctuation.special)

(pipe_table_delimiter_row
  "|" @punctuation.special)

(pipe_table_delimiter_cell) @punctuation.special

; Keep code fences and language annotations visible at conceallevel=2.
(indented_code_block) @markup.raw.block

((fenced_code_block) @markup.raw.block
  (#set! priority 90))

(fenced_code_block
  (fenced_code_block_delimiter) @punctuation.delimiter)

(fenced_code_block
  (info_string
    (language) @label))

(link_destination) @markup.link.url

[
  (link_title)
  (link_label)
] @markup.link.label

((link_label)
  .
  ":" @punctuation.delimiter)

[
  (list_marker_plus)
  (list_marker_minus)
  (list_marker_star)
  (list_marker_dot)
  (list_marker_parenthesis)
] @markup.list

(thematic_break) @punctuation.special

(task_list_marker_unchecked) @markup.list.unchecked

(task_list_marker_checked) @markup.list.checked

((block_quote) @markup.quote
  (#set! priority 90))

([
  (plus_metadata)
  (minus_metadata)
] @keyword.directive
  (#set! priority 90))

[
  (block_continuation)
  (block_quote_marker)
] @punctuation.special

(backslash_escape) @string.escape

(inline) @spell
