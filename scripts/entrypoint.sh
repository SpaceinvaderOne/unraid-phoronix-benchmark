#!/usr/bin/env bash
set -euo pipefail

/opt/unraid-phoronix-benchmark/scripts/init-benchmark-env.sh

if [ "$#" -gt 0 ]; then
  exec "$@"
fi

exec tail -f /dev/null
