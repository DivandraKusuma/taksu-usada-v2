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
import '../account/edit_profile_screen.dart';
import '../umkm/umkm_shell.dart' show LogoutTile;
import 'admin_curation_screen.dart';
import 'admin_partners_screen.dart';
import 'admin_products_screen.dart';
import 'kb_crud_screen.dart';
import 'safety_matrix_screen.dart';

class _Section {
  final IconData icon;
  final String title;
  final Widget Function() build;

  const _Section(this.icon, this.title, this.build);
}

/// Panel admin kurasi: antrean produk, verifikasi mitra, basis pengetahuan, antrean kurasi.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  late final List<_Section> _sections = [
    _Section(Icons.dashboard_outlined, 'Dasbor', () => _AdminDashboard(onNavigate: _go)),
    _Section(Icons.fact_check_outlined, 'Antrean produk', () => const AdminProductsScreen()),
    _Section(Icons.storefront_outlined, 'Verifikasi UMKM', () => const AdminPartnersScreen(kind: PartnerKind.umkm)),
    _Section(
      Icons.medical_services_outlined,
      'Verifikasi praktisi',
      () => const AdminPartnersScreen(kind: PartnerKind.practitioner),
    ),
    _Section(Icons.grid_on_outlined, 'Matriks keamanan', () => const SafetyMatrixScreen()),
    _Section(Icons.verified_outlined, 'Registri NIE (Cek BPOM)', () => KbCrudScreen(config: KbConfigs.registry)),
    _Section(Icons.report_gmailerrorred, 'Daftar produk ilegal', () => KbCrudScreen(config: KbConfigs.illegal)),
    _Section(Icons.rule, 'Aturan klaim', () => KbCrudScreen(config: KbConfigs.claimRules)),
    _Section(Icons.eco_outlined, 'Tanaman', () => KbCrudScreen(config: KbConfigs.herbs)),
    _Section(Icons.person_search_outlined, 'Kondisi Cek Aman', () => KbCrudScreen(config: KbConfigs.conditions)),
    _Section(Icons.category_outlined, 'Kategori produk', () => KbCrudScreen(config: KbConfigs.categories)),
    _Section(Icons.menu_book_outlined, 'Artikel edukasi', () => KbCrudScreen(config: KbConfigs.articles)),
    _Section(Icons.inbox_outlined, 'Antrean kurasi', () => const AdminCurationScreen()),
    _Section(Icons.receipt_long_outlined, 'Pesanan', () => const AdminOrdersScreen()),
    _Section(Icons.manage_accounts_outlined, 'Akun', () => const _AdminAccount()),
  ];

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final section = _sections[_index];

    final menu = ListView(
      padding: EdgeInsets.zero,
      children: [
        DrawerHeader(
          decoration: const BoxDecoration(color: AppColors.primaryDark),
          child: Row(
            children: [
              Image.asset('assets/images/logo.png', height: 44),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Admin Kurasi\nTaksu Usada',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
            ],
          ),
        ),
        for (var i = 0; i < _sections.length; i++)
          ListTile(
            leading: Icon(_sections[i].icon, color: i == _index ? AppColors.primary : null),
            title: Text(_sections[i].title),
            selected: i == _index,
            selectedTileColor: AppColors.mint,
            onTap: () {
              _go(i);
              if (!wide) Navigator.pop(context);
            },
          ),
      ],
    );

    // KeyedSubtree memastikan state bagian di-reset saat berpindah menu.
    final body = KeyedSubtree(key: ValueKey(_index), child: section.build());

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(
              width: 270,
              child: Material(color: Colors.white, child: menu),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: body),
          ],
        ),
      );
    }
    return Scaffold(
      drawer: Drawer(child: menu),
      body: Builder(
        builder: (context) => _DrawerScope(openDrawer: () => Scaffold.of(context).openDrawer(), child: body),
      ),
    );
  }
}

/// Memberi tombol menu ke AppBar di dalam setiap bagian (layar sempit).
class _DrawerScope extends InheritedWidget {
  final VoidCallback openDrawer;

  const _DrawerScope({required this.openDrawer, required super.child});

  @override
  bool updateShouldNotify(_DrawerScope oldWidget) => false;
}

/// Tombol menu admin; tampil hanya pada layar sempit.
class AdminMenuButton extends StatelessWidget {
  const AdminMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_DrawerScope>();
    if (scope == null) return const SizedBox.shrink();
    return IconButton(icon: const Icon(Icons.menu), onPressed: scope.openDrawer);
  }
}

AppBar adminAppBar(String title, {List<Widget>? actions, PreferredSizeWidget? bottom}) {
  return AppBar(
    leading: const AdminMenuButton(),
    leadingWidth: 48,
    automaticallyImplyLeading: false,
    title: Text(title),
    actions: actions,
    bottom: bottom,
  );
}

class _AdminDashboard extends StatefulWidget {
  final void Function(int) onNavigate;

  const _AdminDashboard({required this.onNavigate});

