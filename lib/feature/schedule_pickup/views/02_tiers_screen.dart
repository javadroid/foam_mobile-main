import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/views/services_screen.dart';
import 'package:foam_mobile/feature/schedule_pickup/controller/schedule_pickup_provider.dart';
import 'package:foam_mobile/feature/schedule_pickup/models/customer_schedule_models.dart';
import 'package:foam_mobile/feature/schedule_pickup/views/04_store_page_screen.dart';
import 'package:foam_mobile/widgets/app_skeleton_loader.dart';
import 'package:foam_mobile/widgets/store_out_of_range_dialog.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:provider/provider.dart';

class ScheduleTiersScreen extends StatefulWidget {
  static const String id = '/schedule_pickup/tiers';

  const ScheduleTiersScreen({super.key});

  @override
  State<ScheduleTiersScreen> createState() => _ScheduleTiersScreenState();
}

class _ScheduleTiersScreenState extends State<ScheduleTiersScreen> {
  static const List<ScheduleTier> fallbackTiers = [
    ScheduleTier(
      id: 'BEST_VALUE',
      title: 'Best value',
      startingPrice: 350,
      turnaroundDays: 3,
      turnaroundText: 'Ready in 3 days · ★ 4.2 average',
      isMostPicked: false,
    ),
    ScheduleTier(
      id: 'BALANCED',
      title: 'Balanced',
      startingPrice: 500,
      turnaroundDays: 2,
      turnaroundText: 'Ready in 2 days · ★ 4.6 average',
      isMostPicked: true,
      badge: 'MOST PICKED',
    ),
    ScheduleTier(
      id: 'PREMIUM',
      title: 'Premium',
      startingPrice: 800,
      turnaroundDays: 1,
      turnaroundText: 'Ready in 24 hours · ★ 4.9 average',
      isMostPicked: false,
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider =
          Provider.of<SchedulePickupProvider>(context, listen: false);
      final hasLoadedBefore = provider.hasTiersLoaded;
      provider.loadTiersAndNearbyStores(silent: hasLoadedBefore);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SchedulePickupProvider>(context);
    final selectedTier = provider.currentTier;
    final isInitialLoading =
        provider.isTiersLoading && !provider.hasTiersLoaded;

    // Use live tiers from provider or standard fallback
    final displayTiers =
        provider.tiers.isNotEmpty ? provider.tiers : fallbackTiers;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 24),
          child: Center(
            child: Material(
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
          ),
        ),
        titleSpacing: 12,
        title: Text(
          'Pick a price level',
          style: FoamText.headlineMd(color: AppColors.onSurface),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isInitialLoading && !provider.hasStoresWithinMaxRadius) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.errorContainer,
                    borderRadius: FoamRadius.all,
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.location_off_rounded,
                          color: AppColors.error, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'No partner stores found within ${provider.maxRadiusKm.toInt()} km of your location.',
                          style: FoamText.labelMd(color: AppColors.onErrorContainer)
                              .copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Dynamic tier subtitle based on backend data
              if (isInitialLoading)
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: AppSkeletonLoader.box(
                    width: double.infinity,
                    height: 16,
                    borderRadius: 4,
                  ),
                )
              else
                Text(
                  provider.tierSubtitle,
                  style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                ),

              const SizedBox(height: 20),

              // Dynamic pricing tier cards with skeleton loader for initial load
              if (isInitialLoading) ...[
                AppSkeletonLoader.tierCard(),
                AppSkeletonLoader.tierCard(),
                AppSkeletonLoader.tierCard(),
              ] else
                ...displayTiers.map(
                  (tier) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildTierCard(
                      context: context,
                      tierId: tier.id,
                      title: tier.title,
                      priceText: 'from ₦${tier.startingPrice}',
                      metaText: tier.turnaroundText.contains('Foam Guarantee')
                          ? tier.turnaroundText
                          : tier.turnaroundText,
                      isSelected: provider.selectedTierId == tier.id,
                      badgeText: tier.badge,
                      onTap: () => provider.selectTier(tier.id),
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              Center(
                child: Text(
                  "You'll see the store we matched you with before you pay.",
                  style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: 16),

              // Continue button
              Material(
                color: Colors.transparent,
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: AppColors.primaryGradient,
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: FoamRadius.allMd,
                  ),
                  child: InkWell(
                    borderRadius: FoamRadius.allMd,
                    onTap: () {
                      if (!provider.hasStoresWithinMaxRadius) {
                        StoreOutOfRangeDialog.showNoStoresNearby(
                          context,
                          maxRadiusKm: provider.maxRadiusKm,
                          address: provider.pickupAddress,
                        );
                        return;
                      }

                      final matched = selectedTier.matchedStore;
                      if (matched != null) {
                        final matchedStore = provider.nearbyStores.firstWhere(
                          (s) => s.id == matched.id.toString(),
                          orElse: () => NearbyStore(
                            id: matched.id.toString(),
                            name: matched.name,
                            area: '',
                            address: '',
                            rating: matched.rating,
                            distanceKm: matched.distanceKm,
                            turnaroundDays: matched.turnaroundDays,
                            turnaroundText:
                                'Ready in ${matched.turnaroundDays} days',
                            shirtStartingPrice: selectedTier.startingPrice,
                          ),
                        );
                        provider.selectStore(matchedStore);
                      }
                      if (provider.currentStore.id.isNotEmpty) {
                        provider.loadStoreCatalog(
                          storeId: provider.currentStore.id,
                          silent: true,
                        );
                      }
                      Navigator.pushNamed(
                          context, CustomerStorePageScreen.id);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 16),
                      child: Center(
                        child: Text(
                          'Continue with ${selectedTier.title}',
                          textAlign: TextAlign.center,
                          style: FoamText.labelLg(color: AppColors.onPrimary),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (!provider.hasStoresWithinMaxRadius) ...[
                const SizedBox(height: 12),
                Material(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: FoamRadius.allMd,
                  child: InkWell(
                    borderRadius: FoamRadius.allMd,
                    onTap: () {
                      Navigator.pushNamed(context, ServicesScreen.id);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.cleaning_services_rounded,
                              color: AppColors.primary, size: 18),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Explore All Services',
                              style:
                                  FoamText.labelLg(color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTierCard({
    required BuildContext context,
    required String tierId,
    required String title,
    required String priceText,
    required String metaText,
    required bool isSelected,
    String? badgeText,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isSelected
          ? AppColors.primaryTint
          : AppColors.surfaceContainerLowest,
      borderRadius: FoamRadius.allXl,
      child: InkWell(
        onTap: onTap,
        borderRadius: FoamRadius.allXl,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: FoamRadius.allXl,
            border: Border.all(
              color: isSelected ? AppColors.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FoamText.titleLg(color: AppColors.onSurface),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      priceText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: FoamText.titleMd(color: AppColors.onSurface),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                metaText,
                style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
              ),
              if (badgeText != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    badgeText.toUpperCase(),
                    style: FoamText.labelSm(color: AppColors.onPrimary)
                        .copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.6),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
