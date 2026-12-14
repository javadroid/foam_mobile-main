import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/store_setup/vendor_pricing_items_screen.dart';
import 'package:foam_mobile/feature/vendor/widgets/vendor_ui_components.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:provider/provider.dart';

class VendorPricingFoldScreen extends StatelessWidget {
  final String serviceType;

  const VendorPricingFoldScreen({super.key, required this.serviceType});

  @override
  Widget build(BuildContext context) {
    final vendorProvider = Provider.of<VendorProvider>(context);
    final store = vendorProvider.currentStore;
    final foldingCount =
        vendorProvider.getItemPrices(store.id, serviceType, 'Folding').length;
    final nonFoldingCount = vendorProvider
        .getItemPrices(store.id, serviceType, 'Non-folding')
        .length;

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
                serviceType,
                style: FoamText.labelLg(color: VendorColors.primary),
              ),
              const SizedBox(height: 4),
              Text(
                '${store.name} · $serviceType',
                style: FoamText.headlineMd(color: VendorColors.textMain),
              ),
              const SizedBox(height: 6),
              Text(
                'Folding or non-folding?',
                style: FoamText.titleLg(color: VendorColors.textMain),
              ),
              const SizedBox(height: 4),
              Text(
                'Customers choose one when they book. Price each service so customers can book with clarity.',
                style: FoamText.bodyLg(color: VendorColors.textMuted),
              ),
              const SizedBox(height: 28),

              // Option 1: Folding
              _buildFoldCard(
                title: 'Folding',
                subtitle:
                    'Items washed, dried, ironed, and folded in Foam packaging',
                status: foldingCount > 0
                    ? '✓ $foldingCount items priced'
                    : 'Not priced',
                isPriced: foldingCount > 0,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => VendorPricingItemsScreen(
                        serviceType: serviceType,
                        storeId: store.id,
                        foldType: 'Folding',
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // Option 2: Non-folding
              _buildFoldCard(
                title: 'Non-folding',
                subtitle:
                    'Items washed, dried, ironed, and returned on hangers',
                status: nonFoldingCount > 0
                    ? '✓ $nonFoldingCount items priced'
                    : 'Not priced',
                isPriced: nonFoldingCount > 0,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => VendorPricingItemsScreen(
                        serviceType: serviceType,
                        storeId: store.id,
                        foldType: 'Non-folding',
                      ),
                    ),
                  );
                },
              ),

              const Spacer(),

              VendorButton(
                text: 'Done with fold types',
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFoldCard({
    required String title,
    required String subtitle,
    required String status,
    required bool isPriced,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: VendorColors.lightBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isPriced
                ? VendorColors.primary.withValues(alpha: 0.3)
                : VendorColors.border,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: FoamText.titleLg(color: VendorColors.textMain),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: FoamText.labelLg(color: VendorColors.textMuted),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    status,
                    style: FoamText.labelLg(color: VendorColors.primary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: VendorColors.border),
              ),
              child: Text(
                'Edit',
                style: FoamText.labelLg(color: VendorColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
