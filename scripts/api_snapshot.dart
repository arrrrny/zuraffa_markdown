// api_snapshot.dart - prints (or checks) the public API surface of this package.
//
// Delegates to the canonical `api_summary` tool so api.txt has a single,
// tool-maintained format. The previous bespoke AST renderer serialized the
// API differently from api_summary, which made `dart run api_summary --check`
// fail against api.txt (tool mismatch: two tools, two formats). Generating
// and checking through one tool removes the divergence.
//
// Usage:
//   dart run scripts/api_snapshot.dart          # print the summary
//   dart run scripts/api_snapshot.dart --check  # compare with api.txt
//
// Exit codes: 0 = summary printed / matches, 1 = api.txt is stale,
// 2 = usage error.
import 'dart:io';

import 'package:api_summary/api_summary.dart';

const String _apiFile = 'api.txt';

Future<void> main(List<String> arguments) async {
  var check = false;
  for (final argument in arguments) {
    if (argument == '--check') {
      check = true;
    } else {
      stderr.writeln('api_snapshot: unknown argument: $argument');
      exit(2);
    }
  }

  final summary = await apiSummary(Directory.current.path);
  final rendered = ApiSummaryFormat.text.format(summary);

  if (!check) {
    stdout.write(rendered);
    return;
  }

  final file = File(_apiFile);
  final current = file.existsSync() ? file.readAsStringSync() : '';
  if (current == rendered) {
    stdout.writeln('api.txt is up to date');
    return;
  }
  stderr.writeln('api.txt is stale - run `dart run scripts/api_snapshot.dart > api.txt`');
  exit(1);
}
