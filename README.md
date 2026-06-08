# Unraid Phoronix Benchmark

A reproducible Docker environment for running a conservative Phoronix Test
Suite benchmark set on Unraid and other homelab systems. The image initializes
a persistent `/benchmark` volume, presets PTS batch mode, seeds the runner
scripts and local suites, and then idles until a benchmark is started.

The currently pinned `phoronix/pts` base image is amd64-focused. Other
architectures are not validated by this project at present.

## Upstream project

This project extends the official `phoronix/pts` Docker image with persistent
Unraid paths, non-interactive runners, local Nginx and fio suites, dependency
coverage, exports, and summary generation.

- Phoronix Test Suite: <https://www.phoronix-test-suite.com/>
- Upstream source: <https://github.com/phoronix-test-suite/phoronix-test-suite>
- Official Docker image: <https://hub.docker.com/r/phoronix/pts>

The exact upstream image used for this release is pinned by digest in the
Dockerfile.

## Installation

Project source and support:

- GitHub: <https://github.com/SpaceinvaderOne/unraid-phoronix-benchmark>
- Docker Hub: <https://hub.docker.com/r/spaceinvaderone/unraid-phoronix-benchmark>

The Unraid template uses the normal rolling release tag:

```text
spaceinvaderone/unraid-phoronix-benchmark:latest
```

To pin the validated v1 release, use:

```text
spaceinvaderone/unraid-phoronix-benchmark:v1
```

## Required mapping

Map a persistent direct pool path to `/benchmark`:

```text
/mnt/cache/unraid-phoronix-benchmark:/benchmark
```

Replace `/mnt/cache` with the actual direct pool mount on the system. Avoid
`/mnt/user` when storage results matter because Unraid `shfs` adds another
filesystem layer. Startup warns on `shfs`; storage runners refuse to use it.

The Unraid template also exposes optional persistent fallbacks for PTS
`/var/lib` and `/var/cache`. All benchmark scripts, logs, work files, caches,
and result exports live beneath `/benchmark`.

## Benchmark profiles

The default profile runs:

- 7-Zip and Zstd compression
- OpenSSL
- STREAM
- SQLite
- x264
- Stockfish
- Nginx with 100 connections through `local/unraid-nginx-100`
- fio 4K random reads through `local/unraid-fio-sync`, using the Docker-safe sync engine against
  `/benchmark/work`

Optional profiles:

- `run-media-extra.sh`: optional x265 and ffmpeg software encoding tests
- `run-long-cpu.sh`: Linux kernel build
- `run-storage-safe.sh`: only the safe filesystem-path fio suite

The x264, x265, and ffmpeg tests are CPU/software encoding benchmarks. They do
not use Intel Quick Sync, VAAPI, Nvidia NVENC, or AMD VCN hardware
transcoding.

Select optional media tests with `MEDIA_TESTS`:

```bash
# Runs x265 only by default.
docker exec Unraid-Phoronix-Benchmark /benchmark/scripts/run-media-extra.sh

# Runs x265 only.
docker exec -e MEDIA_TESTS=x265 Unraid-Phoronix-Benchmark /benchmark/scripts/run-media-extra.sh

# Runs ffmpeg only.
docker exec -e MEDIA_TESTS=ffmpeg Unraid-Phoronix-Benchmark /benchmark/scripts/run-media-extra.sh

# Runs x265 and ffmpeg.
docker exec -e MEDIA_TESTS=all Unraid-Phoronix-Benchmark /benchmark/scripts/run-media-extra.sh
```

`INCLUDE_FFMPEG=1` remains a backwards-compatible alias for
`MEDIA_TESTS=all` when `MEDIA_TESTS` is unset.

Optional media tests may download several GB on first use. The first x265
install may download several GB of source media. These files are stored under
`/benchmark/pts-cache` and reused on later runs as long as the `/benchmark`
mapping is preserved.

Redis is not in the default profile. The PTS Redis lifecycle did not produce a
reliable measurement during project validation and should be treated as a future
external-service test. Raw block-device fio is also intentionally excluded.
No HDD array tests are run by default.

## Run and monitor

```bash
docker exec Unraid-Phoronix-Benchmark /benchmark/scripts/run-default.sh
docker exec Unraid-Phoronix-Benchmark tail -f /benchmark/logs/latest-live.log
```

Results are written to `/benchmark/results/<run-name>`. Each run contains a
manifest, copied raw PTS result folders, available PTS exports, logs, and CSV,
JSON, Markdown, and text summaries.

The fio profile uses buffered filesystem I/O with the sync engine. It is
Docker-safe but influenced by the filesystem and page cache; it is not raw
NVMe block performance.

The image does not require privileged mode. See [benchmark methodology](docs/benchmark-methodology.md)
and [Unraid template notes](docs/unraid-template-notes.md) for operational
details.
