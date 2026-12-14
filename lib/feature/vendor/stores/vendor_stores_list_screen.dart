import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/store_setup/vendor_store_details_screen.dart';
import 'package:foam_mobile/feature/vendor/stores/vendor_manage_store_screen.dart';
import 'package:foam_mobile/feature/vendor/widgets/vendor_ui_components.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/app_skeleton_loader.dart';
import 'package:foam_mobile/widgets/safe_network_image.dart';
import 'package:provider/provider.dart';

class VendorStoresListScreen extends StatelessWidget {
  const VendorStoresListScreen({super.key});

  void _showLimitReachedDialog(BuildContext context, int maxStores) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Icon(Icons.info_outline, color: AppColors.error),
            const SizedBox(width: 8),
            Text(
              'Store Limit Reached',
              style: FoamText.titleLg(color: AppColors.onSurface),
            ),
          ],
        ),
        content: Text(
          'You have reached your limit of $maxStores stores (default limit is 10). To add more branches, please contact the administrator to adjust your capacity.',
          style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Understood',
              style: FoamText.titleMd(color: AppColors.onPrimary),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<VendorProvider>(context);
    final stores = provider.stores;
    final maxStores = provider.maxStores;
    final bool canAdd = provider.canAddStore;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainerLowest,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Stores & Branches',
              style: FoamText.headlineMd(color: AppColors.onSurface),
            ),
            Text(
              '${stores.length} of $maxStores allowed · Admin managed',
              style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14.0),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: Text(
                'Add Branch',
                style: FoamText.labelLg(),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: canAdd ? AppColors.primary : AppColors.onSurfaceVariant,
                foregroundColor: AppColors.onPrimary,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                if (canAdd) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const VendorStoreDetailsScreen(),
                    ),
                  );
                } else {
                  _showLimitReachedDialog(context, maxStores);
                }
              },
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => provider.fetchStores(),
          color: AppColors.primary,
          child: provider.isLoading && stores.isEmpty
              ? AppSkeletonLoader.list(
                  count: 3,
                  itemBuilder: (_, __) => AppSkeletonLoader.storeCard(),
                )
              : stores.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppColors.primaryTint,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.storefront_outlined,
                                size: 52,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'No Store Branches Yet',
                              style: FoamText.headlineMd(color: AppColors.onSurface),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Add up to $maxStores physical store branches for your laundry business.',
                              textAlign: TextAlign.center,
                              style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.add),
                              label: const Text('Add First Branch'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.onPrimary,
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const VendorStoreDetailsScreen(),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
                      itemCount: stores.length,
                      itemBuilder: (ctx, i) {
                        final store = stores[i];
                        final hasPhoto = store.photoUrl != null && store.photoUrl!.isNotEmpty;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.outlineVariant),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.onSurface.withValues(alpha: 0.03),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        width: 58,
                                        height: 58,
                                        color: AppColors.surfaceContainerLow,
                                        child: hasPhoto
                                            ? SafeNetworkImage(
                                                imageUrl: store.photoUrl,
                                                width: 58,
                                                height: 58,
                                                fit: BoxFit.cover,
                                                borderRadius: BorderRadius.circular(12),
                                                fallbackBuilder: (_) => Icon(
                                                  Icons.storefront,
                                                  color: AppColors.primary,
                                                  size: 28,
                                                ),
                                              )
                                            : Icon(
                                                Icons.storefront,
                                                color: AppColors.primary,
                                                size: 28,
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  store.name,
                                                  style: FoamText.titleLg(
                                                    color: AppColors.onSurface,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              VendorStatusPill(
                                                  status: store.status),
                                            ],
                                          ),
                                          const SizedBox(height: 5),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 7, vertical: 2.5),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryTint,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                  color: AppColors.outlineVariant),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                    Icons.check_circle_rounded,
                                                    size: 11,
                                                    color: AppColors.primary),
                                                const SizedBox(width: 3.5),
                                                Text(
                                                  'Verified Partner',
                                                  style: FoamText.labelMd(
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Row(
                                            children: [
                                              Icon(
                                                  Icons.location_on_outlined,
                                                  size: 14,
                                                  color: AppColors.onSurfaceVariant),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  store.address,
                                                  style: FoamText.bodyMd(
                                                    color: AppColors.onSurfaceVariant,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Icon(Icons.access_time,
                                                  size: 13,
                                                  color: AppColors.onSurfaceVariant),
                                              const SizedBox(width: 4),
                                              Flexible(
                                                child: Text(
                                                  store.hoursMonFri.isNotEmpty
                                                      ? store.hoursMonFri
                                                      : '8:00 AM – 6:00 PM',
                                                  style: FoamText.labelMd(
                                                    color: AppColors.onSurfaceVariant,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                '· ${store.itemsPricedCount} prices set',
                                                style: FoamText.labelMd(
                                                  color: store.itemsPricedCount > 0
                                                      ? AppColors.primary
                                                      : AppColors.error,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Divider(height: 1, color: AppColors.surfaceContainerLow),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        icon: const Icon(Icons.edit_location_alt_outlined, size: 16),
                                        label: Text(
                                          'Edit Store Profile',
                                          style: FoamText.labelLg(),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.onSurface,
                                          side: BorderSide(color: AppColors.outlineVariant),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                        ),
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => VendorStoreDetailsScreen(store: store),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        icon: const Icon(Icons.sell_outlined, size: 15),
                                        label: Text(
                                          'Pricing Catalog',
                                          style: FoamText.labelLg(),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          foregroundColor: AppColors.onPrimary,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                        ),
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => VendorManageStoreScreen(store: store),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ),
    );
  }
}
