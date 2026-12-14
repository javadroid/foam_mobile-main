import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:foam_mobile/utils/values.dart';

/// Enforces a predictable system-back behavior for role shells.
///
/// Pressing back never closes the app by accident. The order of handling is:
/// 1. [onBackToHome] (e.g. switch a bottom-nav shell back to its first tab),
/// 2. pop the current route when there is a previous screen,
/// 3. show an explicit confirmation before the app is allowed to exit.
class FoamBackScope extends StatelessWidget {
  final Widget child;

  /// Invoked first. Return `true` when the event was handled (for example the
  /// shell switched to its home tab).
  final bool Function()? onBackToHome;

  const FoamBackScope({super.key, required this.child, this.onBackToHome});

  Future<void> _handleBack(BuildContext context) async {
    if (onBackToHome?.call() == true) return;

    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }

    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allXl),
        title: Text('Leave Foam?', style: FoamText.titleLg()),
        content: Text(
          'You are already at the start of the app. Do you want to close it?',
          style: FoamText.bodyMd(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Stay',
              style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Exit',
              style: FoamText.labelMd(color: AppColors.onPrimary),
            ),
          ),
        ],
      ),
    );

    if (shouldExit == true) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBack(context);
      },
      child: child,
    );
  }
}
