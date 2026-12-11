<?php

/*
|--------------------------------------------------------------------------
| Data Asisten Usada & Peta Tubuh Usada
|--------------------------------------------------------------------------
|
| - "topics": keluhan ringan yang boleh dibantu dengan rekomendasi katalog.
|   Penggunaan tanaman ditulis sebagai PENGGUNAAN TRADISIONAL, bukan klaim medis.
| - "products" pada topik dicocokkan dengan NAMA produk tayang di katalog.
|   Produk yang tidak tayang otomatis diabaikan.
| - Keamanan per kondisi TIDAK ditulis di sini: dihitung dari matriks keamanan
|   (safety_entries) sehingga selalu sama dengan Cek Aman.
| - "red_flags": pola tanda bahaya. Bila cocok, asisten berhenti merekomendasikan
|   produk dan mengarahkan ke layanan darurat/tenaga kesehatan.
|
| Semua isi berstatus DRAF hingga ditinjau praktisi usada dan apoteker mitra.
*/

return [

    'topics' => [
        'pegal_linu' => [
            'label' => 'Pegal & linu',
            'icon' => 'pegal',
            'summary' => 'Badan pegal, otot kaku setelah bekerja atau perjalanan.',
            'keywords' => ['pegal', 'linu', 'kaku', 'otot', 'capek', 'capai', 'keseleo ringan', 'encok', 'boreh', 'pijat', 'urut'],
            'herbs' => [
                ['slug' => 'jahe', 'use' => 'Dibalurkan sebagai boreh untuk rasa hangat pada otot.'],
                ['slug' => 'kencur', 'use' => 'Campuran boreh dan param tradisional Bali.'],
                ['slug' => 'sereh', 'use' => 'Minyak gosok aromatik untuk pijat ringan.'],
            ],
            'products' => ['Boreh Usada Hangat', 'Minyak Usada Sereh'],
            'self_care' => ['Kompres hangat 15 menit', 'Peregangan ringan', 'Cukup minum air & istirahat'],
            'see_doctor' => 'Ke tenaga kesehatan bila nyeri hebat, bengkak, setelah jatuh/benturan, atau tidak membaik dalam 1 minggu.',
            'practitioner' => 'balian',
        ],
        'masuk_angin' => [
            'label' => 'Masuk angin',
            'icon' => 'angin',
            'summary' => 'Badan terasa dingin, meriang ringan, perut kembung.',
            'keywords' => ['masuk angin', 'meriang', 'kerokan', 'angin', 'dingin', 'menggigil ringan'],
            'herbs' => [
                ['slug' => 'jahe', 'use' => 'Diminum hangat atau dibalurkan untuk menghangatkan badan.'],
                ['slug' => 'sereh', 'use' => 'Minyak sereh dioles di perut, dada, dan punggung.'],
                ['slug' => 'kencur', 'use' => 'Loloh kencur hangat dalam tradisi usada.'],
            ],
            'products' => ['Minyak Usada Sereh', 'Boreh Usada Hangat'],
            'self_care' => ['Minum air hangat', 'Pakai pakaian hangat', 'Istirahat cukup'],
            'see_doctor' => 'Ke tenaga kesehatan bila demam tinggi (≥38,5°C), sesak, atau keluhan lebih dari 3 hari.',
            'practitioner' => 'balian',
        ],
        'pencernaan' => [
            'label' => 'Perut kembung',
            'icon' => 'perut',
            'summary' => 'Perut kembung, begah, atau pencernaan kurang nyaman.',
            'keywords' => ['kembung', 'begah', 'perut', 'pencernaan', 'sebah', 'mulas ringan', 'susah bab', 'sembelit'],
            'herbs' => [
                ['slug' => 'cemcem', 'use' => 'Loloh cemcem diminum segar untuk menjaga pencernaan.'],
                ['slug' => 'kunyit', 'use' => 'Loloh kunyit dalam tradisi usada untuk perut.'],
                ['slug' => 'sereh', 'use' => 'Minyak sereh dioles di perut saat kembung.'],
            ],
            'products' => ['Loloh Cemcem Lestari', 'Minyak Usada Sereh'],
            'self_care' => ['Makan perlahan, porsi kecil', 'Kurangi minuman bersoda', 'Jalan santai setelah makan'],
            'see_doctor' => 'Ke tenaga kesehatan bila nyeri perut hebat, muntah terus, BAB berdarah/hitam, atau berat badan turun.',
            'practitioner' => 'apoteker',
        ],
        'nafsu_makan' => [
            'label' => 'Nafsu makan turun',
            'icon' => 'makan',
            'summary' => 'Sedang kurang selera makan setelah lelah atau sakit ringan.',
            'keywords' => ['nafsu makan', 'tidak selera', 'malas makan', 'susah makan'],
            'herbs' => [
                ['slug' => 'temulawak', 'use' => 'Secara tradisional dipakai untuk menambah nafsu makan.'],
                ['slug' => 'kunyit', 'use' => 'Jamu kunyit sebagai minuman penyegar.'],
            ],
            'products' => ['Kapsul Temulawak Sehat'],
            'self_care' => ['Makan sedikit tapi sering', 'Pilih makanan hangat berkuah'],
            'see_doctor' => 'Ke tenaga kesehatan bila berat badan turun tanpa sebab, kulit/mata kuning, atau berlangsung lebih dari 2 minggu.',
            'practitioner' => 'dokter',
        ],
        'nyeri_haid' => [
            'label' => 'Nyeri haid',
            'icon' => 'haid',
            'summary' => 'Kram perut bawah saat menstruasi.',
            'keywords' => ['haid', 'menstruasi', 'datang bulan', 'kram perut', 'dismenore', 'mens'],
            'herbs' => [
                ['slug' => 'kunyit', 'use' => 'Jamu kunyit asam diminum saat haid dalam tradisi jamu.'],
                ['slug' => 'asam-jawa', 'use' => 'Pasangan kunyit dalam jamu kunyit asam.'],
            ],
            'products' => ['Jamu Kunyit Asam Taksu'],
            'self_care' => ['Kompres hangat perut bawah', 'Istirahat & minum air hangat'],
            'see_doctor' => 'Ke tenaga kesehatan bila nyeri sangat hebat, perdarahan sangat banyak, atau di luar jadwal haid.',
            'practitioner' => 'dokter',
        ],
        'sakit_kepala' => [
            'label' => 'Kepala tegang',
            'icon' => 'kepala',
            'summary' => 'Pusing ringan atau kepala tegang karena lelah.',
            'keywords' => ['pusing', 'sakit kepala', 'kepala', 'migrain', 'tegang', 'tengkuk'],
            'herbs' => [
                ['slug' => 'sereh', 'use' => 'Minyak sereh dioles di tengkuk dan pelipis untuk relaksasi.'],
                ['slug' => 'jahe', 'use' => 'Minuman jahe hangat.'],
            ],
            'products' => ['Minyak Usada Sereh'],
            'self_care' => ['Istirahat dari layar', 'Minum air cukup', 'Tidur teratur'],
            'see_doctor' => 'Segera ke tenaga kesehatan bila sakit kepala hebat mendadak, disertai muntah, kaku leher, atau lemah sebelah badan.',
            'practitioner' => 'dokter',
        ],
        'sulit_tidur' => [
            'label' => 'Sulit tidur',
            'icon' => 'tidur',
            'summary' => 'Susah memulai tidur atau sering terbangun karena pikiran.',
            'keywords' => ['susah tidur', 'sulit tidur', 'insomnia', 'begadang', 'gelisah', 'stres', 'cemas'],
            'herbs' => [
                ['slug' => 'sereh', 'use' => 'Aroma sereh dipakai untuk suasana tenang.'],
                ['slug' => 'pegagan', 'use' => 'Daun piduh/pegagan dikenal dalam usada; data keamanan masih terbatas.'],
            ],
            'products' => [],
            'self_care' => ['Jam tidur teratur', 'Kurangi kopi sore hari', 'Matikan layar 1 jam sebelum tidur'],
            'see_doctor' => 'Bicarakan dengan tenaga kesehatan bila lebih dari 2 minggu atau mengganggu aktivitas.',
            'practitioner' => 'dokter',
        ],
        'tenggorokan' => [
            'label' => 'Tenggorokan gatal',
            'icon' => 'tenggorokan',
            'summary' => 'Tenggorokan gatal atau batuk ringan.',
            'keywords' => ['tenggorokan', 'batuk', 'serak', 'gatal tenggorokan', 'radang'],
            'herbs' => [
                ['slug' => 'kencur', 'use' => 'Loloh kencur dalam tradisi Bali untuk tenggorokan.'],
                ['slug' => 'jahe', 'use' => 'Minuman jahe hangat dengan madu.'],
            ],
            'products' => [],
            'self_care' => ['Minum air hangat', 'Kumur air garam hangat', 'Istirahatkan suara'],
            'see_doctor' => 'Ke tenaga kesehatan bila sesak, demam tinggi, batuk darah, atau batuk lebih dari 2 minggu.',
            'practitioner' => 'balian',
        ],
        'daya_tahan' => [
            'label' => 'Mudah lelah',
            'icon' => 'lelah',
            'summary' => 'Ingin menjaga stamina dan daya tahan tubuh.',
            'keywords' => ['lelah', 'lemas', 'stamina', 'daya tahan', 'imun', 'loyo', 'kurang fit'],
            'herbs' => [
                ['slug' => 'kelor', 'use' => 'Daun kelor dimasak sebagai sayur bergizi.'],
                ['slug' => 'temulawak', 'use' => 'Jamu temulawak sebagai minuman penyegar.'],
                ['slug' => 'jahe', 'use' => 'Minuman jahe hangat.'],
            ],
            'products' => [],
            'self_care' => ['Tidur 7–8 jam', 'Makan sayur & buah', 'Gerak ringan 30 menit'],
            'see_doctor' => 'Periksa ke tenaga kesehatan bila lelah berkepanjangan, pucat, sesak, atau berat badan turun.',
            'practitioner' => 'dokter',
        ],
        'kulit' => [
            'label' => 'Perawatan kulit',
            'icon' => 'kulit',
            'summary' => 'Lulur dan perawatan kulit tradisional Bali.',
            'keywords' => ['kulit', 'lulur', 'kusam', 'gatal kulit', 'jerawat'],
            'herbs' => [
                ['slug' => 'kunyit', 'use' => 'Bahan lulur dan boreh tradisional Bali.'],
            ],
            'products' => [],
            'self_care' => ['Cuci muka lembut 2x sehari', 'Pakai tabir surya', 'Coba bahan baru di area kecil dulu'],
            'see_doctor' => 'Ke tenaga kesehatan bila ruam meluas, bengkak, bernanah, atau disertai demam.',
            'practitioner' => 'dokter',
        ],
    ],

    // Zona Peta Tubuh: id dipakai aplikasi untuk menggambar area yang dapat disentuh.
    'zones' => [
        ['id' => 'kepala', 'label' => 'Kepala', 'side' => 'depan', 'topics' => ['sakit_kepala', 'sulit_tidur']],
        ['id' => 'tenggorokan', 'label' => 'Tenggorokan', 'side' => 'depan', 'topics' => ['tenggorokan']],
        ['id' => 'dada', 'label' => 'Dada & napas', 'side' => 'depan', 'topics' => ['masuk_angin', 'daya_tahan']],
        ['id' => 'perut', 'label' => 'Perut', 'side' => 'depan', 'topics' => ['pencernaan', 'nafsu_makan', 'masuk_angin']],
        ['id' => 'perut_bawah', 'label' => 'Perut bawah', 'side' => 'depan', 'topics' => ['nyeri_haid']],
        ['id' => 'tangan', 'label' => 'Tangan & kulit', 'side' => 'depan', 'topics' => ['kulit', 'pegal_linu']],
        ['id' => 'kaki', 'label' => 'Kaki & sendi', 'side' => 'depan', 'topics' => ['pegal_linu']],
        ['id' => 'tengkuk', 'label' => 'Tengkuk & bahu', 'side' => 'belakang', 'topics' => ['pegal_linu', 'sakit_kepala']],
        ['id' => 'punggung', 'label' => 'Punggung', 'side' => 'belakang', 'topics' => ['pegal_linu', 'masuk_angin']],
        ['id' => 'pinggang', 'label' => 'Pinggang', 'side' => 'belakang', 'topics' => ['pegal_linu']],
        ['id' => 'betis', 'label' => 'Betis', 'side' => 'belakang', 'topics' => ['pegal_linu']],
    ],

    // Tanda bahaya (regex, huruf kecil). Cocok → tanpa rekomendasi produk.
    // level: darurat (bawaan) → layanan gawat darurat; rujuk → periksa ke tenaga kesehatan; krisis → dukungan krisis.
    'red_flags' => [
        ['pattern' => 'nyeri dada|dada (terasa )?(sakit|nyeri|sesak|tertekan|berat)', 'label' => 'nyeri dada'],
        ['pattern' => 'sesak( napas| nafas)?|susah (bernapas|bernafas)|napas (pendek|berat)', 'label' => 'sesak napas'],
        ['pattern' => 'pingsan|tidak sadar|hilang kesadaran', 'label' => 'pingsan'],
        ['pattern' => 'kejang', 'label' => 'kejang'],
        ['pattern' => 'muntah darah|batuk darah|bab (berdarah|hitam)|berak (darah|hitam)|kencing darah', 'label' => 'perdarahan'],
        ['pattern' => 'perdarahan|pendarahan|keluar darah', 'label' => 'perdarahan'],
        ['pattern' => 'lemah sebelah|lumpuh|mulut mencong|wajah (mencong|miring)|bicara pelo|pelo', 'label' => 'tanda stroke'],
        ['pattern' => 'sakit kepala (hebat|sangat|paling)|kepala (pecah|seperti dipukul)', 'label' => 'sakit kepala hebat'],
        ['pattern' => 'demam (tinggi|39|40|41)|panas tinggi|suhu (39|40|41)', 'label' => 'demam tinggi'],
        ['pattern' => 'bayi|balita|anak (umur|usia) ?[0-2] (tahun|thn|bulan|bln)', 'label' => 'bayi/balita', 'level' => 'rujuk'],
        ['pattern' => 'bengkak (bibir|wajah|lidah|tenggorokan)|alergi (berat|parah)|biduran (parah|seluruh)', 'label' => 'reaksi alergi berat'],
        ['pattern' => 'bunuh diri|ingin mati|mengakhiri hidup|menyakiti diri', 'label' => 'krisis', 'level' => 'krisis'],
        ['pattern' => 'overdosis|keracunan|minum (terlalu banyak|kebanyakan) obat', 'label' => 'keracunan'],
        ['pattern' => '(hamil|kehamilan).{0,40}(perdarahan|flek|kram hebat|ketuban)', 'label' => 'kehamilan darurat'],
        ['pattern' => 'mata kuning|kulit kuning|kuning (di )?mata', 'label' => 'gejala kuning', 'level' => 'rujuk'],
    ],

    // Contoh untuk booth: label siap periksa bila kamera/AI sedang tidak tersedia.
    'samples' => [
        [
            'key' => 'terverifikasi',
            'title' => 'Loloh Cemcem Lestari',
            'hint' => 'Produk UMKM terdaftar',
            'tone' => 'safe',
            'fields' => [
                'name' => 'Loloh Cemcem Lestari',
                'nie' => 'POM TR 213000101',
                'product_type' => 'jamu',
                'composition' => ['Daun cemcem 60%', 'Asam jawa 20%', 'Gula aren 20%'],
                'claims' => 'Secara tradisional membantu memelihara kesehatan pencernaan dan menyegarkan badan.',
                'manufacturer' => 'UMKM Loloh Lestari Bangli',
                'manufacturer_address' => 'Jl. Merdeka No. 10, Bangli',
                'netto' => '250 ml',
                'usage_instructions' => 'Kocok dahulu. Minum 1 botol sehari.',
                'warnings' => 'Simpan di lemari pendingin setelah dibuka.',
                'expiry' => '12/2027',
                'batch' => 'LC2412',
                'route' => 'oral',
            ],
        ],
        [
            'key' => 'klaim_berlebihan',
            'title' => 'Jamu Pegal Super Kilat',
            'hint' => 'Klaim berlebihan, NIE tidak ditemukan',
            'tone' => 'caution',
            'fields' => [
                'name' => 'Jamu Pegal Super Kilat',
                'nie' => 'POM TR 213009999',
                'product_type' => 'jamu',
                'composition' => ['Jahe', 'Kencur', 'Temulawak'],
                'claims' => 'Menyembuhkan pegal linu dan asam urat, pasti sembuh dalam sekejap, tanpa efek samping.',
                'manufacturer' => 'Herbal Jaya',
                'netto' => '10 sachet',
                'usage_instructions' => '3 x sehari 1 sachet.',
                'route' => 'oral',
            ],
        ],
        [
            'key' => 'ilegal',
            'title' => 'Jamu Kuat Seketika',
            'hint' => 'Masuk daftar peringatan BPOM (demo)',
            'tone' => 'danger',
            'fields' => [
                'name' => 'Jamu Kuat Seketika Demo',
                'nie' => 'POM TR 999999991',
                'composition' => ['Ekstrak herbal'],
                'claims' => 'Stamina pria langsung kuat seketika, 100% sembuh.',
                'route' => 'oral',
            ],
        ],
    ],
];
