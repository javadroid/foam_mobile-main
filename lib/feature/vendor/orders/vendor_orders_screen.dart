import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/models/vendor_models.dart';
import 'package:foam_mobile/feature/vendor/orders/vendor_active_order_screen.dart';
import 'package:foam_mobile/feature/vendor/orders/vendor_new_order_screen.dart';
import 'package:foam_mobile/feature/vendor/profile/vendor_profile_screen.dart';
import 'package:foam_mobile/feature/vendor/stores/vendor_store_switcher_sheet.dart';
import 'package:foam_mobile/feature/vendor/widgets/vendor_ui_components.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/app_skeleton_loader.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class VendorOrdersScreen extends StatefulWidget {
  const VendorOrdersScreen({super.key});

  @override
  State<VendorOrdersScreen> createState() => _VendorOrdersScreenState();
}

class _VendorOrdersScreenState extends State<VendorOrdersScreen> {
  int _selectedTab = 1; // 0: New, 1: Active, 2: Done

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<VendorProvider>(context, listen: false).fetchVendorOrders();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat('#,###');
    final provider = Provider.of<VendorProvider>(context);
    final auth = Provider.of<AuthProvider>(context);
    final currentStore = provider.currentStore;
    final businessName =
        auth.businessName.isNotEmpty ? auth.businessName : 'Vendor';
    final initials = businessName.trim().isNotEmpty
        ? (businessName.trim().split(' ').length > 1
            ? '${businessName.trim().split(' ')[0][0]}${businessName.trim().split(' ')[1][0]}'
                .toUpperCase()
            : businessName
                .substring(0, businessName.length >= 2 ? 2 : 1)
                .toUpperCase())
        : 'VD';

    final newOrders = provider.newOrders;
    final activeOrders = provider.activeOrders;
    final doneOrders = provider.doneOrders;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
              child: Row(
                children: [
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const VendorProfileScreen(),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          initials,
                          style: FoamText.titleLg(color: AppColors.onPrimary),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () => VendorStoreSwitcherSheet.show(context),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    currentStore.name,
                                    style: FoamText.titleLg(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.keyboard_arrow_down,
                                  size: 20,
                                  color: AppColors.onSurface,
                                ),
                              ],
                            ),
                            Text(
                              '$businessName · ${provider.stores.length} ${provider.stores.length == 1 ? "store" : "stores"}',
                              style: FoamText.bodyMd(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  VendorStatusPill(status: currentStore.status),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: Icon(Icons.person_outline_rounded,
                        color: AppColors.onSurface, size: 22),
                    tooltip: 'Vendor Profile & Logout',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const VendorProfileScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Summary Stats Cards
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.outlineVariant),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Today's net",
                            style: FoamText.labelLg(
                                color: AppColors.onSurfaceVariant),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '₦${currencyFormatter.format(provider.todayNetEarnings.toInt())}',
                            style: FoamText.headlineMd(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.outlineVariant),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'In progress',
                            style: FoamText.labelLg(
                                color: AppColors.onSurfaceVariant),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${provider.inProgressOrdersCount} orders',
                            style:
                                FoamText.headlineMd(color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Tabs: New, Active, Done
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    // _buildTab(0, 'New (${newOrders.length})'),
                    _buildTab(1, 'Active · ${activeOrders.length}'),
                    _buildTab(2, 'Done (${doneOrders.length})'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Orders List
            Expanded(
              child: _buildOrdersList(
                _selectedTab == 0
                    ? newOrders
                    : _selectedTab == 1
                        ? activeOrders
                        : doneOrders,
                isNewTab: _selectedTab == 0,
                isLoading: provider.isLoading,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(int index, String label) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.surfaceContainerLowest
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.onSurface.withValues(alpha: 0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: isSelected
                  ? FoamText.labelLg(color: AppColors.onSurface)
                  : FoamText.labelLg(color: AppColors.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOrdersList(List<VendorOrder> orders,
      {bool isNewTab = false, bool isLoading = false}) {
    if (isLoading) {
      return AppSkeletonLoader.list(
        count: 4,
        itemBuilder: (_, __) => AppSkeletonLoader.orderCard(),
      );
    }

    if (orders.isEmpty) {
      return RefreshIndicator(
        onRefresh: () async {
          await Provider.of<VendorProvider>(context, listen: false)
              .fetchVendorOrders();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.4,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.inbox_outlined,
                        size: 48,
                        color:
                            AppColors.onSurfaceVariant.withValues(alpha: 0.5)),
                    const SizedBox(height: 12),
                    Text(
                      'No orders in this queue',
                      style:
                          FoamText.titleMd(color: AppColors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Orders from customers will appear here.',
                      style:
                          FoamText.labelLg(color: AppColors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final currencyFormatter = NumberFormat('#,###');

    return RefreshIndicator(
      onRefresh: () async {
        await Provider.of<VendorProvider>(context, listen: false)
            .fetchVendorOrders();
      },
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 6.0),
        itemCount: orders.length,
        itemBuilder: (ctx, i) {
          final order = orders[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                if (order.isNew) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => VendorNewOrderScreen(order: order),
                    ),
                  );
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          VendorActiveOrderScreen(order: order),
                    ),
                  );
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          order.displayId,
                          style: FoamText.titleLg(),
                        ),
                        if (order.isNew)
                          VendorCountdownBadge(
                            countdownText: order.formattedCountdown,
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primaryTint,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              order.status,
                              style: FoamText.labelMd(color: AppColors.primary),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      order.serviceType,
                      style: FoamText.titleLg(),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 15,
                          color: AppColors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            order.customerName,
                            style: FoamText.labelLg(
                                color: AppColors.onSurfaceVariant),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          order.pickupSlot,
                          style: FoamText.labelLg(
                              color: AppColors.onSurfaceVariant),
                        ),
                        Text(
                          '₦${currencyFormatter.format(order.vendorEarnings)}',
                          style: FoamText.titleLg(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
