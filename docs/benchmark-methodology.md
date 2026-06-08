# Benchmark Methodology

Source: <https://github.com/SpaceinvaderOne/unraid-phoronix-benchmark>

## Runtime

Benchmarks run with Phoronix Test Suite inside Docker. The container is not
privileged. Test installation, PTS user state, source downloads, working
files, logs, raw result folders, exports, and generated summaries are
persistent beneath `/benchmark`.

The Dockerfile pins the current `phoronix/pts` amd64 image by digest. This
provides reproducible amd64 builds; other architectures are not currently
validated.

PTS 10.8.3 running as root in daemon-style environments checks
`/etc/phoronix-test-suite.xml`. Startup safely links that path to
`/benchmark/pts-user/user-config.xml` when no real file exists. This prevents
batch configuration from living only in an ephemeral container layer. An
existing real file or unrelated symlink is never replaced.

## Storage path

On Unraid, `/benchmark` should map to a direct pool path such as
`/mnt/cache/unraid-phoronix-benchmark`, not `/mnt/user`. The latter is `shfs`
and changes the storage path under test. Startup reports the detected
filesystem, and storage profiles refuse to run when it is `shfs`.

The safe fio profile targets `/benchmark/work`, uses 4K random reads, the sync
engine, buffered I/O, and one job. It avoids Docker `io_uring` permission
failures without privileged mode. It measures the mounted filesystem path and
is page-cache influenced, not raw NVMe block performance.

## Media benchmarks

The x264, x265, and ffmpeg profiles are CPU/software encoding tests. Hardware
transcode testing is not included in v1. Supporting hardware encoding would
require device mappings such as `/dev/dri` and separate Intel, AMD, and Nvidia
configuration and validation.

The first x265 installation may download several GB of source media. These
assets are cached beneath `/benchmark/pts-cache` and reused while the
`/benchmark` mapping is preserved.

## Profiles and reproducibility

The default profile covers compression, crypto, memory bandwidth, SQLite,
x264, Stockfish, `local/unraid-nginx-100`, and
`local/unraid-fio-sync`. x265 is optional because its source
availability has historically required verification against the PTS profile
hashes. ffmpeg and the Linux kernel build are opt-in. Redis, raw block-device
fio, and HDD array tests are excluded from the default profile.

The Dockerfile, local suite XML, batch configuration, and runner scripts are
the source of truth. Source archives, installed test trees, caches, and
benchmark results are intentionally absent from the image and repository.
