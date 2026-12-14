import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/rider/controller/rider_provider.dart';
import 'package:foam_mobile/feature/rider/views/rider_registration_screen.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/onboarding/vendor_sign_up_screen.dart';
import 'package:foam_mobile/feature/service_provider/controller/service_provider_provider.dart';
import 'package:foam_mobile/feature/service_provider/views/sp_registration_screen.dart';

class PartnerSelectionModal extends StatelessWidget {
  final VoidCallback? onSelectVendor;
  final VoidCallback? onSelectRider;
  final VoidCallback? onSelectServiceProvider;

  const PartnerSelectionModal({
    super.key,
    this.onSelectVendor,
    this.onSelectRider,
    this.onSelectServiceProvider,
  });

  // ── Brand tokens ──
  static Color get _textPrimary => AppColors.onSurface;
  static Color get _textSecondary => AppColors.onSurfaceVariant;
  static Color get _cardSurface => AppColors.surfaceContainerLow;

  static Future<void> show(
    BuildContext context, {
    VoidCallback? onSelectVendor,
    VoidCallback? onSelectRider,
    VoidCallback? onSelectServiceProvider,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (ctx) => PartnerSelectionModal(
        onSelectVendor: onSelectVendor,
        onSelectRider: onSelectRider,
        onSelectServiceProvider: onSelectServiceProvider,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final titleColor = isDark ? theme.colorScheme.onSurface : _textPrimary;
    final bodyColor =
        isDark ? theme.colorScheme.onSurfaceVariant : _textSecondary;

    bool isLoggedIn = false;
    try {
      if (Hive.isBoxOpen('foam')) {
        final token = HiveClass.getToken();
        isLoggedIn = token.isNotEmpty;
      }
    } catch (_) {
      isLoggedIn = false;
    }

    bool isVendor = false;
    bool isRider = false;
    bool isRiderPending = false;
    bool isServiceProvider = false;
    bool isSPPending = false;

    if (isLoggedIn) {
      try {
        final auth = Provider.of<AuthProvider>(context, listen: false);
        final rider = Provider.of<RiderProvider>(context, listen: false);
        final sp = Provider.of<ServiceProviderProvider>(context, listen: false);
        isVendor = auth.isVendor;
        isRider = rider.isRegistered || auth.isRider;
        isRiderPending = rider.isPending || auth.isRiderPending;
        isServiceProvider = auth.isServiceProvider || (sp.profile != null);
        isSPPending = sp.profile?.isPending ?? false;
      } catch (_) {}
    }

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: isDark ? theme.colorScheme.surface : AppColors.surfaceContainerLowest,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(FoamRadius.sheet),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.onSurface.withValues(alpha: 0.05),
            offset: const Offset(0, 1),
            blurRadius: 1,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              Text(
                'Partner with Foam',
                style: FoamText.headlineMd(color: titleColor),
              ),
              const SizedBox(height: 4),
              Text(
                'Choose a program to get started.',
                style: FoamText.bodyLg(color: bodyColor),
              ),
              const SizedBox(height: 20),

              // ── Partner programs ──
              _PartnerCard(
                iconAsset: 'assets/images/partner_laundry.svg',
                title: 'Laundry Business Partner',
                description:
                    'List your laundry store on Foam, receive customer orders, and get paid directly to your bank.',
                isActive: isVendor,
                statusLabel: isVendor ? 'Active' : null,
                onTap: () {
                  Navigator.pop(context);
                  if (onSelectVendor != null) {
                    onSelectVendor!();
                  } else if (isLoggedIn) {
                    Provider.of<VendorProvider>(context, listen: false)
                        .checkAndNavigateToVendor(context);
                  } else {
                    Navigator.of(context, rootNavigator: true)
                        .pushNamed(VendorSignUpScreen.id);
                  }
                },
              ),
              const SizedBox(height: 12),
              _PartnerCard(
                iconAsset: 'assets/images/partner_rider.svg',
                title: 'Delivery Rider Partner',
                description:
                    'Deliver laundry between customers and stores. Flexible hours, instant earnings per trip.',
                isActive: isRider && !isRiderPending,
                statusLabel:
                    isRider ? (isRiderPending ? 'Pending' : 'Active') : null,
                onTap: () {
                  Navigator.pop(context);
                  if (onSelectRider != null) {
                    onSelectRider!();
                  } else if (isLoggedIn) {
                    Provider.of<RiderProvider>(context, listen: false)
                        .checkAndNavigateToRider(context);
                  } else {
                    Navigator.of(context, rootNavigator: true)
                        .pushNamed(RiderRegistrationScreen.id);
                  }
                },
              ),
              const SizedBox(height: 12),
              _PartnerCard(
                iconAsset: 'assets/images/partner_cleaning.svg',
                title: 'Cleaning Service Partner',
                description:
                    'Provide house, office, or deep cleaning in your service area. Quote jobs and get paid via Foam Escrow.',
                isActive: isServiceProvider && !isSPPending,
                statusLabel: isServiceProvider
                    ? (isSPPending ? 'Pending' : 'Active')
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  if (onSelectServiceProvider != null) {
                    onSelectServiceProvider!();
                  } else if (isLoggedIn) {
                    Provider.of<ServiceProviderProvider>(context, listen: false)
                        .checkAndNavigateToServiceProvider(context);
                  } else {
                    Navigator.of(context, rootNavigator: true)
                        .pushNamed(SPRegistrationScreen.id);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Extracted Card Widget ──
class _PartnerCard extends StatelessWidget {
  final String iconAsset;
  final String title;
  final String description;
  final bool isActive;
  final String? statusLabel;
  final VoidCallback onTap;

  const _PartnerCard({
    required this.iconAsset,
    required this.title,
    required this.description,
    required this.isActive,
    required this.statusLabel,
    required this.onTap,
  });

  static Color get _activeColor => AppColors.primary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: isDark
          ? theme.colorScheme.surfaceContainerHighest
          : PartnerSelectionModal._cardSurface,
      borderRadius: FoamRadius.allXl,
      child: InkWell(
        onTap: onTap,
        borderRadius: FoamRadius.allXl,
        splashColor: _activeColor.withValues(alpha: 0.06),
        highlightColor: _activeColor.withValues(alpha: 0.03),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Icon ──
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: FoamRadius.allMd,
                ),
                child: SvgPicture.asset(iconAsset, width: 20, height: 20),
              ),
              const SizedBox(width: 16),

              // ── Content ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: FoamText.titleLg(
                              color: isDark
                                  ? theme.colorScheme.onSurface
                                  : PartnerSelectionModal._textPrimary,
                            ),
                          ),
                        ),
                        if (statusLabel != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.primaryTint
                                  : AppColors.tertiaryContainer
                                      .withValues(alpha: 0.15),
                              borderRadius: FoamRadius.allSm,
                            ),
                            child: Text(
                              statusLabel!,
                              style: FoamText.labelMd(
                                color: isActive
                                    ? AppColors.primary
                                    : AppColors.tertiary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        SvgPicture.asset(
                          'assets/images/partner_arrow_right.svg',
                          width: 18,
                          height: 18,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: FoamText.bodyLg(
                        color: isDark
                            ? theme.colorScheme.onSurfaceVariant
                            : PartnerSelectionModal._textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
