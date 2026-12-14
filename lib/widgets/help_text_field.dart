import 'package:flutter/material.dart';
import 'package:foam_mobile/utils/values.dart';

class HelpTextField extends StatefulWidget {
  final String hinText;
  final bool isLink;
  final String? suffixText;
  final IconData? prefixIcon;

  const HelpTextField({
    super.key,
    required this.hinText,
    required this.isLink,
    this.suffixText,
    this.prefixIcon,
  });

  @override
  State<HelpTextField> createState() => _HelpTextFieldState();
}

class _HelpTextFieldState extends State<HelpTextField> {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 20.0,
      ),
      child: TextField(
        enabled: false,
        decoration: InputDecoration(
          border: OutlineInputBorder(
            borderSide: BorderSide.none,
            borderRadius: FoamRadius.all,
          ),
          fillColor: AppColors.surfaceContainerLow,
          filled: true,
          prefixIcon: widget.isLink
              ? null
              : Padding(
                  padding: const EdgeInsets.only(
                    left: 5.0,
                  ),
                  child: Icon(
                    widget.prefixIcon,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
          hintText: widget.hinText,
          hintStyle: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
          suffixIcon: widget.isLink
              ? Transform.rotate(
                  angle: 95.5,
                  child: IconButton(
                    onPressed: () {},
                    icon: const Icon(
                      Icons.file_upload_outlined,
                    ),
                    color: AppColors.onSurfaceVariant,
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.only(
                    top: 13.0,
                    right: 20.0,
                  ),
                  child: Text(
                    widget.suffixText!,
                    style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                  ),
                ),
        ),
      ),
    );
  }
}
