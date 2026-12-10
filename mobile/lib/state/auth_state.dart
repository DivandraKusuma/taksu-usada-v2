import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api.dart';
import '../core/json.dart';

/// Status masuk, peran, dan profil Cek Aman pengguna.
class AuthState extends ChangeNotifier {
  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';
  static const _guestConditionsKey = 'guest_conditions';

  bool ready = false;
  J? user;
  List<String> _guestConditions = [];

  bool get isLoggedIn => user != null && api.token != null;

  String get role => user?.str('role', 'user') ?? 'guest';

  /// Kondisi untuk Cek Aman: dari profil (bila masuk) atau disimpan lokal (tamu).
  List<String> get conditions => isLoggedIn ? (user?.strList('conditions') ?? []) : _guestConditions;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    api.onUnauthorized = () {
      _clear();
    };
    _guestConditions = prefs.getStringList(_guestConditionsKey) ?? [];

    final token = prefs.getString(_tokenKey);
    final cached = prefs.getString(_userKey);
    if (token != null) {
      api.token = token;
      if (cached != null) {
        try {
          user = J(jsonDecode(cached));
        } catch (_) {
          user = null;
        }
      }
      // Segarkan profil; bila gagal karena jaringan, tetap pakai cache.
      try {
        final res = await api.get('/me');
        await _saveUser(res.obj);
      } on ApiException catch (e) {
        if (e.isUnauthorized) await _clear();
      }
    }

    ready = true;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final res = await api.post('/auth/login', {'email': email.trim(), 'password': password});
    await _applySession(res.obj);
  }

  Future<String> register(Map<String, dynamic> data) async {
    final res = await api.post('/auth/register', data);
    await _applySession(res.obj);
    return res.message;
  }

  Future<void> logout() async {
    try {
      await api.post('/auth/logout');
    } catch (_) {
      // Abaikan: sesi lokal tetap dihapus.
    }
    await _clear();
  }

  Future<void> refreshProfile() async {
    if (!isLoggedIn) return;
    final res = await api.get('/me');
    await _saveUser(res.obj);
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    final res = await api.put('/me', data);
    await _saveUser(res.obj);
  }

  Future<void> setConditions(List<String> codes) async {
    if (isLoggedIn) {
      await updateProfile({'conditions': codes});
    } else {
      _guestConditions = List.of(codes);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_guestConditionsKey, _guestConditions);
      notifyListeners();
    }
  }

  Future<void> _applySession(J data) async {
    final token = data.str('token');
    if (token.isEmpty) throw ApiException('Respons server tidak valid.');
    api.token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);

    // Bawa kondisi Cek Aman milik tamu ke akun baru bila akun belum memilikinya.
    final account = data.obj('user');
    if (account.strList('conditions').isEmpty && _guestConditions.isNotEmpty && account.str('role') == 'user') {
      try {
        final res = await api.put('/me', {'conditions': _guestConditions});
        await _saveUser(res.obj);
        return;
      } catch (_) {
        // lanjutkan dengan profil apa adanya
      }
    }
    await _saveUser(account);
  }

  Future<void> _saveUser(J u) async {
    user = u;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(u.raw));
    notifyListeners();
  }

  Future<void> _clear() async {
    api.token = null;
    user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    notifyListeners();
  }
}