  @override
  State<_AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<_AdminDashboard> {
  late Future<J> _future = _load();

  Future<J> _load() async => (await api.get('/admin/dashboard')).obj;

  void _reload() => setState(() => _future = _load());

  Future<void> _reverifyAll() async {
    if (!await confirmDialog(
      context,
      'Periksa ulang semua produk?',
      'Basis pengetahuan terbaru (registri, daftar ilegal, aturan klaim, matriks) diterapkan ke semua produk aktif. '
          'Produk yang cocok dengan daftar ilegal akan ditangguhkan otomatis.',
    )) {
      return;
    }
    try {
      final res = await api.post('/admin/reverify-all');
      if (!mounted) return;
      showSnack(context, res.message);
      _reload();
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: adminAppBar(
        'Dasbor kurasi',
        actions: [IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))],
      ),
      body: FutureView<J>(
        future: _future,
        onRetry: _reload,
        builder: (context, d) {
          final q = d.obj('queues');
          final ns = d.obj('north_star');
          final m = d.obj('marketplace');
          final c = d.obj('consultations');
          return ListView(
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
                              'North Star · Cek Dulu selesai bulan ini',
                              style: TextStyle(color: Colors.white70, fontSize: 12.5),
                            ),
                            Text(
                              '${ns.integer('cek_dulu_this_month')}',
                              style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w900),
                            ),
                            Text(
                              'Total sepanjang waktu: ${ns.integer('cek_dulu_total')}',
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      Image.asset(Img.illLumpang, height: 84, excludeFromSemantics: true),
                    ],
                  ),
                ),
              ),
              const SectionTitle('Antrean yang perlu ditangani'),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _QueueCard(
                    'Produk menunggu kurasi',
                    q.integer('products_pending'),
                    Icons.fact_check,
                    () => widget.onNavigate(1),
                  ),
                  _QueueCard('UMKM menunggu', q.integer('umkm_pending'), Icons.storefront, () => widget.onNavigate(2)),
                  _QueueCard(
                    'Praktisi menunggu',
                    q.integer('practitioners_pending'),
                    Icons.medical_services,
                    () => widget.onNavigate(3),
                  ),
                  _QueueCard(
                    'Antrean kurasi terbuka',
                    q.integer('curation_open'),
                    Icons.inbox,
                    () => widget.onNavigate(12),
                  ),
                  _QueueCard(
                    'Entri matriks draf',
                    q.integer('safety_draft'),
                    Icons.edit_note,
                    () => widget.onNavigate(4),
                  ),
                  _QueueCard(
                    'Produk tayang',
                    m.integer('products_published'),
                    Icons.verified,
                    () => widget.onNavigate(1),
                    alert: false,
                  ),
                ],
              ),
              const SectionTitle('Marketplace'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      KeyValue('Produk tayang', '${m.integer('products_published')}', labelWidth: 210),
                      KeyValue('Produk ditangguhkan', '${m.integer('products_suspended')}', labelWidth: 210),
                      KeyValue('UMKM terverifikasi', '${m.integer('umkm_verified')}', labelWidth: 210),
                      KeyValue('Pesanan bulan ini', '${m.integer('orders_this_month')}', labelWidth: 210),
                      KeyValue('Nilai transaksi bulan ini', rupiah(m.integer('gmv_this_month')), labelWidth: 210),
                      KeyValue('Komisi 10% bulan ini', rupiah(m.integer('commission_this_month')), labelWidth: 210),
                      KeyValue('Produk berdata label lengkap', '${m.dbl('complete_data_pct') ?? 0}%', labelWidth: 210),
                    ],
                  ),
                ),
              ),
              const SectionTitle('Konsultasi'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      KeyValue('Pengajuan bulan ini', '${c.integer('this_month')}', labelWidth: 210),
                      KeyValue('Selesai (total)', '${c.integer('completed')}', labelWidth: 210),
                      KeyValue('Praktisi terverifikasi', '${c.integer('practitioners_verified')}', labelWidth: 210),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              BusyButton(
                label: 'Periksa ulang semua produk',
                icon: Icons.sync,
                outlined: true,
                onPressed: _reverifyAll,
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

class _QueueCard extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final VoidCallback onTap;
  final bool alert;

  const _QueueCard(this.label, this.count, this.icon, this.onTap, {this.alert = true});

  @override
  Widget build(BuildContext context) {
    final color = alert && count > 0 ? AppColors.caution : AppColors.safe;
    return SizedBox(
      width: 170,
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color),
                const SizedBox(height: 6),
                Text(
                  '$count',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color),
                ),
                Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminAccount extends StatelessWidget {
  const _AdminAccount();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user;
    return Scaffold(
      appBar: adminAppBar('Akun'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.admin_panel_settings, color: AppColors.primary),
              title: Text(user?.str('name') ?? ''),
              subtitle: Text(user?.str('email') ?? ''),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.manage_accounts_outlined),
            title: const Text('Profil & kata sandi'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
          ),
          const LogoutTile(),
        ],
      ),
    );
  }
}
