// Coverage-floor gate tests (issue #159).
//
// Drives the gate's logic in-process against real temp files, so the fail-closed
// contract - missing lcov, total == 0, below floor, at/above floor, generated
// file exclusion, and 2-decimal truncation - is pinned by tests, not prose.
//
// The gate lives in scripts/ (a tooling script, not package API), so the test
// imports it by relative path.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../scripts/coverage_floor.dart' as gate;

/// Builds a minimal lcov.info from `{path: (linesFound, linesHit)}` records.
String _lcov(Map<String, List<int>> files) {
  final buffer = StringBuffer();
  for (final entry in files.entries) {
    buffer
      ..writeln('SF:${entry.key}')
      ..writeln('LF:${entry.value[0]}')
      ..writeln('LH:${entry.value[1]}')
      ..writeln('end_of_record');
  }
  return buffer.toString();
}

/// A temp dir with `coverage/lcov.info` (or empty) and `coverage-floor.txt`
/// (or [floorText]) written; returns their paths.
({String lcov, String floor}) _fixture({String? lcovText, String? floorText}) {
  final dir = Directory.systemTemp.createTempSync('coverage_floor_gate_');
  final lcov = '${dir.path}/coverage/lcov.info';
  final floor = '${dir.path}/coverage-floor.txt';
  File(lcov)
    ..createSync(recursive: true)
    ..writeAsStringSync(lcovText ?? '');
  File(floor).writeAsStringSync(floorText ?? '0');
  return (lcov: lcov, floor: floor);
}

void main() => defineTests();

