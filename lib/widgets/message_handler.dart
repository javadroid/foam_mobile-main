import 'package:flutter/material.dart';
import 'package:foam_mobile/utils/values.dart';

class MyMessageHandler {
  static void showSnackBar(
      GlobalKey<ScaffoldMessengerState> scaffoldKey, String message) {
    scaffoldKey.currentState!.hideCurrentSnackBar();
    scaffoldKey.currentState!.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        backgroundColor: AppColors.inverseSurface,
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: FoamText.bodyLg(color: AppColors.inverseOnSurface),
        ),
      ),
    );
  }
}
