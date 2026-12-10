import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/json.dart';

class CartItem {
  final int productId;
  final String name;
  final int price;
  final String? imageUrl;
  final int stock;
  final String umkmName;
  int quantity;

  CartItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.stock,
    required this.umkmName,
    required this.quantity,
  });

  int get subtotal => price * quantity;

  Map<String, dynamic> toJson() => {
    'product_id': productId,
    'name': name,
    'price': price,
    'image_url': imageUrl,
    'stock': stock,
    'umkm_name': umkmName,
    'quantity': quantity,
  };

  factory CartItem.fromJson(J j) => CartItem(
    productId: j.integer('product_id'),
    name: j.str('name'),
    price: j.integer('price'),
    imageUrl: j.strOrNull('image_url'),
    stock: j.integer('stock', 99),
    umkmName: j.str('umkm_name'),
    quantity: j.integer('quantity', 1),
  );
}

/// Keranjang disimpan lokal di perangkat.
class CartState extends ChangeNotifier {
  static const _key = 'cart_items';
  final List<CartItem> items = [];

  int get count => items.fold(0, (sum, i) => sum + i.quantity);

  int get subtotal => items.fold(0, (sum, i) => sum + i.subtotal);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw);
      if (list is List) {
        items
          ..clear()
          ..addAll(list.map((e) => CartItem.fromJson(J(e))).where((i) => i.productId > 0 && i.quantity > 0));
      }
    } catch (_) {
      items.clear();
    }
    notifyListeners();
  }

  /// Menambah produk (data kartu/detail produk dari API). Mengembalikan pesan untuk ditampilkan.
  String add(J product, {int quantity = 1}) {
    final id = product.integer('id');
    final stock = product.integer('stock');
    if (stock <= 0) return 'Stok habis.';

    final existing = items.where((i) => i.productId == id).toList();
    if (existing.isNotEmpty) {
      final item = existing.first;
      if (item.quantity + quantity > stock) {
        item.quantity = stock;
        _persist();
        return 'Jumlah disesuaikan dengan stok ($stock).';
      }
      item.quantity += quantity;
    } else {
      items.add(
        CartItem(
          productId: id,
          name: product.str('name'),
          price: product.integer('price'),
          imageUrl:
              product.strOrNull('image_url') ??
              (product.strList('images').isNotEmpty ? product.strList('images').first : null),
          stock: stock,
          umkmName: product.obj('umkm').str('business_name'),
          quantity: quantity > stock ? stock : quantity,
        ),
      );
    }
    _persist();
    return 'Ditambahkan ke keranjang.';
  }

  void setQuantity(int productId, int quantity) {
    final idx = items.indexWhere((i) => i.productId == productId);
    if (idx < 0) return;
    if (quantity <= 0) {
      items.removeAt(idx);
    } else {
      final item = items[idx];
      item.quantity = quantity > item.stock ? item.stock : quantity;
    }
    _persist();
  }

  void remove(int productId) {
    items.removeWhere((i) => i.productId == productId);
    _persist();
  }

  void clear() {
    items.clear();
    _persist();
  }

  Future<void> _persist() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(items.map((e) => e.toJson()).toList()));
  }
}
