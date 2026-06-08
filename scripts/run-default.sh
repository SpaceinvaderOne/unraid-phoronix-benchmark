#!/usr/bin/env bash
set -u
set -o pipefail

export HOME=/benchmark/pts-home
export PTS_USER_PATH_OVERRIDE=/benchmark/pts-user/
export PTS_USER_PATH=/benchmark/pts-user
export PTS_TEST_RESULTS_PATH=/benchmark/pts-results
export TEST_RESULTS_DIR=/benchmark/pts-results
export PTS_TEST_INSTALL_ROOT_PATH=/benchmark/pts-cache/installed-tests/
export TEST_DIRECTORY=/benchmark/work

PTS=${PTS:-/phoronix-test-suite/phoronix-test-suite}
BENCHMARK_ROOT=/benchmark
PROFILE=${BENCHMARK_PROFILE:-default}
STAMP=$(date +%Y%m%d-%H%M%S)
RUN_NAME=${RUN_NAME:-unraid-phoronix-${PROFILE}-${STAMP}}
RUN_DIR="$BENCHMARK_ROOT/results/$RUN_NAME"
LOG_DIR="$BENCHMARK_ROOT/logs"
LIVE_LOG="$LOG_DIR/$RUN_NAME-live.log"
FAIL_LOG="$RUN_DIR/failures.log"
MANIFEST="$RUN_DIR/results-manifest.tsv"
RESULT_FOLDERS="$RUN_DIR/result-folders"
EXPORTS="$RUN_DIR/exports"

mkdir -p "$TEST_DIRECTORY" "$LOG_DIR" "$RUN_DIR" "$RESULT_FOLDERS" "$EXPORTS"
ln -sfn "$LIVE_LOG" "$LOG_DIR/latest-live.log"
exec > >(tee -a "$LIVE_LOG") 2>&1

case "$PROFILE" in
  default)
    TESTS=(
      pts/compress-7zip
      pts/compress-zstd
      pts/openssl
      pts/stream
      pts/sqlite
      pts/x264
      pts/stockfish
      local/unraid-nginx-100
      local/unraid-fio-sync
    )
    ;;
  media-extra)
    media_tests=${MEDIA_TESTS:-}
    if [ -z "$media_tests" ]; then
      if [ "${INCLUDE_FFMPEG:-0}" = 1 ]; then
        media_tests=all
      else
        media_tests=x265
      fi
    fi

    case "$media_tests" in
      x265)
        TESTS=(pts/x265)
        ;;
      ffmpeg)
        TESTS=(pts/ffmpeg)
        ;;
      all)
        TESTS=(pts/x265 pts/ffmpeg)
        ;;
      *)
        printf 'ERROR: MEDIA_TESTS must be x265, ffmpeg, or all: %s\n' "$media_tests"
        exit 2
        ;;
    esac
    ;;
  storage-safe)
    TESTS=(local/unraid-fio-sync)
    ;;
  long-cpu)
    TESTS=(pts/build-linux-kernel)
    ;;
  *)
    printf 'ERROR: unknown BENCHMARK_PROFILE: %s\n' "$PROFILE"
    exit 2
    ;;
esac

fstype=$(findmnt -T "$BENCHMARK_ROOT" -n -o FSTYPE 2>/dev/null || true)
if [ "$fstype" = shfs ]; then
  for test_id in "${TESTS[@]}"; do
    if [ "$test_id" = local/unraid-fio-sync ] || [ "$test_id" = pts/fio ]; then
      printf 'ERROR: refusing storage benchmark because /benchmark is shfs.\n'
      exit 3
    fi
  done
fi

printf 'Run: %s\nProfile: %s\nFilesystem: %s\nLive log: %s\n' \
  "$RUN_NAME" "$PROFILE" "${fstype:-unknown}" "$LIVE_LOG"
printf 'result_name\ttest_id\tstatus\tresult_path\n' > "$MANIFEST"

