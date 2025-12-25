import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/cart_provider.dart';
import '../providers/app_config_provider.dart';
import '../constants/constants.dart';
import 'home_screen.dart';
import 'cart_screen.dart';
import 'favorites_screen.dart';
import 'profile_screen.dart';
import 'admin/admin_products_page.dart';
import 'admin/admin_orders_page.dart';
import 'admin/admin_settings_page.dart';
import 'admin/admin_support_page.dart';

class MainNavigation extends StatefulWidget {
  final bool isAdmin;

  const MainNavigation({super.key, required this.isAdmin});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // Check user role
  String? get _userEmail => Supabase.instance.client.auth.currentUser?.email;
  bool get _isDeveloper => _userEmail == developerEmail;
  bool get _isAdmin => _userEmail == adminEmail;

  List<Widget> get _pages {
    // المبرمج - وصول كامل
    if (_isDeveloper) {
      return [
        const HomeScreen(),
        const AdminProductsPage(),
        const AdminOrdersPage(),
        const AdminSupportPage(),
        const AdminSettingsPage(),
        const ProfileScreen(),
      ];
    }
    // الأدمن - صلاحيات محدودة (منتجات + طلبات + دعم + بدون إعدادات حساسة)
    if (_isAdmin) {
      return [
        const HomeScreen(),
        const AdminProductsPage(),
        const AdminOrdersPage(),
        const AdminSupportPage(),
        const ProfileScreen(),
      ];
    }
    // مستخدم عادي
    return [
      const HomeScreen(),
      const CartScreen(),
      const FavoritesScreen(),
      const ProfileScreen(),
    ];
  }

  List<BottomNavigationBarItem> get _navItems {
    final cart = Provider.of<CartProvider>(context);

    // المبرمج - قائمة كاملة مع الإعدادات
    if (_isDeveloper) {
      return const [
        BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
        BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_rounded), label: 'المنتجات'),
        BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_rounded), label: 'الطلبات'),
        BottomNavigationBarItem(
            icon: Icon(Icons.support_agent_rounded), label: 'الدعم'),
        BottomNavigationBarItem(
            icon: Icon(Icons.settings_rounded), label: 'الإعدادات'),
        BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded), label: 'حسابي'),
      ];
    }

    // الأدمن - بدون إعدادات حساسة
    if (_isAdmin) {
      return const [
        BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
        BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_rounded), label: 'المنتجات'),
        BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_rounded), label: 'الطلبات'),
        BottomNavigationBarItem(
            icon: Icon(Icons.support_agent_rounded), label: 'الدعم'),
        BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded), label: 'حسابي'),
      ];
    }

    // مستخدم عادي
    return [
      const BottomNavigationBarItem(
          icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
      BottomNavigationBarItem(
        icon: Badge(
          isLabelVisible: cart.itemCount > 0,
          label: Text('${cart.itemCount}'),
          child: const Icon(Icons.shopping_cart_rounded),
        ),
        label: 'السلة',
      ),
      const BottomNavigationBarItem(
          icon: Icon(Icons.favorite_rounded), label: 'المفضلة'),
      const BottomNavigationBarItem(
          icon: Icon(Icons.person_rounded), label: 'حسابي'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final config = Provider.of<AppConfigProvider>(context);
    final primaryColor = config.parseColor(config.settings['primary_color']);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        // If not on home screen, go to home
        if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
          _pageController.animateToPage(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
        } else {
          // On home screen, show exit confirmation
          _showExitDialog(context);
        }
      },
      child: Scaffold(
        body: PageView(
          controller: _pageController,
          onPageChanged: (index) {
            setState(() => _currentIndex = index);
          },
          children: _pages,
        ),
        extendBody: true,
        bottomNavigationBar: Container(
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: (index) {
                setState(() => _currentIndex = index);
                _pageController.animateToPage(
                  index,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
              type: BottomNavigationBarType.fixed,
              backgroundColor: Theme.of(context).cardColor,
              selectedItemColor: primaryColor,
              unselectedItemColor: Colors.grey,
              selectedLabelStyle:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              unselectedLabelStyle: const TextStyle(fontSize: 11),
              elevation: 0,
              items: _navItems,
            ),
          ),
        ),
      ),
    );
  }

  void _showExitDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('الخروج من التطبيق', textAlign: TextAlign.center),
        content: const Text('هل تريد الخروج من التطبيق؟',
            textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('لا'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.of(context).maybePop();
            },
            child: const Text('نعم'),
          ),
        ],
      ),
    );
  }
}
