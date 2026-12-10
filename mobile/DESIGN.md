# Taksu Usada — Design system v2

## Brief
Aplikasi e-commerce herbal Usada Bali (Flutter). Pengguna: pengambil keputusan kesehatan keluarga di Bali, 18–50 tahun, sebagian ibu hamil/menyusui dan pengguna obat rutin. Tugas aplikasi: membuat orang **memeriksa dulu**, lalu membeli produk UMKM terkurasi atau bertanya ke praktisi. Aset milik tim (ilustrasi herbal, foto ramuan, banner Usada, batik hijau, aksara Bali "Om Swastyastu", logo) menjadi bahan utama; teks dibuat sesingkat mungkin.

## Concept card
```
Idea:        Toko herbal di mana setiap produk membawa "segel taksu": tanda kepercayaan yang bisa dibaca.
Metaphor:    Lontar Usada: daun tulisan yang dibuka satu per satu, dan cap kepercayaan pada kemasan.
Signature:   Segel Taksu (TrustSeal) pada hasil Cek Dulu: cincin L, K, P terisi berurutan
             lalu angka Trust Score menetap, seperti cap yang ditekan ke daun.
Emotion:     Tenang dan yakin, seperti masuk warung jamu yang bersih di Bali.
Motion verb: "membuka seperti daun": naik pelan 12 px + memudar masuk, easeOutCubic, stagger 50 ms.
Screenshot:  Layar hasil Cek Dulu dengan segel hijau besar di atas foto kemasan.
```

## Palet (dipertahankan dari desain tim)
| Peran | Hex |
|---|---|
| Primary (daun) | `#4F7942` |
| Ink / primary dark | `#2E5233` |
| Sage (muted) | `#86A789` |
| Ground | `#F8FDF8` |
| Mint (surface/garis) | `#E8F5E9` |
| Aksen emas (aksara Bali, harga promo) | `#C9A227` |
Status: aman `#2E7D32`, hati-hati `#EF8F00`, bahaya `#C62828`, belum ada data `#607D8B`.

## Tipografi
Satoshi (aset tim, dari `public/fonts` versi lama), dibundel di aplikasi: 400/500/700/900.
Skala: display 28/900 (tracking −0.6), title 20/800, heading 16/700, body 14.5/400 (leading 1.45), caption 12/500.

## Bentuk & ruang
Radius satu aturan: kartu 20, kontrol 14, chip/pill penuh. Ruang kelipatan 4 (8/12/16/24). Bayangan lembut ber-rona hijau, tidak pernah abu-abu pekat.

## Pola e-commerce yang dipakai
Header batik melengkung + pencarian, karusel banner (banner Usada tim), aksi cepat bergambar, kategori bergambar, rak produk horizontal, kartu produk dengan segel & tombol tambah, detail produk dengan galeri penuh + bar beli lengket, keranjang dengan stepper jumlah, checkout bertahap, skeleton loading, empty state berilustrasi, onboarding 3 layar.

## Gerak
Satu kurva (easeOutCubic). Masuk: 380 ms, stagger 50 ms. Segel Taksu: 1.200 ms. Karusel berpindah setiap 5 s, berhenti saat disentuh. Semua animasi dimatikan bila sistem meminta "kurangi gerakan" (`MediaQuery.disableAnimations`).

## Keputusan
- Tidak memakai foto pribadi (`user.jpg`) dan video latar 22 MB: berat dan tidak relevan untuk toko.
- Gambar besar dikompres (±50 MB → ±3 MB) agar aplikasi tetap ringan.
- Tidak ada rating bintang: belum ada data ulasan nyata, jadi tidak dipalsukan. Yang ditampilkan: segel Trust Score, jumlah terjual, asal UMKM, dan persentase bahan lokal.
