#!/usr/bin/env bash
set -euo pipefail

IMAGE_ROOT=/opt/unraid-phoronix-benchmark
BENCHMARK_ROOT=/benchmark
SCRIPT_ROOT="$BENCHMARK_ROOT/scripts"
DEFAULT_ROOT="$SCRIPT_ROOT/.defaults"
PTS_USER_ROOT="$BENCHMARK_ROOT/pts-user"
SUITE_ROOT="$PTS_USER_ROOT/test-suites/local"
PTS_CONFIG="$PTS_USER_ROOT/user-config.xml"
SYSTEM_PTS_CONFIG=/etc/phoronix-test-suite.xml

mkdir -p \
  "$SCRIPT_ROOT" "$DEFAULT_ROOT" "$BENCHMARK_ROOT/results" \
  "$BENCHMARK_ROOT/logs" "$BENCHMARK_ROOT/work" "$PTS_USER_ROOT" \
  "$BENCHMARK_ROOT/pts-results" "$BENCHMARK_ROOT/pts-cache/installed-tests" \
  "$BENCHMARK_ROOT/pts-home" "$BENCHMARK_ROOT/download-cache" "$SUITE_ROOT"

for source in "$IMAGE_ROOT"/scripts/*; do
  [ -f "$source" ] || continue
  name="$(basename "$source")"
  cp -f "$source" "$DEFAULT_ROOT/$name"
  chmod --reference="$source" "$DEFAULT_ROOT/$name" 2>/dev/null || true
  if [ ! -e "$SCRIPT_ROOT/$name" ]; then
    cp "$source" "$SCRIPT_ROOT/$name"
    chmod --reference="$source" "$SCRIPT_ROOT/$name" 2>/dev/null || true
  fi
done

for source in "$IMAGE_ROOT"/test-suites/local/*; do
  [ -d "$source" ] || continue
  name="$(basename "$source")"
  if [ ! -e "$SUITE_ROOT/$name" ]; then
    cp -a "$source" "$SUITE_ROOT/$name"
  fi
done

if [ ! -e "$PTS_CONFIG" ]; then
  cat > "$PTS_CONFIG" <<'XML'
<?xml version="1.0"?>
<PhoronixTestSuite>
  <Options>
    <OpenBenchmarking>
      <AnonymousUsageReporting>FALSE</AnonymousUsageReporting>
      <AnonymousSoftwareReporting>FALSE</AnonymousSoftwareReporting>
      <AnonymousHardwareReporting>FALSE</AnonymousHardwareReporting>
      <IndexCacheTTL>3</IndexCacheTTL>
      <AlwaysUploadSystemLogs>FALSE</AlwaysUploadSystemLogs>
    </OpenBenchmarking>
    <General>
      <DefaultBrowser></DefaultBrowser>
      <UsePhodeviCache>TRUE</UsePhodeviCache>
      <DefaultDisplayMode>DEFAULT</DefaultDisplayMode>
      <PhoromaticServers></PhoromaticServers>
    </General>
    <Modules>
      <LoadModules>toggle_screensaver,update_checker</LoadModules>
    </Modules>
    <Installation>
      <EnvironmentDirectory>/benchmark/pts-cache/installed-tests/</EnvironmentDirectory>
      <CacheDirectory>/benchmark/download-cache/</CacheDirectory>
    </Installation>
    <Testing>
      <SaveSystemLogs>TRUE</SaveSystemLogs>
      <ResultsDirectory>/benchmark/pts-user/test-results/</ResultsDirectory>
      <AlwaysUploadResultsToOpenBenchmarking>FALSE</AlwaysUploadResultsToOpenBenchmarking>
      <AutoLoadExternalDependencies>TRUE</AutoLoadExternalDependencies>
    </Testing>
    <BatchMode>
      <SaveResults>TRUE</SaveResults>
      <OpenBrowser>FALSE</OpenBrowser>
      <UploadResults>FALSE</UploadResults>
      <PromptForTestIdentifier>FALSE</PromptForTestIdentifier>
      <PromptForTestDescription>FALSE</PromptForTestDescription>
      <PromptSaveName>FALSE</PromptSaveName>
      <RunAllTestCombinations>TRUE</RunAllTestCombinations>
      <Configured>TRUE</Configured>
    </BatchMode>
  </Options>
</PhoronixTestSuite>
XML
fi

# PTS 10.8.3 running as root/daemon prefers /etc/phoronix-test-suite.xml.
# Link it to persistent state only when no real config would be displaced.
if [ -L "$SYSTEM_PTS_CONFIG" ]; then
  current_target="$(readlink "$SYSTEM_PTS_CONFIG")"
  if [ "$current_target" != "$PTS_CONFIG" ]; then
    printf 'WARNING: leaving existing PTS config symlink unchanged: %s -> %s\n' \
      "$SYSTEM_PTS_CONFIG" "$current_target"
  fi
elif [ -e "$SYSTEM_PTS_CONFIG" ]; then
  printf 'WARNING: leaving existing PTS config file unchanged: %s\n' "$SYSTEM_PTS_CONFIG"
else
  ln -s "$PTS_CONFIG" "$SYSTEM_PTS_CONFIG"
fi

fstype="$(findmnt -T "$BENCHMARK_ROOT" -n -o FSTYPE 2>/dev/null || true)"
printf 'Benchmark path: %s (filesystem: %s)\n' \
  "$BENCHMARK_ROOT" "${fstype:-unknown}"
if [ "$fstype" = shfs ]; then
  printf 'WARNING: /benchmark is shfs. Use a direct pool path for storage benchmarks.\n'
fi

printf 'PTS configuration: %s\n' "$PTS_CONFIG"
printf 'Persistent scripts: %s\n' "$SCRIPT_ROOT"
printf 'Image defaults: %s\n' "$DEFAULT_ROOT"
