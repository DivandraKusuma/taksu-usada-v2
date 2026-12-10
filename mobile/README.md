# Taksu Usada — Aplikasi Flutter

Satu aplikasi untuk semua peran; menu menyesuaikan akun yang masuk:

- **Tamu & pengguna** — Beranda, Marketplace (filter "Aman untuk kondisi saya"), **Cek Dulu** (foto kemasan / isi manual → Trust Score L/K/P, Cek Aman, alternatif, teruskan ke praktisi), Edukasi tiga lapis + matriks per tanaman, Konsultasi, Keranjang & pesanan (pembayaran simulasi).
- **UMKM** — dasbor, produk dengan pra-periksa Cek Dulu, laporan verifikasi per produk, pengajuan, pesanan masuk.
- **Praktisi** — pengajuan konsultasi berisi ringkasan Cek Dulu & Cek Aman, terima/tolak/selesaikan dengan catatan.
- **Admin kurasi** — dasbor North Star, antrean produk (laporan Cek Dulu + catat NIE ke registri), verifikasi UMKM & praktisi, editor matriks keamanan, registri NIE, daftar ilegal, aturan klaim, tanaman, kondisi, kategori, artikel, antrean kurasi, pesanan.

## Tampilan (v2.1)

Desain mengikuti standar e-commerce dengan palet hijau tim (`#4F7942`, `#2E5233`, `#86A789`, `#F8FDF8`, `#E8F5E9`) dan aset tim: banner Usada, ilustrasi herbal, foto ramuan, batik hijau, aksara Bali "Om Swastyastu", serta font Satoshi. Rincian sistem desain ada di `DESIGN.md`.

- Onboarding 3 layar (sekali), splash batik.
- Beranda: header batik melengkung + pencarian, karusel banner, aksi cepat bergambar, kategori bergambar, strip "3 pemeriksaan", rak produk, artikel bergambar, praktisi.
- Marketplace: pencarian lengket, kategori bergambar, chip filter, urutkan via lembar bawah, skeleton saat memuat.
- Detail produk: galeri penuh, kartu **Segel Taksu**, kartu UMKM + dampak lokal, Cek Aman, tab Deskripsi/Komposisi/Cara pakai, bar beli lengket dengan pengatur jumlah.
- Cek Dulu: hero bingkai pindai beranimasi; hasil dengan **Segel Taksu** besar (cincin L, K, P terisi berurutan).
- Keranjang per UMKM (geser untuk hapus), checkout bertahap, empty state berilustrasi.
- Semua animasi mati otomatis bila perangkat meminta "kurangi gerakan".

Ikon aplikasi: `assets/images/app_icon.png` (pakai paket `flutter_launcher_icons` bila ingin memasangnya).

## Menjalankan

Butuh Flutter ≥ 3.35 (diuji secara statis terhadap 3.50.2 stable).

```bash
cd mobile
flutter create . --platforms=android,ios,web --project-name taksu_usada --org id.taksuusada
flutter pub get
dart run tool/setup_platforms.dart      # izin internet/kamera Android & iOS
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api
```

`flutter create .` hanya menambahkan folder platform; kode di `lib/` tidak ditimpa.

Alamat API bawaan bila `API_BASE_URL` tidak diisi:
- emulator Android → `http://10.0.2.2:8000/api`
- web/desktop/simulator iOS → `http://localhost:8000/api`

Untuk HP fisik, pakai IP laptop di jaringan yang sama dan jalankan backend dengan `php artisan serve --host=0.0.0.0`.

Panel admin nyaman dibuka di browser: `flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000/api`.

Build rilis: `flutter build apk --release --dart-define=API_BASE_URL=https://api.domain-anda/api`. Untuk rilis yang memakai https, hapus `android:usesCleartextTraffic="true"` dari `AndroidManifest.xml`.

## Struktur

```
lib/
  core/      api.dart (klien HTTP + galat berbahasa Indonesia), json.dart (pembaca JSON aman),
             config.dart, format.dart, theme.dart
  state/     auth_state.dart (sesi, peran, profil Cek Aman — tamu disimpan lokal),
             cart_state.dart, ref_data.dart
  widgets/   verification.dart (laporan Cek Dulu dipakai di semua peran), common.dart,
             product_card.dart, conditions_picker.dart
  screens/   auth, user, cekdulu, edukasi, konsultasi, shop, account, umkm, practitioner, admin
test/        widget_test.dart (uji pembaca JSON & format)
tool/        setup_platforms.dart
```

Paket: `http`, `provider`, `shared_preferences`, `image_picker`, `url_launcher`, `intl` — sengaja sedikit agar ringan.

Catatan: Flutter 3.47+ menandai `package:flutter/material.dart` sebagai *deprecated* (diganti `package:material_ui`). Kode tetap memakai `material.dart` agar berjalan di Flutter 3.35–3.50; peringatannya hanya *info*.
