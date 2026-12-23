<?php

namespace App\Support;

use Symfony\Component\HttpFoundation\StreamedResponse;

class Csv
{
    /**
     * @param  array<int, string>  $columns
     * @param  iterable<array<string, mixed>>  $rows
     */
    public static function download(string $filename, array $columns, iterable $rows): StreamedResponse
    {
        return response()->streamDownload(function () use ($columns, $rows) {
            $out = fopen('php://output', 'w');
            self::write($out, $columns, $rows);
            fclose($out);
        }, $filename, ['Content-Type' => 'text/csv; charset=UTF-8']);
    }

    /** The same file as text, for email attachments. */
    public static function content(array $columns, iterable $rows): string
    {
        $out = fopen('php://temp', 'w+');
        self::write($out, $columns, $rows);
        rewind($out);

        return stream_get_contents($out);
    }

    /** @param resource $out */
    private static function write($out, array $columns, iterable $rows): void
    {
        fwrite($out, "\xEF\xBB\xBF"); // so Excel reads Khmer and accented names correctly
        fputcsv($out, $columns, escape: '');
        foreach ($rows as $row) {
            fputcsv($out, array_map(fn ($column) => self::cell($row[$column] ?? null), $columns), escape: '');
        }
    }

    /** Names come from user input: stop spreadsheets from running them as formulas. */
    private static function cell(mixed $value): mixed
    {
        return is_string($value) && ! is_numeric($value) && preg_match('/^[=+\-@\t\r]/', $value) ? "'".$value : $value;
    }
}
