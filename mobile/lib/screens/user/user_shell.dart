import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../state/cart_state.dart';
import '../../widgets/common.dart';
import '../account/account_screen.dart';
import '../cekdulu/cek_dulu_screen.dart';
import '../edukasi/education_screen.dart';
import '../shop/cart_screen.dart';
import 'home_screen.dart';
import 'marketplace_screen.dart';

/// Tampilan utama pengguna & tamu.
class UserShell extends StatefulWidget {
  const UserShell({super.key});

  @override
  State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onNavigate: _go),
      const MarketplaceScreen(),
      const CekDuluScreen(),
      const EducationScreen(),
      const AccountScreen(),
    ];

    return Scaffold(
      body: LazyIndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _go,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Marketplace',
          ),
          NavigationDestination(
            icon: _ScanIcon(selected: false),
            selectedIcon: _ScanIcon(selected: true),
            label: 'Cek Dulu',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Edukasi',
          ),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Akun'),
        ],
      ),
    );
  }
}

class CartAction extends StatelessWidget {
  final Color? color;

  const CartAction({super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final count = context.watch<CartState>().count;
    return IconButton(
      tooltip: 'Keranjang',
      color: color,
      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())),
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: AppColors.gold,
        label: Text('$count'),
        child: const Icon(Icons.shopping_bag_outlined),
      ),
    );
  }
}

class _ScanIcon extends StatelessWidget {
  final bool selected;

  const _ScanIcon({required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 32,
      decoration: BoxDecoration(
        color: selected ? AppColors.primaryDark : AppColors.primary,
        borderRadius: BorderRadius.circular(12),
        boxShadow: T.shadow(1.4),
      ),
      child: const Icon(Icons.document_scanner, color: Colors.white, size: 20),
    );
  }
}
