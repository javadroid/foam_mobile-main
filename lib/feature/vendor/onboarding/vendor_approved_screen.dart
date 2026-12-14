import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/store_setup/vendor_store_details_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/foam_back_scope.dart';
import 'package:provider/provider.dart';

class VendorApprovedScreen extends StatelessWidget {
  static const String id = '/vendor_approved';

  const VendorApprovedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final vendorProvider = Provider.of<VendorProvider>(context);

    final businessName = authProvider.businessName.isNotEmpty
        ? authProvider.businessName
        : (vendorProvider.currentStore.name.isNotEmpty
            ? vendorProvider.currentStore.name
            : 'Bright Wash');

    final bankName = vendorProvider.kycStatus.bankName.isNotEmpty
        ? vendorProvider.kycStatus.bankName
        : 'GTBank';

    final accNum = vendorProvider.kycStatus.accountNumber;
    final last4 =
        accNum.length >= 4 ? accNum.substring(accNum.length - 4) : '4821';

    return FoamBackScope(
      child: Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 36.0, 16.0, 32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 88px Teal Check Circle
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '✓',
                  style: FoamText.headlineLg(
                    color: AppColors.onPrimary,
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
                '$businessName is verified',
                style: FoamText.headlineLg(
                  color: AppColors.onSurface,
                ).copyWith(height: 1.2, fontSize: 31),
              ),
              const SizedBox(height: 10),

              // Subtitle
              Text(
                'Your wallet is ready and payouts go to $bankName •••• $last4. Next, set up your first branch so customers can find you.',
                style: FoamText.bodyLg(
                  color: AppColors.onSurfaceVariant,
                ).copyWith(height: 1.45, fontSize: 16),
              ),
              const SizedBox(height: 32),

              // 3 Steps (#E5F7F8 container)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    _buildStepRow(
                      number: '1',
                      title: 'Add branch address & hours',
                      hasDivider: true,
                    ),
                    _buildStepRow(
                      number: '2',
                      title: 'Set your prices',
                      hasDivider: true,
                    ),
                    _buildStepRow(
                      number: '3',
                      title: 'Go live',
                      hasDivider: false,
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Gradient CTA: Create your first branch
              Container(
                width: double.infinity,
                height: 53,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: LinearGradient(
                    colors: AppColors.primaryGradient,
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const VendorStoreDetailsScreen(),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Center(
                      child: Text(
                        'Create your first branch',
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
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildStepRow({
    required String number,
    required String title,
    required bool hasDivider,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14.0),
      decoration: BoxDecoration(
        border: hasDivider
            ? Border(
                bottom: BorderSide(
                  color: AppColors.outlineVariant,
                  width: 0.8,
                ),
              )
            : null,
      ),
      child: Row(
        children: [
          Text(
            number,
            style: FoamText.monoMd(
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: FoamText.titleLg(
                color: AppColors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
