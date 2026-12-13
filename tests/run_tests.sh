#!/usr/bin/env bash
# Runs every tests/case_*.sh script against a scratch store.
set -u

TESTS_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$TESTS_DIR/.." && pwd)
failures=0
total=0

for case_file in "$TESTS_DIR"/case_*.sh; do
  if [ ! -f "$case_file" ]; then
    continue
  fi
  total=$((total + 1))
  name=$(basename "$case_file")
  if HIST_HELPERS_ROOT="$ROOT_DIR" bash "$case_file"; then
    printf 'ok   %s\n' "$name"
  else
    printf 'FAIL %s\n' "$name"
    failures=$((failures + 1))
  fi
done

printf '%s case(s), %s failure(s)\n' "$total" "$failures"
if [ "$failures" -ne 0 ]; then
  exit 1
fi
