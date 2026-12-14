// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'accessibility_test.dart' as accessibility_test;
import 'alert_syntax_test.dart' as alert_syntax_test;
import 'block_spacing_test.dart' as block_spacing_test;
import 'blockquote_test.dart' as blockquote_test;
import 'context_menu_builder_test.dart' as context_menu_builder_test;
import 'custom_block_null_safety_test.dart' as custom_block_null_safety_test;
import 'custom_syntax_test.dart' as custome_syntax_test;
import 'emphasis_test.dart' as emphasis_test;
import 'footnote_test.dart' as footnote_test;
import 'header_test.dart' as header_test;
import 'horizontal_rule_test.dart' as horizontal_rule_test;
import 'html_test.dart' as html_test;
import 'image_test.dart' as image_test;
import 'inline_widget_test.dart' as inline_widget_test;
import 'line_break_test.dart' as line_break_test;
import 'link_test.dart' as link_test;
import 'list_test.dart' as list_test;
import 'markdown_body_shrink_wrap_test.dart' as markdown_body_shrink_wrap_test;
import 'max_lines_test.dart' as max_lines_test;
import 'render_golden_test.dart' as render_golden_test;
import 'reparent_recognizer_test.dart' as reparent_recognizer_test;
import 'padding_test.dart' as padding_test;
import 'relaxed_emphasis_test.dart' as relaxed_emphasis_test;
import 'scrollable_test.dart' as scrollable_test;
import 'selectable_multi_block_test.dart' as selectable_multi_block_test;
import 'selection_area_compatibility_test.dart' as selection_area_test;
import 'style_sheet_test.dart' as style_sheet_test;
import 'syntax_configuration_test.dart' as syntax_configuration_test;
import 'syntax_highlighter_test.dart' as syntax_highlighter_test;
import 'table_test.dart' as table_test;
import 'text_alignment_test.dart' as text_alignment_test;
import 'text_scaler_test.dart' as text_scaler;
import 'unknown_container_test.dart' as unknown_container_test;
import 'text_test.dart' as text_test;
import 'theme_family_test.dart' as theme_family_test;
import 'uri_test.dart' as uri_test;

void main() {
  accessibility_test.defineTests();
  alert_syntax_test.defineTests();
  block_spacing_test.defineTests();
  blockquote_test.defineTests();
  context_menu_builder_test.defineTests();
  custom_block_null_safety_test.defineTests();
  custome_syntax_test.defineTests();
  emphasis_test.defineTests();
  footnote_test.defineTests();
  header_test.defineTests();
  horizontal_rule_test.defineTests();
  html_test.defineTests();
  image_test.defineTests();
  inline_widget_test.defineTests();
  line_break_test.defineTests();
  link_test.defineTests();
  list_test.defineTests();
  markdown_body_shrink_wrap_test.defineTests();
  max_lines_test.defineTests();
  render_golden_test.defineTests();
  reparent_recognizer_test.defineTests();
  padding_test.defineTests();
  relaxed_emphasis_test.defineTests();
  scrollable_test.defineTests();
  selectable_multi_block_test.defineTests();
  selection_area_test.defineTests();
  style_sheet_test.defineTests();
  syntax_configuration_test.defineTests();
  syntax_highlighter_test.defineTests();
  table_test.defineTests();
  text_test.defineTests();
  theme_family_test.defineTests();
  text_alignment_test.defineTests();
  text_scaler.defineTests();
  unknown_container_test.defineTests();
  uri_test.defineTests();
}
