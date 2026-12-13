#!/usr/bin/env bash
# Covers normalization, append dedup, dedup ordering, and search filtering.
set -eu

ROOT_DIR="${HIST_HELPERS_ROOT:-$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)}"
work=$(mktemp -d "${TMPDIR:-/tmp}/hist-test.XXXXXX")
trap 'rm -rf "$work"' EXIT

export HIST_DIR="$work/store"
export HIST_FILE="$work/store/history.tsv"

# shellcheck source=../lib/history.sh
. "$ROOT_DIR/lib/history.sh"

hist_ensure_store
hist_append "  git    status "
hist_append "  git    status "
hist_append "ls -la"
hist_append "git status"

count=$(wc -l <"$HIST_FILE" | tr -d ' ')
if [ "$count" != "3" ]; then
  printf 'append count: %s\n' "$count" >&2
  exit 1
fi

first_cmd=$(head -n 1 "$HIST_FILE" | cut -f2)
if [ "$first_cmd" != "git status" ]; then
  printf 'normalize: %s\n' "$first_cmd" >&2
  exit 1
fi

order=$(hist_dedup <"$HIST_FILE" | cut -f2 | tr '\n' '|')
if [ "$order" != "ls -la|git status|" ]; then
  printf 'dedup order: %s\n' "$order" >&2
  exit 1
fi

match=$(hist_search git 5 | cut -f2)
if [ "$match" != "git status" ]; then
  printf 'search: %s\n' "$match" >&2
  exit 1
fi

printf 'case_dedup passed\n'
