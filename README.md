# Taksu Usada v2 — Flutter + Laravel

Marketplace herbal Usada Bali dengan **verifikator Cek Dulu yang terintegrasi** — disusun ulang sesuai Proposal Ide Udayana Smart Island & Culture Hackathon 2026.

```
taksu-usada-v2/
├── backend/   Laravel 11 (API saja, Sanctum, SQLite/MySQL)
└── mobile/    Flutter (Android, iOS, Web) — menggantikan React Native/Expo
```

## Novelty: verifikator terintegrasi

Mesin yang sama (`backend/app/Verification/CekDuluEngine.php`) dipakai di **semua** titik ekosistem, bukan fitur yang berdiri sendiri:

| Titik | Yang terjadi |
|---|---|
| UMKM mengajukan produk | Cek Dulu berjalan otomatis → laporan L/K/P masuk antrean admin |
| Pra-pemeriksaan UMKM | UMKM bisa memperbaiki label & klaim sebelum mengajukan (Paket UMKM) |
| Admin kurasi | Melihat laporan, mencatat NIE (setelah dicek di Cek BPOM) → diperiksa ulang → tayang |
| Halaman produk | Menampilkan Trust Score + alasan + Cek Aman sesuai kondisi pengguna |
| Pengguna memindai produk luar platform | Trust Score + Cek Aman + alternatif terkurasi yang lebih aman |
| Produk belum dikenal | Masuk antrean kurasi → admin menambahkannya ke registri |
| Konsultasi | Ringkasan Cek Dulu & Cek Aman diteruskan ke praktisi |
| Basis pengetahuan berubah | "Periksa ulang semua produk" → produk yang masuk daftar ilegal BPOM otomatis ditangguhkan |

**Trust Score** `TS = 0,40·L + 0,35·K + 0,25·P` (bobot di `config/taksu.php`, dapat dikalibrasi):
- **L Legalitas** — NIE dicocokkan dengan registri yang diverifikasi admin lewat Cek BPOM dan dengan daftar produk ilegal BPOM. NIE yang belum ada di registri → *belum terverifikasi*, **tidak diberi skor**, diarahkan ke Cek BPOM.
- **K Klaim** — aturan frasa dari Pedoman Klaim Khasiat OBA (PerBPOM 30/2023) per kategori Jamu/OHT/Fitofarmaka, dengan penanganan negasi ("tidak menyembuhkan" tidak ditandai). Hasilnya penanda "klaim perlu ditinjau", bukan putusan hukum.
- **P Penandaan** — 12 unsur wajib (PerBPOM 10/2024).
- Tingkat pembuktian (empiris/praklinik/klinik) hanya **informasi**, tidak mengurangi skor.

**Cek Aman** — komposisi × matriks keamanan tanaman × kondisi → *Hindari / Hati-hati / Umumnya aman / Belum ada data*, selalu dengan sumber. Entri berstatus **draf** sampai divalidasi tenaga farmasi.

Batasan sistem dijaga: tidak mendiagnosis, tidak memberi dosis, tidak menggantikan Cek BPOM.

## Perubahan dari versi lama

- **Frontend React Native → Flutter**: satu basis kode untuk Android/iOS/Web, tab dimuat saat dibuka (lebih ringan), seluruh JSON dibaca lewat pembaca aman (`J`) agar data null/tipe berbeda tidak membuat aplikasi crash.
- **Fitur scan herbal (Flask + model TFLite pengenal tanaman) dihapus** beserta layarnya. Yang dipertahankan adalah *Pindai Kemasan* (membaca label untuk Cek Dulu), sesuai proposal.
- **Xendit dihapus**: pembayaran berupa simulasi (sesuai batasan sprint di proposal).
- **Panel admin Blade dihapus**: admin, UMKM, dan praktisi memakai aplikasi Flutter yang sama (menu menyesuaikan peran); panel admin juga bisa dibuka di browser (`flutter run -d chrome`).

Bug versi lama yang tidak terbawa lagi:
- middleware `admin` dipakai di rute tetapi tidak pernah didaftarkan (rute admin gagal);
- berkas `app/Models/consultation.php` (huruf kecil) untuk kelas `Consultation` — gagal dimuat di server Linux;
- rute ganda `/orders/orders/{id}/status`;
- rute `/media/{path}` yang memindai folder dan mencocokkan nama dengan `str_contains` (bisa mengirim berkas yang salah);
- URL produksi ditanam di `.env` frontend, berkas uji/dump SQL ikut di repo.

## Status pengujian

- ✅ Mesin verifikator (inti novelty): 10/10 pengujian lulus — `php backend/tests/run_engine_selftest.php` (tanpa composer).
- ✅ Seluruh kode Flutter lolos `dart analyze` (tanpa error/peringatan) terhadap sumber Flutter 3.50.2 stable.
- ✅ Semua berkas PHP lolos `php -l` dan pemeriksaan referensi kelas/rute.
- ⚠️ Feature test Laravel (`backend/tests/Feature/TaksuFlowTest.php`: alur UMKM → admin → tayang, pesanan, konsultasi, penangguhan produk ilegal) **sudah ditulis tetapi belum dijalankan** karena paket composer tidak dapat diunduh di lingkungan pembuatan. Jalankan `php artisan test` setelah `composer install`.
- ⚠️ Aplikasi Flutter belum di-*build*/dijalankan di perangkat; lakukan uji kegunaan seperti rencana sprint minggu ke-4.

## Data yang wajib diganti sebelum dipakai publik

Semua ditandai di `backend/database/data/knowledge_base.php`:
- registri NIE, daftar ilegal, UMKM, praktisi, dan produk adalah **DATA DEMO** (nomor NIE fiktif);
- matriks keamanan disusun dari rujukan terbuka (NCCIH, MedlinePlus, WHO, MMI) dan berstatus **draf**;
- lapisan tradisional artikel adalah ringkasan awal — kutipan Lontar Taru Pramana dilengkapi bersama narasumber/balian dengan persetujuan dan atribusi;
- semua akun demo memakai kata sandi `password`.

Panduan menjalankan: lihat `backend/README.md` dan `mobile/README.md`.
