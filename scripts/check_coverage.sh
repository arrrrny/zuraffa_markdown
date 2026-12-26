#!/usr/bin/env bash
# check_coverage.sh - run the suite with coverage and enforce the floor (issue #159).
#
# Produces coverage/lcov.info via `flutter test --coverage` (Flutter writes
# lcov.info natively, so no separate coverage formatter is needed) and runs
# scripts/check_coverage_floor.dart. The gate excludes generated files
# (*.g.dart, *.zorphy.dart, *.g.theme.dart) and fails closed when the lcov is
# missing, has total == 0, or measures below the committed floor in
# coverage-floor.txt.
#
# Usage: ./scripts/check_coverage.sh [--print]
#   --print  report the measured covered/total and percentage instead of
#            comparing to the floor (used to measure/refresh the floor).
set -euo pipefail
cd "$(dirname "$0")/.."

print_mode=0
if [[ "${1:-}" == "--print" ]]; then
  print_mode=1
  shift
fi

rm -rf coverage
flutter test --coverage --concurrency=2

if [[ "$print_mode" == "1" ]]; then
  dart run scripts/check_coverage_floor.dart --print
else
  dart run scripts/check_coverage_floor.dart
fi
