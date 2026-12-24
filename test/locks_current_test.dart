// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() => defineTests();

/// Regression for #142.
///
/// The committed `pubspec.lock` and `example/pubspec.lock` were stale: the root
/// lock recorded `zuraffa_ui` as a path dependency (`../zuraffa_ui`) while
/// `pubspec.yaml` declares it hosted (`^8.0.0-dev.63`), and the example lock
/// pinned the `zuraffa_*` family at `8.0.0-dev.61` while the package is
/// `8.0.0-dev.63`. CI's `flutter pub get` rewrote both lockfiles, dirtying the
/// working tree, and the mutation gate then refused to sweep it
/// (`refusing to sweep a dirty working tree`) — every shard failed in ~40s
/// before a single mutant ran.
///
/// These tests pin the locks to their current, pubspec-consistent state, so a
/// re-stale lock fails here instead of silently dirtying the tree in CI. They
/// are pure file reads (no subprocess, no writes) so the mutation sweep — which
/// runs this file once per mutant — stays cheap and never dirties the tree.
void defineTests() {
  group('pubspec locks are current with their pubspec.yaml', () {
    test('root lock resolves zuraffa_ui hosted, not a stale path dependency', () {
      final _PkgEntry entry = _entry(File('pubspec.lock').readAsStringSync(), 'zuraffa_ui');
      expect(
        entry.source,
        'hosted',
        reason:
            'root pubspec.lock must resolve zuraffa_ui from pub.dev: '
            'pubspec.yaml declares `zuraffa_ui: ^8.0.0-dev.63` (hosted). '
            'A `path: ../zuraffa_ui` entry means the lock is stale and '
            '`flutter pub get` will rewrite it, dirtying the tree for the '
            'mutation gate.',
      );

      expect(
        entry.version,
        _rootVersion(),
        reason:
            'root lock zuraffa_ui version must match the package version '
            '(${_rootVersion()}); a stale lock makes `flutter pub get` dirty it.',
      );
    });

    test('example lock resolves the zuraffa family at the current version', () {
      final String lock = File('example/pubspec.lock').readAsStringSync();
      final String rootVersion = _rootVersion();
      for (final String pkg in const ['zuraffa', 'zuraffa_ast', 'zuraffa_core', 'zuraffa_flutter', 'zuraffa_ui']) {
        final _PkgEntry entry = _entry(lock, pkg);
        expect(
          entry.version,
          rootVersion,
          reason:
              'example/pubspec.lock pins $pkg at ${entry.version ?? '?'}; '
              'it must be $rootVersion. The stale 8.0.0-dev.61 lock makes '
              '`flutter pub get` rewrite the example lock and dirty the tree, '
              'which the mutation gate refuses to sweep.',
        );
      }
    });
  });
}

class _PkgEntry {
  _PkgEntry(this.source, this.version);

  final String? source;
  final String? version;
}

/// The package version declared in the root `pubspec.yaml`.
String _rootVersion() {
  final Match? match = RegExp(
    r'^version:\s*(\S+)',
    multiLine: true,
  ).firstMatch(File('pubspec.yaml').readAsStringSync());
  expect(match, isNotNull, reason: 'could not read `version:` from pubspec.yaml');
  return match![1]!.trim();
}

/// The `source` and `version` of one package entry in a `pubspec.lock` document.
///
/// A package block starts at two-space indent (`  <name>:`) and ends at the
/// next two-space-indented key; `source:`/`version:` sit at four-space indent
/// inside it.
_PkgEntry _entry(String lock, String pkg) {
  final List<String> lines = lock.split('\n');
  for (int i = 0; i < lines.length; i++) {
    if (lines[i] != '  $pkg:') continue;
    String? source;
    String? version;
    for (int j = i + 1; j < lines.length; j++) {
      final String line = lines[j];
      if (RegExp(r'^  \S').hasMatch(line)) break; // next package block
      if (line.startsWith('    source:')) source = _value(line);
      if (line.startsWith('    version:')) version = _value(line);
    }
    return _PkgEntry(source, version);
  }
  return _PkgEntry(null, null);
}

String _value(String line) => line.split(':').skip(1).join(':').trim().replaceAll('"', '');
