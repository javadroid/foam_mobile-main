import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/orders/vendor_orders_screen.dart';
import 'package:foam_mobile/feature/vendor/profile/vendor_profile_screen.dart';
import 'package:foam_mobile/feature/vendor/stores/vendor_stores_list_screen.dart';
import 'package:foam_mobile/feature/vendor/wallet/vendor_revenue_screen.dart';
import 'package:foam_mobile/feature/vendor/wallet/vendor_wallet_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/foam_back_scope.dart';
import 'package:foam_mobile/widgets/foam_bottom_nav.dart';
import 'package:provider/provider.dart';

class VendorMainScreen extends StatefulWidget {
  static const String id = '/vendor_main';

  final int initialIndex;

  const VendorMainScreen({super.key, this.initialIndex = 0});

  @override
  State<VendorMainScreen> createState() => _VendorMainScreenState();
}

class _VendorMainScreenState extends State<VendorMainScreen> {
  late int _currentIndex;

  final List<Widget> _screens = const [
    VendorOrdersScreen(),
    VendorStoresListScreen(),
    VendorRevenueScreen(),
    VendorWalletScreen(),
    VendorProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    return FoamBackScope(
      onBackToHome: () {
        if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
          return true;
        }
        return false;
      },
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
        bottomNavigationBar: FoamBottomNav(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() => _currentIndex = index);
            if (index == 3) {
              Provider.of<VendorProvider>(context, listen: false)
                  .fetchVendorWallet();
            }
          },
          items: const [
            FoamNavItem(
              icon: AppIcons.orders,
              activeIcon: AppIcons.ordersActive,
              label: 'Orders',
            ),
            FoamNavItem(
              icon: AppIcons.stores,
              activeIcon: AppIcons.storesActive,
              label: 'Stores',
            ),
            FoamNavItem(
              icon: AppIcons.revenue,
              activeIcon: AppIcons.revenue,
              label: 'Revenue',
            ),
            FoamNavItem(
              icon: AppIcons.wallet,
              activeIcon: AppIcons.walletActive,
              label: 'Wallet',
            ),
            FoamNavItem(
              icon: AppIcons.profile,
              activeIcon: AppIcons.profileActive,
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
