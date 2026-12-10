# Taksu Usada v2

**Trusted Herbal. Verified by AI.**

Taksu Usada adalah marketplace produk herbal Usada Bali yang dilengkapi lapisan kepercayaan berbasis AI bernama **Cek Dulu**. Aplikasi membantu konsumen memeriksa legalitas, kewajaran klaim, kelengkapan label, dan keamanan personal sebuah produk herbal sebelum membeli atau mengonsumsinya. Aplikasi juga membantu UMKM herbal lokal membangun kepercayaan pasar.

Proyek ini disusun mengikuti Proposal Ide Udayana Smart Island & Culture Hackathon 2026.

## Masalah yang dijawab

Hasil survei awal tim:

| Temuan | Persentase |
|---|---|
| Responden menggunakan herbal | 95,3% |
| Menilai pendampingan ahli diperlukan | 93,9% |
| Kesulitan memilih karena informasi terbatas | 59,1% |
| Meragukan legalitas produk | 47,7% |

Klaim manfaat, komposisi, dan nomor izin edar (Cek BPOM) tersebar dan sulit dipahami bersama klaim kemasan atau promosi. Akibatnya konsumen rawan salah pilih, dan UMKM herbal lokal sulit membangun kepercayaan.

## Apa yang dilakukan aplikasi

### 1. Cek Dulu (lapisan kepercayaan AI)

Pengguna memotret kemasan produk, atau mengisi data label secara manual. Alurnya:

1. **Pindai Kemasan.** Model vision-language membaca foto label dan mengekstrak nama, nomor izin edar (NIE), kategori (Jamu, OHT, Fitofarmaka), komposisi, produsen, netto, klaim, cara pakai, peringatan, kedaluwarsa, dan nomor bets. Tiap kolom punya skor keyakinan, dan kolom yang ragu ditandai agar pengguna mengoreksinya.
2. **Verifikasi.** Mesin Cek Dulu menghitung tiga indikator:
   - **L (Legalitas):** NIE dicocokkan dengan registri produk yang telah diverifikasi admin lewat Cek BPOM, serta dengan daftar produk ilegal BPOM.
   - **K (Kesesuaian klaim):** klaim pada kemasan diperiksa dengan aturan frasa dari Pedoman Klaim Khasiat OBA (PerBPOM 30/2023) per kategori, dengan penanganan negasi.
   - **P (Penandaan):** kelengkapan 12 unsur wajib label (PerBPOM 10/2024).
3. **Trust Score.** `TS = 0,40·L + 0,35·K + 0,25·P`. Bobot dapat dikalibrasi di `backend/config/taksu.php`. NIE yang belum ada di registri berstatus *belum terverifikasi* dan tidak diberi skor, lalu pengguna diarahkan ke Cek BPOM.
4. **Hasil.** Pengguna menerima verdict (Terverifikasi, Perlu ditinjau, Belum terverifikasi, atau Berisiko), alasan tiap temuan, dan alternatif produk terkurasi yang lebih aman.

Hanya langkah ekstraksi label yang memakai model AI. Perhitungan L, K, P, dan Trust Score bersifat deterministik.

### 2. Cek Aman (keamanan personal)

Komposisi produk dicocokkan dengan matriks keamanan **tanaman × kondisi**. Kondisi meliputi obat rutin (antikoagulan, antidiabetes, antihipertensi), kehamilan, menyusui, dan gangguan ginjal atau hati. Hasilnya salah satu dari *Hindari*, *Hati-hati*, *Umumnya aman*, atau *Belum ada data*, selalu disertai sumber. Entri berstatus **draf** sampai divalidasi tenaga farmasi. Cek Aman juga bisa dipakai mandiri tanpa memindai produk.

### 3. Marketplace UMKM terkurasi

