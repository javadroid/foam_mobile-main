import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/core/services/location_service.dart';
import 'package:foam_mobile/core/services/upload_service.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/service_provider/controller/service_provider_provider.dart';
import 'package:foam_mobile/feature/vendor/models/vendor_models.dart';
import 'package:foam_mobile/feature/vendor/onboarding/vendor_pending_verification_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/app_fullscreen_loader.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class SPRegistrationScreen extends StatefulWidget {
  static const String id = '/service_provider/register';

  const SPRegistrationScreen({super.key});

  @override
  State<SPRegistrationScreen> createState() => _SPRegistrationScreenState();
}

class _SPRegistrationScreenState extends State<SPRegistrationScreen> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();

  int _currentStep = 0; // 0: Account & Business Info, 1: Documents, 2: Payout Bank

  // Step 0 Controllers
  final _businessNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoggedIn = false;

  // Coverage Areas (first entry is the primary area saved on the provider)
  final List<Map<String, dynamic>> _coverageAreas = [
    {
      'label': 'Lekki / Victoria Island, Lagos',
      'latitude': 6.4474,
      'longitude': 3.4723,
      'radiusKm': 5.0,
      'isDefault': true,
    },
  ];
  bool _isDetectingLocation = false;
  int _activeCoverageIndex = 0;

  // Coverage location search
  final TextEditingController _coverageSearchController = TextEditingController();
  final FocusNode _coverageSearchFocusNode = FocusNode();
  Timer? _coverageSearchDebounce;
  List<AddressSuggestion> _coverageSuggestions = <AddressSuggestion>[];
  bool _isSearchingCoverage = false;
  bool _showCoverageSuggestions = false;
  String? _lastSelectedCoverageAddress;

  /// Existing `operatingHours` from the profile, preserved when saving coverage areas.
  Map<String, dynamic>? _existingOperatingHours;

  // Service Offerings
  int _offeringsVersion = 0;
  int _customOfferingSeq = 0;
  late List<Map<String, dynamic>> _offerings = _defaultOfferings();

  static const Map<String, String> _pricingUnits = {
    'per_job': 'Per job',
    'per_room': 'Per room',
    'per_hour': 'Per hour',
  };

  static List<Map<String, dynamic>> _defaultOfferings() => [
        {
          'key': 'default-1',
          'name': 'Standard Cleaning',
          'description': 'Dusting, sweeping, mopping, bathroom & kitchen sanitize',
          'priceRangeMin': 15000.0,
          'priceRangeMax': 25000.0,
          'pricingUnit': 'per_job',
          'selected': true,
        },
        {
          'key': 'default-2',
          'name': 'Deep Cleaning',
          'description': 'Intensive scrubbing, tile descaling, cabinets & appliances',
          'priceRangeMin': 30000.0,
          'priceRangeMax': 60000.0,
          'pricingUnit': 'per_job',
          'selected': true,
        },
        {
          'key': 'default-3',
          'name': 'Post-Construction Cleaning',
          'description': 'Debris cleanup, paint spot removal, cement dust scrubbing',
          'priceRangeMin': 50000.0,
          'priceRangeMax': 120000.0,
          'pricingUnit': 'per_job',
          'selected': false,
        },
        {
          'key': 'default-4',
          'name': 'Upholstery & Carpet Steam Clean',
          'description': 'Sofa, mattress, and carpet sanitization & stain removal',
          'priceRangeMin': 20000.0,
          'priceRangeMax': 45000.0,
          'pricingUnit': 'per_room',
          'selected': false,
        },
      ];

  // Step 1 Documents
  final ImagePicker _picker = ImagePicker();
  bool _isUploadingDoc = false;
  String _cacDocUrl = '';
  String _cacFileName = '';
  String _idDocUrl = '';
  String _idFileName = '';
  String _proofOfAddressUrl = '';
  String _addressFileName = '';

  // Step 2 Bank Details
  PaystackBankModel? _selectedBank;
  final _accountNumberController = TextEditingController();
  bool _isResolvingAccount = false;
  String _resolvedAccountName = '';
  String? _resolveError;
  bool _isAgreed = false;

  bool _isSavingDraft = false;
  String? _stepError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initDraft());
  }

  Future<void> _initDraft() async {
    try {
      if (Hive.isBoxOpen('foam')) {
        _isLoggedIn = HiveClass.getToken().isNotEmpty;
      }
    } catch (_) {
      _isLoggedIn = false;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final sp = Provider.of<ServiceProviderProvider>(context, listen: false);

    if (_isLoggedIn) {
      await sp.fetchProfile();
    }

    if (!mounted) return;

    final profile = sp.profile;
    if (profile != null) {
      _businessNameController.text = profile.businessName;
      if (profile.description != null) {
        _descriptionController.text = profile.description!;
      }
      _coverageAreas[0]['latitude'] = profile.coverageLatitude;
      _coverageAreas[0]['longitude'] = profile.coverageLongitude;
      _coverageAreas[0]['radiusKm'] = profile.coverageRadiusKm;
      _existingOperatingHours = profile.operatingHours;
      final savedAreas = profile.extraCoverageAreas;
      for (final area in savedAreas) {
        _coverageAreas.add({
          'label': (area['label'] as String?) ?? '',
          'latitude': (area['latitude'] as num?)?.toDouble() ?? profile.coverageLatitude,
          'longitude': (area['longitude'] as num?)?.toDouble() ?? profile.coverageLongitude,
          'radiusKm': (area['radiusKm'] as num?)?.toDouble() ?? 5.0,
          'isDefault': false,
        });
      }
      if (profile.cacDocUrl != null && profile.cacDocUrl!.isNotEmpty) {
        _cacDocUrl = profile.cacDocUrl!;
        _cacFileName = 'cac-document';
      }
      if (profile.idDocUrl != null && profile.idDocUrl!.isNotEmpty) {
        _idDocUrl = profile.idDocUrl!;
        _idFileName = 'owner-id';
      }
      if (profile.proofOfAddressUrl != null && profile.proofOfAddressUrl!.isNotEmpty) {
        _proofOfAddressUrl = profile.proofOfAddressUrl!;
        _addressFileName = 'proof-of-address';
      }
      if (profile.bankAccountNumber != null && profile.bankAccountNumber!.isNotEmpty) {
        _accountNumberController.text = profile.bankAccountNumber!;
        _resolvedAccountName = profile.bankAccountName ?? '';
      }
      if (profile.offerings.isNotEmpty) {
        for (final saved in profile.offerings) {
          final matchIndex = _offerings.indexWhere(
            (o) => (o['name'] as String).toLowerCase() == saved.name.toLowerCase(),
          );
          if (matchIndex >= 0) {
            final off = _offerings[matchIndex];
            off['selected'] = true;
            off['description'] = saved.description ?? off['description'];
            off['priceRangeMin'] = saved.priceRangeMin;
            off['priceRangeMax'] = saved.priceRangeMax ?? off['priceRangeMax'];
            off['pricingUnit'] = saved.pricingUnit;
          } else {
            _offerings.add({
              'key': _newOfferingKey(),
              'name': saved.name,
              'description': saved.description ?? '',
              'priceRangeMin': saved.priceRangeMin,
              'priceRangeMax': saved.priceRangeMax ?? saved.priceRangeMin,
              'pricingUnit': saved.pricingUnit,
              'selected': true,
            });
          }
        }
        for (final off in _offerings) {
          if (!profile.offerings.any(
              (s) => s.name.toLowerCase() == (off['name'] as String).toLowerCase())) {
            off['selected'] = false;
          }
        }
      }
    } else if (auth.businessName.isNotEmpty) {
      _businessNameController.text = auth.businessName;
    }

    if (auth.firstName.isNotEmpty || auth.lastName.isNotEmpty) {
      _ownerNameController.text = '${auth.firstName} ${auth.lastName}'.trim();
    }

    final phone = auth.phoneNumber;
    if (phone.isNotEmpty) {
      if (phone.startsWith('+234')) {
        _phoneController.text = phone.substring(4);
      } else if (phone.startsWith('0')) {
        _phoneController.text = phone.substring(1);
      } else {
        _phoneController.text = phone;
      }
    }

    if (auth.email.isNotEmpty) {
      _emailController.text = auth.email;
    }

    final banks = await sp.fetchPaystackBanks();
    if (mounted && banks.isNotEmpty) {
      if (profile?.bankCode != null && profile!.bankCode!.isNotEmpty) {
        _selectedBank = banks.firstWhere(
          (b) => b.code == profile.bankCode,
          orElse: () => banks.first,
        );
      } else {
        _selectedBank = banks.firstWhere(
          (b) => b.name.toLowerCase().contains('guaranty') || b.code == '058',
          orElse: () => banks.first,
        );
      }
    }

    int resumeStep = 0;
    if (profile != null) {
      final hasDocs = _cacDocUrl.isNotEmpty || _idDocUrl.isNotEmpty || _proofOfAddressUrl.isNotEmpty;
      if (hasDocs) {
        resumeStep = 2;
      } else {
        resumeStep = 1;
      }
    }

    setState(() {
      _currentStep = resumeStep;
    });
  }

  @override
  void dispose() {
    _coverageSearchDebounce?.cancel();
    _coverageSearchController.dispose();
    _coverageSearchFocusNode.dispose();
    _businessNameController.dispose();
    _ownerNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _descriptionController.dispose();
    _accountNumberController.dispose();
    super.dispose();
  }

  String _formatPhone(String raw) {
    if (raw.isEmpty) return '';
    if (raw.startsWith('+234')) return raw;
    if (raw.startsWith('0')) return '+234${raw.substring(1)}';
    return '+234$raw';
  }

  List<Map<String, dynamic>> _selectedOfferingsPayload() {
    return _offerings
        .where((o) => o['selected'] == true && (o['name'] as String).trim().isNotEmpty)
        .map((o) => {
              'name': (o['name'] as String).trim(),
              'description': o['description'],
              'priceRangeMin': o['priceRangeMin'],
              'priceRangeMax': o['priceRangeMax'],
              'pricingUnit': o['pricingUnit'],
            })
        .toList();
  }

  String _newOfferingKey() => 'custom-${_customOfferingSeq++}';

  void _toggleOffering(String key, bool selected) {
    setState(() {
      final offering = _offerings.firstWhere((o) => o['key'] == key);
      offering['selected'] = selected;
    });
  }

  void _updateOfferingField(String key, String field, dynamic value) {
    final offering = _offerings.firstWhere((o) => o['key'] == key);
    offering[field] = value;
  }

  void _addOffering() {
    setState(() {
      _offerings.add({
        'key': _newOfferingKey(),
        'name': '',
        'description': '',
        'priceRangeMin': 0.0,
        'priceRangeMax': 0.0,
        'pricingUnit': 'per_job',
        'selected': true,
      });
      _offeringsVersion++;
    });
  }

  void _removeOffering(String key) {
    setState(() {
      _offerings.removeWhere((o) => o['key'] == key);
      _offeringsVersion++;
    });
  }

  void _resetOfferingsToDefaults() {
    setState(() {
      _offerings = _defaultOfferings();
      _offeringsVersion++;
    });
  }

  double _sliderMaxFor(double radius) => radius > 50.0 ? (radius / 10).ceil() * 10 + 10 : 50.0;

  Map<String, dynamic> get _primaryCoverageArea => _coverageAreas.first;

  /// Extra coverage areas beyond the primary one, persisted in `operatingHours`.
  List<Map<String, dynamic>> get _extraCoverageAreas =>
      _coverageAreas.length > 1 ? _coverageAreas.sublist(1) : <Map<String, dynamic>>[];

  void _addCoverageArea() {
    final primary = _primaryCoverageArea;
    setState(() {
      _coverageAreas.add({
        'label': '',
        'latitude': primary['latitude'],
        'longitude': primary['longitude'],
        'radiusKm': 5.0,
        'isDefault': false,
      });
      _activeCoverageIndex = _coverageAreas.length - 1;
    });
  }

  void _removeCoverageArea(int index) {
    if (_coverageAreas.length <= 1) return;
    setState(() {
      _coverageAreas.removeAt(index);
      if (_activeCoverageIndex >= _coverageAreas.length) {
        _activeCoverageIndex = _coverageAreas.length - 1;
      }
    });
  }

  void _onCoverageSearchChanged(String query) {
    final String trimmed = query.trim();
    if (_lastSelectedCoverageAddress != null && trimmed == _lastSelectedCoverageAddress) {
      return;
    }
    _lastSelectedCoverageAddress = null;
    _coverageSearchDebounce?.cancel();

    if (trimmed.length < 2) {
      setState(() {
        _coverageSuggestions = <AddressSuggestion>[];
        _isSearchingCoverage = false;
        _showCoverageSuggestions = false;
      });
      return;
    }

    _coverageSearchDebounce = Timer(const Duration(milliseconds: 280), () async {
      setState(() => _isSearchingCoverage = true);
      final results = await LocationService.searchAddressSuggestions(trimmed);
      if (!mounted) return;
      setState(() {
        _coverageSuggestions = results;
        _isSearchingCoverage = false;
        _showCoverageSuggestions = results.isNotEmpty;
      });
    });
  }

  Future<void> _selectCoverageSuggestion(AddressSuggestion suggestion) async {
    _coverageSearchFocusNode.unfocus();
    setState(() {
      _showCoverageSuggestions = false;
      _coverageSuggestions = <AddressSuggestion>[];
      _isSearchingCoverage = true;
    });

    _coverageSearchController.text =
        suggestion.fullAddress.isNotEmpty ? suggestion.fullAddress : suggestion.title;
    _lastSelectedCoverageAddress = _coverageSearchController.text;

    final details = await LocationService.resolveSuggestionDetails(suggestion);
    if (!mounted) return;

    setState(() {
      _isSearchingCoverage = false;
      if (details.latitude != 0 && details.longitude != 0) {
        final area = _coverageAreas[_activeCoverageIndex];
        area['latitude'] = details.latitude;
        area['longitude'] = details.longitude;
        area['label'] = details.formattedAddress.isNotEmpty
            ? details.formattedAddress
            : _coverageSearchController.text;
      }
    });

    if (details.latitude == 0 && details.longitude == 0) {
      _showSnack('Could not locate that address. Try another search.', isError: true);
    }
  }

  String _parseApiError(http.Response res, {String fallback = 'An unexpected error occurred'}) {
    try {
      if (res.body.trim().isEmpty) return fallback;
      final dynamic data = jsonDecode(res.body.trim());
      if (data is Map) {
        if (data['errors'] is List && (data['errors'] as List).isNotEmpty) {
          return (data['errors'] as List)
              .map((e) => e is Map ? (e['message'] ?? e['msg'] ?? e['error'] ?? '').toString() : e.toString())
              .where((s) => s.isNotEmpty)
              .join('\n');
        }
        if (data['error'] is String && (data['error'] as String).trim().isNotEmpty) {
          return data['error'] as String;
        }
        if (data['message'] is String && (data['message'] as String).trim().isNotEmpty) {
          return data['message'] as String;
        }
      }
    } catch (_) {}
    return fallback;
  }

  void _showSnack(String msg, {bool isError = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                msg,
                style: FoamText.labelMd(color: AppColors.onPrimary),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? AppColors.error : AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allSm),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _detectLocation([int? index]) async {
    setState(() => _isDetectingLocation = true);
    final result = await LocationService.autoDetectLocation();
    if (!mounted) return;
    setState(() {
      _isDetectingLocation = false;
      if (result != null) {
        final area = _coverageAreas[index ?? _activeCoverageIndex];
        area['latitude'] = result.latitude;
        area['longitude'] = result.longitude;
        area['label'] = result.formattedAddress;
      }
    });
    if (result != null) {
      _showSnack('Coverage base updated to ${result.formattedAddress}');
    }
  }

  Future<void> _saveDraftAndExit() async {
    setState(() => _isSavingDraft = true);
    final sp = Provider.of<ServiceProviderProvider>(context, listen: false);
    final names = _ownerNameController.text.trim().split(RegExp(r'\s+'));
    final firstName = names.isNotEmpty ? names.first : '';
    final lastName = names.length > 1 ? names.sublist(1).join(' ') : '';

    if (_isLoggedIn) {
      await sp.saveOnboardingDraft(
        businessName: _businessNameController.text.trim().isNotEmpty
            ? _businessNameController.text.trim()
            : null,
        description: _descriptionController.text.trim(),
        firstName: firstName.isNotEmpty ? firstName : null,
        lastName: lastName.isNotEmpty ? lastName : null,
        phone: _phoneController.text.trim().isNotEmpty
            ? _formatPhone(_phoneController.text.trim())
            : null,
        coverageLatitude: _primaryCoverageArea['latitude'] as double,
        coverageLongitude: _primaryCoverageArea['longitude'] as double,
        coverageRadiusKm: _primaryCoverageArea['radiusKm'] as double,
        operatingHours: {
          ...?_existingOperatingHours,
          'coverageAreas': _extraCoverageAreas,
        },
        cacDocUrl: _cacDocUrl.isNotEmpty ? _cacDocUrl : null,
        idDocUrl: _idDocUrl.isNotEmpty ? _idDocUrl : null,
        proofOfAddressUrl: _proofOfAddressUrl.isNotEmpty ? _proofOfAddressUrl : null,
        offerings: _selectedOfferingsPayload(),
        isFinalSubmit: false,
      );
    }

    if (!mounted) return;
    setState(() => _isSavingDraft = false);
    _showSnack('Draft saved. You can continue onboarding anytime.');
    Navigator.pop(context);
  }

  // --- Step 0 Action ---
  Future<void> _handleStep0Submit() async {
    final businessName = _businessNameController.text.trim();
    final ownerName = _ownerNameController.text.trim();
    final rawPhone = _phoneController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final offerings = _selectedOfferingsPayload();

    if (businessName.isEmpty) {
      const err = 'Please enter your business or trade name';
      setState(() => _stepError = err);
      _showSnack(err, isError: true);
      return;
    }
    if (ownerName.isEmpty) {
      const err = "Please enter the owner's full name";
      setState(() => _stepError = err);
      _showSnack(err, isError: true);
      return;
    }
    if (rawPhone.isEmpty) {
      const err = 'Please enter your phone number';
      setState(() => _stepError = err);
      _showSnack(err, isError: true);
      return;
    }
    if (offerings.isEmpty) {
      const err = 'Please select at least one cleaning service offering';
      setState(() => _stepError = err);
      _showSnack(err, isError: true);
      return;
    }

    final phone = _formatPhone(rawPhone);
    final names = ownerName.split(RegExp(r'\s+'));
    final firstName = names.first;
    final lastName = names.length > 1 ? names.sublist(1).join(' ') : 'Partner';

    if (!_isLoggedIn) {
      if (email.isEmpty || !email.contains('@')) {
        const err = 'Please enter a valid email address';
        setState(() => _stepError = err);
        _showSnack(err, isError: true);
        return;
      }
      if (password.length < 6) {
        const err = 'Password must be at least 6 characters';
        setState(() => _stepError = err);
        _showSnack(err, isError: true);
        return;
      }

      AppFullScreenLoader.show(
        context,
        message: 'Creating provider account...',
        subtitle: 'Setting up your profile',
      );

      try {
        final res = await http.post(
          Uri.parse('${Constants.url}/api/auth/register'),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'firstName': firstName,
            'lastName': lastName,
            'email': email,
            'phone': phone,
            'password': password,
            'businessName': businessName,
            'role': 'SERVICE_PROVIDER',
          }),
        );

        if (!mounted) return;
        AppFullScreenLoader.hide(context);

        if (res.statusCode == 200 || res.statusCode == 201) {
          final data = jsonDecode(res.body);
          if (data['token'] != null) {
            HiveClass.insertToken(data['token']);
            _isLoggedIn = true;
          }

          final authProvider = Provider.of<AuthProvider>(context, listen: false);
          authProvider.fillAuth(
            firstName,
            lastName,
            '',
            email,
            phone,
            role: 'SERVICE_PROVIDER',
            businessName: businessName,
          );
        } else {
          final errorMsg = _parseApiError(res, fallback: 'Registration failed. Please check your details.');
          setState(() => _stepError = errorMsg);
          _showSnack(errorMsg, isError: true);
          return;
        }
      } catch (e) {
        if (!mounted) return;
        AppFullScreenLoader.hide(context);
        final errorMsg = 'Unable to reach server: $e';
        setState(() => _stepError = errorMsg);
        _showSnack(errorMsg, isError: true);
        return;
      }
    }

    if (!mounted) return;
    AppFullScreenLoader.show(
      context,
      message: 'Saving service profile...',
      subtitle: 'Updating coverage & offerings',
    );

    final sp = Provider.of<ServiceProviderProvider>(context, listen: false);
    try {
      final success = await sp.saveOnboardingDraft(
        businessName: businessName,
        description: _descriptionController.text.trim(),
        firstName: firstName,
        lastName: lastName,
        phone: phone,
        coverageLatitude: _primaryCoverageArea['latitude'] as double,
        coverageLongitude: _primaryCoverageArea['longitude'] as double,
        coverageRadiusKm: _primaryCoverageArea['radiusKm'] as double,
        operatingHours: {
          ...?_existingOperatingHours,
          'coverageAreas': _extraCoverageAreas,
        },
        offerings: offerings,
        isFinalSubmit: false,
      );

      if (!mounted) return;

      if (success) {
        setState(() {
          _stepError = null;
          _currentStep = 1;
        });
        _showSnack('Profile saved! Now upload verification documents.');
      } else {
        final err = sp.lastError ?? 'Failed to save business details. Please try again.';
        setState(() => _stepError = err);
        _showSnack(err, isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      const err = 'Could not save your business details. Please check your connection and try again.';
      setState(() => _stepError = err);
      _showSnack(err, isError: true);
    } finally {
      if (mounted) AppFullScreenLoader.hide(context);
    }
  }

  // --- Step 1 Action (Documents) ---
  Future<void> _pickAndUploadDoc(String docType) async {
    try {
      final XFile? file = await _picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;

      setState(() {
        _isUploadingDoc = true;
        _stepError = null;
      });

      final uploadUrl = await UploadService.uploadImage(File(file.path));
      if (!mounted) return;

      if (uploadUrl == null || uploadUrl.isEmpty) {
        setState(() {
          _isUploadingDoc = false;
          _stepError = 'Failed to upload ${file.name}. Please try again.';
        });
        _showSnack(_stepError!, isError: true);
        return;
      }

      setState(() {
        if (docType == 'CAC') {
          _cacDocUrl = uploadUrl;
          _cacFileName = file.name;
        } else if (docType == 'OWNER_ID') {
          _idDocUrl = uploadUrl;
          _idFileName = file.name;
        } else if (docType == 'ADDRESS') {
          _proofOfAddressUrl = uploadUrl;
          _addressFileName = file.name;
        }
      });

      final sp = Provider.of<ServiceProviderProvider>(context, listen: false);
      final saved = await sp.saveOnboardingDraft(
        cacDocUrl: _cacDocUrl.isNotEmpty ? _cacDocUrl : null,
        idDocUrl: _idDocUrl.isNotEmpty ? _idDocUrl : null,
        proofOfAddressUrl: _proofOfAddressUrl.isNotEmpty ? _proofOfAddressUrl : null,
      );

      if (!mounted) return;
      setState(() => _isUploadingDoc = false);

      if (saved) {
        _showSnack('${file.name} uploaded and saved');
      } else {
        _showSnack(
          'Uploaded, but failed to sync: ${sp.lastError ?? "Network error"}',
          isError: true,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploadingDoc = false;
          _stepError = 'Upload failed: $e';
        });
      }
      _showSnack('Upload failed: $e', isError: true);
    }
  }

  void _handleStep1Submit() {
    if (_cacDocUrl.isEmpty && _idDocUrl.isEmpty && _proofOfAddressUrl.isEmpty) {
      const err = 'Please upload at least one verification document to proceed';
      setState(() => _stepError = err);
      _showSnack(err, isError: true);
      return;
    }

    setState(() {
      _stepError = null;
      _currentStep = 2;
    });
  }

  // --- Step 2 Action (Payout Bank) ---
  void _onAccountNumberChanged(String val) {
    if (_stepError != null) setState(() => _stepError = null);
    final clean = val.replaceAll(' ', '');
    if (clean.length == 10 && _selectedBank != null) {
      _resolveAccount(clean, _selectedBank!.code);
    } else if (_resolvedAccountName.isNotEmpty || _isResolvingAccount || _resolveError != null) {
      setState(() {
        _isResolvingAccount = false;
        _resolvedAccountName = '';
        _resolveError = null;
      });
    }
  }

  Future<void> _resolveAccount(String accNumber, String bankCode) async {
    setState(() {
      _isResolvingAccount = true;
      _resolvedAccountName = '';
      _resolveError = null;
    });

    final sp = Provider.of<ServiceProviderProvider>(context, listen: false);
    final name = await sp.resolvePaystackAccount(
      accountNumber: accNumber,
      bankCode: bankCode,
    );

    if (!mounted) return;

    if (name != null && name.isNotEmpty) {
      setState(() {
        _isResolvingAccount = false;
        _resolvedAccountName = name;
        _resolveError = null;
      });
    } else {
      setState(() {
        _isResolvingAccount = false;
        _resolvedAccountName = '';
        _resolveError = sp.lastResolveError ?? 'Could not verify account details.';
      });
    }
  }

  Future<void> _handleStep2Submit() async {
    FocusScope.of(context).unfocus();
    final cleanAcc = _accountNumberController.text.replaceAll(' ', '');
    if (_selectedBank == null) {
      const err = 'Please select your payout bank';
      setState(() => _stepError = err);
      _showSnack(err, isError: true);
      return;
    }
    if (cleanAcc.length != 10) {
      const err = 'Please enter a valid 10-digit account number';
      setState(() => _stepError = err);
      _showSnack(err, isError: true);
      return;
    }
    if (_resolveError != null && _resolvedAccountName.isEmpty) {
      final err = _resolveError ?? 'Please verify your bank account details';
      setState(() => _stepError = err);
      _showSnack(err, isError: true);
      return;
    }
    if (!_isAgreed) {
      const err = 'Please agree to the service provider terms to proceed';
      setState(() => _stepError = err);
      _showSnack(err, isError: true);
      return;
    }

    AppFullScreenLoader.show(
      context,
      message: 'Submitting application...',
      subtitle: 'Sending your documents & bank details for verification',
    );

    final sp = Provider.of<ServiceProviderProvider>(context, listen: false);
    final accountName = _resolvedAccountName.isNotEmpty ? _resolvedAccountName : 'Verified Account';

    try {
      final success = await sp.saveOnboardingDraft(
        bankName: _selectedBank!.name,
        bankCode: _selectedBank!.code,
        bankAccountNumber: cleanAcc,
        bankAccountName: accountName,
        isFinalSubmit: true,
      );

      if (!mounted) return;

      if (success) {
        _showSnack('Application submitted for review!');
        Navigator.pushReplacementNamed(context, VendorPendingVerificationScreen.id);
      } else {
        final err = sp.lastError ?? 'Submission failed. Please try again.';
        setState(() => _stepError = err);
        _showSnack(err, isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      const err = 'Could not submit your application. Please check your connection and try again.';
      setState(() => _stepError = err);
      _showSnack(err, isError: true);
    } finally {
      if (mounted) AppFullScreenLoader.hide(context);
    }
  }

  void _showBankPickerSheet(List<PaystackBankModel> banks) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SPBankPickerSheet(
        banks: banks,
        selectedBank: _selectedBank,
        onBankSelected: (bank) {
          setState(() => _selectedBank = bank);
          final clean = _accountNumberController.text.replaceAll(' ', '');
          if (clean.length == 10) {
            _resolveAccount(clean, bank.code);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sp = Provider.of<ServiceProviderProvider>(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_currentStep > 0) {
          setState(() {
            _stepError = null;
            _currentStep--;
          });
        } else {
          _saveDraftAndExit();
        }
      },
      child: ScaffoldMessenger(
        key: _scaffoldKey,
        child: Scaffold(
          backgroundColor: _currentStep == 0
              ? AppColors.surfaceContainerLowest
              : AppColors.surface,
          body: SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_stepError != null) _buildErrorBanner(_stepError!),
                        _currentStep == 0
                            ? _buildStep0AccountAndBusiness()
                            : _currentStep == 1
                                ? _buildStep1Documents()
                                : _buildStep2PayoutBank(sp),
                        const SizedBox(height: 24),
                      ],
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

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Material(
            color: _currentStep == 0
                ? AppColors.surfaceContainerLow
                : AppColors.surfaceContainerLowest,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                if (_currentStep > 0) {
                  setState(() {
                    _stepError = null;
                    _currentStep--;
                  });
                } else {
                  _saveDraftAndExit();
                }
              },
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  Icons.arrow_back_rounded,
                  size: 20,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ),
          TextButton(
            onPressed: _isSavingDraft ? null : _saveDraftAndExit,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Save Draft',
              style: FoamText.labelMd(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: FoamRadius.all,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, size: 20, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: FoamText.labelMd(color: AppColors.onErrorContainer),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => setState(() => _stepError = null),
            child: const Icon(Icons.close_rounded, size: 18, color: AppColors.onErrorContainer),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar({required int activeStep}) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 4,
            decoration: BoxDecoration(
              color: activeStep >= 2 ? AppColors.primary : AppColors.outlineVariant,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // STEP 0: ACCOUNT, BUSINESS, COVERAGE & SERVICES
  // ==========================================
  Widget _buildStep0AccountAndBusiness() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'FOAM FOR SERVICES',
          style: FoamText.labelMd(color: AppColors.primary),
        ),
        const SizedBox(height: 4),
        Text(
          'Create provider account',
          style: FoamText.displayLgMobile(),
        ),
        const SizedBox(height: 4),
        Text(
          _isLoggedIn
              ? 'Offer cleaning services in your coverage area. Update your details below to continue.'
              : "Offer cleaning services in your area. We'll verify your business before you go live.",
          style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 24),

        _buildLabeledField(
          label: 'Business / Trade name',
          controller: _businessNameController,
          hint: 'e.g. Sparkle Home Care',
        ),
        const SizedBox(height: 16),
        _buildLabeledField(
          label: "Owner's full name",
          controller: _ownerNameController,
          hint: 'e.g. Ada Okafor',
        ),
        const SizedBox(height: 16),
        _buildLabeledField(
          label: 'Email address',
          controller: _emailController,
          hint: 'name@email.com',
          keyboardType: TextInputType.emailAddress,
          readOnly: _isLoggedIn,
          suffixIcon: _isLoggedIn
              ? const Tooltip(
                  message: 'Email locked to current account',
                  child: Icon(Icons.lock_outline, size: 20, color: AppColors.onSurfaceVariant),
                )
              : null,
        ),
        const SizedBox(height: 16),
        _buildPhoneField(),
        const SizedBox(height: 16),

        if (!_isLoggedIn) ...[
          _buildLabeledField(
            label: 'Password',
            controller: _passwordController,
            hint: 'At least 6 characters',
            obscureText: _obscurePassword,
            suffixIcon: IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              icon: Icon(
                _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: AppColors.onSurfaceVariant,
                size: 20,
              ),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
          const SizedBox(height: 16),
        ] else ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: FoamRadius.all,
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded, size: 20, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Logged in with verified Foam account.',
                    style: FoamText.labelMd(color: AppColors.onSurface),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // About Services
        Text(
          'About your services (optional)',
          style: FoamText.labelMd(color: AppColors.onSurface),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: FoamRadius.all,
          ),
          child: TextField(
            controller: _descriptionController,
            maxLines: 2,
            style: FoamText.bodyMd(color: AppColors.onSurface),
            decoration: InputDecoration(
              hintText: 'Describe house, office, or deep cleaning specialties...',
              hintStyle: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Operating Coverage Areas
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'Operating Coverage Areas',
                style: FoamText.titleMd(),
              ),
            ),
            TextButton.icon(
              onPressed: _addCoverageArea,
              icon: const Icon(Icons.add_rounded, size: 16, color: AppColors.primary),
              label: Text(
                'Add area',
                style: FoamText.labelMd(color: AppColors.primary),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildCoverageSearchField(),
        if (_showCoverageSuggestions) _buildCoverageSuggestions(),
        const SizedBox(height: 12),
        ...List.generate(_coverageAreas.length, _buildCoverageAreaCard),

        const SizedBox(height: 24),

        // Service Offerings
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'Services Offered & Rates',
                style: FoamText.titleMd(),
              ),
            ),
            TextButton(
              onPressed: _resetOfferingsToDefaults,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Reset defaults',
                style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Tick the services you offer, adjust your rates, or add your own.',
          style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        ..._offerings.map(_buildOfferingCard),
        const SizedBox(height: 4),
        InkWell(
          onTap: _addOffering,
          borderRadius: FoamRadius.all,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              borderRadius: FoamRadius.all,
              border: Border.all(color: AppColors.primary),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.add_rounded, size: 20, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  'Add a service',
                  style: FoamText.labelMd(color: AppColors.primary),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),
        _buildGradientButton(text: 'Continue', onPressed: _handleStep0Submit),
        const SizedBox(height: 16),
        _buildSaveDraftButton(),

        if (!_isLoggedIn) ...[
          const SizedBox(height: 8),
          Center(
            child: GestureDetector(
              onTap: () => Navigator.pushNamed(context, '/log_in'),
              child: RichText(
                text: TextSpan(
                  style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                  children: [
                    const TextSpan(text: 'Already a provider? '),
                    TextSpan(
                      text: 'Log in',
                      style: FoamText.labelMd(color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ==========================================
  // COVERAGE AREAS & OFFERINGS BUILDERS
  // ==========================================
  Widget _buildCoverageSearchField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: FoamRadius.all,
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 18, color: AppColors.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _coverageSearchController,
              focusNode: _coverageSearchFocusNode,
              onChanged: _onCoverageSearchChanged,
              textAlignVertical: TextAlignVertical.center,
              style: FoamText.bodyMd(color: AppColors.onSurface),
              decoration: InputDecoration(
                hintText: 'Search a location for area ${_activeCoverageIndex + 1}',
                hintStyle: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_isSearchingCoverage)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(AppColors.primary),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCoverageSuggestions() {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      constraints: const BoxConstraints(maxHeight: 220),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.all,
        border: Border.all(color: AppColors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: _coverageSuggestions.length,
        separatorBuilder: (_, __) => const Divider(height: 1, indent: 14, endIndent: 14),
        itemBuilder: (_, idx) {
          final suggestion = _coverageSuggestions[idx];
          return ListTile(
            dense: true,
            leading: const Icon(Icons.location_on_outlined, size: 20, color: AppColors.primary),
            title: Text(
              suggestion.title,
              style: FoamText.labelMd(color: AppColors.onSurface),
            ),
            subtitle: suggestion.subtitle.isNotEmpty
                ? Text(
                    suggestion.subtitle,
                    style: FoamText.labelSm(color: AppColors.onSurfaceVariant),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                : null,
            onTap: () => _selectCoverageSuggestion(suggestion),
          );
        },
      ),
    );
  }

  Widget _buildCoverageAreaCard(int index) {
    final area = _coverageAreas[index];
    final isActive = index == _activeCoverageIndex;
    final radius = area['radiusKm'] as double;
    final label = (area['label'] as String?) ?? '';
    final sliderMax = _sliderMaxFor(radius);

    return GestureDetector(
      onTap: () => setState(() => _activeCoverageIndex = index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primaryTint : AppColors.surfaceContainerLow,
          borderRadius: FoamRadius.all,
          border: isActive ? Border.all(color: AppColors.primary, width: 2) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    index == 0 ? 'Primary area' : 'Area ${index + 1}',
                    style: FoamText.titleMd(),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${radius.toStringAsFixed(0)} km',
                  style: FoamText.labelMd(color: AppColors.primary),
                ),
                if (_coverageAreas.length > 1)
                  InkWell(
                    onTap: () => _removeCoverageArea(index),
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.only(left: 10),
                      child: Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_outlined, color: AppColors.primary, size: 18),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          label.isNotEmpty ? label : 'No location selected yet',
                          style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _isDetectingLocation ? null : () => _detectLocation(index),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    _isDetectingLocation ? 'Detecting...' : 'Use GPS',
                    style: FoamText.labelMd(color: AppColors.primary),
                  ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppColors.primary,
                inactiveTrackColor: AppColors.outlineVariant,
                thumbColor: AppColors.primary,
                overlayColor: AppColors.primary.withValues(alpha: 0.12),
                trackHeight: 3,
              ),
              child: Slider(
                value: radius.clamp(1.0, sliderMax),
                min: 1.0,
                max: sliderMax,
                divisions: sliderMax == 50.0 ? 49 : (sliderMax - 1).round(),
                onChanged: (val) => setState(() => area['radiusKm'] = val),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOfferingCard(Map<String, dynamic> offering) {
    final key = offering['key'] as String;
    final isSelected = offering['selected'] as bool;

    return Container(
      key: ValueKey('$key-$_offeringsVersion'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primaryTint : AppColors.surfaceContainerLow,
        borderRadius: FoamRadius.all,
        border: isSelected ? Border.all(color: AppColors.primary, width: 2) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: isSelected,
                  activeColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.outline),
                  shape: RoundedRectangleBorder(borderRadius: FoamRadius.allSm),
                  onChanged: (val) => _toggleOffering(key, val ?? false),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  initialValue: offering['name'] as String,
                  onChanged: (val) => _updateOfferingField(key, 'name', val),
                  style: FoamText.titleMd(),
                  decoration: InputDecoration(
                    hintText: 'Service name',
                    hintStyle: FoamText.titleMd(color: AppColors.onSurfaceVariant),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _removeOffering(key),
                borderRadius: BorderRadius.circular(20),
                child: const Icon(Icons.close_rounded, size: 18, color: AppColors.error),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: TextFormField(
              initialValue: (offering['description'] as String?) ?? '',
              onChanged: (val) => _updateOfferingField(key, 'description', val),
              style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
              decoration: InputDecoration(
                hintText: 'Short description (optional)',
                hintStyle: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stacked = constraints.maxWidth < 280;
                final rateFields = [
                  _buildRateField(
                    (offering['priceRangeMin'] as double).toStringAsFixed(0),
                    'Min ₦',
                    (val) => _updateOfferingField(key, 'priceRangeMin', val),
                    label: 'Minimum rate',
                  ),
                  _buildRateField(
                    (offering['priceRangeMax'] as double).toStringAsFixed(0),
                    'Max ₦',
                    (val) => _updateOfferingField(key, 'priceRangeMax', val),
                    label: 'Maximum rate',
                  ),
                  _buildPricingUnitField(offering, key),
                ];

                if (stacked) {
                  return Column(
                    children: [
                      for (final field in rateFields) ...[
                        field,
                        const SizedBox(height: 8),
                      ],
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: rateFields[0]),
                    const SizedBox(width: 8),
                    Expanded(child: rateFields[1]),
                    const SizedBox(width: 8),
                    Expanded(child: rateFields[2]),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPricingUnitField(Map<String, dynamic> offering, String key) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allSm,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: offering['pricingUnit'] as String,
          isDense: true,
          isExpanded: true,
          icon: const Icon(Icons.expand_more_rounded, size: 16, color: AppColors.onSurfaceVariant),
          style: FoamText.labelMd(color: AppColors.onSurface),
          items: _pricingUnits.entries
              .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
              .toList(),
          onChanged: (val) {
            if (val != null) {
              setState(() => _updateOfferingField(key, 'pricingUnit', val));
            }
          },
        ),
      ),
    );
  }

  Widget _buildRateField(
    String initialValue,
    String hint,
    ValueChanged<double> onChanged, {
    String? label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allSm,
      ),
      alignment: Alignment.center,
      child: TextFormField(
        initialValue: initialValue,
        keyboardType: TextInputType.number,
        onChanged: (val) => onChanged(double.tryParse(val.trim()) ?? 0.0),
        style: FoamText.labelLg(),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: FoamText.labelMd(color: AppColors.onSurfaceVariant),
          border: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }

  // ==========================================
  // STEP 1: BUSINESS DOCUMENTS
  // ==========================================
  Widget _buildStep1Documents() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildProgressBar(activeStep: 1),
        const SizedBox(height: 16),
        Text(
          'Step 1 of 2',
          style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Text(
          'Verify your business',
          style: FoamText.headlineLg(),
        ),
        const SizedBox(height: 8),
        Text(
          'Upload clear photos or PDFs. Foam reviews every service provider before approval.',
          style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 24),

        _buildDocCard(
          title: 'CAC registration',
          emptySubtitle: 'Company or business name certificate',
          isUploaded: _cacDocUrl.isNotEmpty,
          fileName: _cacFileName,
          onUpload: () => _pickAndUploadDoc('CAC'),
        ),
        const SizedBox(height: 12),
        _buildDocCard(
          title: "Owner's ID",
          emptySubtitle: 'NIN slip, Driver’s license, or Int’l passport',
          isUploaded: _idDocUrl.isNotEmpty,
          fileName: _idFileName,
          onUpload: () => _pickAndUploadDoc('OWNER_ID'),
        ),
        const SizedBox(height: 12),
        _buildDocCard(
          title: 'Proof of address',
          emptySubtitle: 'Utility bill or tenancy, last 3 months',
          isUploaded: _proofOfAddressUrl.isNotEmpty,
          fileName: _addressFileName,
          onUpload: () => _pickAndUploadDoc('ADDRESS'),
        ),
        const SizedBox(height: 24),

        if (_isUploadingDoc)
          Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(AppColors.primary),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Uploading document...',
                    style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),

        _buildGradientButton(
          text: 'Continue',
          onPressed: _isUploadingDoc ? null : _handleStep1Submit,
        ),
        const SizedBox(height: 8),
        _buildSaveDraftButton(),
      ],
    );
  }

  // ==========================================
  // STEP 2: PAYOUT BANK DETAILS
  // ==========================================
  Widget _buildStep2PayoutBank(ServiceProviderProvider sp) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildProgressBar(activeStep: 2),
        const SizedBox(height: 16),
        Text(
          'Step 2 of 2',
          style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Text(
          'Where should we pay you?',
          style: FoamText.headlineLg(),
        ),
        const SizedBox(height: 8),
        Text(
          "Your earnings are withdrawn to this account. It must be in your business or owner's name.",
          style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 24),

        // Bank Selector
        InkWell(
          onTap: () async {
            if (sp.paystackBanks.isEmpty) {
              _showSnack('Loading banks...');
              final fresh = await sp.fetchPaystackBanks();
              if (!mounted) return;
              if (fresh.isEmpty) {
                _showSnack('Unable to load bank list. Please try again.', isError: true);
                return;
              }
              _showBankPickerSheet(fresh);
            } else {
              _showBankPickerSheet(sp.paystackBanks);
            }
          },
          borderRadius: FoamRadius.allXl,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: FoamRadius.allXl,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _selectedBank?.name ?? 'Select Bank',
                    style: FoamText.bodyLg(
                      color: _selectedBank != null
                          ? AppColors.onSurface
                          : AppColors.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.expand_more_rounded, color: AppColors.onSurfaceVariant, size: 20),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Account Number
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: FoamRadius.allXl,
          ),
          child: TextField(
            controller: _accountNumberController,
            keyboardType: TextInputType.number,
            textAlignVertical: TextAlignVertical.center,
            onChanged: _onAccountNumberChanged,
            style: FoamText.monoMd(color: AppColors.onSurface),
            decoration: InputDecoration(
              hintText: '0123 454 821',
              hintStyle: FoamText.monoMd(color: AppColors.onSurfaceVariant),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
        const SizedBox(height: 12),

        if (_isResolvingAccount)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: FoamRadius.allXl,
            ),
            child: Row(
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(AppColors.primary),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Verifying account with Paystack...',
                    style: FoamText.labelMd(color: AppColors.primary),
                  ),
                ),
              ],
            ),
          )
        else if (_resolvedAccountName.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: FoamRadius.allXl,
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_rounded, color: AppColors.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _resolvedAccountName,
                    style: FoamText.labelLg(color: AppColors.onSurface),
                  ),
                ),
              ],
            ),
          )
        else if (_resolveError != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.errorContainer,
              borderRadius: FoamRadius.all,
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _resolveError!,
                    style: FoamText.labelMd(color: AppColors.onErrorContainer),
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 20),
        InkWell(
          onTap: () => setState(() => _isAgreed = !_isAgreed),
          borderRadius: FoamRadius.allSm,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: _isAgreed,
                    activeColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.outline),
                    shape: RoundedRectangleBorder(borderRadius: FoamRadius.allSm),
                    onChanged: (val) => setState(() => _isAgreed = val ?? false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'I agree to Foam Service Provider terms and platform commission fees.',
                    style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        _buildGradientButton(text: 'Submit for review', onPressed: _handleStep2Submit),
        const SizedBox(height: 8),
        _buildSaveDraftButton(),
      ],
    );
  }

  // ==========================================
  // SHARED UI BUILDERS (MATCHING VENDOR FLOW)
  // ==========================================
  Widget _buildLabeledField({
    required String label,
    required TextEditingController controller,
    required String hint,
    bool readOnly = false,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: FoamText.labelMd(color: AppColors.onSurface)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          readOnly: readOnly,
          obscureText: obscureText,
          keyboardType: keyboardType,
          onChanged: (_) {
            if (_stepError != null) setState(() => _stepError = null);
          },
          style: FoamText.bodyMd(
            color: readOnly ? AppColors.onSurfaceVariant : AppColors.onSurface,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
            filled: true,
            fillColor: AppColors.surfaceContainerLow,
            suffixIcon: suffixIcon,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPhoneField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Phone number', style: FoamText.labelMd(color: AppColors.onSurface)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: FoamRadius.allMd,
          ),
          child: Row(
            children: [
              Text('+234', style: FoamText.bodyMd(color: AppColors.onSurfaceVariant)),
              const SizedBox(width: 12),
              Container(width: 1, height: 24, color: AppColors.outlineVariant),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textAlignVertical: TextAlignVertical.center,
                  onChanged: (_) {
                    if (_stepError != null) setState(() => _stepError = null);
                  },
                  style: FoamText.bodyMd(color: AppColors.onSurface),
                  decoration: InputDecoration(
                    hintText: '801 234 5678',
                    hintStyle: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDocCard({
    required String title,
    required String emptySubtitle,
    required bool isUploaded,
    required String fileName,
    required VoidCallback onUpload,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isUploaded ? AppColors.primaryTint : AppColors.surfaceContainerLow,
        borderRadius: FoamRadius.allXl,
        border: isUploaded ? Border.all(color: AppColors.primary) : null,
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isUploaded ? AppColors.primary : Colors.transparent,
              shape: BoxShape.circle,
              border: isUploaded ? null : Border.all(color: AppColors.outline),
            ),
            child: Icon(
              isUploaded ? Icons.check_rounded : Icons.add_rounded,
              size: 18,
              color: isUploaded ? AppColors.onPrimary : AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: FoamText.titleMd()),
                const SizedBox(height: 2),
                Text(
                  isUploaded && fileName.isNotEmpty ? fileName : emptySubtitle,
                  style: isUploaded
                      ? FoamText.monoMd(color: AppColors.onSurfaceVariant)
                      : FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: onUpload,
            child: Text(
              isUploaded ? 'Replace' : 'Upload',
              style: FoamText.labelMd(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGradientButton({required String text, required VoidCallback? onPressed}) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: AppColors.primaryGradient),
        borderRadius: FoamRadius.allMd,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: FoamRadius.allMd,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            alignment: Alignment.center,
            child: Text(
              text,
              style: FoamText.labelLg(color: AppColors.onPrimary),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSaveDraftButton() {
    return Center(
      child: TextButton.icon(
        onPressed: _saveDraftAndExit,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.onSurfaceVariant,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: const Icon(Icons.bookmark_outline_rounded, size: 18, color: AppColors.onSurfaceVariant),
        label: Text(
          'Save as Draft & Finish Later',
          style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
        ),
      ),
    );
  }
}

class _SPBankPickerSheet extends StatefulWidget {
  final List<PaystackBankModel> banks;
  final PaystackBankModel? selectedBank;
  final ValueChanged<PaystackBankModel> onBankSelected;

  const _SPBankPickerSheet({
    required this.banks,
    required this.selectedBank,
    required this.onBankSelected,
  });

  @override
  State<_SPBankPickerSheet> createState() => _SPBankPickerSheetState();
}

class _SPBankPickerSheetState extends State<_SPBankPickerSheet> {
  final _searchController = TextEditingController();
  List<PaystackBankModel> _filtered = [];

  @override
  void initState() {
    super.initState();
    _filtered = widget.banks;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String q) {
    setState(() {
      _filtered = widget.banks
          .where((b) => b.name.toLowerCase().contains(q.toLowerCase()))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.75,
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(FoamRadius.sheet)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: const BoxDecoration(
              color: AppColors.outlineVariant,
              borderRadius: BorderRadius.all(Radius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Select Bank', style: FoamText.titleLg()),
                Text(
                  '${widget.banks.length} Banks',
                  style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: FoamRadius.allMd,
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearch,
                style: FoamText.bodyMd(color: AppColors.onSurface),
                decoration: InputDecoration(
                  hintText: 'Search Nigerian banks...',
                  hintStyle: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.onSurfaceVariant,
                    size: 20,
                  ),
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: AppColors.outlineVariant),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _filtered.length,
              separatorBuilder: (_, __) => const Divider(
                height: 1,
                indent: 20,
                endIndent: 20,
                color: AppColors.surfaceContainerLow,
              ),
              itemBuilder: (context, idx) {
                final bank = _filtered[idx];
                final isSelected = widget.selectedBank?.code == bank.code;
                return ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
                  title: Text(
                    bank.name,
                    style: isSelected
                        ? FoamText.titleMd(color: AppColors.primary)
                        : FoamText.bodyLg(color: AppColors.onSurface),
                  ),
                  trailing: isSelected
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.primary,
                          size: 20,
                        )
                      : null,
                  onTap: () {
                    widget.onBankSelected(bank);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
