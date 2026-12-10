// Menyiapkan izin platform setelah `flutter create`.
//
// Jalankan dari folder mobile:
//   flutter create . --platforms=android,ios,web --project-name taksu_usada --org id.taksuusada
//   dart run tool/setup_platforms.dart
import 'dart:io';

void main() {
  _android();
  _ios();
  stdout.writeln(
    'Selesai. Jalankan: flutter pub get && flutter run --dart-define=API_BASE_URL=http://<IP-laptop>:8000/api',
  );
}

void _android() {
  final file = File('android/app/src/main/AndroidManifest.xml');
  if (!file.existsSync()) {
    stdout.writeln('Lewati Android: ${file.path} tidak ditemukan (jalankan flutter create terlebih dahulu).');
    return;
  }
  var xml = file.readAsStringSync();
  const internet = '<uses-permission android:name="android.permission.INTERNET"/>';
  const camera = '<uses-permission android:name="android.permission.CAMERA"/>';
  if (!xml.contains('android.permission.INTERNET')) {
    xml = xml.replaceFirstMapped(RegExp(r'<manifest[^>]*>'), (m) => '${m[0]}\n    $internet');
  }
  if (!xml.contains('android.permission.CAMERA')) {
    xml = xml.replaceFirstMapped(RegExp(r'<manifest[^>]*>'), (m) => '${m[0]}\n    $camera');
  }
  if (!xml.contains('usesCleartextTraffic')) {
    // Mengizinkan http:// saat pengembangan lokal. Hapus untuk rilis yang memakai https.
    xml = xml.replaceFirst('<application', '<application\n        android:usesCleartextTraffic="true"');
  }
  file.writeAsStringSync(xml);
  stdout.writeln('Android: izin INTERNET, CAMERA, dan cleartext (pengembangan) ditambahkan.');
}

void _ios() {
  final file = File('ios/Runner/Info.plist');
  if (!file.existsSync()) {
    stdout.writeln('Lewati iOS: ${file.path} tidak ditemukan.');
    return;
  }
  var plist = file.readAsStringSync();
  final entries = <String, String>{
    'NSCameraUsageDescription': '<string>Kamera dipakai untuk memotret label kemasan pada fitur Cek Dulu.</string>',
    'NSPhotoLibraryUsageDescription': '<string>Galeri dipakai untuk memilih foto kemasan dan foto produk.</string>',
    'NSAppTransportSecurity': '<dict>\n\t\t<key>NSAllowsLocalNetworking</key>\n\t\t<true/>\n\t</dict>',
  };
  final buffer = StringBuffer();
  entries.forEach((key, value) {
    if (!plist.contains('<key>$key</key>')) {
      buffer.write('\t<key>$key</key>\n\t$value\n');
    }
  });
  if (buffer.isNotEmpty) {
    final idx = plist.lastIndexOf('</dict>');
    plist = plist.replaceRange(idx, idx, buffer.toString());
    file.writeAsStringSync(plist);
  }
  stdout.writeln('iOS: deskripsi izin kamera/galeri ditambahkan.');
}
