<?php

namespace App\Http\Controllers;

use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

abstract class Controller
{
    protected function ok(mixed $data = null, string $message = 'OK', int $status = 200, array $extra = []): JsonResponse
    {
        return response()->json(array_merge(['success' => true, 'message' => $message, 'data' => $data], $extra), $status);
    }

    protected function fail(string $message, int $status = 422, array $errors = []): JsonResponse
    {
        $body = ['success' => false, 'message' => $message];
        if ($errors !== []) {
            $body['errors'] = $errors;
        }

        return response()->json($body, $status);
    }

    protected function paginated(LengthAwarePaginator $page, callable $map): JsonResponse
    {
        return $this->ok(
            collect($page->items())->map($map)->values(),
            'OK',
            200,
            ['meta' => [
                'current_page' => $page->currentPage(),
                'last_page' => $page->lastPage(),
                'per_page' => $page->perPage(),
                'total' => $page->total(),
            ]]
        );
    }

    protected function perPage(Request $request, int $default = 20): int
    {
        return max(1, min(100, (int) $request->query('per_page', $default)));
    }

    /** Daftar kode kondisi dari query/body: "a,b" atau ["a","b"]. */
    protected function conditionsFrom(mixed $value): array
    {
        if (is_string($value)) {
            $decoded = json_decode($value, true);
            $value = is_array($decoded) ? $decoded : explode(',', $value);
        }

        return array_values(array_unique(array_filter(array_map(
            fn ($v) => trim((string) $v),
            (array) $value
        ))));
    }
}
