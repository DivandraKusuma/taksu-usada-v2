<?php

namespace App\Console\Commands;

use App\Models\IllegalProduct;
use App\Models\RegistryEntry;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use League\Csv\Reader;
use League\Csv\Exception as CsvException;
use League\Csv\UnavailableStream;

class ImportNIE extends Command
{
    protected $signature = 'import:nie
                            {csv : Path to CSV file}
                            {--type=registry : registry | illegal}
                            {--source-url= : Source URL for all rows}
                            {--dry-run : Show what would be imported without writing}
                            {--chunk=200 : Rows per batch}
                            {--replace : Delete existing rows before importing}';

    protected $description = 'Import NIE registry or illegal products from CSV.';
    private array $stats = ['created' => 0, 'updated' => 0, 'skipped' => 0, 'errors' => 0];

    public function handle(): int
    {
        $path = $this->argument('csv');

        if (! file_exists($path)) {
            $this->error("File not found: {$path}");

            return 1;
        }

        $this->info("Reading: {$path}");
        $this->info("Mode: " . ($this->option('dry-run') ? 'DRY RUN' : 'WRITE'));
        $this->info("Type: " . $this->option('type'));

        try {
            $csv = Reader::createFromPath($path, 'r');
            $csv->setHeaderOffset(0);
            $headers = $csv->getHeader();
        } catch (CsvException|UnavailableStream $e) {
            $this->error("CSV error: " . $e->getMessage());

            return 1;
        }

        $this->line('Headers: ' . implode(', ', $headers));

        $model = $this->option('type') === 'illegal' ? IllegalProduct::class : RegistryEntry::class;
        $rows = $csv->getRecords();
        $batch = [];
        $total = 0;

        foreach ($rows as $offset => $row) {
            $total++;
            $row = array_intersect_key($row, array_flip($headers));

            if ($this->option('dry-run')) {
                $this->line("[{$total}] " . json_encode($row));
                continue;
            }

            $batch[] = $row;

            if (count($batch) >= (int) $this->option('chunk')) {
                $this->processBatch($batch, $model, $headers);
                $batch = [];
                $this->line("... {$total} rows");
            }
        }

        if (! empty($batch)) {
            $this->processBatch($batch, $model, $headers);
        }

        $this->newLine();
        $this->info("Total rows: {$total}");
        $this->line("  Created: " . $this->stats['created']);
        $this->line("  Updated: " . $this->stats['updated']);
        $this->line("  Skipped: " . $this->stats['skipped']);
        $this->line("  Errors:  " . $this->stats['errors']);

        return $this->stats['errors'] > 0 ? 1 : 0;
    }

    private function processBatch(array $batch, string $model, array $headers): void
    {
        DB::transaction(function () use ($batch, $model, $headers) {
            foreach ($batch as $row) {
                $this->upsertRow($row, $model, $headers);
            }
        });
    }

    private function upsertRow(array $row, string $model, array $headers): void
    {
        try {
            $data = $this->normalize($row, $headers);

            if ($data === null) {
                $this->stats['skipped']++;

                return;
            }

            if ($model === RegistryEntry::class) {
                $this->upsertRegistry($data);
            } else {
                $this->upsertIllegal($data);
            }
        } catch (\Throwable $e) {
            $this->stats['errors']++;
            Log::warning('ImportNIE error', ['row' => $row, 'error' => $e->getMessage()]);
        }
    }

    private function upsertRegistry(array $data): void
    {
        $nie = $data['nie'] ?? null;

        if (! $nie) {
            $this->stats['skipped']++;

            return;
        }

        $existing = RegistryEntry::where('nie', $nie)->first();

        if ($existing) {
            $existing->update($data);
            $this->stats['updated']++;
        } else {
            RegistryEntry::create($data);
            $this->stats['created']++;
        }
    }