void defineTests() {
  test('parseLcov sums LF/LH and counts generated files as skipped', () {
    final coverage = gate.parseLcov(
      _lcov({
        'lib/a.dart': [10, 8],
        'lib/gen.g.dart': [1000, 0],
        'lib/model.dart': [5, 5],
        'lib/theme.g.theme.dart': [7, 3],
      }),
    );
    // non-generated: a.dart 10/8 + model.dart 5/5 = 15/13.
    expect(coverage.total, 15);
    expect(coverage.covered, 13);
    expect(coverage.skippedFiles, 2); // gen.g.dart + theme.g.theme.dart
  });

  test('parseFloorHundredths reads the first non-comment value and ignores comments', () {
    expect(gate.parseFloorHundredths('90\n'), 9000);
    expect(gate.parseFloorHundredths('# commit: x\n# os: linux\n90\n'), 9000);
    expect(gate.parseFloorHundredths('87.65%\n'), 8765);
    expect(gate.parseFloorHundredths(' 90 \n'), 9000); // surrounding whitespace
  });

  test('parseFloorHundredths returns null when there is no usable value', () {
    expect(gate.parseFloorHundredths(''), isNull);
    expect(gate.parseFloorHundredths('# only comments\n'), isNull);
    expect(gate.parseFloorHundredths('lines: 9/10\n'), isNull); // not a bare percentage
  });

  test('missing lcov fails closed (exit 1)', () {
    final f = _fixture(lcovText: null, floorText: '90');
    // remove the lcov to simulate a missing file
    File(f.lcov).deleteSync();
    final result = gate.checkFiles(lcovPath: f.lcov, floorPath: f.floor, printMode: false);
    expect(result.exitCode, 1, reason: result.message);
    expect(result.message, contains('not found'));
  });

  test('empty lcov (total == 0) fails closed (exit 1)', () {
    final f = _fixture(
      lcovText: _lcov({
        'lib/empty.dart': [0, 0],
      }),
      floorText: '1',
    );
    final result = gate.checkFiles(lcovPath: f.lcov, floorPath: f.floor, printMode: false);
    expect(result.exitCode, 1, reason: result.message);
    expect(result.message, contains('total == 0'));
  });

  test('fully empty lcov (no records, total == 0) fails closed (exit 1)', () {
    final f = _fixture(lcovText: '', floorText: '1');
    final result = gate.checkFiles(lcovPath: f.lcov, floorPath: f.floor, printMode: false);
    expect(result.exitCode, 1, reason: result.message);
    expect(result.message, contains('total == 0'));
  });

  test('below floor fails closed (exit 1)', () {
    // 8/10 = 80.00%, floor 90.
    final f = _fixture(
      lcovText: _lcov({
        'lib/a.dart': [10, 8],
      }),
      floorText: '90',
    );
    final result = gate.checkFiles(lcovPath: f.lcov, floorPath: f.floor, printMode: false);
    expect(result.exitCode, 1, reason: result.message);
    expect(result.message, contains('80.00'));
  });

  test('at floor passes (exit 0)', () {
    final f = _fixture(
      lcovText: _lcov({
        'lib/a.dart': [10, 9],
      }),
      floorText: '90',
    );
    final result = gate.checkFiles(lcovPath: f.lcov, floorPath: f.floor, printMode: false);
    expect(result.exitCode, 0, reason: result.message);
  });

  test('above floor passes (exit 0)', () {
    final f = _fixture(
      lcovText: _lcov({
        'lib/a.dart': [10, 9],
      }),
      floorText: '80',
    );
    final result = gate.checkFiles(lcovPath: f.lcov, floorPath: f.floor, printMode: false);
    expect(result.exitCode, 0, reason: result.message);
  });

  test('generated .g.dart is excluded so the floor is met (exit 0)', () {
    // gen.g.dart 0/1000 would crater a raw rate; kept.dart 9/10 = 90.00 >= 90.
    final f = _fixture(
      lcovText: _lcov({
        'lib/kept.dart': [10, 9],
        'lib/gen.g.dart': [1000, 0],
      }),
      floorText: '90',
    );
    final result = gate.checkFiles(lcovPath: f.lcov, floorPath: f.floor, printMode: false);
    expect(result.exitCode, 0, reason: result.message);
  });

  test('generated .zorphy.dart and .g.theme.dart are excluded (exit 0)', () {
    final f = _fixture(
      lcovText: _lcov({
        'lib/kept.dart': [10, 9],
        'lib/model.zorphy.dart': [1000, 0],
        'lib/theme.g.theme.dart': [1000, 0],
      }),
      floorText: '90',
    );
    final result = gate.checkFiles(lcovPath: f.lcov, floorPath: f.floor, printMode: false);
    expect(result.exitCode, 0, reason: result.message);
  });

  test('percentage is truncated to 2 decimals: 66.66 passes, 66.67 fails', () {
    final lcov = _lcov({
      'lib/a.dart': [3, 2],
    }); // 66.666... -> 66.66
    final pass = _fixture(lcovText: lcov, floorText: '66.66');
    expect(
      gate.checkFiles(lcovPath: pass.lcov, floorPath: pass.floor, printMode: false).exitCode,
      0,
      reason: 'truncated 66.66 == floor 66.66 must pass',
    );
    final fail = _fixture(lcovText: lcov, floorText: '66.67');
    expect(
      gate.checkFiles(lcovPath: fail.lcov, floorPath: fail.floor, printMode: false).exitCode,
      1,
      reason: 'truncated 66.66 < floor 66.67 must fail',
    );
  });

  test('--print reports covered/total and the truncated percentage (exit 0)', () {
    final f = _fixture(
      lcovText: _lcov({
        'lib/a.dart': [10, 9],
        'lib/gen.g.dart': [1000, 0],
      }),
      floorText: '0',
    );
    final result = gate.checkFiles(lcovPath: f.lcov, floorPath: f.floor, printMode: true);
    expect(result.exitCode, 0, reason: result.message);
    expect(result.message, contains('9/10'));
    expect(result.message, contains('90.00'));
  });

  test('--print on an empty lcov fails closed (exit 1)', () {
    final f = _fixture(lcovText: '', floorText: '0');
    final result = gate.checkFiles(lcovPath: f.lcov, floorPath: f.floor, printMode: true);
    expect(result.exitCode, 1, reason: result.message);
  });

  test('floor file carrying documentation comments still gates (exit 0)', () {
    final f = _fixture(
      lcovText: _lcov({
        'lib/a.dart': [10, 9],
      }),
      floorText: '# coverage floor (ratchet-only)\n# commit: deadbeef\n# os: ubuntu-latest\n# lines: 9/10\n90\n',
    );
    final result = gate.checkFiles(lcovPath: f.lcov, floorPath: f.floor, printMode: false);
    expect(result.exitCode, 0, reason: result.message);
  });
}
