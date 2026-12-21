import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/models/vendor_models.dart';
import 'package:foam_mobile/feature/vendor/widgets/vendor_ui_components.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class VendorActiveOrderScreen extends StatelessWidget {
  final VendorOrder order;

  const VendorActiveOrderScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat('#,###');
    final provider = Provider.of<VendorProvider>(context);

    // Whether this store runs its own logistics (no Foam rider dispatch).
    final bool vendorHandlesDelivery =
        provider.currentStore.logisticsType == 'OWN_LOGISTICS';

    // Identify current status index
    // 0: Received at store, 1: Washing, 2: Ready, 3: Out for delivery, 4: Completed
    int currentStep = 1; // Default Washing
    if (order.status == 'ACCEPTED') currentStep = 0;
    if (order.status == 'RECEIVED_AT_STORE') currentStep = 0;
    // Rider dropped the laundry off at the store: received step is done,
    // washing is next so the vendor can mark the order ready.
    if (order.status == 'AT_STORE') currentStep = 1;
    if (order.status == 'WASHING') currentStep = 1;
    if (order.status == 'READY') currentStep = 2;
    if (order.status == 'RIDER_TO_STORE') currentStep = 3;
    if (order.status == 'OUT_FOR_DELIVERY') currentStep = 3;
    if (order.status == 'COMPLETED') currentStep = 4;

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
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: 24.0, vertical: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${order.customerName} · ${order.itemCount} items',
                                style: FoamText.headlineMd(),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                order.serviceType,
                                style: FoamText.bodyLg(
                                    color: AppColors.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '₦${currencyFormatter.format(order.vendorEarnings)}',
                            style: FoamText.titleLg(color: AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

              // Status Progression Stepper
              _buildStepItem(
                stepIndex: 0,
                currentStep: currentStep,
                title: 'Received at store',
                subtitle: order.receivedAt != null
                    ? 'Dropped off by rider · ${order.receivedAt}'
                    : 'Awaiting rider drop-off',
                isLast: false,
              ),
              _buildStepItem(
                stepIndex: 1,
                currentStep: currentStep,
                title: 'Washing',
                subtitle: order.washingStartedAt != null
                    ? 'Started ${order.washingStartedAt}'
                    : 'In washing queue',
                isLast: false,
              ),
              _buildStepItem(
                stepIndex: 2,
                currentStep: currentStep,
                title: 'Ready',
                subtitle: vendorHandlesDelivery
                    ? 'Hand off to your delivery team'
                    : 'Rider is notified to collect from store',
                isLast: false,
              ),
              _buildStepItem(
                stepIndex: 3,
                currentStep: currentStep,
                title: 'Out for delivery',
                subtitle: vendorHandlesDelivery
                    ? 'Your team delivers to the customer'
                    : 'Rider takes laundry to the customer',
                isLast: false,
              ),
              _buildStepItem(
                stepIndex: 4,
                currentStep: currentStep,
                title: 'Completed',
                subtitle: 'Earnings land in your vendor wallet',
                isLast: true,
              ),

                    const SizedBox(height: 8),
                    _buildHandoverCodesCard(order),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            // Pinned bottom info prompt & action button
            Container(
              padding: const EdgeInsets.fromLTRB(24.0, 12.0, 24.0, 16.0),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(color: AppColors.outlineVariant),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline,
                            color: AppColors.primary, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            vendorHandlesDelivery
                                ? 'Your store handles delivery. Marking ready lets you hand off to your own delivery team.'
                                : 'Marking ready notifies a Foam rider to collect from your store.',
                            style: FoamText.bodyMd(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (vendorHandlesDelivery && order.status == 'READY')
                    VendorButton(
                      text: 'Hand to my delivery team',
                      onPressed: () {
                        provider.updateOrderStatus(order.id, 'OUT_FOR_DELIVERY');
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'Marked out for delivery — your team handles delivery.'),
                          ),
                        );
                      },
                    )
                  else if (order.status == 'READY') // Foam delivery: awaiting rider pickup
                    const VendorButton(
                      text: 'Awaiting rider pickup',
                      onPressed: null,
                    )
                  else if (order.status == 'RIDER_TO_STORE') // Leg 2 rider en route to collect
                    const VendorButton(
                      text: 'Awaiting rider collection',
                      onPressed: null,
                    )
                  else if (currentStep == 3) // Delivering -> Complete
                    VendorButton(
                      text: 'Confirm delivery complete',
                      onPressed: () {
                        provider.updateOrderStatus(order.id, 'COMPLETED');
                        Navigator.pop(context);
                      },
                    )
                  else if (currentStep == 1) // Washing -> Mark as ready
                    VendorButton(
                      text: 'Mark as ready',
                      onPressed: () {
                        provider.updateOrderStatus(order.id, 'READY');
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              vendorHandlesDelivery
                                  ? 'Ready — hand off to your delivery team.'
                                  : 'Rider notified for pickup!',
                            ),
                          ),
                        );
                      },
                    )
                  else
                    VendorButton(
                      text: 'Start washing',
                      onPressed: () {
                        provider.updateOrderStatus(order.id, 'WASHING');
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepItem({
    required int stepIndex,
    required int currentStep,
    required String title,
    required String subtitle,
    required bool isLast,
  }) {
    final bool isCompleted = stepIndex < currentStep;
    final bool isActive = stepIndex == currentStep;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isCompleted
                    ? AppColors.primaryTint
                    : isActive
                        ? AppColors.surfaceContainerHigh
                        : AppColors.surfaceContainerLow,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isCompleted
                      ? AppColors.primary
                      : isActive
                          ? AppColors.primary
                          : AppColors.outlineVariant,
                  width: 2,
                ),
              ),
              child: Center(
                child: isCompleted
                    ? Icon(Icons.check, size: 16, color: AppColors.primary)
                    : isActive
                        ? Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          )
                        : null,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 40,
                color: isCompleted ? AppColors.primary : AppColors.outlineVariant,
              ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: FoamText.titleMd(
                  color: isActive || isCompleted
                      ? AppColors.onSurface
                      : AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: FoamText.bodyMd(),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ],
    );
  }

  /// Shows the active store handover code one at a time based on the order's
  /// stage. The rider must enter the matching code to prove each handover.
  Widget _buildHandoverCodesCard(VendorOrder order) {
    final hasDropoff =
        order.storeDropoffPin != null && order.storeDropoffPin!.isNotEmpty;
    final hasPickup =
        order.storePickupPin != null && order.storePickupPin!.isNotEmpty;

    final isDropoffStage =
        order.status == 'ACCEPTED' || order.status == 'RECEIVED_AT_STORE';
    final isPickupStage = order.status == 'AT_STORE' ||
        order.status == 'WASHING' ||
        order.status == 'READY' ||
        order.status == 'RIDER_TO_STORE';

    final showDropoff = isDropoffStage && hasDropoff;
    final showPickup = isPickupStage && hasPickup;

    if (!showDropoff && !showPickup) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_outline, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text('Handover code', style: FoamText.titleMd()),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            showDropoff
                ? 'Share this code with the rider dropping off laundry for wash.'
                : 'Share this code with the rider collecting clean laundry.',
            style: FoamText.bodyMd(),
          ),
          const SizedBox(height: 14),
          if (showDropoff)
            _buildCodeRow(
              label: 'Store drop-off code',
              hint: 'Give to the rider handing in laundry for wash',
              code: order.storeDropoffPin!,
            )
          else
            _buildCodeRow(
              label: 'Store pickup code',
              hint: 'Give to the rider collecting clean laundry',
              code: order.storePickupPin!,
            ),
        ],
      ),
    );
  }

  Widget _buildCodeRow({
    required String label,
    required String hint,
    required String code,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: FoamText.titleMd()),
              const SizedBox(height: 2),
              Text(hint, style: FoamText.bodyMd()),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            code,
            style: FoamText.titleLg(color: AppColors.primary)
                .copyWith(letterSpacing: 4),
          ),
        ),
      ],
    );
  }
}
