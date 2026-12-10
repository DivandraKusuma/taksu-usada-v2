<?php

/*
|--------------------------------------------------------------------------
| Basis pengetahuan awal Taksu Usada
|--------------------------------------------------------------------------
|
| PENTING:
| - Matriks keamanan disusun dari rujukan terbuka (NCCIH Herbs at a Glance,
|   MedlinePlus Herbs and Supplements, WHO Monographs, Materia Medika Indonesia)
|   dan BERSTATUS DRAF hingga divalidasi tenaga farmasi.
| - Data registri NIE, daftar ilegal, UMKM, praktisi, dan produk di bawah adalah
|   DATA DEMO. Ganti dengan data asli yang diverifikasi admin melalui Cek BPOM.
|
*/

$nccih = 'NCCIH. Herbs at a Glance';
$medline = 'MedlinePlus. Herbs and Supplements';

return [

    'conditions' => [
        ['code' => 'antikoagulan', 'name' => 'Minum obat pengencer darah (antikoagulan/antiplatelet)', 'group' => 'obat_rutin'],
        ['code' => 'antidiabetes', 'name' => 'Minum obat diabetes (antidiabetes)', 'group' => 'obat_rutin'],
        ['code' => 'antihipertensi', 'name' => 'Minum obat darah tinggi (antihipertensi)', 'group' => 'obat_rutin'],
        ['code' => 'kehamilan', 'name' => 'Sedang hamil', 'group' => 'kehamilan'],
        ['code' => 'menyusui', 'name' => 'Sedang menyusui', 'group' => 'kehamilan'],
        ['code' => 'gangguan_ginjal', 'name' => 'Gangguan ginjal', 'group' => 'organ'],
        ['code' => 'gangguan_hati', 'name' => 'Gangguan hati', 'group' => 'organ'],
    ],

    'herbs' => [
        ['name' => 'Kunyit', 'slug' => 'kunyit', 'latin_name' => 'Curcuma longa', 'local_name' => 'Kunir', 'aliases' => ['turmeric', 'curcumae longae', 'curcuma domestica', 'kunyit kuning'], 'part_used' => 'Rimpang'],
        ['name' => 'Temulawak', 'slug' => 'temulawak', 'latin_name' => 'Curcuma xanthorrhiza', 'local_name' => 'Temu lawak', 'aliases' => ['curcumae xanthorrhizae', 'javanese ginger'], 'part_used' => 'Rimpang'],
        ['name' => 'Jahe', 'slug' => 'jahe', 'latin_name' => 'Zingiber officinale', 'local_name' => 'Jahe', 'aliases' => ['ginger', 'zingiberis', 'jahe merah', 'jahe emprit'], 'part_used' => 'Rimpang'],
        ['name' => 'Sambiloto', 'slug' => 'sambiloto', 'latin_name' => 'Andrographis paniculata', 'local_name' => 'Ki oray', 'aliases' => ['andrographis', 'andrographidis'], 'part_used' => 'Herba'],
        ['name' => 'Pegagan', 'slug' => 'pegagan', 'latin_name' => 'Centella asiatica', 'local_name' => 'Piduh', 'aliases' => ['gotu kola', 'centellae', 'daun pegagan'], 'part_used' => 'Daun'],
        ['name' => 'Mengkudu', 'slug' => 'mengkudu', 'latin_name' => 'Morinda citrifolia', 'local_name' => 'Tibah', 'aliases' => ['noni', 'pace', 'morindae'], 'part_used' => 'Buah'],
        ['name' => 'Kayu manis', 'slug' => 'kayu-manis', 'latin_name' => 'Cinnamomum burmanni', 'local_name' => 'Kayu manis', 'aliases' => ['cinnamon', 'cinnamomi', 'cassia', 'kulit kayu manis'], 'part_used' => 'Kulit batang'],
        ['name' => 'Kelor', 'slug' => 'kelor', 'latin_name' => 'Moringa oleifera', 'local_name' => 'Kelor', 'aliases' => ['moringa', 'daun kelor', 'moringae'], 'part_used' => 'Daun'],
        ['name' => 'Sereh', 'slug' => 'sereh', 'latin_name' => 'Cymbopogon citratus', 'local_name' => 'Sereh', 'aliases' => ['serai', 'lemongrass', 'cymbopogonis'], 'part_used' => 'Batang/daun'],
        ['name' => 'Bawang putih', 'slug' => 'bawang-putih', 'latin_name' => 'Allium sativum', 'local_name' => 'Kesuna', 'aliases' => ['garlic', 'allii sativi'], 'part_used' => 'Umbi lapis'],
        ['name' => 'Kencur', 'slug' => 'kencur', 'latin_name' => 'Kaempferia galanga', 'local_name' => 'Cekuh', 'aliases' => ['kaempferiae', 'aromatic ginger'], 'part_used' => 'Rimpang'],
        ['name' => 'Cemcem', 'slug' => 'cemcem', 'latin_name' => 'Spondias pinnata', 'local_name' => 'Kloncing', 'aliases' => ['daun cemcem', 'loloh cemcem'], 'part_used' => 'Daun'],
        ['name' => 'Asam jawa', 'slug' => 'asam-jawa', 'latin_name' => 'Tamarindus indica', 'local_name' => 'Celagi', 'aliases' => ['tamarind', 'tamarindi'], 'part_used' => 'Daging buah'],
    ],

    // [herb_slug, condition_code, status, catatan, sumber]
    'safety' => [
        ['kunyit', 'antikoagulan', 'hati_hati', 'Suplemen kunyit/kurkumin dapat meningkatkan risiko perdarahan bila digunakan bersama obat pengencer darah.', $nccih.' — Turmeric'],
        ['kunyit', 'antidiabetes', 'hati_hati', 'Dapat menurunkan kadar gula darah sehingga efek obat diabetes dapat bertambah.', $medline.' — Turmeric'],
        ['kunyit', 'kehamilan', 'hati_hati', 'Jumlah lazim dalam makanan umumnya tidak bermasalah, tetapi jumlah suplemen belum terbukti aman selama kehamilan.', $nccih.' — Turmeric'],
        ['kunyit', 'gangguan_hati', 'hati_hati', 'Terdapat laporan cedera hati terkait suplemen kunyit/kurkumin.', $nccih.' — Turmeric'],

        ['temulawak', 'antikoagulan', 'hati_hati', 'Mengandung kurkuminoid seperti kunyit; data interaksi spesifik temulawak masih terbatas.', 'Materia Medika Indonesia; '.$nccih.' — Turmeric (analog kurkuminoid)'],

        ['jahe', 'antikoagulan', 'hati_hati', 'Jahe dapat memperlambat pembekuan darah dan menambah risiko perdarahan bersama obat pengencer darah.', $medline.' — Ginger'],
        ['jahe', 'antidiabetes', 'hati_hati', 'Jahe dapat menurunkan gula darah; pantau bila memakai obat diabetes.', $medline.' — Ginger'],
        ['jahe', 'kehamilan', 'hati_hati', 'Sering dipakai untuk mual kehamilan dalam jumlah kecil, namun keamanannya masih diperdebatkan. Konsultasikan dengan tenaga kesehatan.', $nccih.' — Ginger'],
        ['jahe', 'menyusui', 'umumnya_aman', 'Umumnya aman pada jumlah lazim dalam makanan.', $medline.' — Ginger'],

        ['sambiloto', 'kehamilan', 'hindari', 'Rujukan menyatakan kemungkinan tidak aman selama kehamilan dan berisiko keguguran.', $medline.' — Andrographis'],
        ['sambiloto', 'antikoagulan', 'hati_hati', 'Dapat memperlambat pembekuan darah.', $medline.' — Andrographis'],
        ['sambiloto', 'antihipertensi', 'hati_hati', 'Dapat menurunkan tekanan darah sehingga menambah efek obat darah tinggi.', $medline.' — Andrographis'],
        ['sambiloto', 'antidiabetes', 'hati_hati', 'Dapat menurunkan kadar gula darah.', $medline.' — Andrographis'],

        ['pegagan', 'gangguan_hati', 'hati_hati', 'Terdapat laporan gangguan hati pada penggunaan pegagan.', $medline.' — Gotu Kola'],

        ['mengkudu', 'gangguan_ginjal', 'hindari', 'Mengandung kalium tinggi; rujukan menyarankan dihindari pada gangguan ginjal.', $medline.' — Noni'],
        ['mengkudu', 'gangguan_hati', 'hindari', 'Terdapat laporan kerusakan hati; rujukan menyarankan tidak digunakan pada penyakit hati.', $medline.' — Noni'],
        ['mengkudu', 'kehamilan', 'hindari', 'Rujukan menyatakan kemungkinan tidak aman selama kehamilan.', $medline.' — Noni'],

        ['kayu-manis', 'antidiabetes', 'hati_hati', 'Dapat menurunkan gula darah; pantau bila memakai obat diabetes.', $medline.' — Cassia Cinnamon'],
        ['kayu-manis', 'gangguan_hati', 'hati_hati', 'Kayu manis jenis kasia mengandung kumarin yang dapat membebani hati pada jumlah besar.', $nccih.' — Cinnamon'],
        ['kayu-manis', 'kehamilan', 'umumnya_aman', 'Umumnya aman pada jumlah lazim sebagai bumbu makanan; jumlah obat belum cukup data.', $medline.' — Cassia Cinnamon'],

        ['kelor', 'kehamilan', 'hati_hati', 'Akar, kulit batang, dan bunga kemungkinan tidak aman selama kehamilan; data daun terbatas.', $medline.' — Moringa'],
        ['kelor', 'antidiabetes', 'hati_hati', 'Dapat menurunkan gula darah.', $medline.' — Moringa'],
        ['kelor', 'antihipertensi', 'hati_hati', 'Dapat menurunkan tekanan darah.', $medline.' — Moringa'],

        ['sereh', 'kehamilan', 'hindari', 'Rujukan menyatakan kemungkinan tidak aman diminum selama kehamilan karena dapat memicu haid.', $medline.' — Lemongrass'],

        ['bawang-putih', 'antikoagulan', 'hati_hati', 'Bawang putih dapat meningkatkan risiko perdarahan dan berinteraksi dengan warfarin.', $nccih.' — Garlic'],
        ['bawang-putih', 'kehamilan', 'umumnya_aman', 'Umumnya aman pada jumlah lazim dalam makanan.', $nccih.' — Garlic'],
    ],

    // Aturan klaim — diturunkan dari Pedoman Klaim Khasiat Obat Bahan Alam (Peraturan BPOM No. 30 Tahun 2023).
    'claim_rules' => [
        ['phrase' => 'menyembuhkan', 'match_type' => 'contains', 'applies_to' => ['jamu', 'oht'], 'severity' => 'tinggi',
            'message' => 'Klaim "menyembuhkan" tidak sesuai untuk Jamu/OHT. Gunakan klaim tingkat pemeliharaan atau "membantu meredakan".'],
        ['phrase' => 'mengobati', 'match_type' => 'contains', 'applies_to' => ['jamu', 'oht'], 'severity' => 'sedang',
            'message' => 'Klaim "mengobati" penyakit perlu bukti klinik; untuk Jamu/OHT gunakan klaim "membantu memelihara/meredakan".'],
        ['phrase' => '(100\s*%|dijamin|pasti)\s+sembuh', 'match_type' => 'regex', 'applies_to' => null, 'severity' => 'tinggi',
            'message' => 'Klaim jaminan kesembuhan tidak diperbolehkan untuk obat bahan alam.'],
        ['phrase' => 'sembuh total', 'match_type' => 'contains', 'applies_to' => null, 'severity' => 'tinggi',
            'message' => 'Klaim kesembuhan total tidak diperbolehkan untuk obat bahan alam.'],
        ['phrase' => 'tanpa efek samping', 'match_type' => 'contains', 'applies_to' => null, 'severity' => 'tinggi',
            'message' => 'Klaim "tanpa efek samping" menyesatkan; setiap produk dapat menimbulkan efek tidak diinginkan.'],
        ['phrase' => 'obat segala penyakit', 'match_type' => 'contains', 'applies_to' => null, 'severity' => 'tinggi',
            'message' => 'Klaim untuk segala penyakit tidak diperbolehkan.'],
        ['phrase' => '(sembuhkan|menyembuhkan|obati|mengobati|atasi|mengatasi|membasmi)\s+(\w+\s+){0,2}(kanker|tumor|hiv|aids|stroke|jantung koroner|gagal ginjal)', 'match_type' => 'regex', 'applies_to' => null, 'severity' => 'tinggi',
            'message' => 'Klaim penyembuhan penyakit berat tidak diperbolehkan untuk obat bahan alam tanpa izin klaim khusus.'],
        ['phrase' => 'pengganti obat', 'match_type' => 'contains', 'applies_to' => null, 'severity' => 'tinggi',
            'message' => 'Produk tidak boleh mengklaim menggantikan obat dari dokter.'],
        ['phrase' => 'aman untuk ibu hamil', 'match_type' => 'contains', 'applies_to' => null, 'severity' => 'sedang',
            'message' => 'Klaim keamanan untuk ibu hamil memerlukan bukti; tinjau dengan tenaga farmasi.'],
        ['phrase' => 'direkomendasikan dokter', 'match_type' => 'contains', 'applies_to' => null, 'severity' => 'sedang',
            'message' => 'Klaim rekomendasi tenaga kesehatan tidak lazim dicantumkan pada penandaan obat bahan alam.'],
        ['phrase' => '(paling|sangat)\s+ampuh|nomor\s*1|terbaik', 'match_type' => 'regex', 'applies_to' => null, 'severity' => 'rendah',
            'message' => 'Klaim superlatif perlu ditinjau karena dapat menyesatkan.'],
        ['phrase' => '(seketika|dalam sekejap|instan|langsung sembuh)', 'match_type' => 'regex', 'applies_to' => null, 'severity' => 'rendah',
            'message' => 'Klaim hasil instan perlu ditinjau.'],
    ],

    'categories' => [
        ['name' => 'Loloh (minuman herbal)', 'slug' => 'loloh', 'icon' => 'local_drink'],
        ['name' => 'Jamu serbuk & kapsul', 'slug' => 'jamu', 'icon' => 'medication'],
        ['name' => 'Boreh & param', 'slug' => 'boreh', 'icon' => 'spa'],
        ['name' => 'Minyak usada', 'slug' => 'minyak', 'icon' => 'water_drop'],
    ],

    // ===== DATA DEMO =====
    'registry' => [
        ['nie' => 'POM TR 213000101', 'product_name' => 'Loloh Cemcem Lestari', 'manufacturer' => 'UMKM Loloh Lestari Bangli', 'product_type' => 'jamu', 'valid_until' => '2029-12-31'],
        ['nie' => 'POM TR 213000102', 'product_name' => 'Jamu Kunyit Asam Taksu', 'manufacturer' => 'UMKM Loloh Lestari Bangli', 'product_type' => 'jamu', 'valid_until' => '2029-12-31'],
        ['nie' => 'POM TR 213000201', 'product_name' => 'Boreh Usada Hangat', 'manufacturer' => 'UMKM Boreh Sari Tabanan', 'product_type' => 'jamu', 'valid_until' => '2028-06-30'],
        ['nie' => 'POM TR 213000202', 'product_name' => 'Minyak Usada Sereh', 'manufacturer' => 'UMKM Boreh Sari Tabanan', 'product_type' => 'jamu', 'valid_until' => '2028-06-30'],
        ['nie' => 'POM HT 213000301', 'product_name' => 'Kapsul Temulawak Sehat', 'manufacturer' => 'UMKM Herbal Giri Karangasem', 'product_type' => 'oht', 'valid_until' => '2030-01-31'],
    ],

    'illegal' => [
        ['product_name' => 'Jamu Kuat Seketika Demo', 'nie' => 'POM TR 999999991', 'manufacturer' => null,
            'reason' => 'mengandung bahan kimia obat (contoh data demo)', 'announcement_ref' => 'Public Warning BPOM (contoh)'],
    ],

    'umkm' => [
        ['email' => 'umkm@taksuusada.id', 'business_name' => 'UMKM Loloh Lestari Bangli', 'owner_name' => 'Ni Made Lestari', 'city' => 'Bangli', 'address' => 'Jl. Merdeka No. 10, Bangli'],
        ['email' => 'umkm2@taksuusada.id', 'business_name' => 'UMKM Boreh Sari Tabanan', 'owner_name' => 'I Wayan Sari', 'city' => 'Tabanan', 'address' => 'Jl. Gunung Batukaru No. 5, Tabanan'],
        ['email' => 'umkm3@taksuusada.id', 'business_name' => 'UMKM Herbal Giri Karangasem', 'owner_name' => 'I Ketut Giri', 'city' => 'Karangasem', 'address' => 'Jl. Raya Amlapura No. 21, Karangasem'],
    ],

    // umkm_index mengacu pada urutan array 'umkm'
    'products' => [
        [
            'umkm_index' => 0, 'category' => 'loloh', 'name' => 'Loloh Cemcem Lestari', 'image' => 'loloh.jpeg', 'route' => 'oral', 'price' => 15000, 'stock' => 40,
            'nie' => 'POM TR 213000101', 'product_type' => 'jamu', 'evidence_level' => 'empiris',
            'composition' => ['Daun cemcem 60%', 'Asam jawa 20%', 'Gula aren 20%'],
            'claims' => 'Secara tradisional membantu memelihara kesehatan pencernaan dan menyegarkan badan.',
            'usage_instructions' => 'Kocok dahulu. Minum 1 botol sehari, dingin lebih segar.',
            'warnings' => 'Simpan di lemari pendingin setelah dibuka. Habiskan dalam 3 hari.',
            'netto' => '250 ml', 'manufacturer_address' => 'Jl. Merdeka No. 10, Bangli', 'expiry' => 'Tertera pada tutup botol', 'batch' => 'Tertera pada tutup botol',
            'local_ingredient_pct' => 90, 'local_impact_note' => 'Daun cemcem dari kebun warga Desa Penglipuran.',
            'description' => 'Minuman tradisional Bali dari daun cemcem segar, diolah tanpa pengawet buatan.',
        ],
        [
            'umkm_index' => 0, 'category' => 'jamu', 'name' => 'Jamu Kunyit Asam Taksu', 'image' => 'rempah.jpg', 'route' => 'oral', 'price' => 18000, 'stock' => 35,
            'nie' => 'POM TR 213000102', 'product_type' => 'jamu', 'evidence_level' => 'empiris',
            'composition' => ['Kunyit (Curcuma longa) 40%', 'Asam jawa 30%', 'Gula aren 30%'],
            'claims' => 'Secara tradisional membantu meredakan nyeri haid dan memelihara kesehatan wanita.',
            'usage_instructions' => 'Minum 1 botol sehari.',
            'warnings' => 'Konsultasikan dengan dokter bila sedang hamil atau minum obat pengencer darah.',
            'netto' => '250 ml', 'manufacturer_address' => 'Jl. Merdeka No. 10, Bangli', 'expiry' => 'Tertera pada label', 'batch' => 'Tertera pada label',
            'local_ingredient_pct' => 80, 'local_impact_note' => 'Kunyit dari petani Kintamani.',
            'description' => 'Jamu kunyit asam segar khas Bali dengan rasa asam manis yang seimbang.',
        ],
        [
            'umkm_index' => 1, 'category' => 'boreh', 'name' => 'Boreh Usada Hangat', 'image' => 'boreh.jpeg', 'route' => 'topikal', 'price' => 35000, 'stock' => 25,
            'nie' => 'POM TR 213000201', 'product_type' => 'jamu', 'evidence_level' => 'empiris',
            'composition' => ['Beras', 'Jahe 25%', 'Kencur 20%', 'Kayu manis 10%', 'Cengkeh 5%'],
            'claims' => 'Secara tradisional membantu menghangatkan badan dan meredakan pegal linu.',
            'usage_instructions' => 'Campur serbuk dengan sedikit air, oleskan pada bagian tubuh yang pegal. Obat luar.',
            'warnings' => 'Hanya untuk pemakaian luar. Hentikan bila timbul iritasi.',
            'netto' => '100 g', 'manufacturer_address' => 'Jl. Gunung Batukaru No. 5, Tabanan', 'expiry' => '12/2027', 'batch' => 'BR2401',
            'local_ingredient_pct' => 85, 'local_impact_note' => 'Diproduksi oleh kelompok ibu-ibu PKK Penebel.',
            'description' => 'Boreh tradisional Bali untuk menghangatkan tubuh setelah beraktivitas.',
        ],
        [
            'umkm_index' => 1, 'category' => 'minyak', 'name' => 'Minyak Usada Sereh', 'image' => 'herbal.jpg', 'route' => 'topikal', 'price' => 42000, 'stock' => 30,
            'nie' => 'POM TR 213000202', 'product_type' => 'jamu', 'evidence_level' => 'empiris',
            'composition' => ['Minyak kelapa', 'Sereh 30%', 'Jahe 15%'],
            'claims' => 'Secara tradisional membantu meredakan masuk angin dan perut kembung.',
            'usage_instructions' => 'Oleskan secukupnya pada perut, dada, atau punggung. Obat luar.',
            'warnings' => 'Hanya untuk pemakaian luar. Jauhkan dari mata dan jangkauan anak-anak.',
            'netto' => '60 ml', 'manufacturer_address' => 'Jl. Gunung Batukaru No. 5, Tabanan', 'expiry' => '06/2028', 'batch' => 'MS2402',
            'local_ingredient_pct' => 75, 'local_impact_note' => 'Sereh dari kebun mitra di Tabanan.',
            'description' => 'Minyak gosok aromatik berbahan sereh dan jahe dengan resep Usada Bali.',
        ],
        [
            'umkm_index' => 2, 'category' => 'jamu', 'name' => 'Kapsul Temulawak Sehat', 'image' => 'rempah.jpg', 'route' => 'oral', 'price' => 55000, 'stock' => 50,
            'nie' => 'POM HT 213000301', 'product_type' => 'oht', 'evidence_level' => 'praklinik',
            'composition' => ['Tiap kapsul mengandung ekstrak temulawak (Curcuma xanthorrhiza) 250 mg'],
            'claims' => 'Membantu memelihara kesehatan fungsi hati dan meningkatkan nafsu makan.',
            'usage_instructions' => '2 x sehari 1 kapsul sesudah makan.',
            'warnings' => 'Tidak dianjurkan untuk penderita batu empedu. Konsultasikan bila sedang minum obat lain.',
            'netto' => '30 kapsul', 'manufacturer_address' => 'Jl. Raya Amlapura No. 21, Karangasem', 'expiry' => '01/2028', 'batch' => 'TL2403',
            'local_ingredient_pct' => 60, 'local_impact_note' => 'Temulawak dari petani Karangasem.',
            'description' => 'Ekstrak temulawak terstandar dalam bentuk kapsul praktis.',
        ],
    ],

    'practitioners' => [
        ['email' => 'balian@taksuusada.id', 'name' => 'Jero Mangku Ketut Arsa', 'title' => 'Balian Usada', 'type' => 'balian', 'credential' => 'Rekomendasi desa adat (contoh)', 'specialization' => 'Usada Taru Pramana, boreh, dan loloh', 'city' => 'Gianyar', 'fee' => 25000,
            'bio' => 'Praktisi Usada Bali yang mendampingi pemakaian ramuan tradisional dengan memperhatikan kondisi kesehatan modern.'],
        ['email' => 'apoteker@taksuusada.id', 'name' => 'apt. Ni Luh Putu Sari, S.Farm.', 'title' => 'Apoteker', 'type' => 'apoteker', 'credential' => 'STRA/SIPA (contoh)', 'specialization' => 'Interaksi obat dan herbal', 'city' => 'Denpasar', 'fee' => 50000,
            'bio' => 'Apoteker yang membantu meninjau keamanan kombinasi herbal dengan obat rutin.'],
        ['email' => 'dokter@taksuusada.id', 'name' => 'dr. I Gede Wirawan', 'title' => 'Dokter (minat herbal)', 'type' => 'dokter', 'credential' => 'STR/SIP (contoh)', 'specialization' => 'Kesehatan keluarga dan pengobatan komplementer', 'city' => 'Badung', 'fee' => 75000,
            'bio' => 'Dokter umum dengan minat pada pengobatan tradisional berbasis bukti.'],
    ],
];
