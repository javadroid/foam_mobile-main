import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:foam_mobile/utils/values.dart';

class BillingWidget extends StatelessWidget {
  const BillingWidget({
    super.key,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.services,
    required this.additionalBenefits,
    this.isComingSoon = false,
    this.isPopular = false,
    this.isCurrentPlan = false,
    this.onGetStarted,
  });

  final String title;
  final String subtitle;
  final String price;
  final List<String> services;
  final List<String> additionalBenefits;
  final bool isComingSoon;
  final bool isPopular;
  final bool isCurrentPlan;
  final VoidCallback? onGetStarted;

  @override
  Widget build(BuildContext context) {
    // Format price if numeric
    final cleanPrice = price.replaceAll(',', '').replaceAll('₦', '').trim();
    final numPrice = double.tryParse(cleanPrice);
    final formattedPrice = numPrice != null
        ? NumberFormat('#,###').format(numPrice)
        : price;

    final showBanner = isPopular || isCurrentPlan || isComingSoon;
    final highlighted = isPopular || isCurrentPlan;
    final allFeatures = [...services, ...additionalBenefits];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
        border: highlighted
            ? Border.all(color: AppColors.primary, width: 2)
            : null,
      ),
      child: ClipRRect(
        borderRadius: FoamRadius.allXl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Badge Banner
            if (showBanner)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                color: AppColors.primaryTint,
                child: Row(
                  children: [
                    Icon(
                      isCurrentPlan
                          ? Icons.check_circle
                          : (isComingSoon
                              ? Icons.hourglass_empty
                              : Icons.star),
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isCurrentPlan
                          ? 'YOUR ACTIVE PLAN'
                          : (isComingSoon
                              ? 'COMING SOON'
                              : 'MOST POPULAR CHOICE'),
                      style: FoamText.labelSm(color: AppColors.primary)
                          .copyWith(letterSpacing: 0.5),
                    ),
                  ],
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(title, style: FoamText.titleLg()),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: FoamText.bodyMd(
                          color: AppColors.onSurfaceVariant),
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Price
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.only(bottom: 12),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: AppColors.surfaceContainerLow,
                        ),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '₦$formattedPrice',
                          style: FoamText.headlineLg(),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '/ month',
                          style: FoamText.bodyMd(
                              color: AppColors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Services Included
                  Text("What's Included", style: FoamText.labelMd()),
                  const SizedBox(height: 8),
                  ...allFeatures.map(
                    (service) => Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        children: [
                          Container(
                            width: 20,
                            height: 20,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryTint,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              size: 14,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              service,
                              style: FoamText.bodyMd(
                                  color: AppColors.onSurface),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // CTA Button
                  Material(
                    color: Colors.transparent,
                    borderRadius: FoamRadius.allMd,
                    child: Ink(
                      decoration: BoxDecoration(
                        borderRadius: FoamRadius.allMd,
                        color: highlighted ? null : AppColors.primaryTint,
                        gradient: highlighted
                            ? const LinearGradient(
                                colors: AppColors.primaryGradient)
                            : null,
                      ),
                      child: InkWell(
                        borderRadius: FoamRadius.allMd,
                        onTap: isComingSoon || isCurrentPlan
                            ? null
                            : onGetStarted,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                isCurrentPlan
                                    ? 'Current Active Plan'
                                    : (isComingSoon
                                        ? 'Coming Soon'
                                        : 'Subscribe Now'),
                                style: FoamText.labelLg(
                                  color: highlighted
                                      ? AppColors.onPrimary
                                      : AppColors.primary,
                                ),
                              ),
                              if (!isCurrentPlan) ...[
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.arrow_forward,
                                  size: 18,
                                  color: highlighted
                                      ? AppColors.onPrimary
                                      : AppColors.primary,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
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
