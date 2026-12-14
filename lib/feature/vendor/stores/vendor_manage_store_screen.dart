import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/models/vendor_models.dart';
import 'package:foam_mobile/feature/vendor/store_setup/vendor_pricing_items_screen.dart';
import 'package:foam_mobile/feature/vendor/store_setup/vendor_store_details_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:provider/provider.dart';

class VendorManageStoreScreen extends StatelessWidget {
  final VendorStore store;

  const VendorManageStoreScreen({super.key, required this.store});

  String _getPriceSummary(
    VendorProvider provider,
    String storeId,
    String serviceType,
    String foldType,
  ) {
    final prices = provider.getItemPrices(storeId, serviceType, foldType);
    if (prices.isEmpty) {
      return 'Not set yet · Tap to set prices';
    }
    final count = prices.length;
    final minPrice = prices.values.reduce((a, b) => a < b ? a : b);
    return '$count ${count == 1 ? "item" : "items"} · from ₦${minPrice.toInt()}';
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<VendorProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainerLowest,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          store.name,
          style: FoamText.titleLg(color: AppColors.onSurface),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.edit_location_alt_outlined,
                color: AppColors.primary),
            tooltip: 'Edit Store Profile',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => VendorStoreDetailsScreen(store: store),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Branch Info & Verified Partner Badge
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.surfaceContainerLow),
                ),
                child: Row(
                  children: [
                    Icon(Icons.location_on_outlined,
                        size: 15, color: AppColors.onSurfaceVariant),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        store.address.isNotEmpty
                            ? store.address
                            : 'Branch location',
                        style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: AppColors.primaryTint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.outlineVariant),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle_rounded,
                              size: 12, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Text(
                            'Verified Partner',
                            style: FoamText.labelMd(color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Store Status Toggle (Live vs Paused)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          if (!store.isLive) provider.toggleStoreLive(store.id);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: store.isLive
                                ? AppColors.primaryTint
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Live',
                                  style: FoamText.titleMd(
                                    color: store.isLive
                                        ? AppColors.primary
                                        : AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          if (store.isLive) provider.toggleStoreLive(store.id);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: store.isPaused
                                ? AppColors.surfaceContainerHigh
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: AppColors.onSurfaceVariant,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Paused',
                                  style: FoamText.titleMd(
                                    color: store.isPaused
                                        ? AppColors.onSurface
                                        : AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Prices section
              Text(
                'Prices',
                style: FoamText.titleLg(color: AppColors.onSurface),
              ),
              const SizedBox(height: 12),

              _buildManagePriceRow(
                title: 'Laundry',
                subtitle:
                    _getPriceSummary(provider, store.id, 'Laundry', 'Folding'),
                onEdit: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => VendorPricingItemsScreen(
                        serviceType: 'Laundry',
                        storeId: store.id,
                        foldType: 'Folding',
                      ),
                    ),
                  );
                },
              ),
              Divider(height: 16, color: AppColors.outlineVariant),
              _buildManagePriceRow(
                title: 'Dry cleaning',
                subtitle: _getPriceSummary(
                    provider, store.id, 'Dry cleaning', 'Standard'),
                onEdit: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => VendorPricingItemsScreen(
                        serviceType: 'Dry cleaning',
                        storeId: store.id,
                        foldType: 'Standard',
                      ),
                    ),
                  );
                },
              ),
              Divider(height: 16, color: AppColors.outlineVariant),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Skip Folding',
                            style: FoamText.titleLg(color: AppColors.onSurface),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Wash, dry, iron and fold by default (customers can opt out at checkout)',
                            style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: provider.getStoreIncludeFolding(store.id),
                      activeThumbColor: AppColors.primary,
                      onChanged: (val) {
                        provider.setStoreIncludeFolding(store.id, val);
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Details section
              Text(
                'Details',
                style: FoamText.titleLg(color: AppColors.onSurface),
              ),
              const SizedBox(height: 12),

              _buildManagePriceRow(
                title: 'Address & map pin',
                subtitle: store.address,
                onEdit: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const VendorStoreDetailsScreen(),
                    ),
                  );
                },
              ),
              Divider(height: 16, color: AppColors.outlineVariant),
              _buildManagePriceRow(
                title: 'Operating hours',
                subtitle: '${store.hoursMonFri} (Mon–Fri)',
                onEdit: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const VendorStoreDetailsScreen(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Price changes apply to new orders only. Orders already placed keep their original price.',
                  style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildManagePriceRow({
    required String title,
    required String subtitle,
    required VoidCallback onEdit,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: FoamText.titleMd(color: AppColors.onSurface),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onEdit,
            child: Text(
              'Edit',
              style: FoamText.titleMd(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}
