import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/main_screen.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/core/services/upload_service.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/authentication/model/change_password_model.dart';
import 'package:foam_mobile/feature/authentication/model/log_out_model.dart';
import 'package:foam_mobile/core/Screens/profile/customer_address_screen.dart';
import 'package:foam_mobile/feature/cleaning/views/00_my_cleaning_requests_screen.dart';
import 'package:foam_mobile/feature/disputes/views/my_disputes_screen.dart';
import 'package:foam_mobile/feature/rider/controller/rider_provider.dart';
import 'package:foam_mobile/feature/service_provider/controller/service_provider_provider.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/gradient_button.dart';
import 'package:foam_mobile/widgets/my_text_field.dart';
import 'package:foam_mobile/widgets/safe_network_image.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/core/Screens/billing/billing_screen.dart';
import 'package:foam_mobile/feature/wallet/controller/wallet_provider.dart';
import 'package:foam_mobile/widgets/partner_selection_modal.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? toHome;

  const ProfileScreen({
    this.toHome,
    super.key,
  });

  static const String id = '/profile';

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final GlobalKey<ScaffoldMessengerState> scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();

  bool _isPasswordChanging = false;
  bool _isUploadingPhoto = false;
  final ImagePicker _picker = ImagePicker();

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.vertical(top: Radius.circular(FoamRadius.sheet)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Profile Photo',
                style: FoamText.titleLg(),
              ),
              const SizedBox(height: 4),
              Text(
                'Upload a clear photo of yourself',
                style: FoamText.bodyMd(),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: FoamRadius.allMd,
                  ),
                  child: Icon(Icons.photo_library_outlined,
                      color: AppColors.primary),
                ),
                title: Text('Choose from Gallery', style: FoamText.labelLg()),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadPhoto(ImageSource.gallery);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: FoamRadius.allMd,
                  ),
                  child: Icon(Icons.camera_alt_outlined,
                      color: AppColors.primary),
                ),
                title: Text('Take Photo', style: FoamText.labelLg()),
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
        auth.updateAvatarUrl(uploadUrl);

        // Sync with vendor provider if user is also a vendor
        if (auth.role == 'VENDOR' || auth.businessName.isNotEmpty) {
          try {
            final vendor = Provider.of<VendorProvider>(context, listen: false);
            await vendor.updateVendorProfileImage(uploadUrl);
          } catch (_) {}
        }

        // Persist to user profile on backend
        try {
          await http.put(
            Uri.parse('${Constants.url}/api/user/profile'),
            headers: {
              'Authorization': 'Bearer ${HiveClass.getToken()}',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'avatarUrl': uploadUrl}),
          );
        } catch (e) {
          debugPrint('Error updating user avatar: $e');
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Profile photo updated successfully!',
                style: FoamText.labelLg(color: AppColors.onPrimary),
              ),
              backgroundColor: AppColors.primary,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Failed to upload photo. Please try again.',
                style: FoamText.labelLg(color: AppColors.onPrimary),
              ),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error selecting image: $e',
              style: FoamText.labelLg(color: AppColors.onPrimary),
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploadingPhoto = false);
      }
    }
  }

  Future<void> fetchAddress() async {
    try {
      final res = await http.get(
        Uri.parse("${Constants.url}/api/user/address"),
        headers: {
          "Authorization": "Bearer ${HiveClass.getToken()}",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
      );
      if (!mounted) return;
      var response = json.decode(res.body);
      if (res.statusCode == 200 || res.statusCode == 201) {
        var authProvider = Provider.of<AuthProvider>(context, listen: false);
        if (response["address"] != null &&
            (response["address"] as List).isNotEmpty) {
          var address = response["address"][0];
          authProvider.fillAddress(
            address["street"] ?? '',
            address["city"] ?? '',
            address["postalCode"] ?? '',
            address["country"] ?? 'Nigeria',
          );
        }
      }
    } catch (e) {
      debugPrint("Error fetching address: $e");
    }
  }

  void _showEditProfileModal(AuthProvider auth) {
    final TextEditingController firstNameCtrl =
        TextEditingController(text: auth.firstName);
    final TextEditingController lastNameCtrl =
        TextEditingController(text: auth.lastName);
    final TextEditingController phoneCtrl =
        TextEditingController(text: auth.phoneNumber);
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(FoamRadius.sheet)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Edit Profile', style: FoamText.titleLg()),
                        IconButton(
                          icon: Icon(Icons.close_rounded,
                              color: AppColors.onSurfaceVariant),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: firstNameCtrl,
                      style: FoamText.bodyLg(color: AppColors.onSurface),
                      decoration: _fieldDecoration('First Name'),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: lastNameCtrl,
                      style: FoamText.bodyLg(color: AppColors.onSurface),
                      decoration: _fieldDecoration('Last Name'),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      style: FoamText.bodyLg(color: AppColors.onSurface),
                      decoration: _fieldDecoration('Phone Number'),
                    ),
                    const SizedBox(height: 24),
                    GradientButton(
                      text: 'Save Changes',
                      isLoading: isSaving,
                      onPressed: () async {
                                final fName = firstNameCtrl.text.trim();
                                final lName = lastNameCtrl.text.trim();
                                final phone = phoneCtrl.text.trim();

                                if (fName.isEmpty || lName.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Please enter your first and last name',
                                        style: FoamText.labelLg(
                                            color: AppColors.onPrimary),
                                      ),
                                      backgroundColor: AppColors.error,
                                    ),
                                  );
                                  return;
                                }

                                setModalState(() => isSaving = true);
                                auth.fillAuth(
                                  fName,
                                  lName,
                                  null,
                                  auth.email,
                                  phone,
                                );

                                // Persist changes to backend
                                try {
                                  await http.put(
                                    Uri.parse(
                                        '${Constants.url}/api/user/profile'),
                                    headers: {
                                      'Authorization':
                                          'Bearer ${HiveClass.getToken()}',
                                      'Content-Type': 'application/json',
                                    },
                                    body: jsonEncode({
                                      'firstName': fName,
                                      'lastName': lName,
                                      'phone': phone,
                                    }),
                                  );
                                } catch (e) {
                                  debugPrint(
                                      'Error updating profile on backend: $e');
                                }

                                if (!modalCtx.mounted || !mounted) return;
                                Navigator.pop(modalCtx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Profile updated successfully',
                                      style: FoamText.labelLg(
                                          color: AppColors.onPrimary),
                                    ),
                                    backgroundColor: AppColors.primary,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: FoamRadius.allMd),
                                  ),
                                );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showChangePasswordModal() {
    final TextEditingController oldPasswordController = TextEditingController();
    final TextEditingController newPasswordController = TextEditingController();
    final TextEditingController confirmPasswordController =
        TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext modalContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setModalState) {
            return Container(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(modalContext).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(FoamRadius.sheet)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Change Password', style: FoamText.titleLg()),
                        IconButton(
                          icon: Icon(Icons.close_rounded,
                              color: AppColors.onSurfaceVariant),
                          onPressed: () => Navigator.pop(modalContext),
                        ),
                      ],
                    ),
                    Text(
                      'Update your password to keep your account safe.',
                      style: FoamText.bodyMd(),
                    ),
                    const SizedBox(height: 20),
                    MyTextField(
                      controller: oldPasswordController,
                      labelText: 'Current Password',
                      hinText: 'Enter current password',
                      obscureText: true,
                      isPassword: true,
                    ),
                    const SizedBox(height: 16),
                    MyTextField(
                      controller: newPasswordController,
                      labelText: 'New Password',
                      hinText: 'At least 6 characters',
                      obscureText: true,
                      isPassword: true,
                    ),
                    const SizedBox(height: 16),
                    MyTextField(
                      controller: confirmPasswordController,
                      labelText: 'Confirm New Password',
                      hinText: 'Re-enter new password',
                      obscureText: true,
                      isPassword: true,
                    ),
                    const SizedBox(height: 24),
                    GradientButton(
                      text: 'Update Password',
                      isLoading: _isPasswordChanging,
                      onPressed: () async {
                        final String oldPass =
                            oldPasswordController.text.trim();
                        final String newPass =
                            newPasswordController.text.trim();
                        final String confirmPass =
                            confirmPasswordController.text.trim();

                        if (oldPass.isEmpty ||
                            newPass.isEmpty ||
                            confirmPass.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content:
                                    Text('Please fill all password fields')),
                          );
                          return;
                        }

                        if (newPass.length < 6) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'New password must be at least 6 characters')),
                          );
                          return;
                        }

                        if (newPass != confirmPass) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('New passwords do not match')),
                          );
                          return;
                        }

                        setModalState(() => _isPasswordChanging = true);
                        await ChangePasswordModel.changePassword(
                          context,
                          scaffoldKey,
                          oldPass,
                          newPass,
                        );
                        setModalState(() => _isPasswordChanging = false);

                        if (!modalContext.mounted) return;
                        Navigator.pop(modalContext);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(borderRadius: FoamRadius.allXl),
          title: Text('Log Out', style: FoamText.titleLg()),
          content: Text(
            'Are you sure you want to log out of your account?',
            style: FoamText.bodyMd(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Cancel',
                  style: FoamText.labelLg(color: AppColors.onSurfaceVariant)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.onError,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                LogoutClass.logOut(context, scaffoldKey);
              },
              child: Text('Log Out',
                  style: FoamText.labelLg(color: AppColors.onError)),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteAccountConfirmation() {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(borderRadius: FoamRadius.allXl),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded,
                  color: AppColors.error, size: 24),
              const SizedBox(width: 8),
              Text('Delete Account', style: FoamText.titleLg()),
            ],
          ),
          content: Text(
            'Are you sure you want to delete your account? This action is permanent and cannot be undone.',
            style: FoamText.bodyMd(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Cancel',
                  style: FoamText.labelLg(color: AppColors.onSurfaceVariant)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.onError,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                LogoutClass.logOut2(context);
              },
              child: Text('Delete Permanently',
                  style: FoamText.labelLg(color: AppColors.onError)),
            ),
          ],
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    fetchAddress();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<WalletProvider>(context, listen: false).fetchWallet();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (widget.toHome != null) {
          widget.toHome!();
        } else if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else {
          Navigator.pushReplacementNamed(context, MainScreen.id);
        }
      },
      child: ScaffoldMessenger(
        key: scaffoldKey,
        child: Scaffold(
          backgroundColor: AppColors.surface,
          appBar: AppBar(
            backgroundColor: AppColors.surface,
            elevation: 0,
            scrolledUnderElevation: 0,
            titleSpacing: 24,
            leading: Navigator.canPop(context)
                ? IconButton(
                    icon: Icon(
                      AppIcons.back,
                      color: AppColors.onSurface,
                      size: 20,
                    ),
                    onPressed: () {
                      if (widget.toHome != null) {
                        widget.toHome!();
                      } else if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      } else {
                        Navigator.pushReplacementNamed(context, MainScreen.id);
                      }
                    },
                  )
                : null,
            title: Text('Profile & Settings', style: FoamText.headlineMd()),
            centerTitle: false,
          ),
        body: Consumer<AuthProvider>(
          builder: (context, authProvider, child) {
            final String firstName = authProvider.firstName;
            final String lastName = authProvider.lastName;
            final String phone = authProvider.phoneNumber;
            final String email = authProvider.email;
            final String address = authProvider.addressStreet;
            final String city = authProvider.addressCity;
            final vendorProvider = Provider.of<VendorProvider>(context);
            final bool isVendor = authProvider.isVendor ||
                authProvider.vendorStatus != 'NOT_STARTED' ||
                vendorProvider.kycStatus.reviewStatus != 'NOT_STARTED' ||
                vendorProvider.stores.isNotEmpty;
            final riderProvider = Provider.of<RiderProvider>(context);
            final bool isRider = riderProvider.isRegistered ||
                authProvider.isRiderRegistered;
            final serviceProvider =
                Provider.of<ServiceProviderProvider>(context);
            final bool isServiceProvider = authProvider.isServiceProvider ||
                serviceProvider.profile != null;

            final String initials =
                (firstName.isNotEmpty && lastName.isNotEmpty)
                    ? '${firstName[0]}${lastName[0]}'.toUpperCase()
                    : (firstName.isNotEmpty ? firstName[0].toUpperCase() : 'U');

            final String displayName =
                (firstName.isNotEmpty || lastName.isNotEmpty)
                    ? '$firstName $lastName'.trim()
                    : 'Foam Member';

            return ListView(
              physics: const BouncingScrollPhysics(),
              padding:
                  const EdgeInsets.fromLTRB(24.0, 8.0, 24.0, 32.0),
              children: [
                // 1. Identity Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: FoamRadius.allXl,
                  ),
                  child: Column(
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
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: AppColors.onPrimary,
                                          ),
                                        ),
                                      )
                                    : SafeNetworkImage(
                                        imageUrl: authProvider.avatarUrl,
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
                                width: 24,
                                height: 24,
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
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              displayName,
                              style: FoamText.titleLg(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () => _showEditProfileModal(authProvider),
                            borderRadius: FoamRadius.allSm,
                            child: Padding(
                              padding: EdgeInsets.all(4.0),
                              child: Icon(
                                Icons.edit_outlined,
                                size: 16,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (email.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(email, style: FoamText.bodyMd()),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // If user is also a vendor, show quick switch card
                if (isVendor) ...[
                  InkWell(
                    onTap: () {
                      Provider.of<VendorProvider>(context, listen: false)
                          .checkAndNavigateToVendor(context);
                    },
                    borderRadius: FoamRadius.allXl,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: AppColors.primaryGradient,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: FoamRadius.allXl,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.onPrimary.withValues(alpha: 0.14),
                              borderRadius: FoamRadius.allMd,
                            ),
                            child: Icon(AppIcons.vendor,
                                color: AppColors.onPrimary, size: 20),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Vendor Dashboard',
                                    style: FoamText.titleMd(
                                        color: AppColors.onPrimary)),
                                const SizedBox(height: 2),
                                Text('Manage stores, pricing & payouts',
                                    style: FoamText.labelSm(
                                        color: AppColors.primaryTint)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.onPrimary.withValues(alpha: 0.16),
                              borderRadius: FoamRadius.allMd,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Switch',
                                    style: FoamText.labelMd(
                                        color: AppColors.onPrimary)),
                                const SizedBox(width: 4),
                                Icon(AppIcons.forward,
                                    color: AppColors.onPrimary, size: 11),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // If user is also a rider, show rider quick switch card
                if (isRider) ...[
                  InkWell(
                    onTap: () {
                      Provider.of<RiderProvider>(context, listen: false)
                          .checkAndNavigateToRider(context);
                    },
                    borderRadius: FoamRadius.allXl,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.secondary,
                            AppColors.onSecondaryContainer,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: FoamRadius.allXl,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.onPrimary.withValues(alpha: 0.14),
                              borderRadius: FoamRadius.allMd,
                            ),
                            child: Icon(AppIcons.rider,
                                color: AppColors.onPrimary, size: 20),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Rider Dashboard',
                                    style: FoamText.titleMd(
                                        color: AppColors.onPrimary)),
                                const SizedBox(height: 2),
                                Text('Accept rides & view wallet',
                                    style: FoamText.labelSm(
                                        color: AppColors.secondaryContainer)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.onPrimary.withValues(alpha: 0.16),
                              borderRadius: FoamRadius.allMd,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Switch',
                                    style: FoamText.labelMd(
                                        color: AppColors.onPrimary)),
                                const SizedBox(width: 4),
                                Icon(AppIcons.forward,
                                    color: AppColors.onPrimary, size: 11),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // If user is also a service provider, show quick switch card
                if (isServiceProvider) ...[
                  InkWell(
                    onTap: () {
                      Provider.of<ServiceProviderProvider>(context,
                              listen: false)
                          .checkAndNavigateToServiceProvider(context);
                    },
                    borderRadius: FoamRadius.allXl,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: AppColors.primaryGradient,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: FoamRadius.allXl,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.onPrimary.withValues(alpha: 0.14),
                              borderRadius: FoamRadius.allMd,
                            ),
                            child: Icon(AppIcons.cleaningService,
                                color: AppColors.onPrimary, size: 20),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Service Provider',
                                    style: FoamText.titleMd(
                                        color: AppColors.onPrimary)),
                                const SizedBox(height: 2),
                                Text('Accept service requests & view wallet',
                                    style: FoamText.labelSm(
                                        color: AppColors.primaryTint)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.onPrimary.withValues(alpha: 0.16),
                              borderRadius: FoamRadius.allMd,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Switch',
                                    style: FoamText.labelMd(
                                        color: AppColors.onPrimary)),
                                const SizedBox(width: 4),
                                Icon(AppIcons.forward,
                                    color: AppColors.onPrimary, size: 11),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // 2. Personal Information Section
                _buildSectionHeader('Personal Details'),
                const SizedBox(height: 8),
                _buildSectionCard([
                  _buildDetailTile(
                    icon: Icons.person_rounded,
                    title: 'Full Name',
                    value: displayName,
                    onTap: () => _showEditProfileModal(authProvider),
                  ),
                  _buildCardDivider(),
                  _buildDetailTile(
                    icon: Icons.phone_rounded,
                    title: 'Phone Number',
                    value: phone.isNotEmpty ? phone : 'Add phone number',
                    onTap: () => _showEditProfileModal(authProvider),
                  ),
                  _buildCardDivider(),
                  _buildDetailTile(
                    icon: Icons.mail_rounded,
                    title: 'Email Address',
                    value: email.isNotEmpty ? email : 'Add email address',
                  ),
                ]),

                const SizedBox(height: 24),

                // Subscriptions & Plans Section
                _buildSectionHeader('Subscriptions & Membership'),
                const SizedBox(height: 8),
                _buildSectionCard([
                  _buildDetailTile(
                    icon: Icons.card_membership_rounded,
                    title: 'Billing & Subscriptions',
                    value: 'Manage monthly laundry plans & billing history',
                    valueStyle: FoamText.bodyMd(color: AppColors.onSurface),
                    trailingWidget: _buildThemedPill('Manage'),
                    onTap: () => Navigator.pushNamed(context, BillingScreen.id),
                  ),
                ]),

                const SizedBox(height: 24),

                // Partner Programs Section
                _buildSectionHeader('Partner Programs'),
                const SizedBox(height: 8),
                _buildSectionCard([
                  _buildDetailTile(
                    icon: Icons.handshake_outlined,
                    title: 'Partner with Foam',
                    value: 'List your laundry store or deliver with us',
                    valueStyle: FoamText.bodyMd(color: AppColors.onSurface),
                    trailingWidget: _buildThemedPill('Explore'),
                    onTap: () => PartnerSelectionModal.show(context),
                  ),
                ]),

                const SizedBox(height: 24),

                // Cleaning Requests Section
                _buildSectionHeader('Cleaning Services'),
                const SizedBox(height: 8),
                _buildSectionCard([
                  _buildDetailTile(
                    icon: Icons.cleaning_services_outlined,
                    title: 'My Cleaning Requests',
                    value: 'Reopen your quotes and negotiate with providers',
                    valueStyle: FoamText.bodyMd(color: AppColors.onSurface),
                    trailingWidget: _buildThemedPill('View'),
                    onTap: () => Navigator.pushNamed(
                        context, MyCleaningRequestsScreen.id),
                  ),
                ]),

                const SizedBox(height: 24),

                // Disputes Section
                _buildSectionHeader('Disputes'),
                const SizedBox(height: 8),
                _buildSectionCard([
                  _buildDetailTile(
                    icon: Icons.report_problem_outlined,
                    title: 'My Disputes',
                    value: 'Track issues you raised on orders, jobs or payments',
                    valueStyle: FoamText.bodyMd(color: AppColors.onSurface),
                    trailingWidget: _buildThemedPill('View'),
                    onTap: () =>
                        Navigator.pushNamed(context, MyDisputesScreen.id),
                  ),
                ]),

                const SizedBox(height: 24),

                // 3. Saved Address Section
                _buildSectionHeader('Saved Address'),
                const SizedBox(height: 8),
                _buildSectionCard([
                  _buildDetailTile(
                    icon: Icons.location_on_rounded,
                    title: 'Default Pickup Address',
                    value: address.isNotEmpty
                        ? (city.isNotEmpty ? '$address, $city' : address)
                        : 'No pickup address saved yet',
                    trailingWidget: _buildThemedPill('Change'),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CustomerAddressScreen(),
                        ),
                      );
                    },
                  ),
                ]),

                const SizedBox(height: 24),

                // 4. Security & Preferences
                _buildSectionHeader('Security & Preferences'),
                const SizedBox(height: 8),
                _buildSectionCard([
                  _buildDetailTile(
                    icon: Icons.lock_rounded,
                    title: 'Account Password',
                    value: '••••••••••••',
                    valueStyle: FoamText.monoMd(color: AppColors.onSurface),
                    trailingWidget: _buildThemedPill('Update'),
                    onTap: _showChangePasswordModal,
                  ),
                ]),

                const SizedBox(height: 32),

                // 5. Isolated Destructive Action
                Material(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: FoamRadius.allXl,
                  child: InkWell(
                    onTap: _showLogoutConfirmation,
                    borderRadius: FoamRadius.allXl,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 16, horizontal: 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.logout_rounded,
                              color: AppColors.error, size: 20),
                          const SizedBox(width: 8),
                          Text('Log Out',
                              style: FoamText.labelLg(color: AppColors.error)),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                Center(
                  child: TextButton(
                    onPressed: _showDeleteAccountConfirmation,
                    child: Text('Delete Account Permanently',
                        style: FoamText.labelMd(
                            color: AppColors.onSurfaceVariant)),
                  ),
                ),

                const SizedBox(height: 24),
              ],
            );
          },
        ),
      ),
    ),
  );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Text(title,
          style: FoamText.labelMd(color: AppColors.onSurfaceVariant)),
    );
  }

  Widget _buildSectionCard(List<Widget> children) {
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
      color: AppColors.surfaceContainerLow,
      indent: 64,
      endIndent: 16,
    );
  }

  Widget _buildThemedPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: FoamRadius.allMd,
      ),
      child: Text(text, style: FoamText.labelMd(color: AppColors.primary)),
    );
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: FoamText.labelMd(color: AppColors.onSurfaceVariant),
      filled: true,
      fillColor: AppColors.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: FoamRadius.allMd,
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: FoamRadius.allMd,
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: FoamRadius.allMd,
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  Widget _buildDetailTile({
    required IconData icon,
    Color? iconBgColor,
    Color? iconColor,
    required String title,
    required String value,
    TextStyle? valueStyle,
    VoidCallback? onTap,
    Widget? trailingWidget,
  }) {
    final bg = iconBgColor ?? AppColors.primaryTint;
    final fg = iconColor ?? AppColors.primary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: FoamRadius.allMd,
                ),
                child: Icon(icon, color: fg, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: FoamText.labelMd(
                            color: AppColors.onSurfaceVariant)),
                    const SizedBox(height: 4),
                    Text(value, style: valueStyle ?? FoamText.titleMd()),
                  ],
                ),
              ),
              if (trailingWidget != null)
                trailingWidget
              else if (onTap != null)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
