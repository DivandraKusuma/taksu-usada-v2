// Nama berkas sengaja "widget_test.dart" agar `flutter create .` tidak menimpanya dengan contoh bawaan.
import 'package:flutter_test/flutter_test.dart';
import 'package:taksu_usada/core/format.dart';
import 'package:taksu_usada/core/json.dart';

void main() {
  group('J (pembaca JSON aman)', () {
    test('menangani null dan tipe campuran', () {
      final j = J({
        'a': 1,
        'b': '2',
        'c': 1.6,
        'd': null,
        'e': 'true',
        'f': ['x', null, 3],
      });
      expect(j.integer('a'), 1);
      expect(j.integer('b'), 2);
      expect(j.integer('c'), 2);
      expect(j.integer('d', 7), 7);
      expect(j.dbl('b'), 2.0);
      expect(j.dbl('d'), isNull);
      expect(j.boolean('e'), isTrue);
      expect(j.strList('f'), ['x', '3']);
      expect(j.obj('tidak_ada').isEmpty, isTrue);
      expect(J(null).isEmpty, isTrue);
      expect(J([1, 2]).isEmpty, isTrue);
    });
  });

  group('format', () {
    test('skor100', () {
      expect(skor100(0.873), '87');
      expect(skor100(null), '-');
    });
    test('tanggal', () {
      expect(tanggal(DateTime(2026, 12, 10)), '10 Des 2026');
    });
  });
}
