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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${order.customerName} · ${order.itemCount} items',
                        style: FoamText.headlineMd(),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        order.serviceType,
                        style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
              const SizedBox(height: 12),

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
                subtitle: 'Rider is notified to collect from store',
                isLast: false,
              ),
              _buildStepItem(
                stepIndex: 3,
                currentStep: currentStep,
                title: 'Out for delivery',
                subtitle: 'Rider takes laundry to the customer',
                isLast: false,
              ),
              _buildStepItem(
                stepIndex: 4,
                currentStep: currentStep,
                title: 'Completed',
                subtitle: 'Earnings land in your vendor wallet',
                isLast: true,
              ),

              const Spacer(),

              // Helpful prompt
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: AppColors.primary, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Marking ready notifies a Foam rider to collect from your store.',
                        style: FoamText.bodyMd(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (currentStep == 1) // Washing -> Mark as ready
                VendorButton(
                  text: 'Mark as ready',
                  onPressed: () {
                    provider.updateOrderStatus(order.id, 'READY');
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Rider notified for pickup!')),
                    );
                  },
                )
              else if (currentStep == 2) // Ready -> Rider picked up
                VendorButton(
                  text: 'Dispatched with rider',
                  onPressed: () {
                    provider.updateOrderStatus(order.id, 'OUT_FOR_DELIVERY');
                  },
                )
              else if (currentStep == 3) // Delivering -> Complete
                VendorButton(
                  text: 'Confirm delivery complete',
                  onPressed: () {
                    provider.updateOrderStatus(order.id, 'COMPLETED');
                    Navigator.pop(context);
                  },
                )
              else
                VendorButton(
                  text: 'Start washing',
                  onPressed: () {
                    provider.updateOrderStatus(order.id, 'WASHING');
                  },
                ),
              const SizedBox(height: 16),
            ],
          ),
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
}
