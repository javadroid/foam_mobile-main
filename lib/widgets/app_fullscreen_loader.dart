import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';

/// A full-screen, high-fidelity animated loader overlay.
/// Use during long async operations such as authentication, profile hydration,
/// account verification, or initial app bootstrap.
class AppFullScreenLoader {
  static bool _isOpen = false;

  /// Show the full-screen loader modal
  static void show(
    BuildContext context, {
    String message = 'Please wait...',
    String? subtitle,
  }) {
    if (_isOpen) return;
    _isOpen = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: AppColors.onSurface.withValues(alpha: 0.65),
      builder: (BuildContext dialogContext) {
        return PopScope(
          canPop: false,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
            child: Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 36),
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
                decoration: BoxDecoration(
                  color: AppColors.inverseSurface,
                  borderRadius: FoamRadius.allXl,
                  border: Border.all(
                    color: AppColors.inverseOnSurface.withValues(alpha: 0.12),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.onSurface.withValues(alpha: 0.4),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                    BoxShadow(
                      color: AppColors.inversePrimary.withValues(alpha: 0.15),
                      blurRadius: 40,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Animated spinner around brand logo
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.inversePrimary
                                  .withValues(alpha: 0.1),
                            ),
                          ),
                          LoadingAnimationWidget.threeArchedCircle(
                            color: AppColors.inversePrimary,
                            size: 64,
                          ),
                          Image.asset(
                            'assets/images/logo.png',
                            width: 28,
                            height: 28,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.local_laundry_service_rounded,
                              color: AppColors.inversePrimary,
                              size: 24,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Primary message
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: FoamText.titleLg(
                          color: AppColors.inverseOnSurface,
                        ),
                      ),

                      if (subtitle != null && subtitle.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: FoamText.bodyMd(
                            color: AppColors.inverseOnSurface
                                .withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Hide the loader modal safely
  static void hide(BuildContext context) {
    if (_isOpen) {
      _isOpen = false;
      if (Navigator.of(context, rootNavigator: true).canPop()) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }

  /// Whether the loader modal is currently visible
  static bool get isOpen => _isOpen;
}
