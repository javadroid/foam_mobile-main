import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/schedule_pickup/controller/schedule_pickup_provider.dart';
import 'package:foam_mobile/feature/schedule_pickup/views/10_delivery_leg_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:provider/provider.dart';

class CustomerAtStoreScreen extends StatelessWidget {
  static const String id = '/schedule_pickup/at_store';

  const CustomerAtStoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SchedulePickupProvider>(context);
    final tracking = provider.trackingData;
    final orderNumber = tracking?.orderNumber ?? '';
    final storeName = tracking?.storeName ?? 'Laundry Store';
    final readyEta = tracking?.readyEta ?? 'Processing at store';

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0.5,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: AppColors.onSurface, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Order #$orderNumber',
          style: FoamText.titleLg(color: AppColors.onSurface),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Dark Teal Store Banner matching Figma Screen 09
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      storeName,
                      style: FoamText.bodyMd(
                          color: AppColors.onPrimary.withValues(alpha: 0.8)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Your clothes are being washed',
                      style: FoamText.titleLg(color: AppColors.onPrimary),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      readyEta,
                      style: FoamText.bodyMd(
                          color: AppColors.onPrimary.withValues(alpha: 0.8)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Detailed Timeline Vertical Stepper matching Figma Screen 09
              _buildSectionHeader('PICKUP'),
              const SizedBox(height: 8),
              _buildTimelineStep(
                title: tracking?.pickupRider?.name != null
                    ? 'Picked up by ${tracking!.pickupRider!.name}'
                    : 'Picked up by rider',
                subtitle: '',
                isCompleted: true,
                showBottomLine: true,
              ),
              _buildTimelineStep(
                title: 'Dropped at $storeName',
                subtitle: '',
                isCompleted: true,
                showBottomLine: true,
              ),

              const SizedBox(height: 12),
              _buildSectionHeader('AT THE STORE'),
              const SizedBox(height: 8),
              _buildTimelineStep(
                title: 'Washing',
                subtitle: readyEta,
                isActive: true,
                showBottomLine: true,
              ),
              _buildTimelineStep(
                title: 'Ready',
                subtitle: null,
                isPending: true,
                showBottomLine: true,
              ),

              const SizedBox(height: 12),
              _buildSectionHeader('DELIVERY'),
              const SizedBox(height: 8),
              _buildTimelineStep(
                title: 'Out for delivery',
                subtitle: null,
                isPending: true,
                showBottomLine: true,
              ),
              _buildTimelineStep(
                title: 'Delivered',
                subtitle: null,
                isPending: true,
                showBottomLine: false,
              ),

              const SizedBox(height: 36),

              // Button to proceed to Delivery leg simulation
              Container(
                width: double.infinity,
                height: 53,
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
                  ),
                  onPressed: () {
                    Navigator.pushNamed(context, CustomerDeliveryLegScreen.id);
                  },
                  child: Text(
                    'Track Delivery Leg',
                    style: FoamText.labelLg(color: AppColors.onPrimary)
                        .copyWith(letterSpacing: 0.6),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 36.0, bottom: 4.0),
      child: Text(
        title,
        style: FoamText.labelMd(color: AppColors.onSurfaceVariant)
            .copyWith(letterSpacing: 0.8),
      ),
    );
  }

  Widget _buildTimelineStep({
    required String title,
    String? subtitle,
    bool isCompleted = false,
    bool isActive = false,
    bool isPending = false,
    required bool showBottomLine,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left timeline node & line
        Column(
          children: [
            if (isCompleted)
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '✓',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
              )
            else if (isActive)
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 5),
                ),
              )
            else
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppColors.outlineVariant, width: 2),
                ),
              ),
            if (showBottomLine)
              Container(
                width: 2,
                height: subtitle != null ? 36 : 28,
                color: isCompleted
                    ? AppColors.primary
                    : AppColors.outlineVariant,
              ),
          ],
        ),

        const SizedBox(width: 14),

        // Text Content
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 1.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: FoamText.labelLg(
                    color: isPending
                        ? AppColors.onSurfaceVariant
                        : AppColors.onSurface,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: FoamText.bodyMd(
                        color: AppColors.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
