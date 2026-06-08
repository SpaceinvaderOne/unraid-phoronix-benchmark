#!/usr/bin/env php
<?php
declare(strict_types=1);

if ($argc < 4) {
    fwrite(STDERR, "Usage: create-final-merged.php OUTPUT_DIR SOURCE_RUN SOURCE_RUN [...]\n");
    exit(2);
}

$outputDir = rtrim($argv[1], '/');
$sourceDirs = array_slice($argv, 2);
if (!is_dir($outputDir) && !mkdir($outputDir, 0775, true) && !is_dir($outputDir)) {
    throw new RuntimeException("Unable to create $outputDir");
}

$rows = [];
foreach ($sourceDirs as $sourceDir) {
    $csvPaths = glob(rtrim($sourceDir, '/') . '/*summary.csv') ?: [];
    foreach ($csvPaths as $csvPath) {
        $handle = fopen($csvPath, 'rb');
        $headers = fgetcsv($handle) ?: [];
        while (($values = fgetcsv($handle)) !== false) {
            $row = array_combine($headers, $values);
            if ($row === false) {
                continue;
            }
            $test = $row['test'] ?? $row['test_name'] ?? $row['Test'] ?? '';
            $value = $row['result'] ?? $row['result_value'] ?? $row['Result'] ?? '';
            if ($test === '' || $value === '' || stripos($test, 'redis') !== false) {
                continue;
            }
            $rows[] = [
                'Category' => $row['category'] ?? $row['Category'] ?? 'Other',
                'Test' => $test,
                'Result' => $value,
                'Unit' => $row['unit'] ?? $row['Unit'] ?? '',
                'Better' => $row['better'] ?? $row['Better'] ?? 'Unknown',
                'Source run' => basename($sourceDir),
                'Caveat' => '',
            ];
        }
        fclose($handle);
    }
}

$base = $outputDir . '/final-summary';
$headers = ['Category', 'Test', 'Result', 'Unit', 'Better', 'Source run', 'Caveat'];
$csv = fopen($base . '.csv', 'wb');
fputcsv($csv, $headers);
foreach ($rows as $row) {
    fputcsv($csv, array_map(static fn(string $key): string => $row[$key], $headers));
}
fclose($csv);

file_put_contents($base . '.json', json_encode([
    'generated_at' => gmdate('c'),
    'source_runs' => array_map('basename', $sourceDirs),
    'results' => $rows,
], JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . PHP_EOL);

$md = ['# Final Merged Benchmark Summary', '',
    '| Category | Test | Result | Unit | Better | Source run | Caveat |',
    '| --- | --- | ---: | --- | --- | --- | --- |'];
$txt = ['Final merged benchmark summary', ''];
foreach ($rows as $row) {
    $clean = static fn(string $value): string => str_replace('|', '/', $value);
    $md[] = '| ' . implode(' | ', array_map($clean, array_values($row))) . ' |';
    $txt[] = sprintf('%s: %s %s [%s] - %s', $row['Test'], $row['Result'],
        $row['Unit'], $row['Better'], $row['Source run']);
}
file_put_contents($base . '.md', implode(PHP_EOL, $md) . PHP_EOL);
file_put_contents($base . '.txt', implode(PHP_EOL, $txt) . PHP_EOL);

printf("Merged %d rows into %s.{csv,json,md,txt}\n", count($rows), $base);
