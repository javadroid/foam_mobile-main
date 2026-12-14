import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/core/Screens/main_screen.dart';
import 'package:foam_mobile/feature/service_provider/controller/service_provider_provider.dart';
import 'package:foam_mobile/feature/service_provider/views/sp_main_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/foam_back_scope.dart';

class SPPendingScreen extends StatefulWidget {
  static const String id = '/service_provider/pending';

  const SPPendingScreen({super.key});

  @override
  State<SPPendingScreen> createState() => _SPPendingScreenState();
}

class _SPPendingScreenState extends State<SPPendingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ServiceProviderProvider>(context, listen: false).fetchProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ServiceProviderProvider>(context);
    final profile = provider.profile;
    final isRejected = profile?.status == 'REJECTED';

    if (profile != null && profile.isApproved) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacementNamed(context, SPMainScreen.id);
      });
    }

    return FoamBackScope(
      onBackToHome: () {
        final navigator = Navigator.of(context);
        if (navigator.canPop()) return false;
        navigator.pushNamedAndRemoveUntil(MainScreen.id, (route) => false);
        return true;
      },
      child: Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(AppIcons.back, color: AppColors.onSurface, size: 20),
          onPressed: () {
            final navigator = Navigator.of(context);
            if (navigator.canPop()) {
              navigator.pop();
            } else {
              navigator.pushNamedAndRemoveUntil(MainScreen.id, (route) => false);
            }
          },
        ),
        title: Text(
          'Application Status',
          style: FoamText.titleLg(color: AppColors.onSurface),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(),
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: isRejected
                      ? AppColors.error.withValues(alpha: 0.12)
                      : AppColors.tertiary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isRejected ? AppIcons.declined : AppIcons.pending,
                  size: 44,
                  color: isRejected ? AppColors.error : AppColors.tertiary,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                isRejected ? 'Application Not Approved' : 'Under Review',
                style: FoamText.headlineMd(color: AppColors.onSurface),
              ),
              const SizedBox(height: 12),
              Text(
                isRejected
                    ? (profile?.rejectionReason ?? 'Your service provider registration was not approved at this time.')
                    : 'We are reviewing your business details and service offerings. This usually takes between 2 to 24 hours.',
                textAlign: TextAlign.center,
                style: FoamText.bodyLg(color: AppColors.onSurfaceVariant).copyWith(height: 1.5),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: FoamRadius.allXl,
                ),
                child: Column(
                  children: [
                    _statusStep('Application submitted', true),
                    Divider(height: 20, color: AppColors.outlineVariant),
                    _statusStep('Account & Coverage Verification', !isRejected),
                    Divider(height: 20, color: AppColors.outlineVariant),
                    _statusStep('Live on Foam Network', false),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () {
                    provider.fetchProfile();
                  },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide.none,
                    backgroundColor: AppColors.primaryTint,
                    shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
                  ),
                  child: provider.isLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
                        )
                      : Text(
                          'Refresh Status',
                          style: FoamText.labelLg(color: AppColors.primary),
                        ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _statusStep(String title, bool isDone) {
    return Row(
      children: [
        Icon(
          isDone ? AppIcons.completed : AppIcons.inactive,
          color: isDone ? AppColors.primary : AppColors.onSurfaceVariant,
          size: 20,
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: isDone
              ? FoamText.labelLg(color: AppColors.onSurface)
              : FoamText.bodyLg(color: AppColors.onSurfaceVariant),
        ),
      ],
    );
  }
}
