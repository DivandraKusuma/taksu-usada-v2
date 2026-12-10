import 'package:intl/intl.dart';

final _rupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

String rupiah(num? value) => _rupiah.format(value ?? 0);

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String tanggal(DateTime? d) {
  if (d == null) return '-';
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

String tanggalJam(DateTime? d) {
  if (d == null) return '-';
  final h = d.hour.toString().padLeft(2, '0');
  final m = d.minute.toString().padLeft(2, '0');
  return '${tanggal(d)}, $h.$m';
}

/// 0,873 → "87"
String skor100(double? v) => v == null ? '-' : (v * 100).round().toString();

const productTypeLabels = {'jamu': 'Jamu', 'oht': 'Obat Herbal Terstandar', 'fitofarmaka': 'Fitofarmaka'};

const evidenceLabels = {'empiris': 'Empiris', 'praklinik': 'Praklinik', 'klinik': 'Klinik'};

const productStatusLabels = {
  'draft': 'Draf',
  'pending_review': 'Menunggu kurasi',
  'published': 'Tayang',
  'rejected': 'Ditolak',
  'suspended': 'Ditangguhkan',
};

const partnerStatusLabels = {'pending': 'Menunggu verifikasi', 'verified': 'Terverifikasi', 'rejected': 'Ditolak'};

const practitionerTypeLabels = {
  'balian': 'Balian Usada',
  'apoteker': 'Apoteker',
  'dokter': 'Dokter',
  'herbalis': 'Herbalis',
};
