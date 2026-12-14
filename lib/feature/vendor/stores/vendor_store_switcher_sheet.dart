import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/store_setup/vendor_store_details_screen.dart';
import 'package:foam_mobile/feature/vendor/widgets/vendor_ui_components.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:provider/provider.dart';

class VendorStoreSwitcherSheet extends StatelessWidget {
  const VendorStoreSwitcherSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => const VendorStoreSwitcherSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vendorProvider = Provider.of<VendorProvider>(context);
    final stores = vendorProvider.stores;
    final currentStore = vendorProvider.currentStore;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
          Text(
            'Switch store',
            style: FoamText.headlineMd(color: AppColors.onSurface),
          ),
          const SizedBox(height: 14),

          if (stores.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No stores added yet',
                  style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                ),
              ),
            )
          else
            ...stores.map((store) {
              final isSelected = store.id == currentStore.id;
              final newCount = vendorProvider.getNewOrdersCount(store.id);
              final activeCount = vendorProvider.getActiveOrdersCount(store.id);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primaryTint : AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.outlineVariant,
                    width: isSelected ? 1.5 : 1.0,
                  ),
                ),
                child: ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  onTap: () {
                    vendorProvider.switchStore(store.id);
                    Navigator.pop(context);
                  },
                  title: Text(
                    store.name,
                    style: FoamText.titleLg(color: AppColors.onSurface),
                  ),
                  subtitle: Text(
                    store.isLive
                        ? '$newCount new · $activeCount active'
                        : store.isPaused
                            ? '$activeCount active'
                            : 'Store in draft',
                    style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      VendorStatusPill(status: store.status),
                      if (isSelected) ...[
                        const SizedBox(width: 8),
                        Icon(Icons.check, color: AppColors.primary, size: 20),
                      ],
                    ],
                  ),
                ),
              );
            }),

          const SizedBox(height: 8),
          InkWell(
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const VendorStoreDetailsScreen(),
                ),
              );
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(
                  color: AppColors.outlineVariant,
                  style: BorderStyle.solid,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add, color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Add a store',
                    style: FoamText.titleLg(color: AppColors.primary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
