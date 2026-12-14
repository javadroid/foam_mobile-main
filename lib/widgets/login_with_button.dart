import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:foam_mobile/utils/values.dart';

class LoginWithButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final bool isLoading;
  final bool shortLabel;

  const LoginWithButton({
    super.key,
    required this.text,
    this.onTap,
    this.isLoading = false,
    this.shortLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        borderRadius: FoamRadius.allLg,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: FoamRadius.allLg,
            border: Border.all(
              color: AppColors.outlineVariant,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.onSurface.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: isLoading
              ? Center(
                  child: SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SvgPicture.asset(
                      text == 'Google'
                          ? 'assets/images/google.svg'
                          : 'assets/images/apple.svg',
                      height: 22,
                      width: 22,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        shortLabel ? text : 'Continue with $text',
                        overflow: TextOverflow.ellipsis,
                        style: FoamText.titleMd(color: AppColors.onSurface),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
