# Unraid Template Notes

The template installs
`spaceinvaderone/unraid-phoronix-benchmark:latest`. Use
`spaceinvaderone/unraid-phoronix-benchmark:v1` to pin the validated v1
release.

`/benchmark` is the required persistent mapping. Its default is a direct pool
path so storage tests do not pass through Unraid `shfs`. Use a path such as
`/mnt/cache/unraid-phoronix-benchmark` or
`/mnt/<pool-name>/unraid-phoronix-benchmark`; do not use `/mnt/user` for
storage benchmarks.

`/var/lib/phoronix-test-suite` and `/var/cache/phoronix-test-suite` are
advanced fallback mappings. Their defaults remain beneath the direct
benchmark pool path. There is deliberately no nested
`/var/lib/phoronix-test-suite/test-results` mapping.

The optional media-extra profile can create a large persistent cache beneath
`/benchmark`.

The container is non-privileged, uses bridge networking, initializes on
startup, and then idles. Run profiles with `docker exec`; no startup benchmark
is launched automatically.
