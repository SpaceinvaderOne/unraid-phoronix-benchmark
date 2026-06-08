# X15 Review Notes

The packaging was derived from the validated Unraid X15 benchmark pipeline.
For that system, `/benchmark` mapped directly to:

```text
/mnt/boot/pts-nvme-test
```

The publication run used Docker-based PTS on direct ZFS rather than `shfs`.
HDD array tests were excluded because the review unit shipped without drives.
Nginx used 100 connections, which is greater than the X15's 28 hardware
threads. Safe fio used `/benchmark/work`, sync I/O, and buffered filesystem
access. Redis was excluded after the PTS Redis lifecycle failed to produce a
valid measurement.

x265 was validated separately with the official `x265_4.1.tar.gz` Bitbucket
archive, checked against the PTS profile hashes, and placed in the persistent
PTS download cache. The archive is not included in this repository or image.
ffmpeg, Linux kernel build, and y-cruncher were excluded from the publication
set.
