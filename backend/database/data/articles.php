<?php

/*
| Artikel Edukasi Usada Bali tiga lapis: literatur tradisional, rujukan ilmiah, catatan keamanan.
| Lapisan tradisional berupa RINGKASAN AWAL yang wajib divalidasi bersama narasumber/balian
| (dengan persetujuan dan atribusi) sebelum dianggap final.
*/

$validasi = 'Ringkasan awal tim — menunggu validasi narasumber/balian.';

return [
    [
        'herb' => 'kunyit', 'category' => 'Rimpang', 'title' => 'Kunyit (Kunir): rimpang emas dalam loloh dan boreh',
        'summary' => 'Kunyit dipakai luas dalam loloh dan boreh Bali. Kenali dasar tradisional, bukti ilmiah, dan catatan keamanannya.',
        'traditional_text' => "Dalam tradisi Usada Bali, kunir termasuk tanaman yang sering disebut dalam ramuan untuk menjaga kesehatan perut dan menghangatkan badan. Kunir lazim diolah menjadi loloh bersama asam, serta menjadi bagian dari boreh.\n\nCatatan: kutipan dan terjemahan Lontar Taru Pramana dilengkapi bersama narasumber.",
        'traditional_source' => 'Lontar Taru Pramana — '.$validasi,
        'scientific_text' => 'Rimpang kunyit mengandung kurkuminoid. Penelitian laboratorium dan sebagian uji klinik mengkaji efek antiinflamasi dan antioksidan, namun hasil pada manusia masih beragam dan bergantung pada bentuk sediaan.',
        'scientific_refs' => ['NCCIH. Turmeric — Herbs at a Glance', 'WHO Monographs on Selected Medicinal Plants Vol. 1 — Rhizoma Curcumae Longae', 'Kemenkes RI. Materia Medika Indonesia'],
        'safety_text' => 'Hati-hati bila memakai obat pengencer darah atau obat diabetes, saat hamil (dalam jumlah suplemen), dan pada gangguan hati. Jumlah lazim dalam makanan umumnya tidak bermasalah.',
    ],
    [
        'herb' => 'temulawak', 'category' => 'Rimpang', 'title' => 'Temulawak: kerabat kunyit untuk nafsu makan',
        'summary' => 'Temulawak dikenal sebagai jamu penambah nafsu makan. Simak dasar dan batasan buktinya.',
        'traditional_text' => 'Temulawak dipakai dalam ramuan jamu untuk menjaga nafsu makan dan kebugaran. Penyebutannya dalam lontar dilengkapi bersama narasumber.',
        'traditional_source' => 'Lontar Taru Pramana — '.$validasi,
        'scientific_text' => 'Temulawak mengandung kurkuminoid dan xanthorrhizol. Sebagian besar bukti berasal dari penelitian praklinik; uji klinik pada manusia masih terbatas.',
        'scientific_refs' => ['Kemenkes RI. Materia Medika Indonesia', 'Farmakope Herbal Indonesia'],
        'safety_text' => 'Data interaksi spesifik terbatas. Karena mengandung kurkuminoid, berhati-hatilah bila memakai obat pengencer darah. Tidak dianjurkan pada gangguan saluran empedu tanpa saran tenaga kesehatan.',
    ],
    [
        'herb' => 'jahe', 'category' => 'Rimpang', 'title' => 'Jahe: penghangat badan yang akrab di dapur Bali',
        'summary' => 'Jahe hadir dalam boreh, minyak usada, dan minuman hangat. Kenali manfaat dan kehati-hatiannya.',
        'traditional_text' => 'Jahe digunakan dalam boreh dan minyak gosok untuk menghangatkan tubuh serta dalam minuman untuk meredakan masuk angin. Penyebutannya dalam lontar dilengkapi bersama narasumber.',
        'traditional_source' => 'Lontar Taru Pramana — '.$validasi,
        'scientific_text' => 'Beberapa uji klinik menunjukkan jahe dapat membantu meredakan mual, termasuk mual pada kehamilan, dengan bukti yang masih berkembang.',
        'scientific_refs' => ['NCCIH. Ginger — Herbs at a Glance', 'MedlinePlus. Ginger'],
        'safety_text' => 'Hati-hati bila memakai obat pengencer darah atau obat diabetes. Penggunaan saat hamil sebaiknya dikonsultasikan dengan tenaga kesehatan.',
    ],
    [
        'herb' => 'sambiloto', 'category' => 'Herba', 'title' => 'Sambiloto: pahit yang perlu dipahami',
        'summary' => 'Sambiloto terkenal pahit dan banyak diteliti. Ada kondisi yang sebaiknya menghindarinya.',
        'traditional_text' => 'Sambiloto dikenal sebagai ramuan pahit dalam pengobatan tradisional Nusantara. Penyebutannya dalam lontar dilengkapi bersama narasumber.',
        'traditional_source' => 'Lontar Taru Pramana — '.$validasi,
        'scientific_text' => 'Sambiloto mengandung andrografolid. Beberapa uji klinik mengkaji perannya pada gejala infeksi saluran napas atas.',
        'scientific_refs' => ['NCCIH. Andrographis — Herbs at a Glance', 'MedlinePlus. Andrographis'],
        'safety_text' => 'Hindari saat hamil. Hati-hati bila memakai obat pengencer darah, obat darah tinggi, atau obat diabetes.',
    ],
    [
        'herb' => 'mengkudu', 'category' => 'Buah', 'title' => 'Mengkudu (Tibah): populer, tetapi tidak untuk semua orang',
        'summary' => 'Mengkudu banyak dijual sebagai jus. Kenali kondisi yang sebaiknya menghindarinya.',
        'traditional_text' => 'Tibah dikenal dalam pengobatan tradisional Bali. Penyebutannya dalam lontar dilengkapi bersama narasumber.',
        'traditional_source' => 'Lontar Taru Pramana — '.$validasi,
        'scientific_text' => 'Bukti klinik manfaat mengkudu pada manusia masih terbatas.',
        'scientific_refs' => ['MedlinePlus. Noni', 'NCCIH. Noni — Herbs at a Glance'],
        'safety_text' => 'Hindari pada gangguan ginjal (kandungan kalium tinggi), gangguan hati, dan kehamilan.',
    ],
    [
        'herb' => 'sereh', 'category' => 'Daun & batang', 'title' => 'Sereh: aroma segar dalam minyak usada',
        'summary' => 'Sereh dipakai sebagai bumbu dan bahan minyak gosok. Ada catatan penting bagi ibu hamil.',
        'traditional_text' => 'Sereh digunakan dalam minyak usada dan ramuan penghangat. Penyebutannya dalam lontar dilengkapi bersama narasumber.',
        'traditional_source' => 'Lontar Taru Pramana — '.$validasi,
        'scientific_text' => 'Minyak atsiri sereh mengandung sitral. Bukti klinik pada manusia masih terbatas.',
        'scientific_refs' => ['MedlinePlus. Lemongrass'],
        'safety_text' => 'Hindari diminum dalam jumlah obat saat hamil. Pemakaian luar dapat menimbulkan iritasi pada kulit sensitif.',
    ],
    [
        'herb' => 'cemcem', 'category' => 'Daun', 'title' => 'Daun Cemcem: loloh khas Penglipuran',
        'summary' => 'Loloh cemcem adalah minuman tradisional Bali. Data keamanannya masih dikumpulkan.',
        'traditional_text' => 'Loloh cemcem dibuat dari daun cemcem (kloncing) dan dikenal sebagai minuman penyegar khas Bali, terutama di Bangli. Penyebutannya dalam lontar dilengkapi bersama narasumber.',
        'traditional_source' => 'Lontar Taru Pramana — '.$validasi,
        'scientific_text' => 'Penelitian awal mengkaji aktivitas antioksidan ekstrak daun Spondias pinnata; bukti klinik belum tersedia.',
        'scientific_refs' => ['Kajian praklinik Spondias pinnata (perlu dilengkapi)'],
        'safety_text' => 'Belum ada data keamanan untuk kondisi khusus di basis pengetahuan kami. Konsultasikan dengan praktisi bila Anda hamil, menyusui, atau minum obat rutin.',
    ],
    [
        'herb' => 'kencur', 'category' => 'Rimpang', 'title' => 'Kencur (Cekuh): bahan boreh dan beras kencur',
        'summary' => 'Kencur dipakai dalam boreh dan minuman beras kencur. Data keamanannya masih terbatas.',
        'traditional_text' => 'Cekuh menjadi bahan utama boreh dan ramuan penghangat. Penyebutannya dalam lontar dilengkapi bersama narasumber.',
        'traditional_source' => 'Lontar Taru Pramana — '.$validasi,
        'scientific_text' => 'Rimpang kencur mengandung etil p-metoksisinamat. Bukti klinik pada manusia masih terbatas.',
        'scientific_refs' => ['Kemenkes RI. Materia Medika Indonesia'],
        'safety_text' => 'Belum ada data keamanan untuk kondisi khusus di basis pengetahuan kami.',
    ],
];