    private function upsertIllegal(array $data): void
    {
        if (empty($data['product_name']) && empty($data['nie'])) {
            $this->stats['skipped']++;

            return;
        }

        $query = IllegalProduct::query();

        if (! empty($data['nie'])) {
            $query->where('nie', $data['nie']);
        }

        if (! empty($data['product_name'])) {
            $query->where(function ($q) use ($data) {
                $q->where('product_name', $data['product_name'])
                  ->orWhere('normalized_name', \App\Verification\Text::normalize($data['product_name']));
            });
        }

        $existing = $query->first();

        if ($existing) {
            $existing->update($data);
            $this->stats['updated']++;
        } else {
            IllegalProduct::create($data);
            $this->stats['created']++;
        }
    }

    private function normalize(array $row, array $headers): ?array
    {
        $map = [
            'nie' => ['nie', 'NIE', 'No Izin Edar', 'Nomor Izin Edar'],
            'product_name' => ['product_name', 'nama_produk', 'nama', 'produk'],
            'manufacturer' => ['manufacturer', 'produsen', 'perusahaan'],
            'product_type' => ['product_type', 'kategori', 'jenis'],
            'valid_until' => ['valid_until', 'berlaku_sampai', 'expired', 'kedaluwarsa'],
            'reason' => ['reason', 'alasan', 'keterangan'],
            'announcement_ref' => ['announcement_ref', 'referensi', 'surat', 'se'],
            'announced_at' => ['announced_at', 'tanggal_pengumuman'],
            'source_url' => ['source_url', 'url', 'link'],
            'notes' => ['notes', 'catatan'],
        ];

        $result = [];
        $sourceUrl = $this->option('source-url');

        foreach ($map as $field => $aliases) {
            foreach ($aliases as $alias) {
                $key = $this->findHeader($headers, $alias);

                if ($key !== null && isset($row[$key])) {
                    $value = trim((string) $row[$key]);
                    if ($value !== '') {
                        $result[$field] = $value;
                    }
                    break;
                }
            }
        }

        if ($this->option('type') === 'registry' && empty($result['nie'])) {
            return null;
        }

        if (! empty($sourceUrl)) {
            $result['source_url'] = $sourceUrl;
        }

        if (! empty($result['valid_until'])) {
            $result['valid_until'] = $this->parseDate($result['valid_until']);
            if ($result['valid_until'] === null) {
                unset($result['valid_until']);
            }
        }

        if (! empty($result['announced_at'])) {
            $result['announced_at'] = $this->parseDate($result['announced_at']);
            if ($result['announced_at'] === null) {
                unset($result['announced_at']);
            }
        }

        if (! empty($result['product_type'])) {
            $type = strtolower($result['product_type']);
            $result['product_type'] = match (true) {
                str_contains($type, 'jamu') => 'jamu',
                str_contains($type, 'oht') => 'oht',
                str_contains($type, 'fitofarmaka') => 'fitofarmaka',
                str_contains($type, 'sediaan') => 'oht',
                default => $type,
            };
        }

        if (! empty($result['product_name'])) {
            $result['product_name'] = preg_replace('/\s+/', ' ', $result['product_name']);
        }

        return $result;
    }

    private function findHeader(array $headers, string $needle): ?string
    {
        $needleLower = strtolower($needle);

        foreach ($headers as $h) {
            if (strtolower($h) === $needleLower) {
                return $h;
            }
        }

        foreach ($headers as $h) {
            if (str_contains(strtolower($h), $needleLower)) {
                return $h;
            }
        }

        return null;
    }

    private function parseDate(string $value): ?string
    {
        $value = trim($value);

        foreach (['Y-m-d', 'd/m/Y', 'd-m-Y', 'Y/m/d', 'd M Y'] as $fmt) {
            $dt = \DateTime::createFromFormat($fmt, $value);
            if ($dt !== false) {
                return $dt->format('Y-m-d');
            }
        }

        if (preg_match('/^\d{4}-\d{2}-\d{2}$/', $value)) {
            return $value;
        }

        return null;
    }
}
