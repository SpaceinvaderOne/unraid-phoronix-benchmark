#!/usr/bin/env bash
set -euo pipefail

export HOME=/benchmark/pts-home
export PTS_USER_PATH_OVERRIDE=/benchmark/pts-user/
export PTS_USER_PATH=/benchmark/pts-user
export PTS_TEST_RESULTS_PATH=/benchmark/pts-results
export TEST_RESULTS_DIR=/benchmark/pts-results
export PTS_TEST_INSTALL_ROOT_PATH=/benchmark/pts-cache/installed-tests/
export TEST_DIRECTORY=/benchmark/work

export BENCHMARK_PROFILE=storage-safe
exec "$(dirname "$0")/run-default.sh"
