/// Katalog aset visual Taksu Usada (aset tim, dikompres untuk aplikasi).
class Img {
  static const _p = 'assets/images';

  // Identitas
  static const logo = '$_p/logo.png';
  static const omSwastyastu = '$_p/om_swastyastu.png';
  static const omSwastyastuPutih = '$_p/om_swastyastu_putih.png';
  static const batik = '$_p/batik.png';

  // Banner Usada tim
  static const banners = ['$_p/banner_1.jpg', '$_p/banner_2.jpg', '$_p/banner_3.jpg'];

  // Foto
  static const bali = '$_p/bali.jpg';
  static const sawah = '$_p/sawah.jpg';
  static const terasering = '$_p/terasering.jpg';
  static const tekoHerbal = '$_p/teko_herbal.jpg';
  static const apotekAlam = '$_p/apotek_alam.jpg';
  static const boreh = '$_p/boreh.jpg';
  static const jamuKunyit = '$_p/demam.jpg';
  static const ramuan = '$_p/herbal.jpg';
  static const loloh = '$_p/loloh.jpg';
  static const rempah = '$_p/rempah.jpg';

  // Ilustrasi
  static const illRacik = '$_p/ill_racik.png';
  static const illSakit = '$_p/ill_sakit.png';
  static const illDemam = '$_p/ill_demam.png';
  static const illKonsultasi = '$_p/ill_konsultasi.png';
  static const illJamu = '$_p/ill_jamu.png';
  static const illMinyak = '$_p/ill_minyak.png';
  static const illLumpang = '$_p/ill_lumpang.png';
  static const illRamuan = '$_p/ill_ramuan.png';
  static const illProduk = '$_p/ill_produk.png';

  /// Gambar kategori produk berdasarkan slug.
  static String category(String slug) {
    switch (slug) {
      case 'loloh':
        return loloh;
      case 'jamu':
        return jamuKunyit;
      case 'boreh':
        return boreh;
      case 'minyak':
        return ramuan;
      default:
        return rempah;
    }
  }

  /// Ilustrasi tanaman berdasarkan slug (dipakai bila belum ada foto tanaman).
  static String herb(String slug) {
    switch (slug) {
      case 'kunyit':
      case 'temulawak':
      case 'jahe':
      case 'kencur':
        return illJamu;
      case 'sereh':
      case 'kayu-manis':
        return rempah;
      case 'cemcem':
      case 'asam-jawa':
        return loloh;
      case 'mengkudu':
      case 'bawang-putih':
        return illLumpang;
      default:
        return illRamuan;
    }
  }

  /// Foto cadangan untuk artikel tanpa gambar.
  static String article(String? herbSlug, int index) {
    const pool = [jamuKunyit, rempah, ramuan, tekoHerbal, boreh, loloh, apotekAlam];
    switch (herbSlug) {
      case 'kunyit':
      case 'temulawak':
        return jamuKunyit;
      case 'jahe':
      case 'kencur':
        return rempah;
      case 'cemcem':
        return loloh;
      case 'sereh':
        return ramuan;
      case 'mengkudu':
      case 'sambiloto':
        return tekoHerbal;
      default:
        return pool[index.abs() % pool.length];
    }
  }

  /// Avatar ilustrasi praktisi berdasarkan jenisnya (tidak memakai foto orang sungguhan).
  static String practitioner(String type) {
    switch (type) {
      case 'apoteker':
        return illProduk;
      case 'dokter':
        return illKonsultasi;
      default:
        return illRacik;
    }
  }
}
