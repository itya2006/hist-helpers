#!/usr/bin/env bash
# Timestamped, deduplicated history helpers.
# Source from an interactive shell or call through bin/hist-search.

HIST_DIR="${HIST_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/hist-helpers}"
HIST_FILE="${HIST_FILE:-$HIST_DIR/history.tsv}"
HIST_LIMIT="${HIST_LIMIT:-2000}"

hist_ensure_store() {
  if [ ! -d "$HIST_DIR" ]; then
    mkdir -p "$HIST_DIR"
  fi
  if [ ! -f "$HIST_FILE" ]; then
    : >"$HIST_FILE"
  fi
}

hist_now() {
  date -u +%Y-%m-%dT%H:%M:%SZ
}

hist_normalize() {
  # Collapse runs of whitespace and strip surrounding padding.
  sed -e 's/[[:space:]][[:space:]]*/ /g' -e 's/^ //' -e 's/ $//'
}

hist_trim() {
  local count tmp
  count=$(wc -l <"$HIST_FILE" | tr -d ' ')
  if [ "$count" -le "$HIST_LIMIT" ]; then
    return 0
  fi
  tmp=$(mktemp "${TMPDIR:-/tmp}/hist.XXXXXX")
  tail -n "$HIST_LIMIT" "$HIST_FILE" >"$tmp"
  mv "$tmp" "$HIST_FILE"
}

hist_append() {
  local cmd last
  cmd=$(printf '%s\n' "$*" | hist_normalize)
  if [ -z "$cmd" ]; then
    return 0
  fi
  hist_ensure_store
  last=$(tail -n 1 "$HIST_FILE" | cut -f2-)
  if [ "$cmd" = "$last" ]; then
    return 0
  fi
  printf '%s\t%s\n' "$(hist_now)" "$cmd" >>"$HIST_FILE"
  hist_trim
}

hist_dedup() {
  # Keep the newest row for every distinct command, in recency order.
  awk '
    BEGIN { FS = "\t" }
    { cmd = $2; latest[cmd] = $0; seen[cmd] = NR }
    END { for (c in latest) printf "%d\t%s\n", seen[c], latest[c] }
  ' | sort -n | cut -f2-
}

hist_reverse() {
  awk '{ rows[NR] = $0 } END { for (i = NR; i >= 1; i--) print rows[i] }'
}

hist_search() {
  local query="${1:-}" limit="${2:-20}"
  if [ ! -f "$HIST_FILE" ]; then
    return 0
  fi
  if [ -n "$query" ]; then
    grep -i -F -- "$query" "$HIST_FILE" | hist_dedup
  else
    hist_dedup <"$HIST_FILE"
  fi | hist_reverse | head -n "$limit"
}

hist_load_config() {
  local file="${1:-}" line key value
  if [ -z "$file" ] || [ ! -f "$file" ]; then
    return 0
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      ''|'#'*) continue ;;
      *:*) ;;
      *) continue ;;
    esac
    key=${line%%:*}
    value=${line#*:}
    key=$(printf '%s' "$key" | tr -d '[:space:]')
    value=$(printf '%s' "$value" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/^"//' -e 's/"$//')
    case "$key" in
      history_file)
        if [ -n "$value" ]; then
          HIST_FILE="$value"
        fi
        ;;
      limit)
        case "$value" in
          ''|*[!0-9]*) : ;;
          *) HIST_LIMIT="$value" ;;
        esac
        ;;
      *) : ;;
    esac
  done <"$file"
}
