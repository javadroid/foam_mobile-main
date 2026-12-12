import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/main_screen.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/onboarding/vendor_rejected_screen.dart';
import 'package:foam_mobile/feature/vendor/vendor_main_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class VendorPendingVerificationScreen extends StatelessWidget {
  static const String id = '/vendor_pending_verification';

  const VendorPendingVerificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLowest,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopBar(context),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),

                      // Status header
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          borderRadius: FoamRadius.allLg,
                        ),
                        child: const Icon(
                          Icons.hourglass_top_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "We're reviewing your business",
                        style: FoamText.displayLgMobile(),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "This usually takes up to 2 business days. We'll notify you as soon as your account is approved.",
                        style: FoamText.bodyMd(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Timeline progression
                      _buildTimelineStep(
                        title: 'Application Submitted',
                        subtitle: 'Documents & payout bank saved',
                        isCompleted: true,
                        isActive: false,
                        isLast: false,
                      ),
                      _buildTimelineStep(
                        title: 'Under Review',
                        subtitle: 'Foam team is reviewing your business',
                        isCompleted: false,
                        isActive: true,
                        isLast: false,
                      ),
                      _buildTimelineStep(
                        title: 'Approved',
                        subtitle: 'Ready to set up stores and receive orders',
                        isCompleted: false,
                        isActive: false,
                        isLast: true,
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Switch to Customer mode card
              _buildCustomerCard(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _circleIconButton(
          icon: Icons.arrow_back,
          onTap: () {
            Navigator.pushNamedAndRemoveUntil(
                context, MainScreen.id, (route) => false);
          },
        ),
        Text(
          'Verification Status',
          style: FoamText.titleMd(),
        ),
        _circleIconButton(
          icon: Icons.refresh,
          onTap: () => _checkStatus(context),
        ),
      ],
    );
  }

  Widget _circleIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.surfaceContainerLow,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: Icon(
              icon,
              size: 20,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _checkStatus(BuildContext context) async {
    final vendor = Provider.of<VendorProvider>(context, listen: false);
    final profile = await vendor.fetchVendorProfile();
    if (!context.mounted) return;
    if (profile != null) {
      final status = vendor.kycStatus.reviewStatus.toUpperCase();
      if (status == 'APPROVED') {
        Navigator.pushReplacementNamed(context, VendorMainScreen.id);
      } else if (status == 'REJECTED') {
        Navigator.pushReplacementNamed(context, VendorRejectedScreen.id);
      } else {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.white, size: 18),
                const SizedBox(width: 10),
                Text(
                  'Your application is still under review.',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF0F172A),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } else {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Unable to check status. Please check your network.',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Widget _buildTimelineStep({
    required String title,
    required String subtitle,
    required bool isCompleted,
    required bool isActive,
    required bool isLast,
  }) {
    final Widget circle;
    if (isCompleted) {
      circle = Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check, size: 14, color: Colors.white),
      );
    } else if (isActive) {
      circle = Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: AppColors.primaryTint,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary, width: 2),
        ),
        child: Center(
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    } else {
      circle = Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.outlineVariant, width: 1),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            circle,
            if (!isLast)
              Container(
                width: 2,
                height: 40,
                color: isCompleted
                    ? AppColors.primary
                    : AppColors.outlineVariant,
              ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: FoamText.titleMd(
                  color: isCompleted || isActive
                      ? AppColors.onSurface
                      : AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: FoamText.bodyMd(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCustomerCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: FoamRadius.allMd,
                ),
                child: const Icon(
                  Icons.shopping_bag_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Browse as Customer',
                      style: FoamText.titleMd(),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'You can order laundry and use customer features while you wait.',
                      style: FoamText.bodyMd(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 54,
            width: double.infinity,
            child: Material(
              color: Colors.transparent,
              borderRadius: FoamRadius.allMd,
              child: Ink(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: AppColors.primaryGradient,
                  ),
                  borderRadius: FoamRadius.allMd,
                ),
                child: InkWell(
                  borderRadius: FoamRadius.allMd,
                  onTap: () {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      MainScreen.id,
                      (route) => false,
                    );
                  },
                  child: Center(
                    child: Text(
                      'Switch to Customer App',
                      style: FoamText.labelLg(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
