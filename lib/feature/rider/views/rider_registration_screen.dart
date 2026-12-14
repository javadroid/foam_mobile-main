import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/core/Screens/main_screen.dart';
import 'package:foam_mobile/core/services/upload_service.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/rider/controller/rider_provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:foam_mobile/feature/rider/views/rider_dashboard_screen.dart';
import 'package:foam_mobile/feature/rider/widgets/rider_coverage_map_widget.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/foam_back_scope.dart';

class RiderRegistrationScreen extends StatefulWidget {
  static const String id = '/rider/register';
  const RiderRegistrationScreen({super.key});

  @override
  State<RiderRegistrationScreen> createState() => _RiderRegistrationScreenState();
}

class _RiderRegistrationScreenState extends State<RiderRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _licenseController = TextEditingController();
  final _plateController = TextEditingController();
  final _homeAddressController = TextEditingController();
  final _guarantorNameController = TextEditingController();
  final _guarantorPhoneController = TextEditingController();
  final _guarantorRelationshipController = TextEditingController();
  final _guarantorAddressController = TextEditingController();
  double _coverageLatitude = 4.8633;
  double _coverageLongitude = 7.0292;
  double _coverageRadiusKm = 5.0;
  String _coverageRouteDescription = 'Port Harcourt · Eneka Hub (5.0 km radius)';

  String _selectedVehicleType = 'Motorcycle';
  final List<String> _vehicleTypes = ['Motorcycle', 'Bicycle', 'Car', 'Van'];
  bool _isLoggedIn = false;
  bool _obscurePassword = true;

  File? _profileImageFile;
  String? _profileImageUrl;
  bool _isUploadingProfileImage = false;

  File? _driverLicenseFile;
  String? _driverLicenseUrl;
  bool _isUploadingDriverLicense = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initUserData());
  }

  void _initUserData() {
    final token = HiveClass.getToken();
    _isLoggedIn = token.isNotEmpty;
    if (_isLoggedIn) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final fullName = '${auth.firstName} ${auth.lastName}'.trim();
      if (fullName.isNotEmpty) {
        _nameController.text = fullName;
      }
      if (auth.phoneNumber.isNotEmpty) {
        _phoneController.text = auth.phoneNumber;
      }
      if (auth.email.isNotEmpty) {
        _emailController.text = auth.email;
      }
      if (_profileImageUrl == null && HiveClass.pictureExists()) {
        final pic = HiveClass.getPic();
        if (pic.isNotEmpty) {
          _profileImageUrl = pic;
        }
      }
      setState(() {});
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _licenseController.dispose();
    _plateController.dispose();
    _homeAddressController.dispose();
    _guarantorNameController.dispose();
    _guarantorPhoneController.dispose();
    _guarantorRelationshipController.dispose();
    _guarantorAddressController.dispose();

    super.dispose();
  }

  Future<void> _pickAndUploadImage({
    required bool isProfileImage,
    required ImageSource source,
  }) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;

      final file = File(picked.path);
      setState(() {
        if (isProfileImage) {
          _profileImageFile = file;
          _isUploadingProfileImage = true;
        } else {
          _driverLicenseFile = file;
          _isUploadingDriverLicense = true;
        }
      });

      final uploadedUrl = await UploadService.uploadImage(file);

      if (!mounted) return;
      setState(() {
        if (isProfileImage) {
          _isUploadingProfileImage = false;
          if (uploadedUrl != null) {
            _profileImageUrl = uploadedUrl;
          }
        } else {
          _isUploadingDriverLicense = false;
          if (uploadedUrl != null) {
            _driverLicenseUrl = uploadedUrl;
          }
        }
      });

      if (uploadedUrl == null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to upload image. Please try again.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (isProfileImage) {
          _isUploadingProfileImage = false;
        } else {
          _isUploadingDriverLicense = false;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error selecting image: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _showImageSourceActionSheet({required bool isProfileImage}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(FoamRadius.sheet)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: Icon(Icons.camera_alt_outlined, color: AppColors.primary),
              title: Text('Take Photo', style: FoamText.titleMd()),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUploadImage(isProfileImage: isProfileImage, source: ImageSource.camera);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: AppColors.primary),
              title: Text('Choose from Gallery', style: FoamText.titleMd()),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUploadImage(isProfileImage: isProfileImage, source: ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitRegistration() async {
    if (!_formKey.currentState!.validate()) return;

    if (_profileImageUrl == null || _profileImageUrl!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please upload an image of yourself (Profile Photo)'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_driverLicenseUrl == null || _driverLicenseUrl!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Please upload a photo of your Driver's License"),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final provider = Provider.of<RiderProvider>(context, listen: false);

    final success = await provider.register(
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim().isNotEmpty
          ? _emailController.text.trim()
          : null,
      password: _isLoggedIn
          ? (_passwordController.text.trim().isNotEmpty ? _passwordController.text.trim() : null)
          : _passwordController.text.trim(),
      profileImageUrl: _profileImageUrl,
      driverLicenseUrl: _driverLicenseUrl,
      vehicleType: _selectedVehicleType.toUpperCase(),
      vehiclePlate: _plateController.text.trim(),
      licenseNumber: _licenseController.text.trim().isNotEmpty
          ? _licenseController.text.trim()
          : null,
      homeAddress: _homeAddressController.text.trim(),
      guarantorName: _guarantorNameController.text.trim(),
      guarantorPhone: _guarantorPhoneController.text.trim(),
      guarantorRelationship: _guarantorRelationshipController.text.trim(),
      guarantorAddress: _guarantorAddressController.text.trim(),
      coverageLatitude: _coverageLatitude,
      coverageLongitude: _coverageLongitude,
      coverageRadiusKm: _coverageRadiusKm,
      coverageRoute: _coverageRouteDescription,
    );

    if (!mounted) return;

    if (success) {
      if (_isLoggedIn) {
        final auth = Provider.of<AuthProvider>(context, listen: false);
        auth.setRiderRegistered(true, status: 'PENDING');
      }
      _showPendingApprovalDialog();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Registration failed'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _showPendingApprovalDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allSheet),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.tertiary.withValues(alpha: 0.15),
                      borderRadius: FoamRadius.allMd,
                    ),
                    child: Icon(Icons.hourglass_top_rounded,
                        size: 22, color: AppColors.tertiary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Pending Approval',
                        style: FoamText.headlineMd(
                            color: AppColors.onSurface)),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                        text: 'Your rider application has been submitted with status '),
                    TextSpan(
                      text: 'PENDING',
                      style: FoamText.monoMd(color: AppColors.primary),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
                style: FoamText.bodyLg(color: AppColors.onSurface),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: FoamRadius.allXl,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Icon(Icons.verified_user_outlined,
                          size: 20, color: AppColors.tertiary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Foam Administrators must verify your vehicle details and license before order dispatch broadcasts become active.',
                        style: FoamText.bodyMd(
                            color: AppColors.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Material(
                color: Colors.transparent,
                borderRadius: FoamRadius.allMd,
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: AppColors.primaryGradient),
                    borderRadius: FoamRadius.allMd,
                  ),
                  child: InkWell(
                    borderRadius: FoamRadius.allMd,
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const RiderDashboardScreen()),
                      );
                    },
                    child: Container(
                      height: 52,
                      alignment: Alignment.center,
                      child: Text('Go to Rider Dashboard',
                          style:
                              FoamText.labelLg(color: AppColors.onPrimary)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<RiderProvider>(context);

    void goBack() {
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        navigator.pushNamedAndRemoveUntil(MainScreen.id, (route) => false);
      }
    }

    return FoamBackScope(
      onBackToHome: () {
        goBack();
        return true;
      },
      child: Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        leadingWidth: 56,
        leading: Center(
          child: Material(
            color: AppColors.surfaceContainerLow,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: goBack,
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(Icons.arrow_back, size: 20, color: AppColors.onSurfaceVariant),
              ),
            ),
          ),
        ),
        title: Text('Rider Onboarding', style: FoamText.titleLg()),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Join Foam Logistics Fleet', style: FoamText.displayLgMobile()),
                const SizedBox(height: 6),
                Text(
                  _isLoggedIn
                      ? 'Your account details are linked. Complete your vehicle & coverage information below to become a rider.'
                      : 'Register your vehicle and route coverage to start accepting delivery orders.',
                  style: FoamText.bodyMd(),
                ),
                const SizedBox(height: 24),

                // Vehicle Information Section
                _buildSectionHeader('Vehicle & Fleet Information'),
                const SizedBox(height: 12),
                _buildCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel('Vehicle Type'),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedVehicleType,
                        isExpanded: true,
                        icon: Icon(Icons.expand_more, color: AppColors.onSurfaceVariant),
                        decoration: _inputDecoration(hint: 'Select Vehicle Type'),
                        items: _vehicleTypes.map((type) {
                          return DropdownMenuItem<String>(
                            value: type,
                            child: Row(
                              children: [
                                Icon(_getVehicleIcon(type), size: 20, color: AppColors.primary),
                                const SizedBox(width: 8),
                                Text(type, style: FoamText.bodyLg()),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedVehicleType = val);
                        },
                      ),
                      const SizedBox(height: 16),
                      _fieldLabel('Vehicle Plate Number'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _plateController,
                        style: FoamText.monoMd(),
                        decoration: _inputDecoration(hint: 'e.g. ABJ-492-XY'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Enter vehicle plate number' : null,
                      ),
                      const SizedBox(height: 16),
                      _fieldLabel('Rider License Number (Optional)'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _licenseController,
                        style: FoamText.monoMd(),
                        decoration: _inputDecoration(hint: 'e.g. RDL-78219'),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                // Interactive Coverage Map & Radius Expander Section
                RiderCoverageMapWidget(
                  initialCenter: LatLng(_coverageLatitude, _coverageLongitude),
                  initialRadiusKm: _coverageRadiusKm,
                  height: 280,
                  showHeader: true,
                  onCoverageChanged: ({
                    required double latitude,
                    required double longitude,
                    required double radiusKm,
                    required String routeDescription,
                  }) {
                    _coverageLatitude = latitude;
                    _coverageLongitude = longitude;
                    _coverageRadiusKm = radiusKm;
                    _coverageRouteDescription = routeDescription;
                  },
                ),

                const SizedBox(height: 24),
                // Personal & Account Info
                _buildSectionHeader(_isLoggedIn ? 'Rider Account Details (Linked)' : 'Rider Account Details'),
                const SizedBox(height: 12),
                _buildCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel('Full Name'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _nameController,
                        style: FoamText.bodyLg(),
                        decoration: _inputDecoration(hint: 'e.g. Emeka Okafor'),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your full name' : null,
                      ),
                      const SizedBox(height: 16),
                      _fieldLabel('Phone Number (WhatsApp Active)'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        style: FoamText.bodyLg(),
                        decoration: _inputDecoration(hint: '+234 801 234 5678'),
                        validator: (v) => (v == null || v.trim().length < 10) ? 'Enter valid phone number' : null,
                      ),
                      const SizedBox(height: 16),
                      _fieldLabel(
                        _isLoggedIn ? 'Email Address (Locked to account)' : 'Email Address',
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _emailController,
                        readOnly: _isLoggedIn,
                        keyboardType: TextInputType.emailAddress,
                        style: FoamText.bodyLg(),
                        decoration: _inputDecoration(
                          hint: 'rider@example.com',
                          suffixIcon: _isLoggedIn
                              ? Tooltip(
                                  message: 'Email cannot be changed once linked to account',
                                  child: Icon(Icons.lock_outline, size: 18, color: AppColors.onSurfaceVariant),
                                )
                              : null,
                          helperText: _isLoggedIn ? 'Your account email cannot be changed' : null,
                        ),
                      ),
                      if (!_isLoggedIn) ...[
                        const SizedBox(height: 16),
                        _fieldLabel('Password'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          style: FoamText.bodyLg(),
                          decoration: _inputDecoration(
                            hint: '••••••••',
                            suffixIcon: IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                              icon: Icon(
                                _obscurePassword ? AppIcons.visibilityOff : AppIcons.visibility,
                                color: AppColors.onSurfaceVariant,
                                size: 20,
                              ),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                          validator: (v) => (v == null || v.length < 6) ? 'Password must be at least 6 characters' : null,
                        ),
                      ],
                      const SizedBox(height: 16),
                      _fieldLabel('Home Address'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _homeAddressController,
                        maxLines: 2,
                        style: FoamText.bodyLg(),
                        decoration: _inputDecoration(hint: 'e.g. 12 Woji Road, G.R.A Phase 2, Port Harcourt'),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your home address' : null,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                // Guarantor / Referee
                _buildGuarantorSection(),

                const SizedBox(height: 24),
                // Identity & Verification Documents
                _buildDocumentUploadSection(),

                const SizedBox(height: 32),
                // Submit Button
                _buildSubmitButton(provider),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: child,
    );
  }

  Widget _fieldLabel(String text) {
    return Text(text, style: FoamText.labelMd(color: AppColors.onSurface));
  }

  Widget _buildSubmitButton(RiderProvider provider) {
    return Container(
      width: double.infinity,
      height: 54,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: AppColors.primaryGradient),
        borderRadius: FoamRadius.allMd,
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: AppColors.onPrimary,
          surfaceTintColor: Colors.transparent,
          shadowColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
        ),
        onPressed: provider.isLoading ? null : _submitRegistration,
        child: provider.isLoading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.onPrimary),
              )
            : Text(
                'Submit Registration for Approval',
                style: FoamText.labelLg(color: AppColors.onPrimary),
              ),
      ),
    );
  }

  Widget _buildGuarantorSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Guarantor / Referee'),
        const SizedBox(height: 12),
        Text(
          'Provide a guarantor who can vouch for you. Foam may contact them during verification.',
          style: FoamText.bodyMd(),
        ),
        const SizedBox(height: 12),
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _fieldLabel('Guarantor Full Name'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _guarantorNameController,
                style: FoamText.bodyLg(),
                decoration: _inputDecoration(hint: 'e.g. Ngozi Okafor'),
                validator: (v) => (v == null || v.trim().isEmpty) ? "Enter your guarantor's full name" : null,
              ),
              const SizedBox(height: 16),
              _fieldLabel('Guarantor Phone Number'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _guarantorPhoneController,
                keyboardType: TextInputType.phone,
                style: FoamText.bodyLg(),
                decoration: _inputDecoration(hint: '+234 801 234 5678'),
                validator: (v) => (v == null || v.trim().length < 10) ? 'Enter a valid guarantor phone number' : null,
              ),
              const SizedBox(height: 16),
              _fieldLabel('Relationship to Rider'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _guarantorRelationshipController,
                style: FoamText.bodyLg(),
                decoration: _inputDecoration(hint: 'e.g. Brother, Friend, Colleague'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your relationship with the guarantor' : null,
              ),
              const SizedBox(height: 16),
              _fieldLabel('Guarantor Address'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _guarantorAddressController,
                maxLines: 2,
                style: FoamText.bodyLg(),
                decoration: _inputDecoration(hint: "e.g. 8 Rumuola Road, Port Harcourt"),
                validator: (v) => (v == null || v.trim().isEmpty) ? "Enter your guarantor's address" : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentUploadSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Identity & Verification Documents'),
        const SizedBox(height: 12),
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('1. Profile Photo', style: FoamText.titleMd()),
              const SizedBox(height: 4),
              Text(
                'A clear, well-lit photo of yourself for customer and vendor identification.',
                style: FoamText.bodyMd(),
              ),
              const SizedBox(height: 16),
              Center(child: _buildProfileAvatar()),
              const SizedBox(height: 12),
              Center(child: _buildProfileUploadButton()),
              const SizedBox(height: 20),
              Container(height: 1, color: AppColors.surfaceContainerLow),
              const SizedBox(height: 20),
              Text("2. Driver's License", style: FoamText.titleMd()),
              const SizedBox(height: 4),
              Text(
                "A clear photo or scan of your valid driver's license for compliance approval.",
                style: FoamText.bodyMd(),
              ),
              const SizedBox(height: 16),
              _buildLicenseUploadTile(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProfileAvatar() {
    final uploaded = _profileImageUrl != null && _profileImageUrl!.isNotEmpty;
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            shape: BoxShape.circle,
            border: Border.all(
              color: uploaded ? AppColors.primary : AppColors.primaryTint,
              width: 2.5,
            ),
          ),
          child: ClipOval(
            child: _isUploadingProfileImage
                ? Center(
                    child: SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.primary,
                      ),
                    ),
                  )
                : _profileImageFile != null
                    ? Image.file(_profileImageFile!, fit: BoxFit.cover)
                    : (uploaded)
                        ? Image.network(
                            _profileImageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.person,
                              size: 48,
                              color: AppColors.primary,
                            ),
                          )
                        : Icon(
                            Icons.person_outline,
                            size: 48,
                            color: AppColors.primary,
                          ),
          ),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: InkWell(
            onTap: _isUploadingProfileImage
                ? null
                : () => _showImageSourceActionSheet(isProfileImage: true),
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.camera_alt, size: 16, color: AppColors.onPrimary),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileUploadButton() {
    final uploaded = _profileImageUrl != null && _profileImageUrl!.isNotEmpty;
    return InkWell(
      onTap: _isUploadingProfileImage
          ? null
          : () => _showImageSourceActionSheet(isProfileImage: true),
      borderRadius: FoamRadius.allMd,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: uploaded ? AppColors.secondaryContainer : AppColors.primaryTint,
          borderRadius: FoamRadius.allMd,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              uploaded ? Icons.check_circle : Icons.upload_file,
              size: 18,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            Text(
              _isUploadingProfileImage
                  ? 'Uploading photo...'
                  : (uploaded ? 'Change Profile Photo' : 'Upload Profile Photo'),
              style: FoamText.labelMd(color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLicenseUploadTile() {
    final uploaded = _driverLicenseUrl != null && _driverLicenseUrl!.isNotEmpty;
    return InkWell(
      onTap: _isUploadingDriverLicense
          ? null
          : () => _showImageSourceActionSheet(isProfileImage: false),
      borderRadius: FoamRadius.allXl,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: uploaded ? AppColors.secondaryContainer : AppColors.surfaceContainerLow,
          borderRadius: FoamRadius.allXl,
        ),
        child: _isUploadingDriverLicense
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('Uploading driver license...', style: FoamText.bodyMd()),
                ],
              )
            : Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: FoamRadius.allMd,
                    ),
                    child: _driverLicenseFile != null
                        ? ClipRRect(
                            borderRadius: FoamRadius.allMd,
                            child: Image.file(_driverLicenseFile!, fit: BoxFit.cover),
                          )
                        : Icon(
                            uploaded ? Icons.assignment_turned_in_outlined : Icons.badge_outlined,
                            color: AppColors.primary,
                            size: 24,
                          ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          uploaded ? "Driver's License Uploaded" : "Upload Driver's License",
                          style: FoamText.titleMd(),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          uploaded
                              ? 'Tap to replace photo or document'
                              : 'Take a photo or choose from gallery',
                          style: FoamText.bodyMd(),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.upload, color: AppColors.primary),
                ],
              ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(title, style: FoamText.titleMd());
  }

  IconData _getVehicleIcon(String type) {
    switch (type.toLowerCase()) {
      case 'bicycle':
        return Icons.pedal_bike;
      case 'car':
        return Icons.directions_car;
      case 'van':
        return Icons.local_shipping;
      case 'motorcycle':
      default:
        return Icons.two_wheeler;
    }
  }

  InputDecoration _inputDecoration({required String hint, Widget? suffixIcon, String? helperText}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
      suffixIcon: suffixIcon,
      helperText: helperText,
      helperStyle: FoamText.labelMd(color: AppColors.onSurfaceVariant),
      filled: true,
      fillColor: AppColors.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
    );
  }
}
