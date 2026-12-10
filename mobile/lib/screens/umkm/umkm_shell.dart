import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../state/auth_state.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';
import '../../widgets/verification.dart';
import '../account/edit_profile_screen.dart';
import 'umkm_orders_screen.dart';
import 'umkm_product_form_screen.dart';
import 'umkm_products_screen.dart';

/// Panel UMKM: dashboard, produk (dengan Cek Dulu terintegrasi), pesanan, profil usaha.
class UmkmShell extends StatefulWidget {
  const UmkmShell({super.key});

  @override
  State<UmkmShell> createState() => _UmkmShellState();
}

class _UmkmShellState extends State<UmkmShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _UmkmDashboard(onNavigate: (i) => setState(() => _index = i)),
      const UmkmProductsScreen(),
      const UmkmOrdersScreen(),
      const _UmkmProfileScreen(),
    ];
    return Scaffold(
      body: LazyIndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        indicatorColor: AppColors.mint,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Dasbor'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'Produk'),
          NavigationDestination(icon: Icon(Icons.local_shipping_outlined), label: 'Pesanan'),
          NavigationDestination(icon: Icon(Icons.store_outlined), label: 'Usaha'),
        ],
      ),
    );
  }
}

class _UmkmDashboard extends StatefulWidget {
  final void Function(int) onNavigate;

  const _UmkmDashboard({required this.onNavigate});

  @override
  State<_UmkmDashboard> createState() => _UmkmDashboardState();
}

class _UmkmDashboardState extends State<_UmkmDashboard> {
  late Future<J> _future = _load();

  Future<J> _load() async => (await api.get('/umkm/dashboard')).obj;

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel UMKM'),
        actions: [IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'umkm-add',
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const UmkmProductFormScreen()));
          _reload();
        },
        icon: const Icon(Icons.add),
        label: const Text('Produk baru'),
      ),
      body: FutureView<J>(
        future: _future,
        onRetry: _reload,
        builder: (context, d) {
          final profile = d.obj('profile');
          final products = d.obj('products');
          final byStatus = products.obj('by_status');
          final orders = d.obj('orders');
          final status = profile.str('status');
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                BatikBackground(
                  borderRadius: BorderRadius.circular(T.rCard),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Panel UMKM',
                                style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                profile.str('business_name'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Image.asset(Img.illProduk, height: 78, excludeFromSemantics: true),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (status != 'verified')
                  InfoBox(
                    status == 'rejected'
                        ? 'Verifikasi UMKM ditolak: ${profile.str('admin_note')}. Perbarui profil usaha untuk mengajukan ulang.'
                        : 'Profil UMKM menunggu verifikasi admin. Anda tetap dapat menyiapkan dan mengajukan produk; produk tayang setelah UMKM terverifikasi.',
                    icon: Icons.hourglass_top,
                    color: status == 'rejected' ? AppColors.danger : AppColors.caution,
                  )
                else
                  const StatusPill('UMKM terverifikasi', color: AppColors.safe, icon: Icons.verified),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.7,
                  children: [
                    _Stat(
                      'Produk tayang',
                      '${byStatus.integer('published')}',
                      Icons.storefront,
                      () => widget.onNavigate(1),
                    ),
                    _Stat(
                      'Menunggu kurasi',
                      '${byStatus.integer('pending_review')}',
                      Icons.hourglass_empty,
                      () => widget.onNavigate(1),
                    ),
                    _Stat(
                      'Pesanan perlu diproses',
                      '${orders.integer('need_action')}',
                      Icons.local_shipping,
                      () => widget.onNavigate(2),
                    ),
                    _Stat(
                      'Rata-rata Trust Score',
                      skor100(products.dbl('average_trust_score')),
                      Icons.verified_user,
                      null,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        KeyValue('Pendapatan kotor', rupiah(orders.integer('revenue'))),
                        KeyValue('Komisi platform (10%)', rupiah(orders.integer('commission'))),
                        KeyValue('Pesanan selesai', '${orders.integer('completed')}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const InfoBox(
                  'Setiap produk yang Anda ajukan otomatis diperiksa Cek Dulu (legalitas, klaim, penandaan) sebelum masuk '
                  'antrean kurasi admin. Gunakan "Pra-periksa" di formulir produk untuk memperbaiki label sebelum diajukan.',
                  icon: Icons.verified_user_outlined,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 80),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  const _Stat(this.label, this.value, this.icon, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: AppColors.primary, size: 20),
              Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              Text(label, style: const TextStyle(fontSize: 11.5, color: Colors.black54), maxLines: 1),
            ],
          ),
        ),
      ),
    );
  }
}

class _UmkmProfileScreen extends StatefulWidget {
  const _UmkmProfileScreen();

  @override
  State<_UmkmProfileScreen> createState() => _UmkmProfileScreenState();
}

class _UmkmProfileScreenState extends State<_UmkmProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _c = {
    for (final k in ['business_name', 'owner_name', 'phone', 'address', 'city', 'description'])
      k: TextEditingController(),
  };
  late Future<J> _future = _load();

  Future<J> _load() async {
    final p = (await api.get('/umkm/profile')).obj;
    for (final e in _c.entries) {
      e.value.text = p.str(e.key);
    }
    return p;
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    try {
      final res = await api.multipart('/umkm/profile', {for (final e in _c.entries) e.key: e.value.text.trim()});
      if (!mounted) return;
      showSnack(context, res.message);
      setState(() => _future = _load());
      await context.read<AuthState>().refreshProfile();
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil usaha')),
      body: FutureView<J>(
        future: _future,
        onRetry: () => setState(() => _future = _load()),
        builder: (context, p) => Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              StatusPill(
                partnerStatusLabels[p.str('status')] ?? p.str('status'),
                color: p.str('status') == 'verified' ? AppColors.safe : AppColors.caution,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _c['business_name'],
                decoration: const InputDecoration(labelText: 'Nama usaha *'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['owner_name'],
                decoration: const InputDecoration(labelText: 'Nama pemilik'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['phone'],
                decoration: const InputDecoration(labelText: 'Telepon'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['address'],
                decoration: const InputDecoration(labelText: 'Alamat'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['city'],
                decoration: const InputDecoration(labelText: 'Kota/Kabupaten'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['description'],
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Deskripsi usaha'),
              ),
              const SizedBox(height: 12),
              BusyButton(label: 'Simpan profil usaha', onPressed: _save),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.manage_accounts_outlined),
                title: const Text('Akun & kata sandi'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
              ),
              const LogoutTile(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol keluar yang dipakai panel UMKM, praktisi, dan admin.
class LogoutTile extends StatelessWidget {
  const LogoutTile({super.key});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.logout, color: AppColors.danger),
      title: const Text('Keluar', style: TextStyle(color: AppColors.danger)),
      onTap: () async {
        if (await confirmDialog(context, 'Keluar?', 'Anda akan keluar dari akun ini.', ok: 'Keluar')) {
          if (context.mounted) await context.read<AuthState>().logout();
        }
      },
    );
  }
}

/// Tampilkan laporan Cek Dulu dalam lembar bawah (dipakai pra-periksa & detail produk).
Future<void> showVerificationSheet(BuildContext context, J result, {String title = 'Hasil Cek Dulu'}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          VerificationReport(result: result, showSafety: false),
        ],
      ),
    ),
  );
}