- Produk hanya tayang setelah lolos Cek Dulu dan verifikasi admin.
- Halaman produk menampilkan komposisi, izin edar, Trust Score beserta alasannya, dan filter "Aman untuk kondisi saya".
- Keranjang per UMKM dan checkout bertahap. Pembayaran berupa **simulasi** (sesuai batasan sprint proposal).

### 4. Edukasi Usada Bali

Artikel tiga lapis: kutipan *Lontar Taru Pramana*, rujukan ilmiah, dan catatan keamanan. Tersedia juga basis pengetahuan tanaman beserta matriks keamanannya.

### 5. Konsultasi praktisi

Pengguna dapat berkonsultasi dengan praktisi terverifikasi (balian, apoteker, dokter). Ringkasan hasil Cek Dulu dan Cek Aman ikut diteruskan ke praktisi.

### 6. Panel admin kurasi

Admin melihat laporan Cek Dulu per produk, mencatat NIE ke registri setelah dicek di Cek BPOM, lalu menyetujui, menolak, atau menangguhkan produk. Admin juga mengelola matriks keamanan, registri NIE, daftar ilegal, aturan klaim, tanaman, kondisi, kategori, artikel, dan antrean kurasi. Fitur "Periksa ulang semua produk" menerapkan basis pengetahuan terbaru, sehingga produk yang masuk daftar ilegal BPOM otomatis ditangguhkan.

## Pengguna dan peran

Satu aplikasi Flutter melayani semua peran, dan menu menyesuaikan akun yang masuk.

| Peran | Yang dilakukan |
|---|---|
| Tamu dan pengguna | Beranda, marketplace, Cek Dulu, Cek Aman, edukasi, konsultasi, keranjang dan pesanan |
| UMKM | Dasbor, kelola produk, pra-periksa Cek Dulu sebelum mengajukan, laporan verifikasi, pesanan masuk |
| Praktisi | Menerima pengajuan konsultasi, menerima atau menolak, menyelesaikan dengan catatan |
| Admin kurasi | Dasbor North Star, antrean produk, verifikasi UMKM dan praktisi, pengelolaan basis pengetahuan |

**Segmen sasaran:**
- **B2C:** pengguna herbal usia 18–50 tahun di Bali, pengambil keputusan kesehatan keluarga. Early adopter: pengguna obat rutin, ibu hamil atau menyusui, dan lansia.
- **B2B:** UMKM herbal lokal (saat ini 3 UMKM telah menyediakan data produk, target 10–15) dan praktisi terverifikasi.

## Verifikator yang terintegrasi

Mesin yang sama (`backend/app/Verification/CekDuluEngine.php`) dipakai di seluruh ekosistem:

| Titik | Yang terjadi |
|---|---|
| UMKM mengajukan produk | Cek Dulu berjalan otomatis, laporan L/K/P masuk antrean admin |
| Pra-pemeriksaan UMKM | UMKM memperbaiki label dan klaim sebelum mengajukan |
| Admin kurasi | Melihat laporan, mencatat NIE, memeriksa ulang, lalu menayangkan |
| Halaman produk | Menampilkan Trust Score, alasan, dan Cek Aman sesuai kondisi pengguna |
| Pindai produk luar platform | Trust Score, Cek Aman, dan alternatif terkurasi |
| Produk belum dikenal | Masuk antrean kurasi untuk ditambahkan ke registri |
| Konsultasi | Ringkasan diteruskan ke praktisi |

## Batasan sistem

- Tidak mendiagnosis.
- Tidak memberi dosis.
- Tidak menggantikan Cek BPOM. Aplikasi melengkapinya dan selalu mengarahkan pengguna ke Cek BPOM resmi untuk keputusan akhir.
- Hasil penilaian klaim adalah penanda "perlu ditinjau", bukan putusan hukum.

## Arsitektur dan teknologi

```
taksu-usada-v2/
├── backend/   Laravel 11 (API saja, Sanctum, SQLite/MySQL)
└── mobile/    Flutter (Android, iOS, Web)
```

