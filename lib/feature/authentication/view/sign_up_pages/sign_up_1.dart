import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/core/services/location_service.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/authentication/model/log_out_model.dart';
import 'package:foam_mobile/feature/authentication/model/sign_up_model.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/message_handler.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

class SignUpPage1 extends StatefulWidget {
  final bool isFromProfile;
  const SignUpPage1({super.key, this.isFromProfile = false});

  @override
  State<SignUpPage1> createState() => _SignUpPage1State();
}

class _SignUpPage1State extends State<SignUpPage1> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();

  final TextEditingController addressController = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController stateController = TextEditingController();
  final TextEditingController lgaController = TextEditingController();
  final TextEditingController instructionController = TextEditingController();
  final FocusNode addressFocusNode = FocusNode();

  double? latitude;
  double? longitude;

  bool loading = false;
  bool isDetectingLocation = false;

  Timer? _debounceTimer;
  List<AddressSuggestion> _addressSuggestions = <AddressSuggestion>[];
  bool _isSearchingSuggestions = false;
  bool _isAddressSelected = false;

  @override
  void initState() {
    super.initState();
    addressController.addListener(_onAddressChanged);

    if (widget.isFromProfile) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final auth = Provider.of<AuthProvider>(context, listen: false);
        if (auth.addressStreet.isNotEmpty) {
          addressController.text = auth.addressStreet;
        }
        if (auth.addressCity.isNotEmpty) {
          cityController.text = auth.addressCity;
        }
        if (auth.addressState.isNotEmpty) {
          stateController.text = auth.addressState;
        }
        if (auth.addressLga.isNotEmpty) {
          lgaController.text = auth.addressLga;
        }
        if (auth.addressLatitude != null && auth.addressLongitude != null) {
          setState(() {
            latitude = auth.addressLatitude;
            longitude = auth.addressLongitude;
          });
        }
      });
    }
  }

  void _onAddressChanged() {
    final String query = addressController.text.trim();
    if (_isAddressSelected) {
      _isAddressSelected = false;
      return;
    }
    if (query.length < 3) {
      if (_addressSuggestions.isNotEmpty || _isSearchingSuggestions) {
        setState(() {
          _addressSuggestions = <AddressSuggestion>[];
          _isSearchingSuggestions = false;
        });
      }
      return;
    }

    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      setState(() {
        _isSearchingSuggestions = true;
      });
      final List<AddressSuggestion> results =
          await LocationService.searchAddressSuggestions(query);
      if (!mounted) return;
      setState(() {
        _addressSuggestions = results;
        _isSearchingSuggestions = false;
      });
    });
  }

  Future<void> _selectSuggestion(AddressSuggestion suggestion) async {
    setState(() {
      _isAddressSelected = true;
      addressController.text = suggestion.title;
      if (suggestion.details.city.isNotEmpty) {
        cityController.text = suggestion.details.city;
      }
      if (suggestion.details.state.isNotEmpty) {
        stateController.text = suggestion.details.state;
      }
      if (suggestion.details.lga.isNotEmpty) {
        lgaController.text = suggestion.details.lga;
      }
      if (suggestion.details.latitude != 0.0) {
        latitude = suggestion.details.latitude;
        longitude = suggestion.details.longitude;
      }
      _addressSuggestions = <AddressSuggestion>[];
      _isSearchingSuggestions = false;
    });
    FocusScope.of(context).unfocus();

    if (suggestion.details.latitude == 0.0) {
      final resolved =
          await LocationService.resolveSuggestionDetails(suggestion);
      if (mounted && resolved.latitude != 0.0) {
        setState(() {
          latitude = resolved.latitude;
          longitude = resolved.longitude;
        });
      }
    }
  }

  void _showLocationPermissionModal({String? message}) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.0),
          ),
          elevation: 10,
          backgroundColor: Colors.white,
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 22.0, vertical: 24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccentColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.location_off_rounded,
                    color: AppColors.primaryAccentColor,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Location Access Needed',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.dmSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  message ??
                      'We could not automatically detect your location. Please check your device location settings or enter your address manually below.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.dmSans(
                    fontSize: 13.5,
                    color: const Color(0xFF64748B),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryAccentColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () async {
                      Navigator.pop(dialogContext);
                      await LocationService.openAppSettings();
                    },
                    icon: const Icon(Icons.settings_rounded, size: 18),
                    label: Text(
                      'Open Settings',
                      style: GoogleFonts.dmSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF475569),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      addressFocusNode.requestFocus();
                    },
                    child: Text(
                      'Enter Manually',
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleAutoDetectLocation() async {
    setState(() {
      isDetectingLocation = true;
    });

    try {
      final details = await LocationService.autoDetectLocation();
      if (details != null) {
        final street = details.street.isNotEmpty
            ? details.street
            : (details.formattedAddress.isNotEmpty
                ? details.formattedAddress
                : '${details.city}, ${details.state}');
        final city = details.city.isNotEmpty ? details.city : 'Port Harcourt';
        final state = details.state.isNotEmpty ? details.state : 'Rivers State';
        final lga = details.lga.isNotEmpty ? details.lga : city;

        setState(() {
          _isAddressSelected = true;
          _addressSuggestions = <AddressSuggestion>[];
          _isSearchingSuggestions = false;

          addressController.text = street;
          cityController.text = city;
          stateController.text = state;
          lgaController.text = lga;

          latitude = details.latitude;
          longitude = details.longitude;
        });

        MyMessageHandler.showSnackBar(
          _scaffoldKey,
          'Location detected: $city, $state',
        );
      } else {
        _showLocationPermissionModal();
      }
    } catch (e) {
      _showLocationPermissionModal(
        message:
            'Could not access device location ($e). Please grant location permission in settings or enter your address manually.',
      );
    } finally {
      if (mounted) {
        setState(() {
          isDetectingLocation = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    addressController.removeListener(_onAddressChanged);
    addressFocusNode.dispose();
    addressController.dispose();
    cityController.dispose();
    stateController.dispose();
    lgaController.dispose();
    instructionController.dispose();
    super.dispose();
  }

  /// Reusable filled field matching the "Minimalist Calm" design:
  /// a label above a soft-tinted, borderless input with a leading icon.
  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    FocusNode? focusNode,
    TextInputAction? textInputAction,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: FoamText.labelMd(color: AppColors.onSurface)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: FoamRadius.allMd,
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            textInputAction: textInputAction,
            style: FoamText.bodyMd(color: AppColors.onSurface),
            decoration: InputDecoration(
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14.0, vertical: 16.0),
              prefixIcon:
                  Icon(icon, size: 20, color: AppColors.onSurfaceVariant),
              hintText: hint,
              hintStyle: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      key: _scaffoldKey,
      child: Scaffold(
        backgroundColor: AppColors.surfaceContainerLowest,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                  horizontal: 24.0, vertical: 20.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ----------------------------------------------------
                    // Header — back button + step pill + log out
                    // ----------------------------------------------------
                    Row(
                      children: [
                        Material(
                          color: AppColors.surfaceContainerLow,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => Navigator.maybePop(context),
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
                        const Spacer(),
                        if (!widget.isFromProfile) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12.0, vertical: 4.0),
                            decoration: const BoxDecoration(
                              color: AppColors.primaryTint,
                              borderRadius:
                                  BorderRadius.all(Radius.circular(999)),
                            ),
                            child: Text(
                              'Step 2 of 2',
                              style: FoamText.labelMd(color: AppColors.primary),
                            ),
                          ),
                          const SizedBox(width: 12),
                          TextButton(
                            onPressed: () => LogoutClass.logOut2(context),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 0),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              'Log Out',
                              style: FoamText.labelMd(
                                  color: AppColors.onSurfaceVariant),
                            ),
                          ),
                        ],
                      ],
                    ),

                    // Progress bar (100%) — onboarding only
                    if (!widget.isFromProfile) ...[
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(FoamRadius.sm),
                        child: Container(
                          height: 4,
                          width: double.infinity,
                          decoration: const BoxDecoration(
                            gradient:
                                LinearGradient(colors: AppColors.primaryGradient),
                            color: AppColors.surfaceContainer,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Headline
                    Text('Pickup Address', style: FoamText.displayLgMobile()),
                    const SizedBox(height: 6),
                    Text(
                      'Auto-detect your location or type to search below. You can edit any field anytime.',
                      style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                    ),

                    const SizedBox(height: 20),

                    // Use Current Location
                    SizedBox(
                      width: double.infinity,
                      child: Material(
                        color: AppColors.primaryTint,
                        borderRadius: FoamRadius.allMd,
                        child: InkWell(
                          onTap: isDetectingLocation
                              ? null
                              : _handleAutoDetectLocation,
                          borderRadius: FoamRadius.allMd,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16.0, vertical: 14.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (isDetectingLocation) ...[
                                  const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                          AppColors.primary),
                                    ),
                                  ),
                                ] else
                                  const Icon(
                                    Icons.my_location,
                                    size: 20,
                                    color: AppColors.primary,
                                  ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    isDetectingLocation
                                        ? 'Detecting location...'
                                        : 'Use Current Location',
                                    overflow: TextOverflow.ellipsis,
                                    style: FoamText.labelLg(
                                        color: AppColors.primary),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Divider
                    Row(
                      children: [
                        const Expanded(
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.outlineVariant,
                          ),
                        ),
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Text(
                            'or enter / search address',
                            style: FoamText.labelMd(
                                color: AppColors.onSurfaceVariant),
                          ),
                        ),
                        const Expanded(
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.outlineVariant,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Street Address / Search
                    _buildField(
                      controller: addressController,
                      focusNode: addressFocusNode,
                      label: 'Street Address / Search',
                      hint: 'Type an address or landmark...',
                      icon: Icons.search,
                      textInputAction: TextInputAction.next,
                    ),

                    // Live search loading indicator
                    if (_isSearchingSuggestions) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: const LinearProgressIndicator(
                          minHeight: 2,
                          backgroundColor: AppColors.surfaceContainer,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(AppColors.primary),
                        ),
                      ),
                    ],

                    // Suggestions dropdown card
                    if (_addressSuggestions.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLowest,
                          borderRadius: FoamRadius.allMd,
                          border: Border.all(color: AppColors.outlineVariant),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14.0, vertical: 10.0),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Suggested Locations',
                                    style: FoamText.labelSm(
                                        color: AppColors.onSurfaceVariant),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _addressSuggestions =
                                            <AddressSuggestion>[];
                                      });
                                    },
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(
                                height: 1, color: AppColors.outlineVariant),
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _addressSuggestions.length,
                              separatorBuilder: (_, __) => const Divider(
                                  height: 1, color: AppColors.outlineVariant),
                              itemBuilder: (BuildContext context, int index) {
                                final AddressSuggestion suggestion =
                                    _addressSuggestions[index];
                                return ListTile(
                                  dense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14.0, vertical: 2.0),
                                  leading: const Icon(
                                    Icons.location_on_outlined,
                                    size: 20,
                                    color: AppColors.primary,
                                  ),
                                  title: Text(
                                    suggestion.title,
                                    style: FoamText.labelMd(
                                        color: AppColors.onSurface),
                                  ),
                                  subtitle: Text(
                                    suggestion.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FoamText.bodyMd(
                                        color: AppColors.onSurfaceVariant),
                                  ),
                                  onTap: () => _selectSuggestion(suggestion),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // City & LGA
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildField(
                            controller: cityController,
                            label: 'City',
                            hint: 'Port Harcourt',
                            icon: Icons.location_city,
                            textInputAction: TextInputAction.next,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildField(
                            controller: lgaController,
                            label: 'LGA',
                            hint: 'Obio-Akpor',
                            icon: Icons.map_outlined,
                            textInputAction: TextInputAction.next,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // State
                    _buildField(
                      controller: stateController,
                      label: 'State',
                      hint: 'Rivers State',
                      icon: Icons.flag_outlined,
                      textInputAction: TextInputAction.next,
                    ),

                    const SizedBox(height: 16),

                    // Pickup & Delivery Notes
                    _buildField(
                      controller: instructionController,
                      label: 'Pickup & Delivery Notes (Optional)',
                      hint: 'e.g. Leave with gate security, Apartment 4B',
                      icon: Icons.edit_note,
                      textInputAction: TextInputAction.done,
                    ),

                    // GPS Pin Badge
                    if (latitude != null && longitude != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12.0, vertical: 8.0),
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          borderRadius: BorderRadius.circular(FoamRadius.base),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle_rounded,
                                size: 16, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'GPS Pin Tagged: (${latitude!.toStringAsFixed(4)}, ${longitude!.toStringAsFixed(4)})',
                                style: FoamText.labelMd(
                                    color: AppColors.primary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 28),

                    // Primary CTA
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: InkWell(
                        onTap: loading
                            ? null
                            : () async {
                                final street = addressController.text.trim();
                                final city = cityController.text.trim();
                                final state = stateController.text.trim();
                                final lga = lgaController.text.trim();
                                final instructions =
                                    instructionController.text.trim();

                                if (street.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          'Please enter your street address'),
                                      backgroundColor: Colors.redAccent,
                                    ),
                                  );
                                  return;
                                }
                                if (city.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Please enter your city'),
                                      backgroundColor: Colors.redAccent,
                                    ),
                                  );
                                  return;
                                }

                                setState(() {
                                  loading = true;
                                });

                                if (widget.isFromProfile) {
                                  final auth = Provider.of<AuthProvider>(
                                      context,
                                      listen: false);
                                  try {
                                    final res = await http.post(
                                      Uri.parse(
                                          "${Constants.url}/api/user/address"),
                                      headers: {
                                        "Authorization":
                                            "Bearer ${HiveClass.getToken()}",
                                        "Accept": "application/json",
                                        "Content-Type": "application/json",
                                      },
                                      body: jsonEncode({
                                        "street": street,
                                        "city": city,
                                        "state":
                                            state.isNotEmpty ? state : null,
                                        "lga": lga.isNotEmpty ? lga : null,
                                        "postalCode": instructions,
                                        "country": "Nigeria",
                                        "latitude": latitude ?? 0,
                                        "longitude": longitude ?? 0,
                                      }),
                                    );
                                    final data = json.decode(res.body);

                                    if (res.statusCode == 200 ||
                                        res.statusCode == 201) {
                                      auth.fillAddress(
                                        street,
                                        city,
                                        instructions,
                                        "Nigeria",
                                        state: state,
                                        lga: lga,
                                        latitude: latitude,
                                        longitude: longitude,
                                      );

                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              data["message"] ??
                                                  'Pickup address updated successfully!',
                                              style: GoogleFonts.dmSans(
                                                  fontWeight: FontWeight.w600),
                                            ),
                                            backgroundColor:
                                                const Color(0xFF10B981),
                                            behavior:
                                                SnackBarBehavior.floating,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                        );
                                        Navigator.pop(context, true);
                                      }
                                    } else {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              data["error"] ??
                                                  'Could not save address. Please try again.',
                                              style: GoogleFonts.dmSans(
                                                  fontWeight: FontWeight.w600),
                                            ),
                                            backgroundColor:
                                                const Color(0xFFEF4444),
                                            behavior:
                                                SnackBarBehavior.floating,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                        );
                                      }
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text('Network error: $e'),
                                          backgroundColor:
                                              const Color(0xFFEF4444),
                                          behavior:
                                              SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  } finally {
                                    if (mounted) {
                                      setState(() {
                                        loading = false;
                                      });
                                    }
                                  }
                                } else {
                                  await SignUpModel.getInputAddress(
                                    context,
                                    street,
                                    city,
                                    instructionController.text.trim(),
                                    'Nigeria',
                                    _scaffoldKey,
                                    state: stateController.text.trim(),
                                    lga: lgaController.text.trim(),
                                    latitude: latitude ?? 0,
                                    longitude: longitude ?? 0,
                                  );

                                  if (mounted) {
                                    setState(() {
                                      loading = false;
                                    });
                                  }
                                }
                              },
                        borderRadius: FoamRadius.allMd,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: FoamRadius.allMd,
                            gradient: const LinearGradient(
                              colors: AppColors.primaryGradient,
                            ),
                          ),
                          child: Center(
                            child: loading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                          Colors.white),
                                    ),
                                  )
                                : Text(
                                    widget.isFromProfile
                                        ? 'Save Pickup Address'
                                        : 'Complete Registration',
                                    style:
                                        FoamText.labelLg(color: Colors.white),
                                  ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 40.0),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