result_roots() {
  printf '%s\n' \
    "$PTS_TEST_RESULTS_PATH" \
    "$PTS_USER_PATH/test-results" \
    "/var/lib/phoronix-test-suite/test-results"
}

find_result() {
  local result_name=$1 root
  while IFS= read -r root; do
    if [ -d "$root/$result_name" ]; then
      printf '%s\n' "$root/$result_name"
      return 0
    fi
  done < <(result_roots)
  return 1
}

export_result() {
  local result_name=$1 format command_output output_path

  if ! "$PTS" result-file-to-text "$result_name" > "$EXPORTS/${result_name}.txt" 2>&1; then
    printf 'WARNING: text export failed for %s\n' "$result_name" >> "$FAIL_LOG"
  fi

  for format in json csv html; do
    command_output=$("$PTS" "result-file-to-$format" "$result_name" 2>&1)
    if [ "$?" -ne 0 ]; then
      printf 'WARNING: %s export failed for %s\n' "$format" "$result_name" >> "$FAIL_LOG"
      continue
    fi

    output_path=$(printf '%s\n' "$command_output" | sed -n 's/^[[:space:]]*Saved Output To:[[:space:]]*//p' | tail -n 1)
    if [ -z "$output_path" ] || [ ! -f "$output_path" ]; then
      printf 'WARNING: %s export path not found for %s\n' "$format" "$result_name" >> "$FAIL_LOG"
      continue
    fi

    cp -f "$output_path" "$EXPORTS/${result_name}.${format}"
  done
}

for test_id in "${TESTS[@]}"; do
  slug=${test_id#*/}
  slug=${slug//\//-}
  result_name="${RUN_NAME}-${slug}"
  test_log="$LOG_DIR/$result_name.log"

  printf '\n=== Installing %s ===\n' "$test_id"
  if ! timeout "${PTS_INSTALL_TIMEOUT:-1h}" "$PTS" batch-install "$test_id" \
      >> "$test_log" 2>&1; then
    printf 'INSTALL FAILED: %s (%s)\n' "$test_id" "$test_log" | tee -a "$FAIL_LOG"
    printf '%s\t%s\tinstall-failed\t\n' "$result_name" "$test_id" >> "$MANIFEST"
    continue
  fi

  printf '\n=== Running %s ===\n' "$test_id"
  if ! (
    cd "$TEST_DIRECTORY" || exit 1
    timeout "${PTS_TEST_TIMEOUT:-4h}" env \
      TEST_RESULTS_NAME="$result_name" \
      TEST_RESULTS_IDENTIFIER="Unraid Phoronix ${slug}" \
      TEST_RESULTS_DESCRIPTION="Docker-based Phoronix benchmark profile: ${PROFILE}" \
      "$PTS" default-benchmark "$test_id"
  ) >> "$test_log" 2>&1; then
    printf 'RUN FAILED: %s (%s)\n' "$test_id" "$test_log" | tee -a "$FAIL_LOG"
    printf '%s\t%s\trun-failed\t\n' "$result_name" "$test_id" >> "$MANIFEST"
    continue
  fi

  source_result=$(find_result "$result_name" || true)
  if [ -z "$source_result" ]; then
    printf 'NO RESULT FOLDER: %s\n' "$test_id" | tee -a "$FAIL_LOG"
    printf '%s\t%s\tmissing-result\t\n' "$result_name" "$test_id" >> "$MANIFEST"
    continue
  fi

  cp -a "$source_result" "$RESULT_FOLDERS/"
  export_result "$result_name"
  printf '%s\t%s\tsuccess\t%s\n' "$result_name" "$test_id" "$source_result" >> "$MANIFEST"
done

"$(dirname "$0")/run-summary.sh" "$RUN_DIR" "$RUN_NAME" || \
  printf 'WARNING: summary generation failed\n' | tee -a "$FAIL_LOG"

printf '\nRun finished: %s\nResults: %s\nLive log: %s\n' \
  "$RUN_NAME" "$RUN_DIR" "$LIVE_LOG"
