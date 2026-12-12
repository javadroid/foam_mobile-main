import 'package:flutter/material.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';

class DiscountSlider extends StatefulWidget {
  const DiscountSlider({
    super.key,
    required this.onPressed,
    required this.isLoading,
    required this.title,
    required this.promoPrefix,
    required this.promoValue,
    required this.description,
  });

  final Function()? onPressed;
  final bool isLoading;
  final String title;
  final String promoPrefix;
  final String promoValue;
  final String description;

  @override
  State<DiscountSlider> createState() => _DiscountSliderState();
}

class _DiscountSliderState extends State<DiscountSlider> {
  @override
  Widget build(BuildContext context) {
    final String badge = widget.promoValue.isEmpty
        ? widget.promoPrefix.toUpperCase()
        : '${widget.promoPrefix.toUpperCase()} · ${widget.promoValue.toUpperCase()}';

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
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  badge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FoamText.labelSm(color: AppColors.primary)
                      .copyWith(letterSpacing: 0.4),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: FoamText.titleLg(color: AppColors.onPrimaryTint),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Material(
            color: Colors.transparent,
            borderRadius: FoamRadius.allMd,
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: FoamRadius.allMd,
                gradient: const LinearGradient(colors: AppColors.primaryGradient),
              ),
              child: InkWell(
                onTap: widget.onPressed,
                borderRadius: FoamRadius.allMd,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Claim',
                        style: FoamText.labelMd(color: AppColors.onPrimary),
                      ),
                      if (widget.isLoading) ...[
                        const SizedBox(width: 6),
                        LoadingAnimationWidget.fourRotatingDots(
                          color: AppColors.onPrimary,
                          size: 14,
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
    );
  }
}
