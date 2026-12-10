<?php

namespace App\Verification;

/**
 * Sumber data basis pengetahuan terkurasi yang dipakai mesin Cek Dulu.
 * Implementasi produksi: EloquentDataSource. Untuk pengujian: ArrayDataSource.
 */
interface DataSource
{
    /**
     * Data registrasi yang telah diverifikasi admin melalui laman resmi Cek BPOM.
     *
     * @return array{id:int, nie:string, product_name:string, manufacturer:?string, product_type:?string, valid_until:?string, source_url:?string}|null
     */
    public function findRegistryByNie(string $normalizedNie): ?array;

    /**
     * Produk pada daftar produk ilegal yang diumumkan BPOM, dicocokkan lewat NIE atau nama.
     *
     * @return array{id:int, product_name:string, nie:?string, reason:string, announcement_ref:?string, source_url:?string}|null
     */
    public function findIllegal(?string $normalizedNie, string $productName): ?array;

    /**
     * @return list<array{id:int, phrase:string, match_type:string, applies_to:?array, severity:string, message:string, reference:?string}>
     */
    public function claimRules(): array;

    /**
     * @return list<array{id:int, name:string, slug:string, latin_name:?string, local_name:?string, aliases:array}>
     */
    public function herbs(): array;

    /**
     * @return list<array{code:string, name:string, group:string}>
     */
    public function conditions(): array;

    /**
     * Entri matriks keamanan tanaman × kondisi.
     *
     * @param  list<int>  $herbIds
     * @param  list<string>  $conditionCodes
     * @return list<array{herb_id:int, condition_code:string, status:string, note:?string, source:?string, source_url:?string, is_draft:bool}>
     */
    public function safetyEntries(array $herbIds, array $conditionCodes): array;
}
