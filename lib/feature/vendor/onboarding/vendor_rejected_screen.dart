import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/help/help_screen.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/onboarding/vendor_onboarding_stepper_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/foam_back_scope.dart';
import 'package:provider/provider.dart';

class VendorRejectedScreen extends StatelessWidget {
  static const String id = '/vendor_rejected';

  const VendorRejectedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vendorProvider = Provider.of<VendorProvider>(context);
    final kyc = vendorProvider.kycStatus;

    String docTag = 'CAC REGISTRATION';
    String rejectionMessage =
        "The certificate is cropped and the RC number isn't readable. Upload a clear scan of the full page.";

    final reason = kyc.rejectionReason;
    if (reason != null && reason.isNotEmpty) {
      rejectionMessage = reason;
      final lower = reason.toLowerCase();
      if (lower.contains('id') ||
          lower.contains('identity') ||
          lower.contains('passport') ||
          lower.contains('nin') ||
          lower.contains('voter')) {
        docTag = "OWNER'S VALID ID";
      } else if (lower.contains('address') ||
          lower.contains('utility') ||
          lower.contains('bill')) {
        docTag = 'PROOF OF BUSINESS ADDRESS';
      }
    }

    return FoamBackScope(
      child: Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 36.0, 16.0, 32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 88px Amber Exclamation Circle
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: AppColors.tertiaryContainer.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '!',
                  style: FoamText.headlineLg(
                    color: AppColors.tertiary,
                  ).copyWith(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    height: 1.0,
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Title
              Text(
                'One document needs another look',
                style: FoamText.headlineLg(
                  color: AppColors.onSurface,
                ).copyWith(height: 1.2, fontSize: 31),
              ),
              const SizedBox(height: 10),

              // Subtitle
              Text(
                'Fix the item below and resubmit. Everything else you sent is saved.',
                style: FoamText.bodyLg(
                  color: AppColors.onSurfaceVariant,
                ).copyWith(height: 1.45, fontSize: 16),
              ),
              const SizedBox(height: 32),

              // Rejection Card (#FDF0E2 container)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: AppColors.tertiaryContainer.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      docTag,
                      style: FoamText.labelLg(
                        color: AppColors.tertiary,
                      ).copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.04,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      rejectionMessage,
                      style: FoamText.bodyLg(
                        color: AppColors.onSurface,
                      ).copyWith(height: 1.45, fontSize: 16),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Primary CTA Button: Fix and resubmit
              Container(
                width: double.infinity,
                height: 53,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      final vendor =
                          Provider.of<VendorProvider>(context, listen: false);
                      vendor.setOnboardingStep(1);
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const VendorOnboardingStepperScreen(),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Center(
                      child: Text(
                        'Fix and resubmit',
                        style: FoamText.titleLg(
                          color: AppColors.onPrimary,
                        ).copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.44,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Footer: Questions? Contact Foam support
              Center(
                child: GestureDetector(
                  onTap: () {
                    Navigator.pushNamed(context, HelpScreen.id);
                  },
                  child: Text.rich(
                    TextSpan(
                      text: 'Questions? ',
                      style: FoamText.bodyLg(
                        color: AppColors.onSurfaceVariant,
                      ).copyWith(fontSize: 16),
                      children: [
                        TextSpan(
                          text: 'Contact Foam support',
                          style: FoamText.bodyLg(
                            color: AppColors.primary,
                          ).copyWith(fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
