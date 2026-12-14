import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/views/services_screen.dart';
import 'package:foam_mobile/core/Screens/profile/customer_address_screen.dart';
import 'package:foam_mobile/feature/schedule_pickup/models/customer_schedule_models.dart';
import 'package:foam_mobile/utils/values.dart';

class StoreOutOfRangeDialog extends StatelessWidget {
  final String title;
  final String message;
  final String? distanceBadgeText;
  final String primaryButtonText;
  final VoidCallback onPrimaryPressed;
  final String secondaryButtonText;
  final VoidCallback onSecondaryPressed;

  const StoreOutOfRangeDialog({
    super.key,
    required this.title,
    required this.message,
    this.distanceBadgeText,
    this.primaryButtonText = 'Explore All Services',
    required this.onPrimaryPressed,
    this.secondaryButtonText = 'Close',
    required this.onSecondaryPressed,
  });

  /// Show modal when no stores are found within maxRadiusKm
  static Future<void> showNoStoresNearby(
    BuildContext context, {
    required double maxRadiusKm,
    required String address,
    VoidCallback? onChangeAddress,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StoreOutOfRangeDialog(
        title: 'No Stores Within ${maxRadiusKm.toInt()} km',
        distanceBadgeText: '> ${maxRadiusKm.toInt()} km away',
        message:
            'We couldn\'t find any partner laundry stores within ${maxRadiusKm.toInt()} km of your location ($address). You can explore all our services or change your pickup address.',
        primaryButtonText: 'Explore All Services',
        onPrimaryPressed: () {
          Navigator.pop(ctx);
          Navigator.pushNamed(context, ServicesScreen.id);
        },
        secondaryButtonText: 'Change Address',
        onSecondaryPressed: () {
          Navigator.pop(ctx);
          if (onChangeAddress != null) {
            onChangeAddress();
          } else {
            Navigator.pushNamed(context, CustomerAddressScreen.id);
          }
        },
      ),
    );
  }

  /// Show modal when a user selects a store that is farther than maxRadiusKm
  static Future<void> showStoreTooFar(
    BuildContext context, {
    required NearbyStore store,
    required double maxRadiusKm,
    VoidCallback? onPickAnother,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StoreOutOfRangeDialog(
        title: 'Store is Too Far',
        distanceBadgeText: '${store.distanceKm.toStringAsFixed(1)} km away',
        message:
            '${store.name} is ${store.distanceKm.toStringAsFixed(1)} km away, which is very far and outside our ${maxRadiusKm.toInt()} km pickup zone. You can explore all our services or choose a closer store.',
        primaryButtonText: 'Explore All Services',
        onPrimaryPressed: () {
          Navigator.pop(ctx);
          Navigator.pushNamed(context, ServicesScreen.id);
        },
        secondaryButtonText: 'Choose Another Store',
        onSecondaryPressed: () {
          Navigator.pop(ctx);
          onPickAnother?.call();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(FoamRadius.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Drag handle pill
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 28),

            // Warning Icon
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.06),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.12),
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.location_off_rounded,
                  color: AppColors.error,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Distance badge if present
            if (distanceBadgeText != null && distanceBadgeText!.isNotEmpty) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.tertiaryContainer.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                      color: AppColors.tertiary.withValues(alpha: 0.35)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.near_me_disabled_outlined,
                      size: 16,
                      color: AppColors.tertiary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      distanceBadgeText!,
                      style: FoamText.labelMd(
                        color: AppColors.tertiary,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Title
            Text(
              title,
              textAlign: TextAlign.center,
              style: FoamText.headlineMd(color: AppColors.onSurface)
                  .copyWith(fontSize: 22, letterSpacing: -0.3),
            ),
            const SizedBox(height: 10),

            // Description message
            Text(
              message,
              textAlign: TextAlign.center,
              style: FoamText.bodyMd(
                color: AppColors.onSurfaceVariant,
              ).copyWith(height: 1.5),
            ),
            const SizedBox(height: 28),

            // Primary Button: Explore All Services
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: FoamRadius.allLg,
                  ),
                ),
                onPressed: onPrimaryPressed,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.cleaning_services_rounded,
                      color: AppColors.onPrimary,
                      size: 19,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      primaryButtonText,
                      style: FoamText.labelLg(color: AppColors.onPrimary),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.onPrimary,
                      size: 17,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Secondary Button: Change Address or Pick Another
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surfaceContainerLowest,
                  shape: RoundedRectangleBorder(
                    borderRadius: FoamRadius.allLg,
                    side: BorderSide(color: AppColors.outlineVariant),
                  ),
                ),
                onPressed: onSecondaryPressed,
                child: Text(
                  secondaryButtonText,
                  style: FoamText.labelLg(color: AppColors.onSurface),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
