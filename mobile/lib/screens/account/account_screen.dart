import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/assets.dart';
import '../../core/theme.dart';
import '../../state/auth_state.dart';
import '../../widgets/common.dart';
import '../../widgets/conditions_picker.dart';
import '../../widgets/ui.dart';
import '../auth/login_screen.dart';
import '../auth/register_screen.dart';
import '../cekdulu/history_screen.dart';
import '../konsultasi/my_consultations_screen.dart';
import '../shop/orders_screen.dart';
import 'edit_profile_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          CurvedBatikHeader(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 20, 20, 24),
              child: auth.isLoggedIn
                  ? Row(
                      children: [
                        CircleAvatar(
                          radius: 32,
                          backgroundColor: Colors.white,
                          child: Text(
                            auth.user!.str('name').isEmpty ? '?' : auth.user!.str('name').substring(0, 1).toUpperCase(),
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                auth.user!.str('name'),
                                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
                              ),
                              Text(auth.user!.str('email'), style: const TextStyle(color: Colors.white70)),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Ubah profil',
                          color: Colors.white,
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () =>
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Masuk ke Taksu Usada',
                          style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Simpan riwayat Cek Dulu, pesan produk, dan ajukan konsultasi.',
                          style: TextStyle(color: Colors.white, height: 1.35),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppColors.primaryDark,
                                ),
                                onPressed: () => requireLogin(context, reason: ''),
                                child: const Text('Masuk'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white70),
                                ),
                                onPressed: () =>
                                    Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                                child: const Text('Daftar'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          ),
          if (auth.isLoggedIn)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: QuickAction(
                      image: Img.illProduk,
                      label: 'Pesanan',
                      onTap: () => _push(context, const OrdersScreen()),
                    ),
                  ),
                  Expanded(
                    child: QuickAction(
                      image: Img.illKonsultasi,
                      label: 'Konsultasi',
                      tint: const Color(0xFFE6F2F0),
                      onTap: () => _push(context, const MyConsultationsScreen()),
                    ),
                  ),
                  Expanded(
                    child: QuickAction(
                      image: Img.illLumpang,
                      label: 'Riwayat Cek',
                      tint: const Color(0xFFF3EFE6),
                      onTap: () => _push(context, const HistoryScreen()),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.health_and_safety_outlined, color: AppColors.primary),
                title: const Text('Profil Cek Aman'),
                subtitle: ConditionNamesText(auth.conditions, empty: 'Belum diatur'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final picked = await pickConditions(context, auth.conditions);
                  if (picked == null || !context.mounted) return;
                  try {
                    await context.read<AuthState>().setConditions(picked);
                  } catch (e) {
                    if (context.mounted) showSnack(context, errorText(e), error: true);
                  }
                },
              ),
            ),
          ),
          if (auth.isLoggedIn) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.logout, color: AppColors.danger),
                  title: const Text('Keluar', style: TextStyle(color: AppColors.danger)),
                  onTap: () async {
                    if (await confirmDialog(context, 'Keluar?', 'Anda akan keluar dari akun ini.', ok: 'Keluar')) {
                      if (context.mounted) await context.read<AuthState>().logout();
                    }
                  },
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          const Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 24), child: AboutCard()),
        ],
      ),
    );
  }

  void _push(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
}

class AboutCard extends StatelessWidget {
  const AboutCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Image.asset('assets/images/logo.png', height: 32),
                const SizedBox(width: 8),
                const Text('Tentang Taksu Usada', style: TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Marketplace herbal Usada Bali dengan verifikator Cek Dulu yang terintegrasi: setiap produk diperiksa '
              'sebelum tayang, pengguna dapat memeriksa produk di luar platform, dan hasilnya terhubung ke edukasi, '
              'produk terkurasi, serta praktisi.',
              style: TextStyle(fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 8),
            const Text(
              'Taksu Usada tidak menggantikan Cek BPOM, tidak mendiagnosis, dan tidak memberikan dosis.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            TextButton.icon(
              onPressed: () => openUrl(context, 'https://cekbpom.pom.go.id/'),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('Cek BPOM (resmi)'),
            ),
          ],
        ),
      ),
    );
  }
}
