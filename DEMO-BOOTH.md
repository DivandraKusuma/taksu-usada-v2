# Panduan Demo Booth — Taksu Usada

## Persiapan (H-1)

1. **Kunci AI gratis**
   - Buka https://aistudio.google.com/apikey → *Create API key* (cukup akun Google).
   - Di `backend/.env` isi:
     ```
     TAKSU_AI_DRIVER=gemini
     GEMINI_API_KEY=kunci_anda
     ```
   - Tier gratis punya batas permintaan per menit/hari. Jika kuota habis saat demo, aplikasi tidak error: Scan Kilat tetap bisa memakai **contoh produk booth**, dan Asisten memakai **mode aturan**.

2. **Jalankan server di laptop** (HP dan laptop di Wi-Fi/hotspot yang sama)
   ```bash
   cd backend
   php artisan migrate:fresh --seed
   php artisan storage:link
   php artisan serve --host=0.0.0.0 --port=8000
   ```
   Cek IP laptop (mis. `192.168.43.10`), lalu dari browser HP buka `http://192.168.43.10:8000/api/health`. Harus muncul `OK`.

3. **Build aplikasi ke HP**
   ```bash
   cd mobile
   flutter pub get
   dart run tool/setup_platforms.dart        # sekali saja: izin kamera & internet
   flutter run --release --dart-define=API_BASE_URL=http://192.168.43.10:8000/api
   # atau APK: flutter build apk --release --dart-define=API_BASE_URL=http://192.168.43.10:8000/api
   ```

4. **Uji coba** minimal 10× scan dengan produk fisik di meja, dan 5× pertanyaan Asisten.

## Meja demo

Siapkan 3 kemasan agar hasilnya kontras:

| Produk | Hasil yang diharapkan |
|---|---|
| Produk UMKM mitra dengan NIE terdaftar di data demo (mis. cetak label "Loloh Cemcem Lestari – POM TR 213000101") | 🟢 Terverifikasi, Trust Score 100 |
| Kemasan dengan klaim "pasti sembuh / tanpa efek samping" | 🟡 Belum terverifikasi + klaim berlebihan ditandai |
| Kemasan "Jamu Kuat Seketika Demo – POM TR 999999991" | 🔴 Berisiko (daftar peringatan BPOM demo) |

Produk sungguhan dari pasar pun bisa dipindai. Jika NIE-nya belum ada di data demo, hasilnya "belum terverifikasi", dan itu memang perilaku yang benar.

## Alur 90 detik

1. **Beranda → Scan Kilat** → foto kemasan → tunjukkan centang yang muncul satu per satu → Trust Score.
2. Tekan **Tanya Asisten** → ketik *"saya sedang hamil, badan pegal"* → asisten merekomendasikan produk yang aman dan **menyembunyikan Minyak Sereh** (hindari saat hamil).
3. Ketik *"dada saya nyeri dan sesak"* → asisten berhenti, menampilkan kartu merah dan tombol **Telepon 119**. Kalimat untuk juri: *"AI kami tahu batas."*
4. **Peta Tubuh** → sentuh **punggung** → Pegal & linu → ramuan + status keamanan → produk → **Konsultasi praktisi**.

## Kalimat kunci untuk juri

- "Rekomendasi hanya dari katalog yang lolos Cek Dulu, dan disaring server dengan matriks keamanan, bukan semata kata AI."
- "Kalau asisten ragu atau ada tanda bahaya, keputusan diserahkan ke praktisi manusia atau layanan darurat."
- "AI-nya gratis (Gemini). Tanpa internet pun alur demo tetap jalan dengan mode aturan."

## Jika ada masalah

| Gejala | Solusi |
|---|---|
| "Tidak dapat terhubung ke server" | HP & laptop harus di jaringan yang sama; matikan firewall laptop untuk port 8000; cek IP di `--dart-define` |
| Scan gagal membaca | Foto lebih dekat & terang, atau pakai **Contoh produk booth** |
| "Kuota AI gratis sedang habis" | Tunggu 1 menit; sementara itu pakai contoh produk/mode aturan |
