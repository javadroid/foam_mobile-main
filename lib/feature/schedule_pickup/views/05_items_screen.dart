import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/schedule_pickup/controller/schedule_pickup_provider.dart';
import 'package:foam_mobile/feature/schedule_pickup/models/customer_schedule_models.dart';
import 'package:foam_mobile/feature/schedule_pickup/views/06_checkout_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/app_skeleton_loader.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class ScheduleItemsScreen extends StatefulWidget {
  static const String id = '/schedule_pickup/items';

  const ScheduleItemsScreen({super.key});

  @override
  State<ScheduleItemsScreen> createState() => _ScheduleItemsScreenState();
}

class _ScheduleItemsScreenState extends State<ScheduleItemsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider =
          Provider.of<SchedulePickupProvider>(context, listen: false);
      final storeId = provider.currentStore.id;
      final hasLoadedBefore = provider.hasCatalogLoaded(storeId);
      provider.loadStoreCatalog(
        storeId: storeId,
        silent: hasLoadedBefore,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SchedulePickupProvider>(context);
    final currencyFormatter = NumberFormat('#,###');
    final items = provider.items;
    final store = provider.currentStore;
    final isInitialLoading = provider.isItemsLoading && items.isEmpty;
    final storeName = store.name;
    final totalCount = provider.totalBasketCount;
    final subtotal = provider.itemSubtotal;
    final turnaroundOptions = store.effectiveTurnaroundOptions;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0.5,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new,
              color: AppColors.onSurface, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                provider.selectedService == 'Dry cleaning'
                    ? 'Dry cleaning'
                    : 'Laundry',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FoamText.titleLg(color: AppColors.onSurface),
              ),
              Text(
                'Prices from $storeName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Turnaround Option Chips
              if (turnaroundOptions.isNotEmpty)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: turnaroundOptions.map((opt) {
                      final isSelected =
                          provider.selectedTurnaroundDays == opt.days;
                      final multiplierPercent =
                          ((opt.priceMultiplier - 1.0) * 100).round();
                      final markupText = multiplierPercent > 0
                          ? ' (+$multiplierPercent%)'
                          : '';
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          label: Text(
                            '${opt.days}d ${opt.name}$markupText',
                            style: isSelected
                                ? FoamText.labelLg(color: AppColors.onPrimary)
                                : FoamText.bodyMd(color: AppColors.onSurface),
                          ),
                          selected: isSelected,
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.surfaceContainerLow,
                          checkmarkColor: AppColors.onPrimary,
                          onSelected: (val) => provider.selectTurnaroundDays(
                            val ? opt.days : provider.currentStore.turnaroundDays,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

              const SizedBox(height: 10),

              // Service category tabs (Laundry vs Dry cleaning)
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      key: const Key('service_tab_laundry'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => provider.selectService('Laundry'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: provider.selectedService == 'Laundry'
                              ? AppColors.primary
                              : AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            'Laundry',
                            style: provider.selectedService == 'Laundry'
                                ? FoamText.labelLg(color: AppColors.onPrimary)
                                : FoamText.bodyMd(
                                    color: AppColors.onSurfaceVariant),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      key: const Key('service_tab_dry_cleaning'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => provider.selectService('Dry cleaning'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: provider.selectedService == 'Dry cleaning'
                              ? AppColors.primary
                              : AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            'Dry cleaning',
                            style: provider.selectedService == 'Dry cleaning'
                                ? FoamText.labelLg(color: AppColors.onPrimary)
                                : FoamText.bodyMd(
                                    color: AppColors.onSurfaceVariant),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              Expanded(
                child: isInitialLoading
                    ? ListView.separated(
                        itemCount: 6,
                        separatorBuilder: (_, __) => Divider(
                            height: 1, color: AppColors.outlineVariant),
                        itemBuilder: (_, __) => AppSkeletonLoader.itemRow(),
                      )
                    : provider.filteredItems.isEmpty
                        ? Center(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 40.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    provider.selectedService == 'Dry cleaning'
                                        ? Icons.dry_cleaning_outlined
                                        : Icons.local_laundry_service_outlined,
                                    size: 48,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No ${provider.selectedService.toLowerCase()} items available',
                                    style: FoamText.titleLg(
                                        color: AppColors.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: provider.filteredItems.length,
                            separatorBuilder: (_, __) => Divider(
                                height: 1, color: AppColors.outlineVariant),
                            itemBuilder: (context, index) {
                              final item = provider.filteredItems[index];
                              return _buildItemRow(context, item, provider,
                                  store, currencyFormatter);
                            },
                          ),
              ),

              // Bottom sticky View Basket bar matching Figma Screen 05
              if (totalCount > 0)
                Container(
                  width: double.infinity,
                  height: 53,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: AppColors.primaryGradient,
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    onPressed: () {
                      Navigator.pushNamed(context, ScheduleCheckoutScreen.id);
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'View basket · $totalCount',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FoamText.labelLg(
                                color: AppColors.onPrimary)
                                .copyWith(letterSpacing: 0.6),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '₦${currencyFormatter.format(subtotal)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style:
                                FoamText.titleMd(color: AppColors.onPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItemRow(
    BuildContext context,
    ScheduleItem item,
    SchedulePickupProvider provider,
    NearbyStore store,
    NumberFormat formatter,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              provider.isDryCleaningItem(item)
                  ? Icons.dry_cleaning_outlined
                  : Icons.checkroom_outlined,
              color: AppColors.primary,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FoamText.labelLg(color: AppColors.onSurface),
                ),
                const SizedBox(height: 3),
                Text(
                  '₦${formatter.format(provider.getItemPrice(item))}',
                  style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                ),
                const SizedBox(height: 4),
                if (item.storeIncludesFolding)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle,
                            size: 11, color: AppColors.primary),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            'Skip folding',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                FoamText.labelMd(color: AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  InkWell(
                    onTap: () => provider.toggleItemFolding(item.id),
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: item.userWantsFolding
                            ? AppColors.primary.withValues(alpha: 0.12)
                            : AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: item.userWantsFolding
                              ? AppColors.primary
                              : AppColors.outlineVariant,
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            item.userWantsFolding
                                ? Icons.check_box
                                : Icons.check_box_outline_blank,
                            size: 13,
                            color: item.userWantsFolding
                                ? AppColors.primary
                                : AppColors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              item.userWantsFolding
                                  ? 'Folding (+₦${store.foldingPrice.round()})'
                                  : '+ Skip folding (+₦${store.foldingPrice.round()})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FoamText.labelMd(
                                color: item.userWantsFolding
                                    ? AppColors.primary
                                    : AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Row(
            children: [
              // Minus button
              InkWell(
                onTap: item.quantity > 0
                    ? () => provider.decrementItem(item.id)
                    : null,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: item.quantity > 0
                          ? AppColors.onSurfaceVariant
                          : AppColors.outlineVariant,
                      width: 0.8,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '−',
                      style: FoamText.headlineMd(
                        color: item.quantity > 0
                            ? AppColors.onSurface
                            : AppColors.outlineVariant,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 36,
                child: Center(
                  child: Text(
                    '${item.quantity}',
                    style: FoamText.titleLg(color: AppColors.onSurface),
                  ),
                ),
              ),
              // Plus button
              InkWell(
                onTap: () => provider.incrementItem(item.id),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      '+',
                      style: FoamText.headlineMd(
                          color: AppColors.onPrimary),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
