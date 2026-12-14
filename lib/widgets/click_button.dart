import 'package:flutter/material.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';

class ClickButton extends StatelessWidget {
  final String text;
  final Color color;
  final double fontSize;
  final Function()? onPressed;
  final Color textColor;
  final bool? isLoading;

  const ClickButton({
    super.key,
    this.isLoading,
    required this.text,
    required this.color,
    required this.fontSize,
    required this.onPressed,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: FoamRadius.allMd,
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 18.0,
          horizontal: 60.0,
        ),
        decoration: BoxDecoration(
          color: color,
          borderRadius: FoamRadius.allMd,
        ),
        child: (isLoading == false || isLoading == null)
            ? Text(
                text,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: FoamText.titleLg(color: textColor).copyWith(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w600,
                ),
              )
            : LoadingAnimationWidget.fourRotatingDots(
                color: AppColors.onPrimary,
                size: 30,
              ),
      ),
    );
  }
}