- **Backend:** Laravel 11, Sanctum untuk autentikasi, SQLite untuk pengembangan atau MySQL. Semua respons API berformat `{ success, message, data, meta }`.
- **Mesin verifikator:** PHP murni di `backend/app/Verification/`, tidak bergantung pada framework sehingga dapat diuji terpisah.
- **Pindai Kemasan:** `backend/app/Services/LabelExtractor.php`. Driver bawaan **OpenRouter** dengan model vision gratis (`nvidia/nemotron-3.5-super-vl:free`). Driver Anthropic juga tersedia. Atur lewat `TAKSU_AI_DRIVER` dan variabel `OPENROUTER_*` di `backend/.env`. Tanpa API key, aplikasi otomatis memakai isian manual dan fitur lain tetap berjalan.
- **Frontend:** Flutter dengan paket `http`, `provider`, `shared_preferences`, `image_picker`, `url_launcher`, dan `intl`. Seluruh JSON dibaca lewat pembaca aman (`J`) agar data null atau bertipe berbeda tidak membuat aplikasi crash. Tab dimuat saat pertama dibuka agar ringan.
- **Desain:** palet hijau tim (`#4F7942`, `#2E5233`, `#86A789`, `#F8FDF8`, `#E8F5E9`), batik hijau, aksara Bali "Om Swastyastu", dan font Satoshi. Rincian ada di `mobile/DESIGN.md`.

## Menjalankan

Rincian ada di `backend/README.md` dan `mobile/README.md`. Ringkasnya:

```powershell
# Terminal 1 - backend
cd backend
composer install
Copy-Item .env.example .env
php artisan key:generate
New-Item -ItemType File -Path database\database.sqlite -Force
php artisan migrate --seed
php artisan storage:link
php artisan serve --host=0.0.0.0 --port=8000

# Terminal 2 - aplikasi (contoh di Chrome)
cd mobile
flutter create . --platforms=android,ios,web --project-name taksu_usada --org id.taksuusada
flutter pub get
dart run tool/setup_platforms.dart
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000/api
```

Akun demo (kata sandi `password`): `admin@taksuusada.id`, `user@taksuusada.id`, `umkm@taksuusada.id`, `balian@taksuusada.id`, `apoteker@taksuusada.id`, `dokter@taksuusada.id`.

## Status dan hal yang perlu diganti sebelum dipakai publik

- Mesin verifikator lolos 10 pengujian: `php backend/tests/run_engine_selftest.php`.
- Feature test Laravel (`backend/tests/Feature/TaksuFlowTest.php`) sudah ditulis, jalankan dengan `php artisan test` setelah `composer install`.
- Registri NIE, daftar ilegal, UMKM, praktisi, dan produk di `backend/database/data/knowledge_base.php` adalah **data demo** dengan nomor NIE fiktif. Ganti dengan data nyata yang sudah dicek di Cek BPOM.
- Registri izin edar dibaca dari basis data lokal, bukan dari panggilan langsung ke Cek BPOM.
- Matriks keamanan disusun dari rujukan terbuka (NCCIH, MedlinePlus, WHO, MMI) dan berstatus draf sampai divalidasi tenaga farmasi.
- Kutipan Lontar Taru Pramana dilengkapi bersama narasumber atau balian dengan persetujuan dan atribusi.
- Model AI gratis dapat kena batas laju. Untuk penggunaan nyata, pertimbangkan model berbayar atau cadangan.

## Tahapan pengembangan

| Tahap | Waktu | Fokus |
|---|---|---|
| Validasi | Sprint sampai bulan ke-3 | Denpasar dan lingkungan kampus, 3 menjadi 10–15 UMKM, matriks 20 tanaman × 10 kondisi |
| Traksi | Bulan ke-4 sampai 12 | Menambah praktisi dan Paket UMKM |
| Perluasan | Lebih dari 12 bulan | Wisatawan dan penyedia layanan wellness di Bali |
