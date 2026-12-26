// coverage_floor.dart - pure logic for the coverage-floor gate (issue #159).
//
// The gate enforces a ratchet-only line-coverage floor for `lib/`:
//   * a missing lcov file,
//   * an lcov with total == 0 (nothing measured),
//   * a measured coverage below the committed floor,
// all fail closed (non-zero exit); an equal-or-above measurement passes.
//
// Generated files (*.g.dart, *.zorphy.dart, *.g.theme.dart) are excluded from
// the total so build output cannot mask or deflate the measured floor.
//
// This file holds no I/O decisions beyond reading the two inputs in
// [checkFiles]; the parsing/comparison is pure and tested in-process.
import 'dart:io';

/// Suffixes of generated files excluded from the coverage total.
const List<String> kGeneratedSuffixes = <String>['.g.dart', '.zorphy.dart', '.g.theme.dart'];

/// The measured coverage over non-generated files.
final class Coverage {
  const Coverage({required this.covered, required this.total, required this.skippedFiles});

  /// Executable lines covered by tests.
  final int covered;

  /// Total executable lines across non-generated files.
  final int total;

  /// Number of generated-file records excluded from the totals.
  final int skippedFiles;

  /// The measured percentage truncated to 2 decimals, as hundredths
  /// (8765 == 87.65%). Null when [total] is 0 (nothing measurable).
  int? get hundredths => total == 0 ? null : (covered * 10000) ~/ total;
}

/// Parses lcov.info text, excluding records whose `SF:` path ends in a generated
/// suffix. Returns the totals; [Coverage.total] is 0 when nothing measurable
/// remains (empty input, or every record generated).
Coverage parseLcov(String text) {
  var covered = 0;
  var total = 0;
  var skippedFiles = 0;
  String? currentFile;
  var linesFound = 0;
  var linesHit = 0;

  void flush() {
    final file = currentFile;
    if (file == null) return;
    if (kGeneratedSuffixes.any(file.endsWith)) {
      skippedFiles++;
    } else {
      total += linesFound;
      covered += linesHit;
    }
    currentFile = null;
    linesFound = 0;
    linesHit = 0;
  }

  for (final rawLine in text.split('\n')) {
    final line = rawLine.trim();
    if (line.startsWith('SF:')) {
      currentFile = line.substring(3).trim();
      linesFound = 0;
      linesHit = 0;
    } else if (line.startsWith('LF:')) {
      linesFound = int.tryParse(line.substring(3).trim()) ?? 0;
    } else if (line.startsWith('LH:')) {
      linesHit = int.tryParse(line.substring(3).trim()) ?? 0;
    } else if (line == 'end_of_record') {
      flush();
    }
  }
  flush(); // tolerate a missing trailing end_of_record

  return Coverage(covered: covered, total: total, skippedFiles: skippedFiles);
}

/// Parses the floor file: the first non-blank, non-`#` line, with a trailing
/// `%` stripped, as hundredths (e.g. `87.65` -> 8765, `90` -> 9000).
///
/// Returns null when there is no non-comment line or it is not a bare decimal
/// number, which the gate treats as an unusable floor (fail closed).
int? parseFloorHundredths(String text) {
  for (final rawLine in text.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    var token = line;
    if (token.endsWith('%')) token = token.substring(0, token.length - 1).trim();
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(token);
    if (match == null) return null;
    final whole = int.parse(match.group(1)!);
    final fraction = match.group(2) ?? '';
    final padded = '${fraction}00'.substring(0, 2);
    return whole * 100 + int.parse(padded);
  }
  return null;
}

/// The outcome of applying the gate: an exit code and a one-line message.
final class GateResult {
  const GateResult(this.exitCode, this.message);

  /// 0 when the floor is met (or in `--print` mode when measurable), else 1.
  final int exitCode;

  /// Human-readable outcome printed to stdout.
  final String message;
}

String _formatPercent(int hundredths) => (hundredths / 100).toStringAsFixed(2);

/// Reads [lcovPath] and [floorPath] and applies the gate.
///
/// In [printMode] the measured `covered/total percent` is reported and the
/// floor is not consulted (used to measure the floor value); otherwise the
/// measurement must be >= the floor. Missing lcov or floor, a total of 0, an
/// unusable floor, or a measurement below the floor all exit non-zero.
GateResult checkFiles({required String lcovPath, required String floorPath, required bool printMode}) {
  if (!File(lcovPath).existsSync()) {
    return GateResult(1, 'coverage file not found: $lcovPath');
  }
  final coverage = parseLcov(File(lcovPath).readAsStringSync());
  if (coverage.total == 0) {
    return GateResult(1, 'no executable lines (total == 0) in $lcovPath');
  }
  if (printMode) {
    return GateResult(0, '${coverage.covered}/${coverage.total} ${_formatPercent(coverage.hundredths!)}%');
  }
  if (!File(floorPath).existsSync()) {
    return GateResult(1, 'floor file not found: $floorPath');
  }
  final floor = parseFloorHundredths(File(floorPath).readAsStringSync());
  if (floor == null) {
    return GateResult(1, 'floor file has no usable percentage: $floorPath');
  }
  final measured = coverage.hundredths!;
  if (measured < floor) {
    return GateResult(
      1,
      'coverage floor FAIL: ${_formatPercent(measured)}% '
      '(${coverage.covered}/${coverage.total} lines) < floor '
      '${_formatPercent(floor)}%',
    );
  }
  return GateResult(
    0,
    'coverage floor ok: ${_formatPercent(measured)}% '
    '(${coverage.covered}/${coverage.total} lines) >= floor '
    '${_formatPercent(floor)}%',
  );
}
