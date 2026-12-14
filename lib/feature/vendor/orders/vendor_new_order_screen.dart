import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/models/vendor_models.dart';
import 'package:foam_mobile/feature/vendor/widgets/vendor_ui_components.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class VendorNewOrderScreen extends StatelessWidget {
  final VendorOrder order;

  const VendorNewOrderScreen({super.key, required this.order});

  void _showDeclineSheet(BuildContext context) {
    String selectedReason = 'Capacity full';
    final reasons = [
      'Capacity full / at maximum load',
      'Store closing early today',
      'Machine maintenance / power issue',
      'Out of required detergents / packaging',
      'Item cannot be serviced',
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Decline order reason',
                    style: FoamText.titleLg(),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Foam will immediately reroute this order to the next closest vendor.',
                    style: FoamText.bodyMd(),
                  ),
                  const SizedBox(height: 16),
                  RadioGroup<String>(
                    groupValue: selectedReason,
                    onChanged: (val) {
                      if (val != null) setSheetState(() => selectedReason = val);
                    },
                    child: Column(
                      children: reasons.map((r) {
                        return RadioListTile<String>(
                          value: r,
                          activeColor: AppColors.primary,
                          title: Text(
                            r,
                            style: FoamText.titleMd(),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  VendorButton(
                    text: 'Confirm Decline',
                    color: AppColors.error,
                    onPressed: () {
                      final provider = Provider.of<VendorProvider>(context, listen: false);
                      provider.declineOrder(order.id, selectedReason);
                      Navigator.pop(ctx);
                      Navigator.pop(context);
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

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat('#,###');

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainerLowest,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          order.displayId,
          style: FoamText.titleLg(),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Accept countdown banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              color: AppColors.errorContainer,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.timer_outlined, color: AppColors.error, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Accept within ${order.formattedCountdown}',
                    style: FoamText.titleMd(color: AppColors.error),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.serviceType,
                      style: FoamText.headlineMd(),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 16,
                          color: AppColors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            order.customerName,
                            style: FoamText.labelLg(color: AppColors.onSurfaceVariant),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      order.pickupSlot,
                      style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 20),

                    // Items card
                    Text(
                      'Items',
                      style: FoamText.titleLg(),
                    ),
                    const SizedBox(height: 10),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.outlineVariant),
                      ),
                      child: Column(
                        children: order.items.map((it) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${it.name} × ${it.quantity}',
                                  style: FoamText.titleMd(),
                                ),
                                Text(
                                  '₦${currencyFormatter.format(it.totalPrice)}',
                                  style: FoamText.titleMd(),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Price Breakdown
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.outlineVariant),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Item subtotal',
                                style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                              ),
                              Text(
                                '₦${currencyFormatter.format(order.subtotal)}',
                                style: FoamText.titleMd(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Foam commission (15%)',
                                style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                              ),
                              Text(
                                '−₦${currencyFormatter.format(order.commission)}',
                                style: FoamText.titleMd(color: AppColors.error),
                              ),
                            ],
                          ),
                          Divider(height: 20, color: AppColors.outlineVariant),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'You earn',
                                style: FoamText.titleLg(),
                              ),
                              Text(
                                '₦${currencyFormatter.format(order.vendorEarnings)}',
                                style: FoamText.headlineMd(color: AppColors.primary),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Actions: Decline / Accept
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: VendorButton(
                      text: 'Decline',
                      isSecondary: true,
                      onPressed: () => _showDeclineSheet(context),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 2,
                    child: VendorButton(
                      text: 'Accept order',
                      onPressed: () {
                        final provider = Provider.of<VendorProvider>(context, listen: false);
                        provider.acceptOrder(order.id);
                        Navigator.pop(context);
                      },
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
}
