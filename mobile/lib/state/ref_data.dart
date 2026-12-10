import '../core/api.dart';
import '../core/json.dart';

/// Data referensi yang jarang berubah (kondisi Cek Aman, kategori), disimpan di memori.
class RefData {
  RefData._();

  static List<J>? _conditions;
  static List<J>? _categories;

  static Future<List<J>> conditions({bool refresh = false}) async {
    if (_conditions != null && !refresh) return _conditions!;
    final res = await api.get('/conditions');
    _conditions = res.list;
    return _conditions!;
  }

  static Future<List<J>> categories({bool refresh = false}) async {
    if (_categories != null && !refresh) return _categories!;
    final res = await api.get('/categories');
    _categories = res.list;
    return _categories!;
  }

  static String conditionName(String code) {
    final list = _conditions ?? const <J>[];
    for (final c in list) {
      if (c.str('code') == code) return c.str('name');
    }
    return code;
  }
}
