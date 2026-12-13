import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/basket/view/pickup_address_screen.dart';
import 'package:foam_mobile/feature/schedule_pickup/controller/schedule_pickup_provider.dart';
import 'package:foam_mobile/feature/schedule_pickup/models/customer_schedule_models.dart';
import 'package:foam_mobile/feature/schedule_pickup/views/03_nearby_stores_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class ScheduleCheckoutScreen extends StatefulWidget {
  static const String id = '/schedule_pickup/checkout';

  const ScheduleCheckoutScreen({super.key});

  @override
  State<ScheduleCheckoutScreen> createState() => _ScheduleCheckoutScreenState();
}

class _ScheduleCheckoutScreenState extends State<ScheduleCheckoutScreen> {
  void _showPickupSlotPicker(
      BuildContext context, SchedulePickupProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(FoamRadius.sheet),
        ),
      ),
      builder: (ctx) {
        final slots = [
          'Today, 3:00 – 4:00 PM',
          'Today, 5:00 – 6:00 PM',
          'Tomorrow, 9:00 – 10:00 AM',
          'Tomorrow, 2:00 – 3:00 PM',
        ];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select Pickup Slot',
                  style: FoamText.titleLg(color: AppColors.onSurface),
                ),
                const SizedBox(height: 12),
                ...slots.map(
                  (s) => ListTile(
                    title: Text(
                      s,
                      style: FoamText.bodyLg(color: AppColors.onSurface),
                    ),
                    trailing: provider.pickupSlot == s
                        ? const Icon(Icons.check_circle,
                            color: AppColors.primary)
                        : null,
                    onTap: () {
                      provider.setPickupSlot(s);
                      Navigator.pop(ctx);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SchedulePickupProvider>(context);
    final currencyFormatter = NumberFormat('#,###');
    final store = provider.currentStore;
    final tier = provider.currentTier;
    final items = provider.items.where((i) => i.quantity > 0).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 24),
              _buildStoreCard(context, provider, store, tier),
              const SizedBox(height: 24),
              for (var i = 0; i < items.length; i++) ...[
                _buildItemRow(provider, store, items[i], currencyFormatter),
                if (i != items.length - 1) const SizedBox(height: 16),
              ],
              const SizedBox(height: 24),
              _buildSummaryCard(provider, store, currencyFormatter),
              const SizedBox(height: 24),
              _buildPayButton(context, provider, currencyFormatter),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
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
            'Basket',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FoamText.headlineMd(color: AppColors.onSurface),
          ),
        ),
      ],
    );
  }

  Widget _buildStoreCard(
    BuildContext context,
    SchedulePickupProvider provider,
    NearbyStore store,
    ScheduleTier tier,
  ) {
    final turnaround = provider.selectedTurnaroundOption;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: FoamRadius.allXl,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Matched store · ${tier.title}',
                  style: FoamText.labelSm(color: AppColors.onPrimaryTint),
                ),
                const SizedBox(height: 4),
                Text(
                  '${store.name} · ${store.area}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FoamText.titleMd(color: AppColors.onSurface),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${store.rating.toStringAsFixed(1)} · ${store.turnaroundText}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FoamText.labelMd(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                if (turnaround != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.secondaryContainer,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        '${turnaround.name} · ${provider.selectedTurnaroundDays}d',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FoamText.labelSm(
                          color: AppColors.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 16),
          InkWell(
            borderRadius: FoamRadius.allSm,
            onTap: () {
              Navigator.pushNamed(context, NearbyStoresScreen.id);
            },
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Text(
                'Change',
                style: FoamText.labelLg(color: AppColors.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemRow(
    SchedulePickupProvider provider,
    NearbyStore store,
    ScheduleItem item,
    NumberFormat formatter,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${item.quantity} × ${item.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FoamText.titleMd(color: AppColors.onSurface),
              ),
              if (item.storeIncludesFolding || store.hasFoldingFee) ...[
                const SizedBox(height: 6),
                if (item.storeIncludesFolding)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          size: 13,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Skip folding (Free)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FoamText.labelSm(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  InkWell(
                    onTap: () => provider.toggleItemFolding(item.id),
                    borderRadius: BorderRadius.circular(100),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: item.userWantsFolding
                            ? AppColors.primaryTint
                            : AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(100),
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
                                  : '+ Add folding (+₦${store.foldingPrice.round()})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FoamText.labelSm(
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
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '₦${formatter.format(provider.getItemPrice(item) * item.quantity)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: FoamText.titleMd(color: AppColors.onSurface),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    SchedulePickupProvider provider,
    NearbyStore store,
    NumberFormat formatter,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        children: [
          _buildCalcRow(
            'Item subtotal',
            '₦${formatter.format(provider.itemSubtotal)}',
          ),
          const SizedBox(height: 12),
          if (provider.selectedTurnaroundOption != null) ...[
            _buildCalcRow(
              'Turnaround speed',
              '${provider.selectedTurnaroundOption!.name} (${provider.selectedTurnaroundDays}d${provider.selectedTurnaroundOption!.surchargePercent > 0 ? " +${provider.selectedTurnaroundOption!.surchargePercent}%" : ""})',
            ),
            const SizedBox(height: 12),
          ],
          if (provider.items.any((i) =>
              i.quantity > 0 &&
              (i.storeIncludesFolding ||
                  (i.userWantsFolding && store.hasFoldingFee)))) ...[
            _buildCalcRow(
              'Store folding care',
              store.hasFoldingFee && provider.storeFoldingTotal > 0
                  ? '₦${formatter.format(provider.storeFoldingTotal)} (₦${store.foldingPrice.round()}/item)'
                  : 'Included (Free)',
            ),
            const SizedBox(height: 12),
          ],
          _buildCalcRow(
            'Delivery fee',
            '₦${formatter.format(provider.deliveryFee)}',
          ),
          const SizedBox(height: 12),
          _buildCalcRow(
            'Service fee',
            '₦${formatter.format(provider.serviceFee)}',
          ),
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.only(top: 12),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.outlineVariant),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Total',
                    style: FoamText.titleLg(color: AppColors.onSurface),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '₦${formatter.format(provider.grandTotal)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: FoamText.titleLg(color: AppColors.onSurface),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPayButton(
    BuildContext context,
    SchedulePickupProvider provider,
    NumberFormat formatter,
  ) {
    return SizedBox(
      width: double.infinity,
      child: Material(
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
            onTap: provider.isLoading
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PickupAddressScreen(
                          totalAmount: provider.grandTotal,
                          isSchedulePickup: true,
                        ),
                      ),
                    );
                  },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 16,
              ),
              child: Center(
                child: Text(
                  'Pay ₦${formatter.format(provider.grandTotal)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FoamText.labelLg(color: AppColors.onPrimary),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCalcRow(String label, String amount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: FoamText.bodyMd(color: AppColors.onSurface),
          ),
        ),
      ],
    );
  }
}
