import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'config.dart';
import 'json.dart';

/// Kesalahan dari API dengan pesan yang siap ditampilkan ke pengguna.
class ApiException implements Exception {
  final String message;
  final int statusCode;
  final Map<String, List<String>> errors;

  ApiException(this.message, {this.statusCode = 0, this.errors = const {}});

  bool get isUnauthorized => statusCode == 401;

  String? fieldError(String field) {
    final list = errors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  @override
  String toString() => message;
}

/// Respons standar backend: { success, message, data, meta? }
class ApiResponse {
  final dynamic data;
  final String message;
  final J meta;

  ApiResponse(this.data, this.message, this.meta);

  J get obj => J(data);

  List<J> get list => data is List ? (data as List).map((e) => J(e)).toList() : <J>[];

  bool get hasMore => meta.integer('current_page', 1) < meta.integer('last_page', 1);
}

/// Berkas yang akan diunggah (bekerja di Android, iOS, dan web lewat XFile).
class UploadFile {
  final String field;
  final XFile file;

  UploadFile(this.field, this.file);
}

class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  String? token;

  /// Dipanggil saat token kedaluwarsa/tidak valid agar aplikasi kembali ke kondisi keluar.
  void Function()? onUnauthorized;

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final base = AppConfig.apiBaseUrl.endsWith('/')
        ? AppConfig.apiBaseUrl.substring(0, AppConfig.apiBaseUrl.length - 1)
        : AppConfig.apiBaseUrl;
    final p = path.startsWith('/') ? path : '/$path';
    final q = <String, String>{};
    query?.forEach((k, v) {
      if (v == null) return;
      final s = v is List ? v.join(',') : v.toString();
      if (s.isNotEmpty) q[k] = s;
    });
    return Uri.parse('$base$p').replace(queryParameters: q.isEmpty ? null : q);
  }

  Map<String, String> _headers({bool json = true}) => {
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => http.get(_uri(path, query), headers: _headers(json: false)));

  Future<ApiResponse> post(String path, [Map<String, dynamic>? body]) =>
      _send(() => http.post(_uri(path), headers: _headers(), body: jsonEncode(body ?? {})));

  Future<ApiResponse> put(String path, [Map<String, dynamic>? body]) =>
      _send(() => http.put(_uri(path), headers: _headers(), body: jsonEncode(body ?? {})));

  Future<ApiResponse> delete(String path) => _send(() => http.delete(_uri(path), headers: _headers(json: false)));

  /// POST multipart. Nilai list/map dikirim sebagai JSON string; bool dikirim "1"/"0".
  Future<ApiResponse> multipart(String path, Map<String, dynamic> fields, {List<UploadFile> files = const []}) {
    return _send(() async {
      final req = http.MultipartRequest('POST', _uri(path));
      req.headers.addAll(_headers(json: false));
      fields.forEach((k, v) {
        if (v == null) return;
        if (v is List || v is Map) {
          req.fields[k] = jsonEncode(v);
        } else if (v is bool) {
          req.fields[k] = v ? '1' : '0';
        } else {
          req.fields[k] = v.toString();
        }
      });
      for (final f in files) {
        final bytes = await f.file.readAsBytes();
        req.files.add(http.MultipartFile.fromBytes(f.field, bytes, filename: f.file.name));
      }
      final streamed = await req.send();
      return http.Response.fromStream(streamed);
    });
  }

  Future<ApiResponse> _send(Future<http.Response> Function() call) async {
    http.Response res;
    try {
      res = await call().timeout(AppConfig.timeout);
    } on TimeoutException {
      throw ApiException('Server terlalu lama merespons. Periksa koneksi Anda lalu coba lagi.');
    } on ApiException {
      rethrow;
    } catch (_) {
      // http.ClientException / SocketException / XMLHttpRequest error (web)
      throw ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet atau alamat API.');
    }

    dynamic body;
    try {
      body = res.body.isEmpty ? <String, dynamic>{} : jsonDecode(res.body);
    } catch (_) {
      body = <String, dynamic>{};
    }
    final j = J(body);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return ApiResponse(j['data'], j.str('message', 'OK'), j.obj('meta'));
    }

    final errors = <String, List<String>>{};
    final rawErrors = j['errors'];
    if (rawErrors is Map) {
      rawErrors.forEach((k, v) {
        if (v is List) errors[k.toString()] = v.map((e) => e.toString()).toList();
      });
    }

    final message = j.str('message').isNotEmpty ? j.str('message') : _defaultMessage(res.statusCode);

    if (res.statusCode == 401 && token != null) {
      onUnauthorized?.call();
    }

    throw ApiException(message, statusCode: res.statusCode, errors: errors);
  }

  String _defaultMessage(int status) {
    switch (status) {
      case 401:
        return 'Silakan masuk terlebih dahulu.';
      case 403:
        return 'Anda tidak memiliki akses.';
      case 404:
        return 'Data tidak ditemukan.';
      case 429:
        return 'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.';
      default:
        return status >= 500 ? 'Terjadi gangguan pada server. Coba lagi nanti.' : 'Permintaan tidak dapat diproses.';
    }
  }
}

final api = ApiClient.instance;
