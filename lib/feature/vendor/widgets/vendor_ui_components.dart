import 'package:flutter/material.dart';
import 'package:foam_mobile/utils/values.dart';

class VendorColors {
  static Color get primary => AppColors.primary;
  static Color get darkBg => AppColors.inverseSurface;
  static Color get lightBg => AppColors.surfaceContainerLowest;
  static Color get cardBg => AppColors.surfaceContainerLowest;
  static Color get textMain => AppColors.onSurface;
  static Color get textMuted => AppColors.onSurfaceVariant;
  static Color get border => AppColors.outlineVariant;

  // Status colors
  static Color get liveBg => AppColors.primaryTint;
  static Color get liveText => AppColors.primary;

  static Color get pausedBg =>
      AppColors.isDark ? AppColors.tertiaryContainer : const Color(0xFFFFFBEB);
  static Color get pausedText => AppColors.tertiary;

  static Color get draftBg => AppColors.surfaceContainerHigh;
  static Color get draftText => AppColors.onSurfaceVariant;

  static Color get urgentBg => AppColors.errorContainer;
  static Color get urgentText => AppColors.error;
}

class VendorButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isSecondary;
  final Color? color;
  final Color? textColor;

  const VendorButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.isSecondary = false,
    this.color,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = color ??
        (isSecondary
            ? AppColors.surfaceContainerLowest
            : AppColors.primary);
    final fgColor = textColor ??
        (isSecondary
            ? AppColors.onSurface
            : AppColors.onPrimary);

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: bgColor,
          foregroundColor: fgColor,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: isSecondary
                ? BorderSide(color: AppColors.outlineVariant, width: 1.5)
                : BorderSide.none,
          ),
        ),
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.onPrimary,
                ),
              )
            : Text(
                text,
                style: FoamText.titleLg(color: fgColor),
              ),
      ),
    );
  }
}

class VendorStatusPill extends StatelessWidget {
  final String status;

  const VendorStatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg = AppColors.surfaceContainerHigh;
    Color fg = AppColors.onSurfaceVariant;
    String label = status.toUpperCase();

    if (label == 'LIVE') {
      bg = AppColors.primaryTint;
      fg = AppColors.primary;
    } else if (label == 'PAUSED') {
      bg = AppColors.tertiaryContainer;
      fg = AppColors.onTertiaryContainer;
    } else if (label == 'DRAFT') {
      bg = AppColors.surfaceContainerHigh;
      fg = AppColors.onSurfaceVariant;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: fg,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label[0] + label.substring(1).toLowerCase(),
            style: FoamText.labelLg(color: fg),
          ),
        ],
      ),
    );
  }
}

class VendorCountdownBadge extends StatelessWidget {
  final String countdownText;

  const VendorCountdownBadge({super.key, required this.countdownText});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.timer_outlined,
            size: 14,
            color: AppColors.error,
          ),
          const SizedBox(width: 4),
          Text(
            '$countdownText to accept',
            style: FoamText.labelLg(color: AppColors.error),
          ),
        ],
      ),
    );
  }
}
