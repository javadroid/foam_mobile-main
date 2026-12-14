import 'package:flutter/material.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';

class GradientButton extends StatefulWidget {
  final String text;
  final Function()? onPressed;
  final bool isLoading;
  final double? width;
  final double? fontSize;
  final EdgeInsetsGeometry? padding;

  const GradientButton({
    super.key,
    required this.text,
    required this.onPressed,
    required this.isLoading,
    this.width,
    this.fontSize,
    this.padding,
  });

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton> {
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: widget.isLoading ? null : widget.onPressed,
      borderRadius: FoamRadius.allMd,
      child: Container(
        width: widget.width ?? double.infinity,
        padding: widget.padding ??
            const EdgeInsets.symmetric(
              vertical: 16.0,
              horizontal: 16.0,
            ),
        decoration: BoxDecoration(
          borderRadius: FoamRadius.allMd,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.primaryGradient,
          ),
        ),
        child: Center(
          child: widget.isLoading
              ? LoadingAnimationWidget.fourRotatingDots(
                  color: AppColors.onPrimary,
                  size: 28,
                )
              : Text(
                  widget.text,
                  textAlign: TextAlign.center,
                  style: FoamText.titleLg(color: AppColors.onPrimary).copyWith(
                    fontSize: widget.fontSize ?? FoamText.titleLg().fontSize,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }
}
