#!/usr/bin/env php
<?php
declare(strict_types=1);

$resultDir = $argv[1] ?? '/benchmark/results';
$runName = $argv[2] ?? basename($resultDir);
$foldersDir = rtrim($resultDir, '/') . '/result-folders';
$base = rtrim($resultDir, '/') . '/benchmark-summary';

function xmlText(SimpleXMLElement $node, string $path): string
{
    $found = $node->xpath($path);
    return $found && isset($found[0]) ? trim((string) $found[0]) : '';
}

function direction(string $value): string
{
    switch (strtoupper(trim($value))) {
        case 'HIB':
            return 'Higher is better';
        case 'LIB':
            return 'Lower is better';
        default:
            return $value !== '' ? $value : 'Unknown';
    }
}

function category(string $name): string
{
    $map = [
        '7-zip' => 'CPU compression',
        'zstd' => 'CPU compression',
        'openssl' => 'Crypto',
        'stream' => 'Memory bandwidth',
        'sqlite' => 'Database',
        'nginx' => 'Web/server',
        'x264' => 'Media encoding',
        'x265' => 'Media encoding',
        'ffmpeg' => 'Media encoding',
        'stockfish' => 'Search/integer CPU',
        'fio' => 'Filesystem-path storage',
        'linux kernel' => 'Long CPU',
    ];
    foreach ($map as $needle => $value) {
        if (stripos($name, $needle) !== false) {
            return $value;
        }
    }
    return 'Other';
}

$paths = glob($foldersDir . '/*/composite.xml') ?: [];
$rows = [];
foreach ($paths as $path) {
    $xml = simplexml_load_file($path);
    if ($xml === false) {
        continue;
    }
    $folder = basename(dirname($path));
    foreach ($xml->Result as $result) {
        $title = trim((string) $result->Title);
        foreach ($result->Data->Entry as $entry) {
            $rows[] = [
                'category' => category($title . ' ' . $folder),
                'test' => $title,
                'result' => trim((string) $entry->Value),
                'unit' => trim((string) $result->Scale),
                'better' => direction((string) $result->Proportion),
                'arguments' => trim((string) $result->Arguments),
                'identifier' => trim((string) $entry->Identifier),
                'result_folder' => $folder,
                'timestamp' => xmlText($xml, '/PhoronixTestSuite/System/TimeStamp'),
            ];
        }
    }
}

usort($rows, static fn(array $a, array $b): int =>
    [$a['category'], $a['test'], $a['arguments']] <=>
    [$b['category'], $b['test'], $b['arguments']]
);

$csv = fopen($base . '.csv', 'wb');
$headers = ['category', 'test', 'result', 'unit', 'better', 'arguments',
    'identifier', 'result_folder', 'timestamp'];
fputcsv($csv, $headers);
foreach ($rows as $row) {
    fputcsv($csv, array_map(static fn(string $key): string => $row[$key], $headers));
}
fclose($csv);

file_put_contents($base . '.json', json_encode([
    'run_name' => $runName,
    'generated_at' => gmdate('c'),
    'caveats' => [
        'Docker-based Phoronix Test Suite.',
        '/benchmark should use a direct pool path rather than Unraid shfs.',
        'Safe fio uses a filesystem path, sync engine, and buffered I/O.',
        'HDD array tests and Redis are not part of the default profile.',
    ],
    'results' => $rows,
], JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . PHP_EOL);

$md = ["# Benchmark Summary", "", "Run: `$runName`", "",
    "| Category | Test | Result | Unit | Better | Arguments |",
    "| --- | --- | ---: | --- | --- | --- |"];
$txt = ["Benchmark summary", "Run: $runName", ""];
foreach ($rows as $row) {
    $clean = static fn(string $value): string => str_replace('|', '/', $value);
    $md[] = sprintf('| %s | %s | %s | %s | %s | %s |',
        $clean($row['category']), $clean($row['test']), $clean($row['result']),
        $clean($row['unit']), $clean($row['better']), $clean($row['arguments']));
    $txt[] = sprintf('%s: %s %s [%s]', $row['test'], $row['result'],
        $row['unit'], $row['better']);
}
file_put_contents($base . '.md', implode(PHP_EOL, $md) . PHP_EOL);
file_put_contents($base . '.txt', implode(PHP_EOL, $txt) . PHP_EOL);

printf("Wrote %s.{csv,json,md,txt}\n", $base);
