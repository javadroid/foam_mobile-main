// ignore_for_file: file_names

import 'package:flutter/material.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';

class CustomAPIButton extends StatefulWidget {
  final String text;
  final Function()? onPressed;
  final bool isLoading;
  final Color color;

  const CustomAPIButton({
    super.key,
    required this.text,
    required this.onPressed,
    required this.isLoading,
    required this.color,
  });

  @override
  State<CustomAPIButton> createState() => _CustomAPIButtonState();
}

class _CustomAPIButtonState extends State<CustomAPIButton> {
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: widget.onPressed,
      borderRadius: FoamRadius.allMd,
      child: Container(
        width: MediaQuery.sizeOf(context).width,
        padding: const EdgeInsets.symmetric(
          vertical: 18.0,
        ),
        decoration: BoxDecoration(
          borderRadius: FoamRadius.allMd,
          color: widget.color,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              children: [
                Text(
                  widget.text,
                  style: FoamText.titleLg(color: AppColors.onPrimary),
                ),
                if (widget.isLoading)
                  Positioned(
                    top: 56 / 10,
                    child: LoadingAnimationWidget.fourRotatingDots(
                      color: AppColors.primary,
                      // rightDotColor: Constant.generalColor,
                      size: 20,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
