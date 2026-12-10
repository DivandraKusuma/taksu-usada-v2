/// Pembaca JSON yang aman terhadap null dan perbedaan tipe (int/double/string).
///
/// Contoh: `final p = J(map); p.str('name'); p.integer('price'); p.dbl('trust_score');`
class J {
  final Map<String, dynamic> raw;

  J(Object? source) : raw = source is Map ? Map<String, dynamic>.from(source) : <String, dynamic>{};

  bool get isEmpty => raw.isEmpty;

  bool has(String key) => raw[key] != null;

  dynamic operator [](String key) => raw[key];

  String str(String key, [String fallback = '']) {
    final v = raw[key];
    if (v == null) return fallback;
    return v.toString();
  }

  String? strOrNull(String key) {
    final v = raw[key];
    if (v == null) return null;
    final s = v.toString();
    return s.isEmpty ? null : s;
  }

  int integer(String key, [int fallback = 0]) {
    final v = raw[key];
    if (v is int) return v;
    if (v is double) return v.round();
    if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.round() ?? fallback;
    return fallback;
  }

  int? intOrNull(String key) {
    final v = raw[key];
    if (v == null) return null;
    return integer(key);
  }

  double? dbl(String key) {
    final v = raw[key];
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  bool boolean(String key, [bool fallback = false]) {
    final v = raw[key];
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) return v == '1' || v.toLowerCase() == 'true';
    return fallback;
  }

  J obj(String key) => J(raw[key]);

  List<J> objList(String key) {
    final v = raw[key];
    if (v is List) return v.map((e) => J(e)).toList();
    return <J>[];
  }

  List<String> strList(String key) {
    final v = raw[key];
    if (v is List) return v.where((e) => e != null).map((e) => e.toString()).toList();
    return <String>[];
  }

  DateTime? date(String key) {
    final v = raw[key];
    if (v == null) return null;
    return DateTime.tryParse(v.toString())?.toLocal();
  }
}
