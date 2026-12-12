import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/core/services/location_service.dart';
import 'package:foam_mobile/core/services/upload_service.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/service_provider/controller/service_provider_provider.dart';
import 'package:foam_mobile/feature/service_provider/views/sp_pending_screen.dart';
import 'package:foam_mobile/feature/vendor/models/vendor_models.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/app_fullscreen_loader.dart';
import 'package:google_fonts/google_fonts.dart';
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
    final messenger = _scaffoldKey.currentState ?? ScaffoldMessenger.of(context);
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
                style: GoogleFonts.dmSans(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? const Color(0xFFDC2626) : const Color(0xFF00AABC),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
    AppFullScreenLoader.hide(context);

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

    final success = await sp.saveOnboardingDraft(
      bankName: _selectedBank!.name,
      bankCode: _selectedBank!.code,
      bankAccountNumber: cleanAcc,
      bankAccountName: accountName,
      isFinalSubmit: true,
    );

    if (!mounted) return;
    AppFullScreenLoader.hide(context);

    if (success) {
      _showSnack('Application submitted for review!');
      Navigator.pushReplacementNamed(context, SPPendingScreen.id);
    } else {
      final err = sp.lastError ?? 'Submission failed. Please try again.';
      setState(() => _stepError = err);
      _showSnack(err, isError: true);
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
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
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
      padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF212828), size: 20),
            onPressed: () {
              if (_currentStep > 0) {
                setState(() {
                  _stepError = null;
                  _currentStep--;
                });
              } else {
                _saveDraftAndExit();
              }
            },
          ),
          TextButton(
            onPressed: _isSavingDraft ? null : _saveDraftAndExit,
            child: Text(
              'Save Draft',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF00AABC),
              ),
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
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, size: 20, color: Color(0xFFDC2626)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color: const Color(0xFF991B1B),
                fontWeight: FontWeight.w500,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => setState(() => _stepError = null),
            child: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF991B1B)),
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
              color: const Color(0xFF00AABC),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Container(
            height: 4,
            decoration: BoxDecoration(
              color: activeStep >= 2 ? const Color(0xFF00AABC) : const Color(0xFFE4E4E4),
              borderRadius: BorderRadius.circular(2),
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
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF00AABC),
            letterSpacing: 1.12,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Create provider account',
          style: GoogleFonts.dmSans(
            fontSize: 31,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF212828),
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _isLoggedIn
              ? 'Offer cleaning services in your coverage area. Update your details below to continue.'
              : "Offer cleaning services in your area. We'll verify your business before you go live.",
          style: GoogleFonts.dmSans(
            fontSize: 15,
            color: const Color(0xFF5E5E5E),
            height: 1.4,
          ),
        ),
        const SizedBox(height: 24),

        _buildFigmaField(controller: _businessNameController, hint: 'Business / Trade name'),
        const SizedBox(height: 14),
        _buildFigmaField(controller: _ownerNameController, hint: "Owner's full name"),
        const SizedBox(height: 14),
        _buildFigmaField(
          controller: _emailController,
          hint: 'Email address',
          keyboardType: TextInputType.emailAddress,
          readOnly: _isLoggedIn,
          suffixIcon: _isLoggedIn
              ? const Tooltip(
                  message: 'Email locked to current account',
                  child: Icon(Icons.lock_outline, size: 20, color: Color(0xFF5E5E5E)),
                )
              : null,
        ),
        const SizedBox(height: 14),
        _buildFigmaPhoneField(),
        const SizedBox(height: 14),

        if (!_isLoggedIn) ...[
          _buildFigmaField(
            controller: _passwordController,
            hint: 'Password',
            obscureText: _obscurePassword,
            suffixIcon: IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              icon: Icon(
                _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: const Color(0xFF5E5E5E),
                size: 20,
              ),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
          const SizedBox(height: 14),
        ] else ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFE5F7F8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded, size: 20, color: Color(0xFF00AABC)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Logged in with verified Foam account.',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: const Color(0xFF212828),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // About Services
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFE4E4E4),
            borderRadius: BorderRadius.circular(10),
          ),
          child: TextField(
            controller: _descriptionController,
            maxLines: 2,
            style: GoogleFonts.dmSans(fontSize: 15, color: const Color(0xFF212828)),
            decoration: InputDecoration(
              hintText: 'About your services (optional)',
              hintStyle: GoogleFonts.dmSans(
                fontSize: 15,
                color: const Color(0xFF212828).withValues(alpha: 0.7),
              ),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
        const SizedBox(height: 22),

        // Operating Coverage Areas
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Operating Coverage Areas',
              style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w700, color: const Color(0xFF212828)),
            ),
            TextButton.icon(
              onPressed: _addCoverageArea,
              icon: const Icon(Icons.add_rounded, size: 18, color: Color(0xFF00AABC)),
              label: Text(
                'Add area',
                style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF00AABC)),
              ),
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildCoverageSearchField(),
        if (_showCoverageSuggestions) _buildCoverageSuggestions(),
        const SizedBox(height: 10),
        ...List.generate(_coverageAreas.length, _buildCoverageAreaCard),

        const SizedBox(height: 22),

        // Service Offerings
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Services Offered & Rates',
              style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w700, color: const Color(0xFF212828)),
            ),
            TextButton(
              onPressed: _resetOfferingsToDefaults,
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
              child: Text(
                'Reset defaults',
                style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF5E5E5E)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Tick the services you offer, adjust your rates, or add your own.',
          style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF5E5E5E)),
        ),
        const SizedBox(height: 10),
        ..._offerings.map(_buildOfferingCard),
        const SizedBox(height: 4),
        InkWell(
          onTap: _addOffering,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF00AABC).withValues(alpha: 0.5)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.add_rounded, size: 20, color: Color(0xFF00AABC)),
                const SizedBox(width: 6),
                Text(
                  'Add a service',
                  style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF00AABC)),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),
        _buildGradientButton(text: 'Continue', onPressed: _handleStep0Submit),
        const SizedBox(height: 10),
        _buildSaveDraftButton(),

        if (!_isLoggedIn) ...[
          const SizedBox(height: 2),
          Center(
            child: GestureDetector(
              onTap: () => Navigator.pushNamed(context, '/log_in'),
              child: RichText(
                text: TextSpan(
                  style: GoogleFonts.dmSans(fontSize: 16, color: const Color(0xFF212828)),
                  children: [
                    const TextSpan(text: 'Already a provider? '),
                    TextSpan(
                      text: 'Log in',
                      style: GoogleFonts.dmSans(color: const Color(0xFF00AABC), fontWeight: FontWeight.w600),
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
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFE4E4E4),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 20, color: Color(0xFF5E5E5E)),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _coverageSearchController,
              focusNode: _coverageSearchFocusNode,
              onChanged: _onCoverageSearchChanged,
              textAlignVertical: TextAlignVertical.center,
              style: GoogleFonts.dmSans(fontSize: 15, color: const Color(0xFF212828)),
              decoration: InputDecoration(
                hintText: 'Search a location for area ${_activeCoverageIndex + 1}',
                hintStyle: GoogleFonts.dmSans(
                  fontSize: 15,
                  color: const Color(0xFF212828).withValues(alpha: 0.7),
                ),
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
                valueColor: AlwaysStoppedAnimation(Color(0xFF00AABC)),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE4E4E4)),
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
            leading: const Icon(Icons.location_on_outlined, size: 20, color: Color(0xFF00AABC)),
            title: Text(
              suggestion.title,
              style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF212828)),
            ),
            subtitle: suggestion.subtitle.isNotEmpty
                ? Text(
                    suggestion.subtitle,
                    style: GoogleFonts.dmSans(fontSize: 12, color: const Color(0xFF5E5E5E)),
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
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFE5F7F8) : const Color(0xFFF8FAFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive ? const Color(0xFF00AABC) : const Color(0xFFE4E4E4),
            width: isActive ? 1.4 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    index == 0 ? 'Primary area' : 'Area ${index + 1}',
                    style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14, color: const Color(0xFF212828)),
                  ),
                ),
                Text(
                  '${radius.toStringAsFixed(0)} km',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14, color: const Color(0xFF00AABC)),
                ),
                if (_coverageAreas.length > 1)
                  InkWell(
                    onTap: () => _removeCoverageArea(index),
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.only(left: 10),
                      child: Icon(Icons.delete_outline_rounded, size: 19, color: Color(0xFFDC2626)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, color: Color(0xFF00AABC), size: 17),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label.isNotEmpty ? label : 'No location selected yet',
                    style: GoogleFonts.dmSans(fontSize: 12.5, color: const Color(0xFF5E5E5E)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: _isDetectingLocation ? null : () => _detectLocation(index),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    _isDetectingLocation ? 'Detecting...' : 'Use GPS',
                    style: GoogleFonts.dmSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF00AABC),
                    ),
                  ),
                ),
              ],
            ),
            Slider(
              value: radius.clamp(1.0, sliderMax),
              min: 1.0,
              max: sliderMax,
              divisions: sliderMax == 50.0 ? 49 : (sliderMax - 1).round(),
              activeColor: const Color(0xFF00AABC),
              inactiveColor: const Color(0xFFE2E8F0),
              onChanged: (val) => setState(() => area['radiusKm'] = val),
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
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(6, 4, 10, 10),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFE5F7F8) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? const Color(0xFF00AABC) : const Color(0xFFE4E4E4),
          width: isSelected ? 1.4 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: isSelected,
                activeColor: const Color(0xFF00AABC),
                onChanged: (val) => _toggleOffering(key, val ?? false),
              ),
              Expanded(
                child: TextFormField(
                  initialValue: offering['name'] as String,
                  onChanged: (val) => _updateOfferingField(key, 'name', val),
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14.5, color: const Color(0xFF212828)),
                  decoration: InputDecoration(
                    hintText: 'Service name',
                    hintStyle: GoogleFonts.dmSans(fontSize: 14.5, color: const Color(0xFF5E5E5E)),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              InkWell(
                onTap: () => _removeOffering(key),
                borderRadius: BorderRadius.circular(20),
                child: const Icon(Icons.close_rounded, size: 18, color: Color(0xFFDC2626)),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 40),
            child: TextFormField(
              initialValue: (offering['description'] as String?) ?? '',
              onChanged: (val) => _updateOfferingField(key, 'description', val),
              style: GoogleFonts.dmSans(fontSize: 12.5, color: const Color(0xFF5E5E5E)),
              decoration: InputDecoration(
                hintText: 'Short description (optional)',
                hintStyle: GoogleFonts.dmSans(fontSize: 12.5, color: const Color(0xFF5E5E5E).withValues(alpha: 0.7)),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 40),
            child: Row(
              children: [
                Expanded(child: _buildRateField((offering['priceRangeMin'] as double).toStringAsFixed(0), 'Min ₦', (val) => _updateOfferingField(key, 'priceRangeMin', val))),
                const SizedBox(width: 8),
                Expanded(child: _buildRateField((offering['priceRangeMax'] as double).toStringAsFixed(0), 'Max ₦', (val) => _updateOfferingField(key, 'priceRangeMax', val))),
                const SizedBox(width: 8),
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: offering['pricingUnit'] as String,
                    isDense: true,
                    style: GoogleFonts.dmSans(fontSize: 12.5, fontWeight: FontWeight.w600, color: const Color(0xFF212828)),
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
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRateField(String initialValue, String hint, ValueChanged<double> onChanged) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE4E4E4)),
      ),
      alignment: Alignment.center,
      child: TextFormField(
        initialValue: initialValue,
        keyboardType: TextInputType.number,
        onChanged: (val) => onChanged(double.tryParse(val.trim()) ?? 0.0),
        style: GoogleFonts.dmSans(fontSize: 13.5, fontWeight: FontWeight.w600, color: const Color(0xFF212828)),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF5E5E5E).withValues(alpha: 0.7)),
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
          style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF5E5E5E)),
        ),
        const SizedBox(height: 6),
        Text(
          'Verify your business',
          style: GoogleFonts.dmSans(fontSize: 31, fontWeight: FontWeight.w700, color: const Color(0xFF212828), height: 1.2),
        ),
        const SizedBox(height: 8),
        Text(
          'Upload clear photos or PDFs. Foam reviews every service provider before approval.',
          style: GoogleFonts.dmSans(fontSize: 15, color: const Color(0xFF5E5E5E), height: 1.4),
        ),
        const SizedBox(height: 24),

        _buildFigmaDocCard(
          title: 'CAC registration',
          emptySubtitle: 'Company or business name certificate',
          isUploaded: _cacDocUrl.isNotEmpty,
          fileName: _cacFileName,
          onUpload: () => _pickAndUploadDoc('CAC'),
        ),
        const SizedBox(height: 14),
        _buildFigmaDocCard(
          title: "Owner's ID",
          emptySubtitle: 'NIN slip, Driver’s license, or Int’l passport',
          isUploaded: _idDocUrl.isNotEmpty,
          fileName: _idFileName,
          onUpload: () => _pickAndUploadDoc('OWNER_ID'),
        ),
        const SizedBox(height: 14),
        _buildFigmaDocCard(
          title: 'Proof of address',
          emptySubtitle: 'Utility bill or tenancy, last 3 months',
          isUploaded: _proofOfAddressUrl.isNotEmpty,
          fileName: _addressFileName,
          onUpload: () => _pickAndUploadDoc('ADDRESS'),
        ),
        const SizedBox(height: 28),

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
                    child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Color(0xFF00AABC))),
                  ),
                  const SizedBox(width: 10),
                  Text('Uploading document...', style: GoogleFonts.dmSans(fontSize: 13.5, color: const Color(0xFF5E5E5E))),
                ],
              ),
            ),
          ),

        _buildGradientButton(
          text: 'Continue',
          onPressed: _isUploadingDoc ? null : _handleStep1Submit,
        ),
        const SizedBox(height: 14),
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
          style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF5E5E5E)),
        ),
        const SizedBox(height: 6),
        Text(
          'Where should we pay you?',
          style: GoogleFonts.dmSans(fontSize: 31, fontWeight: FontWeight.w700, color: const Color(0xFF212828), height: 1.2),
        ),
        const SizedBox(height: 8),
        Text(
          "Your earnings are withdrawn to this account. It must be in your business or owner's name.",
          style: GoogleFonts.dmSans(fontSize: 15, color: const Color(0xFF5E5E5E), height: 1.4),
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
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFE4E4E4),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    _selectedBank?.name ?? 'Select Bank',
                    style: GoogleFonts.dmSans(fontSize: 16, color: const Color(0xFF212828)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF212828), size: 24),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Account Number
        Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFE4E4E4),
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: TextField(
            controller: _accountNumberController,
            keyboardType: TextInputType.number,
            textAlignVertical: TextAlignVertical.center,
            onChanged: _onAccountNumberChanged,
            style: GoogleFonts.dmSans(fontSize: 16, letterSpacing: 0.96, color: const Color(0xFF212828)),
            decoration: InputDecoration(
              hintText: '0123 454 821',
              hintStyle: GoogleFonts.dmSans(
                fontSize: 16,
                letterSpacing: 0.96,
                color: const Color(0xFF212828).withValues(alpha: 0.8),
              ),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
        const SizedBox(height: 12),

        if (_isResolvingAccount)
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(color: const Color(0xFFE5F7F8), borderRadius: BorderRadius.circular(10)),
            child: Row(
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Color(0xFF00AABC))),
                ),
                const SizedBox(width: 10),
                Text('Verifying account with Paystack...', style: GoogleFonts.dmSans(fontSize: 14, color: const Color(0xFF00AABC))),
              ],
            ),
          )
        else if (_resolvedAccountName.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(color: const Color(0xFFE5F7F8), borderRadius: BorderRadius.circular(10)),
            child: Row(
              children: [
                const Icon(Icons.verified_rounded, color: Color(0xFF00AABC), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _resolvedAccountName,
                    style: GoogleFonts.dmSans(fontSize: 14.5, fontWeight: FontWeight.w700, color: const Color(0xFF212828)),
                  ),
                ),
              ],
            ),
          )
        else if (_resolveError != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFCA5A5)),
            ),
            child: Text(_resolveError!, style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF991B1B))),
          ),

        const SizedBox(height: 20),
        CheckboxListTile(
          value: _isAgreed,
          contentPadding: EdgeInsets.zero,
          activeColor: const Color(0xFF00AABC),
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(
            'I agree to Foam Service Provider terms and platform commission fees.',
            style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF5E5E5E)),
          ),
          onChanged: (val) => setState(() => _isAgreed = val ?? false),
        ),
        const SizedBox(height: 20),

        _buildGradientButton(text: 'Submit for review', onPressed: _handleStep2Submit),
        const SizedBox(height: 14),
        _buildSaveDraftButton(),
      ],
    );
  }

  // ==========================================
  // SHARED UI BUILDERS (MATCHING VENDOR FLOW)
  // ==========================================
  Widget _buildFigmaField({
    required TextEditingController controller,
    required String hint,
    bool readOnly = false,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    Widget? suffixIcon,
  }) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: readOnly ? const Color(0xFFF1F3F3) : const Color(0xFFE4E4E4),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              readOnly: readOnly,
              obscureText: obscureText,
              keyboardType: keyboardType,
              textAlignVertical: TextAlignVertical.center,
              onChanged: (_) {
                if (_stepError != null) setState(() => _stepError = null);
              },
              style: GoogleFonts.dmSans(
                fontSize: 16,
                color: readOnly ? const Color(0xFF5E5E5E) : const Color(0xFF212828),
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: GoogleFonts.dmSans(
                  fontSize: 16,
                  color: const Color(0xFF212828).withValues(alpha: 0.8),
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (suffixIcon != null) ...[
            const SizedBox(width: 8),
            suffixIcon,
          ],
        ],
      ),
    );
  }

  Widget _buildFigmaPhoneField() {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFE4E4E4),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Text('+234', style: GoogleFonts.dmSans(fontSize: 16, color: const Color(0xFF212828))),
          const SizedBox(width: 12),
          Container(width: 1, height: 24, color: const Color(0xFF777777).withValues(alpha: 0.6)),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textAlignVertical: TextAlignVertical.center,
              onChanged: (_) {
                if (_stepError != null) setState(() => _stepError = null);
              },
              style: GoogleFonts.dmSans(fontSize: 16, color: const Color(0xFF212828)),
              decoration: InputDecoration(
                hintText: 'Phone number',
                hintStyle: GoogleFonts.dmSans(
                  fontSize: 16,
                  color: const Color(0xFF212828).withValues(alpha: 0.8),
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFigmaDocCard({
    required String title,
    required String emptySubtitle,
    required bool isUploaded,
    required String fileName,
    required VoidCallback onUpload,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: isUploaded ? const Color(0xFFE5F7F8) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isUploaded ? const Color(0xFF00AABC).withValues(alpha: 0.25) : const Color(0xFFE4E4E4),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isUploaded ? const Color(0xFF00AABC) : Colors.white,
              shape: BoxShape.circle,
              border: isUploaded ? null : Border.all(color: const Color(0xFF212828), width: 1.5),
            ),
            child: Icon(
              isUploaded ? Icons.check_rounded : Icons.add_rounded,
              color: isUploaded ? Colors.white : const Color(0xFF212828),
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 15.5, color: const Color(0xFF212828)),
                ),
                const SizedBox(height: 3),
                Text(
                  isUploaded && fileName.isNotEmpty ? fileName : emptySubtitle,
                  style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF5E5E5E)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onUpload,
            child: Text(
              isUploaded ? 'Replace' : 'Upload',
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14.5, color: const Color(0xFF00AABC)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGradientButton({required String text, required VoidCallback? onPressed}) {
    return Container(
      width: double.infinity,
      height: 53,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF00AABC), Color(0xFFC5EFF3)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00AABC).withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          child: Center(
            child: Text(
              text,
              style: GoogleFonts.dmSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 1.2,
              ),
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
        icon: const Icon(Icons.bookmark_outline_rounded, size: 17, color: Color(0xFF5E5E5E)),
        label: Text(
          'Save as Draft & Finish Later',
          style: GoogleFonts.dmSans(fontSize: 13.5, fontWeight: FontWeight.w600, color: const Color(0xFF5E5E5E)),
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
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearch,
              decoration: InputDecoration(
                hintText: 'Search Nigerian banks...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: const Color(0xFFE4E4E4),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: _filtered.length,
              separatorBuilder: (_, __) => const Divider(height: 1, indent: 16, endIndent: 16),
              itemBuilder: (context, idx) {
                final bank = _filtered[idx];
                final isSelected = widget.selectedBank?.code == bank.code;
                return ListTile(
                  title: Text(
                    bank.name,
                    style: GoogleFonts.dmSans(
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? const Color(0xFF00AABC) : const Color(0xFF212828),
                    ),
                  ),
                  trailing: isSelected ? const Icon(Icons.check, color: Color(0xFF00AABC)) : null,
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
