import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/views/services_screen.dart';
import 'package:foam_mobile/core/Screens/profile/customer_address_screen.dart';
import 'package:foam_mobile/feature/schedule_pickup/controller/schedule_pickup_provider.dart';
import 'package:foam_mobile/feature/schedule_pickup/models/customer_schedule_models.dart';
import 'package:foam_mobile/feature/schedule_pickup/views/04_store_page_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/safe_network_image.dart';
import 'package:foam_mobile/widgets/store_out_of_range_dialog.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class NearbyStoresScreen extends StatelessWidget {
  static const String id = '/schedule_pickup/stores';

  const NearbyStoresScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SchedulePickupProvider>(context);
    final stores = provider.nearbyStores;
    final currentFilter = provider.storeFilter;
    final isOutsideReach = !provider.hasStoresWithinMaxRadius;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top app bar
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(
                children: [
                  Material(
                    color: AppColors.surfaceContainerLowest,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.pop(context),
                      child: const SizedBox(
                        width: 32,
                        height: 32,
                        child: Icon(
                          Icons.arrow_back,
                          size: 20,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Stores near you',
                      style: FoamText.headlineMd(color: AppColors.onSurface),
                    ),
                  ),
                ],
              ),
            ),

            // Filter pills
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterPill(
                      label: 'Closest',
                      isActive: currentFilter == 'closest',
                      onTap: () => provider.setStoreFilter('closest'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterPill(
                      label: 'Top rated',
                      isActive: currentFilter == 'top_rated',
                      onTap: () => provider.setStoreFilter('top_rated'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterPill(
                      label: 'Fastest',
                      isActive: currentFilter == 'fastest',
                      onTap: () => provider.setStoreFilter('fastest'),
                    ),
                  ],
                ),
              ),
            ),

            if (isOutsideReach && stores.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.tertiaryContainer.withValues(alpha: 0.1),
                    borderRadius: FoamRadius.all,
                    border: Border.all(
                      color:
                          AppColors.tertiaryContainer.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline,
                          size: 16, color: AppColors.tertiary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Showing all stores. Partner stores beyond ${provider.maxRadiusKm.toInt()} km will prompt options to explore all services.',
                          style: FoamText.labelMd(color: AppColors.tertiary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Store cards list or Empty state
            Expanded(
              child: provider.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : stores.isEmpty
                      ? _buildEmptyState(context, provider)
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
                          itemCount: stores.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final store = stores[index];
                            return _buildStoreCard(context, store, provider);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(
      BuildContext context, SchedulePickupProvider provider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.primaryTint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.storefront_outlined,
              size: 36,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No stores found nearby',
            textAlign: TextAlign.center,
            style: FoamText.titleLg(color: AppColors.onSurface),
          ),
          const SizedBox(height: 8),
          Text(
            'We couldn\'t find any partner laundry stores for your current pickup location. Try updating your pickup address or using GPS auto-detect.',
            textAlign: TextAlign.center,
            style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          Material(
            color: Colors.transparent,
            child: Ink(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: AppColors.primaryGradient,
                ),
                borderRadius: FoamRadius.allMd,
              ),
              child: InkWell(
                borderRadius: FoamRadius.allMd,
                onTap: () {
                  Navigator.pushNamed(context, ServicesScreen.id);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 14),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cleaning_services_rounded,
                        size: 18,
                        color: AppColors.onPrimary,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Explore All Services',
                          style: FoamText.labelLg(color: AppColors.onPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: AppColors.surfaceContainerLowest,
            borderRadius: FoamRadius.allMd,
            child: InkWell(
              borderRadius: FoamRadius.allMd,
              onTap: () {
                Navigator.pushNamed(context, CustomerAddressScreen.id);
              },
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: AppColors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Change Pickup Location',
                        style:
                            FoamText.labelMd(color: AppColors.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPill({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Material(
      color:
          isActive ? AppColors.primary : AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(100),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            label,
            style: FoamText.labelMd(
              color: isActive
                  ? AppColors.onPrimary
                  : AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStoreCard(
    BuildContext context,
    NearbyStore store,
    SchedulePickupProvider provider,
  ) {
    final currencyFormatter = NumberFormat('#,###');
    final isFar = store.distanceKm > provider.maxRadiusKm;

    return Material(
      color: AppColors.surfaceContainerLowest,
      borderRadius: FoamRadius.allXl,
      child: InkWell(
        onTap: () {
          if (isFar) {
            StoreOutOfRangeDialog.showStoreTooFar(
              context,
              store: store,
              maxRadiusKm: provider.maxRadiusKm,
            );
            return;
          }
          provider.selectStore(store);
          Navigator.pushNamed(context, CustomerStorePageScreen.id);
        },
        borderRadius: FoamRadius.allXl,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: FoamRadius.allXl,
            border: isFar
                ? Border.all(color: AppColors.error.withValues(alpha: 0.4))
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Store Avatar / Thumbnail
              ClipRRect(
                borderRadius: FoamRadius.allLg,
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: SafeNetworkImage(
                    imageUrl: store.photoUrl,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    fallbackBuilder: (context) => Container(
                      color: AppColors.primaryTint,
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: AppColors.primary,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            store.name,
                            style: FoamText.titleMd(
                              color: AppColors.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (store.isNew)
                          _buildNewBadge()
                        else
                          _buildRatingBadge(store),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      store.area.isNotEmpty ? store.area : store.address,
                      style: FoamText.bodyMd(
                        color: AppColors.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${store.distanceKm.toStringAsFixed(1)} km · ${store.turnaroundText}',
                      style: FoamText.labelMd(
                        color:
                            isFar ? AppColors.error : AppColors.primary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (isFar) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.errorContainer,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.warning_amber_rounded,
                                size: 12, color: AppColors.onErrorContainer),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Very far (> ${provider.maxRadiusKm.toInt()} km)',
                                style: FoamText.labelSm(
                                  color: AppColors.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      'Starting from ₦${currencyFormatter.format(store.shirtStartingPrice)}',
                      style: FoamText.labelLg(
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNewBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        'New',
        style: FoamText.labelSm(color: AppColors.primary),
      ),
    );
  }

  Widget _buildRatingBadge(NearbyStore store) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 12, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            store.rating.toStringAsFixed(1),
            style: FoamText.labelSm(color: AppColors.onSurface),
          ),
        ],
      ),
    );
  }
}
