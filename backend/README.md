# Taksu Usada — Backend (Laravel 11)

API untuk aplikasi Flutter. Semua respons berformat:

```json
{ "success": true, "message": "...", "data": { }, "meta": { "current_page": 1, "last_page": 3, "per_page": 20, "total": 51 } }
```

Galat: `{ "success": false, "message": "...", "errors": { "field": ["..."] } }`.

## Menjalankan (lokal)

Butuh PHP ≥ 8.2 dan Composer.

```bash
cd backend
composer install
cp .env.example .env
php artisan key:generate
touch database/database.sqlite          # Windows: type nul > database\database.sqlite
php artisan migrate --seed
php artisan storage:link
php artisan serve --host=0.0.0.0 --port=8000
```

`APP_URL` di `.env` dipakai untuk membentuk URL foto — isi dengan alamat yang bisa dijangkau HP, misalnya `http://192.168.1.10:8000`.

MySQL: ganti `DB_CONNECTION=mysql` dan isi kolom DB di `.env`.

### Pindai Kemasan (opsional)

AI (Pindai Kemasan/Scan Kilat & Asisten Usada) memakai **Google Gemini tier gratis** secara bawaan: buat kunci di https://aistudio.google.com/apikey lalu isi `GEMINI_API_KEY` di `.env` (`TAKSU_AI_DRIVER=gemini`). Opsional berbayar: `TAKSU_AI_DRIVER=anthropic` + `ANTHROPIC_API_KEY`. Tanpa kunci, aplikasi otomatis memakai isian manual dan mode aturan — seluruh fitur lain tetap berjalan. Waktu tunggu dibatasi `TAKSU_AI_TIMEOUT` (bawaan 25 detik, target proposal < 30 detik).

## Akun demo (kata sandi: `password`)

| Peran | Email |
|---|---|
| Admin kurasi | admin@taksuusada.id |
| Pengguna (profil Cek Aman: hamil) | user@taksuusada.id |
| UMKM | umkm@taksuusada.id, umkm2@…, umkm3@… |
| Praktisi | balian@…, apoteker@…, dokter@taksuusada.id |

## Pengujian

```bash
php tests/run_engine_selftest.php   # mesin Cek Dulu, tanpa composer
php artisan test                    # unit + feature (butuh composer install)
```

## Struktur penting

```
app/Verification/        Mesin Cek Dulu (PHP murni, dapat diuji terpisah)
  CekDuluEngine.php      Orkestrasi L/K/P → Trust Score, Cek Aman, verdict
  LegalityChecker.php    L: registri Cek BPOM + daftar ilegal + kecocokan nama/kategori
  ClaimChecker.php       K: aturan klaim per kategori + negasi
  LabelingChecker.php    P: 12 unsur penandaan wajib
  SafetyChecker.php      Cek Aman: tanaman × kondisi
  HerbMatcher.php        Pencocokan komposisi ke tanaman (nama, Latin, Bali, alias)
  NieParser.php          Format NIE (TR/TI/TL/TC → Jamu, HT → OHT, FF → Fitofarmaka)
  EloquentDataSource.php Basis pengetahuan dari database
app/Services/
  VerificationService.php  Integrasi verifikator ke pengajuan, produk, pindai, pemeriksaan ulang
  AlternativeFinder.php    Alternatif terkurasi yang lebih aman
  AiClient.php             Klien AI (Gemini gratis / Anthropic) dengan model cadangan
  LabelExtractor.php       Pindai Kemasan via AI vision
  AssistantService.php     Asisten Usada (tanda bahaya → AI tersaring → mode aturan)
  WellnessService.php      Peta Tubuh: ramuan, keamanan per kondisi, produk tersaring
config/taksu.php         Bobot, ambang, unsur penandaan, AI, komisi
database/data/           Basis pengetahuan awal + artikel + foto demo
```

## Ringkasan endpoint (`/api`)

Publik: `POST auth/register`, `POST auth/login`, `GET products` (q, category, type, min_trust, safe_for, sort), `GET products/{slug}` (conditions), `GET categories|conditions|herbs|herbs/{slug}|articles|articles/{slug}|practitioners`, `GET cek-dulu/status`, `POST cek-dulu/extract` (foto), `POST cek-dulu/verify`, `POST cek-dulu/cek-aman`, `GET cek-dulu/result/{uuid}`.

Pengguna: `GET/PUT me`, `PUT me/password`, `GET cek-dulu/history`, `POST feedback`, `orders` (buat, bayar simulasi, batal, terima), `consultations`.

UMKM (`/umkm`): profil, dasbor, produk (CRUD multipart, `precheck`, `submit`), pesanan (`processing` → `shipped`).

Praktisi (`/practitioner`): profil, konsultasi (`respond`, `complete`).

Admin (`/admin`): dasbor (North Star = Cek Dulu per bulan), `reverify-all`, verifikasi UMKM & praktisi, antrean produk + `decision` (setujui dengan pencatatan NIE ke registri / tolak / tangguhkan), `safety-matrix`, basis pengetahuan `kb/{registry|illegal-products|claim-rules|herbs|conditions|categories|articles}`, `curation`, `orders`.

Perintah: `php artisan taksu:reverify` — terapkan basis pengetahuan terbaru ke semua produk (bisa dijadwalkan).

## Deploy (Railway/VPS)

Set `APP_ENV=production`, `APP_DEBUG=false`, `APP_URL=https://domain-anda`, database, dan `GEMINI_API_KEY` (opsional, gratis), lalu jalankan `php artisan migrate --force`, `php artisan db:seed --class=KnowledgeBaseSeeder --force` (hanya basis pengetahuan, tanpa akun demo), dan `php artisan storage:link`. Buat akun admin pertama lewat `php artisan tinker`:

```php
App\Models\User::create(['name' => 'Admin', 'email' => 'admin@domain', 'password' => 'kata-sandi-kuat', 'role' => 'admin']);
```
