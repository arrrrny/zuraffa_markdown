// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '_functions_io_test.dart' as functions_io_test;
import 'accessibility_test.dart' as accessibility_test;
import 'alert_syntax_test.dart' as alert_syntax_test;
import 'anchor_test.dart' as anchor_test;
import 'block_spacing_test.dart' as block_spacing_test;
import 'blockquote_test.dart' as blockquote_test;
import 'builder/base_test.dart' as builder_base_test;
import 'builder/build_ops_test.dart' as builder_build_ops_test;
import 'builder/close_ops_test.dart' as builder_close_ops_test;
import 'builder/element_build_ops_test.dart' as builder_element_build_ops_test;
import 'builder/elements_test.dart' as builder_elements_test;
import 'builder/helpers_test.dart' as builder_helpers_test;
import 'builder/layout_ops_test.dart' as builder_layout_ops_test;
import 'builder/link_targets_test.dart' as builder_link_targets_test;
import 'builder_test.dart' as builder_test;
import 'context_menu_builder_test.dart' as context_menu_builder_test;
import 'coverage_floor_gate_test.dart' as coverage_floor_gate_test;
import 'custom_block_markdown_test.dart' as custom_block_markdown_test;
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
import 'locks_current_test.dart' as locks_current_test;
import 'list_test.dart' as list_test;
import 'markdown_body_shrink_wrap_test.dart' as markdown_body_shrink_wrap_test;
import 'max_lines_test.dart' as max_lines_test;
import 'render_golden_test.dart' as render_golden_test;
import 'reparent_recognizer_test.dart' as reparent_recognizer_test;
import 'rtl_test.dart' as rtl_test;
import 'padding_test.dart' as padding_test;
import 'relaxed_emphasis_test.dart' as relaxed_emphasis_test;
import 'scrollable_test.dart' as scrollable_test;
import 'selectable_multi_block_test.dart' as selectable_multi_block_test;
import 'selection_area_compatibility_test.dart' as selection_area_test;
import 'selection_controls_test.dart' as selection_controls_test;
import 'selection_join_test.dart' as selection_join_test;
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
import 'video_test.dart' as video_test;
import 'widget_survivors_test.dart' as widget_survivors_test;
import 'widget_test.dart' as widget_test;
import 'zfa_sdui_test.dart' as zfa_sdui_test;
import 'zfa_theme_test.dart' as zfa_theme_test;

/// Whether [source] declares a `@TestOn` selector that excludes the VM.
///
/// `flutter test` discovers `*_test.dart` recursively, but the aggregated suite
/// can only import the files that run on the VM: `@TestOn('browser')` and
/// `@TestOn('chrome')` files must stay out, while a `vm` alternative
/// (`@TestOn('vm || chrome')`) still runs here.
bool _isBrowserOnly(String source) {
  final Iterable<RegExpMatch> annotations = RegExp(r'''@TestOn\(\s*(['"])(.*?)\1\s*\)''').allMatches(source);
  return annotations.any((RegExpMatch annotation) {
    final List<String> platforms = annotation.group(2)!.split(RegExp(r'\s*(?:\|\||&&)\s*'));
    return !platforms.any((String platform) => platform.trim() == 'vm');
  });
}

void main() {
  test('every VM test file is registered in the aggregated suite', () {
    // The mutation sweep runs only this file, so a test file missing from it
    // silently drops out of the sweep. Browser-only files cannot run here.
    final String self = File('test/all.dart').readAsStringSync();
    final List<String> vmTests =
        Directory('test')
            .listSync(recursive: true)
            .whereType<File>()
            .map((File file) => file.path.substring('test/'.length))
            .where((String name) => name.endsWith('_test.dart'))
            .where((String name) => !_isBrowserOnly(File('test/$name').readAsStringSync()))
            .toList()
          ..sort();
    expect(vmTests, isNotEmpty);
    for (final String name in vmTests) {
      expect(self.contains("import '$name'"), isTrue, reason: '$name is not imported by test/all.dart');
    }
  });

  accessibility_test.defineTests();
  alert_syntax_test.defineTests();
  anchor_test.defineTests();
  block_spacing_test.defineTests();
  blockquote_test.defineTests();
  context_menu_builder_test.defineTests();
  coverage_floor_gate_test.defineTests();
  custom_block_markdown_test.defineTests();
  custom_block_null_safety_test.defineTests();
  custome_syntax_test.defineTests();
  emphasis_test.defineTests();
  footnote_test.defineTests();
  header_test.defineTests();
  horizontal_rule_test.defineTests();
  html_test.defineTests();
  image_test.defineTests();
  functions_io_test.defineTests();
  inline_widget_test.defineTests();
  builder_base_test.defineTests();
  builder_build_ops_test.defineTests();
  builder_close_ops_test.defineTests();
  builder_element_build_ops_test.defineTests();
  builder_elements_test.defineTests();
  builder_helpers_test.defineTests();
  builder_layout_ops_test.defineTests();
  builder_link_targets_test.defineTests();
  builder_test.defineTests();
  line_break_test.defineTests();
  link_test.defineTests();
  locks_current_test.defineTests();
  list_test.defineTests();
  markdown_body_shrink_wrap_test.defineTests();
  max_lines_test.defineTests();
  render_golden_test.defineTests();
  reparent_recognizer_test.defineTests();
  rtl_test.defineTests();
  padding_test.defineTests();
  relaxed_emphasis_test.defineTests();
  scrollable_test.defineTests();
  selectable_multi_block_test.defineTests();
  selection_area_test.defineTests();
  selection_controls_test.defineTests();
  selection_join_test.defineTests();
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
  video_test.defineTests();
  widget_survivors_test.defineTests();
  widget_test.defineTests();
  zfa_sdui_test.defineTests();
  zfa_theme_test.defineTests();
}
