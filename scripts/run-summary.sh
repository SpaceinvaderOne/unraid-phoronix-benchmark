#!/usr/bin/env bash
set -euo pipefail

export HOME=/benchmark/pts-home
export PTS_USER_PATH_OVERRIDE=/benchmark/pts-user/
export PTS_USER_PATH=/benchmark/pts-user
export PTS_TEST_RESULTS_PATH=/benchmark/pts-results
export TEST_RESULTS_DIR=/benchmark/pts-results
export PTS_TEST_INSTALL_ROOT_PATH=/benchmark/pts-cache/installed-tests/
export TEST_DIRECTORY=/benchmark/work

PTS=${PTS:-/phoronix-test-suite/phoronix-test-suite}
RUN_DIR=${1:-}
if [ -z "$RUN_DIR" ]; then
  RUN_DIR=$(find /benchmark/results -mindepth 1 -maxdepth 1 -type d \
    -printf '%T@ %p\n' | sort -nr | awk 'NR == 1 { print $2 }')
fi

if [ -z "$RUN_DIR" ] || [ ! -d "$RUN_DIR" ]; then
  printf 'ERROR: result directory not found: %s\n' "$RUN_DIR"
  exit 1
fi

RUN_NAME=${2:-$(basename "$RUN_DIR")}
EXPORTS="$RUN_DIR/exports"
MANIFEST="$RUN_DIR/results-manifest.tsv"

mkdir -p "$EXPORTS"

collect_export() {
  local result_name=$1 format command_output output_path

  if ! "$PTS" result-file-to-text "$result_name" > "$EXPORTS/${result_name}.txt" 2>&1; then
    printf 'WARNING: text export failed for %s\n' "$result_name" >&2
  fi

  for format in json csv html; do
    if ! command_output=$("$PTS" "result-file-to-$format" "$result_name" 2>&1); then
      printf 'WARNING: %s export failed for %s\n' "$format" "$result_name" >&2
      continue
    fi

    output_path=$(printf '%s\n' "$command_output" | sed -n 's/^[[:space:]]*Saved Output To:[[:space:]]*//p' | tail -n 1)
    if [ -z "$output_path" ] || [ ! -f "$output_path" ]; then
      printf 'WARNING: %s export path not found for %s\n' "$format" "$result_name" >&2
      continue
    fi

    cp -f "$output_path" "$EXPORTS/${result_name}.${format}"
  done
}

if [ -f "$MANIFEST" ]; then
  while IFS=$'\t' read -r result_name test_id status result_path; do
    [ "$result_name" = result_name ] && continue
    [ "$status" = success ] || continue
    collect_export "$result_name"
  done < "$MANIFEST"
fi

exec "$(dirname "$0")/summarize-results.php" "$RUN_DIR" "$RUN_NAME"
