import 'dart:io';
import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/main_screen.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/core/intro_screens/onboarding_screen.dart';
import 'package:foam_mobile/core/services/notification_service.dart';
import 'package:foam_mobile/core/services/socket_service.dart';
import 'package:foam_mobile/core/services/upload_service.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/authentication/model/log_out_model.dart';
import 'package:foam_mobile/feature/disputes/views/my_disputes_screen.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/onboarding/vendor_documents_screen.dart';
import 'package:foam_mobile/feature/vendor/profile/vendor_bank_settings_screen.dart';
import 'package:foam_mobile/feature/vendor/stores/vendor_stores_list_screen.dart';
import 'package:foam_mobile/feature/vendor/wallet/vendor_wallet_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/safe_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class VendorProfileScreen extends StatefulWidget {
  const VendorProfileScreen({super.key});

  @override
  State<VendorProfileScreen> createState() => _VendorProfileScreenState();
}

class _VendorProfileScreenState extends State<VendorProfileScreen> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();

  bool _isUploadingPhoto = false;
  final ImagePicker _picker = ImagePicker();

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(FoamRadius.sheet)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                child: Text(
                  'Update Profile / Brand Photo',
                  style: FoamText.titleLg(),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: FoamRadius.all,
                  ),
                  child: Icon(Icons.photo_library_outlined,
                      color: AppColors.primary),
                ),
                title: Text(
                  'Choose from Gallery',
                  style: FoamText.labelLg(),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadPhoto(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: FoamRadius.all,
                  ),
                  child: Icon(Icons.camera_alt_outlined,
                      color: AppColors.primary),
                ),
                title: Text(
                  'Take Photo',
                  style: FoamText.labelLg(),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadPhoto(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndUploadPhoto(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (image == null) return;

      setState(() => _isUploadingPhoto = true);

      final uploadUrl = await UploadService.uploadImage(File(image.path));
      if (!mounted) return;

      if (uploadUrl != null && uploadUrl.isNotEmpty) {
        final auth = Provider.of<AuthProvider>(context, listen: false);
        final vendor = Provider.of<VendorProvider>(context, listen: false);
        auth.updateAvatarUrl(uploadUrl);
        await vendor.updateVendorProfileImage(uploadUrl);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Profile photo updated successfully!',
                style: FoamText.bodyMd(color: AppColors.onError),
              ),
              backgroundColor: AppColors.primary,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: FoamRadius.all),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Failed to upload photo. Please try again.',
                style: FoamText.bodyMd(color: AppColors.onError),
              ),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: FoamRadius.all),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error in _pickAndUploadPhoto: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error selecting photo: $e',
              style: FoamText.bodyMd(color: AppColors.onError),
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: FoamRadius.all),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploadingPhoto = false);
      }
    }
  }

  Widget _buildVerifiedPartnerBadge() {
    return Icon(Icons.check_circle_rounded,
        size: 18.5, color: AppColors.primary);
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(borderRadius: FoamRadius.allXl),
          title: Text(
            'Log Out',
            style: FoamText.titleLg(),
          ),
          content: Text(
            'Are you sure you want to log out of your vendor account?',
            style: FoamText.bodyMd(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Cancel',
                style: FoamText.labelLg(color: AppColors.onSurfaceVariant),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.onError,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
              ),
              onPressed: () async {
                final authProvider =
                    Provider.of<AuthProvider>(context, listen: false);
                final navigator = Navigator.of(context);
                Navigator.pop(dialogContext);
                try {
                  await LogoutClass.logOut(context, _scaffoldKey);
                } catch (e) {
                  // Fallback offline clean logout
                  await NotificationService.logoutUser();
                  SocketService.disconnect();
                  HiveClass.clearHive();
                  authProvider.clearAuth();
                  navigator.pushNamedAndRemoveUntil(
                    OnBoardingScreen.id,
                    (route) => false,
                  );
                }
              },
              child: Text(
                'Log Out',
                style: FoamText.labelLg(color: AppColors.onError),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final vendor = Provider.of<VendorProvider>(context);
    final currentStore = vendor.currentStore;
    final kyc = vendor.kycStatus;

    final businessName = auth.businessName.isNotEmpty
        ? auth.businessName
        : (currentStore.name.isNotEmpty && currentStore.name != 'My Store'
            ? currentStore.name
            : 'Vendor Business');

    final initials = businessName.trim().isNotEmpty
        ? (businessName.trim().split(' ').length > 1
            ? '${businessName.trim().split(' ')[0][0]}${businessName.trim().split(' ')[1][0]}'
                .toUpperCase()
            : businessName
                .substring(0, businessName.length >= 2 ? 2 : 1)
                .toUpperCase())
        : 'VD';

    final email = auth.email.isNotEmpty ? auth.email : 'Not set';
    final phone = auth.phoneNumber.isNotEmpty ? auth.phoneNumber : 'Not set';
    final hasBank = kyc.bankName.isNotEmpty && kyc.accountNumber.isNotEmpty;
    final avatarUrl = auth.avatarUrl.isNotEmpty
        ? auth.avatarUrl
        : (vendor.vendorAvatarUrl ?? (currentStore.photoUrl ?? ''));

    return ScaffoldMessenger(
      key: _scaffoldKey,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleSpacing: 24,
          title: Text(
            'Profile & Settings',
            style: FoamText.headlineMd(),
          ),
        ),
        body: SafeArea(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            children: [
              // 1. Identity Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: FoamRadius.allXl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: _isUploadingPhoto ? null : _showPhotoOptions,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: AppColors.primaryGradient,
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: ClipOval(
                              child: _isUploadingPhoto
                                  ? Center(
                                      child: SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: AppColors.onPrimary,
                                        ),
                                      ),
                                    )
                                  : SafeNetworkImage(
                                      imageUrl: avatarUrl,
                                      width: 64,
                                      height: 64,
                                      fit: BoxFit.cover,
                                      shape: BoxShape.circle,
                                      fallbackBuilder: (_) => Center(
                                        child: Text(
                                          initials,
                                          style: FoamText.headlineMd(
                                              color: AppColors.onPrimary),
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                          Positioned(
                            bottom: -4,
                            right: -4,
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerLowest,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: AppColors.surface, width: 2),
                              ),
                              child: Icon(
                                Icons.photo_camera_outlined,
                                size: 14,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            businessName,
                            style: FoamText.titleLg(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(width: 6),
                        _buildVerifiedPartnerBadge(),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: FoamText.bodyMd(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      phone,
                      style: FoamText.bodyMd(),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // 2. Personal Details
              _buildSectionHeader('Personal Details'),
              const SizedBox(height: 8),
              _buildMenuCard([
                _buildInfoRow(
                  icon: Icons.person_outline_rounded,
                  label: 'Full Name',
                  value: businessName,
                  showChevron: true,
                ),
                _buildCardDivider(),
                _buildInfoRow(
                  icon: Icons.call_outlined,
                  label: 'Phone Number',
                  value: phone,
                  showChevron: true,
                ),
                _buildCardDivider(),
                _buildInfoRow(
                  icon: Icons.mail_outline_rounded,
                  label: 'Email Address',
                  value: email,
                ),
              ]),

              const SizedBox(height: 24),

              // 3. Manage Branches
              _buildSectionHeader('Manage Branches'),
              const SizedBox(height: 8),
              _buildMenuCard([
                _buildMenuItem(
                  icon: Icons.storefront_rounded,
                  iconBgColor: AppColors.primaryTint,
                  iconColor: AppColors.primary,
                  title: 'Manage All Branches (${vendor.stores.length})',
                  subtitle: 'Switch, edit profiles, locations & catalog',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const VendorStoresListScreen(),
                      ),
                    );
                  },
                ),
              ]),

              const SizedBox(height: 24),

              // 4. Payouts & Finance
              _buildSectionHeader('Payouts & Finance'),
              const SizedBox(height: 8),
              _buildMenuCard([
                _buildMenuItem(
                  icon: Icons.account_balance_rounded,
                  iconBgColor: AppColors.primaryTint,
                  iconColor: AppColors.primary,
                  title: 'Payout Bank Account',
                  subtitle: hasBank
                      ? '${kyc.bankName} •••• ${kyc.accountNumber.length >= 4 ? kyc.accountNumber.substring(kyc.accountNumber.length - 4) : kyc.accountNumber}'
                      : 'Not configured · Add verified bank account',
                  trailingText: hasBank ? 'Edit' : 'Add',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const VendorBankSettingsScreen(),
                      ),
                    );
                  },
                ),
                _buildCardDivider(),
                _buildMenuItem(
                  icon: Icons.account_balance_wallet_rounded,
                  iconBgColor: AppColors.primaryTint,
                  iconColor: AppColors.primary,
                  title: 'Wallet & Withdrawals',
                  subtitle:
                      'Available: ₦${vendor.availableBalance.toInt().toString()}',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const VendorWalletScreen(),
                      ),
                    );
                  },
                ),
                _buildCardDivider(),
                _buildMenuItem(
                  icon: Icons.description_rounded,
                  iconBgColor: AppColors.primaryTint,
                  iconColor: AppColors.primary,
                  title: 'Business KYC Documents',
                  subtitle: 'CAC registration & identity documents',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const VendorDocumentsScreen(),
                      ),
                    );
                  },
                ),
              ]),

              const SizedBox(height: 24),

              // Disputes
              _buildSectionHeader('Support & Disputes'),
              const SizedBox(height: 8),
              _buildMenuCard([
                _buildMenuItem(
                  icon: Icons.report_problem_outlined,
                  iconBgColor: AppColors.primaryTint,
                  iconColor: AppColors.primary,
                  title: 'My Disputes',
                  subtitle: 'Track issues you raised on orders and payouts',
                  onTap: () =>
                      Navigator.pushNamed(context, MyDisputesScreen.id),
                ),
              ]),

              const SizedBox(height: 24),

              // 5. App Mode & Preferences
              _buildSectionHeader('App Mode & Preferences'),
              const SizedBox(height: 8),
              _buildMenuCard([
                _buildMenuItem(
                  icon: Icons.swap_horiz_rounded,
                  iconBgColor: AppColors.primaryTint,
                  iconColor: AppColors.primary,
                  title: 'Switch to Customer App',
                  subtitle: 'Browse laundry services as a customer',
                  onTap: () {
                    Navigator.pushReplacementNamed(context, MainScreen.id);
                  },
                ),
              ]),

              const SizedBox(height: 24),

              // 6. Logout Button
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _showLogoutDialog,
                  borderRadius: FoamRadius.allXl,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 16, horizontal: 24),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: FoamRadius.allXl,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.logout_rounded,
                            color: AppColors.error, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Log Out',
                          style: FoamText.labelLg(color: AppColors.error),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, {String? actionText}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (actionText != null) ...[
            const SizedBox(width: 8),
            Text(
              actionText,
              style: FoamText.labelMd(color: AppColors.primary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMenuCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: ClipRRect(
        borderRadius: FoamRadius.allXl,
        child: Column(
          children: children,
        ),
      ),
    );
  }

  Widget _buildCardDivider() {
    return Divider(
      height: 1,
      thickness: 1,
      color: AppColors.outlineVariant,
      indent: 16,
      endIndent: 16,
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    bool showChevron = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: FoamRadius.allMd,
            ),
            child: Icon(
              icon,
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
                  label,
                  style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: FoamText.titleMd(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (showChevron)
            Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: AppColors.onSurfaceVariant,
            ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    String? trailingText,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: FoamRadius.allMd,
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: FoamText.titleMd(),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: FoamText.bodyMd(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (trailingText != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: FoamRadius.allMd,
                  ),
                  child: Text(
                    trailingText,
                    style: FoamText.labelMd(color: AppColors.primary),
                  ),
                ),
              ] else ...[
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: AppColors.onSurfaceVariant,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
