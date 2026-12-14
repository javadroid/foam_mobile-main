import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/models/vendor_models.dart';
import 'package:foam_mobile/feature/vendor/store_setup/vendor_pricing_items_screen.dart';
import 'package:foam_mobile/feature/vendor/store_setup/vendor_review_live_screen.dart';
import 'package:foam_mobile/feature/vendor/widgets/vendor_ui_components.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:provider/provider.dart';

class VendorPricingServiceScreen extends StatelessWidget {
  static const String id = '/vendor_pricing_service';

  const VendorPricingServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vendorProvider = Provider.of<VendorProvider>(context);
    final store = vendorProvider.currentStore;
    final storeName = store.name;

    final laundryPrices =
        vendorProvider.getItemPrices(store.id, 'Laundry', 'Folding');
    final laundryCount = laundryPrices.length;

    final dryCleaningPrices =
        vendorProvider.getItemPrices(store.id, 'Dry cleaning', 'Standard');
    final dryCleaningCount = dryCleaningPrices.length;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: VendorColors.textMain),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Set prices',
                style: FoamText.labelLg(color: VendorColors.primary),
              ),
              const SizedBox(height: 4),
              Text(
                storeName,
                style: FoamText.headlineLg(color: VendorColors.textMain),
              ),
              const SizedBox(height: 6),
              Text(
                'Which service are you pricing?',
                style: FoamText.titleMd(color: VendorColors.textMuted),
              ),
              const SizedBox(height: 28),

              // Service Option 1: Laundry (Direct to Items with Folding Setting)
              _buildServiceCard(
                title: 'Laundry',
                subtitle: 'Wash, dry, iron & folding care',
                statusText: laundryCount > 0
                    ? '$laundryCount items priced'
                    : 'Not started',
                isConfigured: laundryCount > 0,
                onTap: () {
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
              const SizedBox(height: 16),

              // Service Option 2: Dry cleaning (Direct to Items)
              _buildServiceCard(
                title: 'Dry cleaning',
                subtitle: 'Suits, evening wear, delicate fabrics',
                statusText: dryCleaningCount > 0
                    ? '$dryCleaningCount items priced'
                    : 'Not started',
                isConfigured: dryCleaningCount > 0,
                onTap: () {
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

              if (vendorProvider.stores.length > 1) ...[
                const SizedBox(height: 16),
                _buildCopyAllPricingCard(context, vendorProvider, store),
              ],

              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: VendorColors.lightBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        size: 18, color: VendorColors.textMuted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Prices apply to this store only. Your other stores keep their own prices.',
                        style: FoamText.bodyMd(
                            color: VendorColors.textMuted),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              VendorButton(
                text: 'Review & go live',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const VendorReviewLiveScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServiceCard({
    required String title,
    required String subtitle,
    required String statusText,
    required bool isConfigured,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isConfigured ? VendorColors.primary : VendorColors.border,
            width: isConfigured ? 1.5 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.onSurface.withValues(alpha: 0.02),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isConfigured
                    ? VendorColors.primary.withValues(alpha: 0.1)
                    : VendorColors.lightBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                title == 'Laundry'
                    ? Icons.local_laundry_service
                    : Icons.dry_cleaning,
                color: isConfigured
                    ? VendorColors.primary
                    : VendorColors.textMuted,
                size: 22,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: FoamText.titleLg(color: VendorColors.textMain),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: FoamText.labelLg(color: VendorColors.textMuted),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    statusText,
                    style: FoamText.bodyMd(
                      color: isConfigured
                          ? VendorColors.primary
                          : VendorColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: VendorColors.border,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCopyAllPricingCard(
    BuildContext context,
    VendorProvider vendorProvider,
    VendorStore currentStore,
  ) {
    return InkWell(
      onTap: () => _showCopyPricingSheet(context, vendorProvider, currentStore),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.outlineVariant, width: 1.0),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primaryTint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.copy_all_rounded,
                color: VendorColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Copy pricing from another branch',
                    style: FoamText.titleMd(color: VendorColors.textMain),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Quickly duplicate items & prices from another branch',
                    style: FoamText.bodyMd(
                        color: VendorColors.textMuted),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: VendorColors.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  void _showCopyPricingSheet(
    BuildContext context,
    VendorProvider vendorProvider,
    VendorStore currentStore,
  ) {
    final otherStores =
        vendorProvider.stores.where((s) => s.id != currentStore.id).toList();
    if (otherStores.isEmpty) return;

    String selectedStoreId = otherStores.first.id;
    String selectedServiceOption = 'All Services';
    bool isCopying = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.copy_rounded,
                            color: VendorColors.primary, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Copy Pricing to ${currentStore.name}',
                              style: FoamText.titleLg(
                                  color: VendorColors.textMain),
                            ),
                            Text(
                              'Select source branch and services to copy',
                              style: FoamText.bodyMd(
                                  color: VendorColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Source branch',
                    style: FoamText.labelLg(color: VendorColors.textMain),
                  ),
                  const SizedBox(height: 8),
                  ...otherStores.map((s) {
                    final isSelected = selectedStoreId == s.id;
                    return GestureDetector(
                      onTap: () {
                        setModalState(() => selectedStoreId = s.id);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryTint
                              : AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.outlineVariant,
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: isSelected
                                  ? AppColors.primary
                                  : VendorColors.textMuted,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                s.name,
                                style: FoamText.titleMd(
                                    color: VendorColors.textMain),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  Text(
                    'Services to copy',
                    style: FoamText.labelLg(color: VendorColors.textMain),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children:
                        ['All Services', 'Laundry', 'Dry cleaning'].map((opt) {
                      final isSelected = selectedServiceOption == opt;
                      return ChoiceChip(
                        label: Text(opt),
                        selected: isSelected,
                        selectedColor: VendorColors.primary,
                        labelStyle: FoamText.bodyMd(
                          color:
                              isSelected ? AppColors.onPrimary : VendorColors.textMain,
                        ),
                        backgroundColor: AppColors.surfaceContainerLow,
                        onSelected: (val) {
                          setModalState(() =>
                              selectedServiceOption = val ? opt : 'All Services');
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  VendorButton(
                    text: isCopying ? 'Copying pricing...' : 'Copy Pricing Now',
                    isLoading: isCopying,
                    onPressed: isCopying
                        ? null
                        : () async {
                            setModalState(() => isCopying = true);
                            final messenger = ScaffoldMessenger.of(context);
                            final navigator = Navigator.of(modalCtx);
                            final serviceParam =
                                selectedServiceOption == 'All Services'
                                    ? null
                                    : selectedServiceOption;

                            final success =
                                await vendorProvider.copyPricingBetweenStores(
                              sourceStoreId: selectedStoreId,
                              targetStoreId: currentStore.id,
                              serviceType: serviceParam,
                            );

                            navigator.pop();

                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  success
                                      ? 'Pricing successfully copied to ${currentStore.name}!'
                                      : 'Failed to copy pricing. Please ensure source branch has pricing set.',
                                  style: FoamText.bodyLg(
                                      color: AppColors.onPrimary),
                                ),
                                backgroundColor:
                                    success ? AppColors.primary : AppColors.error,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            );
                          },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
