// check_coverage_floor.dart - CLI for the coverage-floor gate (issue #159).
//
// Enforces the ratchet-only line-coverage floor committed in coverage-floor.txt
// against a coverage/lcov.info produced by `flutter test --coverage`. Exits
// non-zero when the lcov is missing, has total == 0, or measures below the
// floor, and when the floor file is missing or unusable.
//
// Usage:
//   dart run scripts/check_coverage_floor.dart [--lcov <path>] [--floor <path>] [--print]
// Defaults: --lcov coverage/lcov.info, --floor coverage-floor.txt.
//   --print   report the measured covered/total and percentage instead of
//             comparing to the floor (used to measure/refresh the floor).
//
// Exit codes: 0 pass (or measured in --print), 1 fail closed, 2 usage error.
import 'dart:io';

import 'coverage_floor.dart' as gate;

const String _usage = '''
usage: dart run scripts/check_coverage_floor.dart [options]

  --lcov <path>    lcov.info to measure (default: coverage/lcov.info)
  --floor <path>   floor file with the percentage (default: coverage-floor.txt)
  --print          print the measured covered/total and percentage; do not
                   compare to the floor
  -h, --help       show this message

Exit codes: 0 pass/measured, 1 fail closed, 2 usage error.
''';

void main(List<String> args) {
  String? lcov;
  String? floor;
  var printMode = false;
  final positional = <String>[];
  String? error;

  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--lcov':
        if (i + 1 >= args.length) {
          error = '--lcov needs a path';
        } else {
          lcov = args[++i];
        }
      case '--floor':
        if (i + 1 >= args.length) {
          error = '--floor needs a path';
        } else {
          floor = args[++i];
        }
      case '--print':
        printMode = true;
      case '-h':
      case '--help':
        stdout.writeln(_usage);
        exit(0);
      default:
        if (args[i].startsWith('-')) {
          error = 'unknown argument: ${args[i]}';
        } else {
          positional.add(args[i]);
        }
    }
    if (error != null) break;
  }

  if (error != null) {
    stderr.writeln('check_coverage_floor: $error');
    stderr.writeln(_usage);
    exit(2);
  }
  if (positional.isNotEmpty) {
    stderr.writeln('check_coverage_floor: unexpected argument: ${positional.first}');
    stderr.writeln(_usage);
    exit(2);
  }

  final result = gate.checkFiles(
    lcovPath: lcov ?? 'coverage/lcov.info',
    floorPath: floor ?? 'coverage-floor.txt',
    printMode: printMode,
  );
  stdout.writeln(result.message);
  exit(result.exitCode);
}
