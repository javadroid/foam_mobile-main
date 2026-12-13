import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/schedule_pickup/controller/schedule_pickup_provider.dart';
import 'package:foam_mobile/feature/schedule_pickup/views/05_items_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/store_out_of_range_dialog.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class CustomerStorePageScreen extends StatefulWidget {
  static const String id = '/schedule_pickup/store_page';

  const CustomerStorePageScreen({super.key});

  @override
  State<CustomerStorePageScreen> createState() =>
      _CustomerStorePageScreenState();
}

class _CustomerStorePageScreenState extends State<CustomerStorePageScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider =
          Provider.of<SchedulePickupProvider>(context, listen: false);
      final storeId = provider.currentStore.id;
      if (storeId.isNotEmpty) {
        provider.loadStoreCatalog(storeId: storeId, silent: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SchedulePickupProvider>(context);
    final store = provider.currentStore;
    final currencyFormatter = NumberFormat('#,###');
    final laundryStartingPrice = provider.lowestLaundryStartingPrice;
    final dryCleaningStartingPrice = provider.lowestDryCleaningStartingPrice;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Store hero header
            Container(
              width: double.infinity,
              color: AppColors.primary,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Material(
                        color: AppColors.primaryContainer,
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
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        store.name,
                        style:
                            FoamText.headlineLg(color: AppColors.onPrimary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${store.address} · ${store.distanceKm} km',
                        style: FoamText.bodyMd(
                          color: AppColors.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _buildStatColumn(
                              store.isNew
                                  ? 'New'
                                  : '★ ${store.rating.toStringAsFixed(1)}',
                              store.isNew
                                  ? 'New store'
                                  : '${store.reviewCount} review${store.reviewCount == 1 ? '' : 's'}',
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildStatColumn(
                              store.operatingHours,
                              'Open today',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Services Body
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Services',
                    style: FoamText.titleLg(color: AppColors.onSurface),
                  ),
                  const SizedBox(height: 12),

                  // Service 1: Laundry
                  _buildServiceCard(
                    title: 'Laundry',
                    subtitle:
                        'Folding or non-folding · from ₦${currencyFormatter.format(laundryStartingPrice)}',
                    icon: Icons.local_laundry_service_outlined,
                    onTap: () {
                      provider.selectService('Laundry');
                      Navigator.pushNamed(context, ScheduleItemsScreen.id);
                    },
                  ),

                  const SizedBox(height: 12),

                  // Service 2: Dry cleaning
                  _buildServiceCard(
                    title: 'Dry cleaning',
                    subtitle:
                        'Suits, dresses, native wear · from ₦${currencyFormatter.format(dryCleaningStartingPrice)}',
                    icon: Icons.dry_cleaning_outlined,
                    onTap: () {
                      provider.selectService('Dry cleaning');
                      Navigator.pushNamed(context, ScheduleItemsScreen.id);
                    },
                  ),

                  const SizedBox(height: 24),

                  // Button: Order from this store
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
                          if (store.distanceKm > provider.maxRadiusKm) {
                            StoreOutOfRangeDialog.showStoreTooFar(
                              context,
                              store: store,
                              maxRadiusKm: provider.maxRadiusKm,
                            );
                            return;
                          }
                          provider.selectService('Laundry');
                          Navigator.pushNamed(context, ScheduleItemsScreen.id);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 16),
                          child: Center(
                            child: Text(
                              'Order from this store',
                              style:
                                  FoamText.labelLg(color: AppColors.onPrimary),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatColumn(String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: FoamText.titleMd(color: AppColors.onPrimary),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: FoamText.labelMd(color: AppColors.onPrimaryContainer),
        ),
      ],
    );
  }

  Widget _buildServiceCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.surfaceContainerLowest,
      borderRadius: FoamRadius.allXl,
      child: InkWell(
        onTap: onTap,
        borderRadius: FoamRadius.allXl,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: FoamRadius.allMd,
                ),
                child: Icon(icon, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 16),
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
                      style: FoamText.bodyMd(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
