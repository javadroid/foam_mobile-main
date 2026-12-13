import 'dart:async';
import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/views/services_screen.dart';
import 'package:foam_mobile/core/services/location_service.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/schedule_pickup/controller/schedule_pickup_provider.dart';
import 'package:foam_mobile/feature/schedule_pickup/views/02_tiers_screen.dart';
import 'package:foam_mobile/feature/schedule_pickup/views/03_nearby_stores_screen.dart';
import 'package:foam_mobile/feature/cleaning/views/01_cleaning_providers_screen.dart';
import 'package:foam_mobile/widgets/store_out_of_range_dialog.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:provider/provider.dart';

class HowToChooseScreen extends StatefulWidget {
  static const String id = '/schedule_pickup/choose';

  const HowToChooseScreen({super.key});

  @override
  State<HowToChooseScreen> createState() => _HowToChooseScreenState();
}

class _HowToChooseScreenState extends State<HowToChooseScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AuthProvider? auth;
      try {
        auth = Provider.of<AuthProvider>(context, listen: false);
      } catch (_) {}
      Provider.of<SchedulePickupProvider>(context, listen: false)
          .initFlowData(authProvider: auth);
    });
  }

  void _showLocationPickerModal(
      BuildContext context, SchedulePickupProvider provider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _LocationPickerModal(provider: provider),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SchedulePickupProvider>(context);
    final isFoamChoose = provider.selectedMethod == ScheduleMethod.letFoamChoose;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Row(
                children: [
                  Material(
                    color: AppColors.surfaceContainerLowest,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.pop(context),
                      child: const SizedBox(
                        width: 32,
                        height: 32,
                        child: Icon(
                          Icons.arrow_back,
                          size: 20,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Schedule pickup',
                      style: FoamText.headlineMd(color: AppColors.onSurface),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Address banner - Tappable to open location picker modal
                    Material(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: FoamRadius.allXl,
                      child: InkWell(
                        borderRadius: FoamRadius.allXl,
                        onTap: () => _showLocationPickerModal(context, provider),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Pickup from',
                                      style: FoamText.labelSm(
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      provider.pickupAddress,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: FoamText.titleMd(
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Icon(
                                Icons.expand_more,
                                color: AppColors.onSurfaceVariant,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    Text(
                      'Who should clean your clothes?',
                      style: FoamText.headlineMd(color: AppColors.onSurface),
                    ),

                    const SizedBox(height: 16),

                    // Option 1: Let Foam choose
                    _optionCard(
                      isSelected: isFoamChoose,
                      onTap: () =>
                          provider.selectMethod(ScheduleMethod.letFoamChoose),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Let Foam choose',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: FoamText.titleLg(
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              _badge(
                                'EASIEST',
                                background: AppColors.primary,
                                foreground: AppColors.onPrimary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Pick a price level with Foam's turnaround guarantee. We'll match you with the best store nearby.",
                            style: FoamText.bodyMd(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Option 2: Pick a store
                    _optionCard(
                      isSelected: !isFoamChoose,
                      onTap: () => provider.selectMethod(ScheduleMethod.pickStore),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pick a store',
                            style: FoamText.titleLg(
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Browse stores near you by distance, rating and turnaround.',
                            style: FoamText.bodyMd(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Option 3: Book House / Deep Cleaning Service Provider
                    _optionCard(
                      isSelected: false,
                      onTap: () => Navigator.pushNamed(
                          context, CleaningProvidersScreen.id),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'House & Deep Cleaning',
                                  style: FoamText.titleLg(
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ),
                              _badge(
                                'NEW',
                                background: AppColors.primaryTint,
                                foreground: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.chevron_right,
                                size: 18,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Find vetted cleaners in your area for home, office or post-construction.',
                            style: FoamText.bodyMd(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                children: [
                  Material(
                    color: Colors.transparent,
                    child: Ink(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: AppColors.primaryGradient,
                        ),
                        borderRadius: FoamRadius.allMd,
                      ),
                      child: InkWell(
                        borderRadius: FoamRadius.allMd,
                        onTap: () {
                          if (isFoamChoose) {
                            if (provider.hasTiersLoaded &&
                                !provider.hasStoresWithinMaxRadius) {
                              StoreOutOfRangeDialog.showNoStoresNearby(
                                context,
                                maxRadiusKm: provider.maxRadiusKm,
                                address: provider.pickupAddress,
                                onChangeAddress: () =>
                                    _showLocationPickerModal(context, provider),
                              );
                              return;
                            }
                            Navigator.pushNamed(
                                context, ScheduleTiersScreen.id);
                          } else {
                            Navigator.pushNamed(
                                context, NearbyStoresScreen.id);
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text(
                              'Continue',
                              style:
                                  FoamText.labelLg(color: AppColors.onPrimary),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Material(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: FoamRadius.allMd,
                    child: InkWell(
                      borderRadius: FoamRadius.allMd,
                      onTap: () =>
                          Navigator.pushNamed(context, ServicesScreen.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.cleaning_services,
                                color: AppColors.primary, size: 20),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Explore All Services',
                                style:
                                    FoamText.labelLg(color: AppColors.primary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _optionCard({
    required bool isSelected,
    required VoidCallback onTap,
    required Widget child,
  }) {
    return Material(
      color: isSelected
          ? AppColors.primaryTint
          : AppColors.surfaceContainerLowest,
      borderRadius: FoamRadius.allXl,
      child: InkWell(
        borderRadius: FoamRadius.allXl,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: FoamRadius.allXl,
            border: isSelected
                ? Border.all(color: AppColors.primary, width: 2)
                : Border.all(color: Colors.transparent, width: 2),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _badge(
    String text, {
    required Color background,
    required Color foreground,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        text,
        style: FoamText.labelSm(color: foreground).copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _LocationPickerModal extends StatefulWidget {
  final SchedulePickupProvider provider;

  const _LocationPickerModal({required this.provider});

  @override
  State<_LocationPickerModal> createState() => _LocationPickerModalState();
}

class _LocationPickerModalState extends State<_LocationPickerModal> {
  final TextEditingController _searchController = TextEditingController();
  List<AddressSuggestion> _suggestions = [];
  bool _isSearching = false;
  bool _isDetecting = false;
  bool _isResolving = false;
  Timer? _debounceTimer;

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    if (query.trim().length < 2) {
      if (mounted) {
        setState(() {
          _suggestions = [];
          _isSearching = false;
        });
      }
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      setState(() => _isSearching = true);
      try {
        final results = await LocationService.searchAddressSuggestions(query);
        if (mounted) {
          setState(() {
            _suggestions = results;
            _isSearching = false;
          });
        }
      } catch (e) {
        if (mounted) setState(() => _isSearching = false);
      }
    });
  }

  Future<void> _handleAutoDetect() async {
    setState(() => _isDetecting = true);
    final success = await widget.provider.autoDetectLocation();
    if (mounted) {
      setState(() => _isDetecting = false);
      if (success) {
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Could not detect location. Please check GPS permissions or search address.'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _handleSelectSuggestion(AddressSuggestion suggestion) async {
    setState(() => _isResolving = true);
    try {
      final details =
          await LocationService.resolveSuggestionDetails(suggestion);
      widget.provider.setPickupLocation(
        address: details.formattedAddress,
        lat: details.latitude,
        lng: details.longitude,
      );
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint('Error resolving address suggestion: $e');
      if (mounted) {
        setState(() => _isResolving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(FoamRadius.sheet),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Select pickup location',
                style: FoamText.titleLg(color: AppColors.onSurface),
              ),
              IconButton(
                icon: const Icon(Icons.close,
                    color: AppColors.onSurfaceVariant, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Saved Address option if available
          Builder(
            builder: (ctx) {
              AuthProvider? auth;
              try {
                auth = Provider.of<AuthProvider>(ctx, listen: false);
              } catch (_) {}
              if (auth == null || auth.addressStreet.isEmpty) {
                return const SizedBox.shrink();
              }
              final savedText = auth.addressCity.isNotEmpty
                  ? '${auth.addressStreet}, ${auth.addressCity}'
                  : auth.addressStreet;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: InkWell(
                  onTap: () {
                    widget.provider.setPickupLocation(
                      address: savedText,
                      lat: auth?.addressLatitude,
                      lng: auth?.addressLongitude,
                    );
                    Navigator.pop(context);
                  },
                  borderRadius: FoamRadius.all,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F8EE),
                      borderRadius: FoamRadius.all,
                      border: Border.all(
                          color: const Color(0xFF16A34A)
                              .withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.bookmark_added_rounded,
                            color: Color(0xFF16A34A), size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Use Saved Pickup Address',
                                style: FoamText.labelLg(
                                  color: AppColors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                savedText,
                                style: FoamText.labelMd(
                                  color: AppColors.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          // Auto-detect tile
          InkWell(
            onTap: (_isDetecting || _isResolving) ? null : _handleAutoDetect,
            borderRadius: FoamRadius.all,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primaryTint,
                borderRadius: FoamRadius.all,
                border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.my_location,
                      color: AppColors.primary, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Auto-detect current location',
                          style: FoamText.labelLg(
                            color: AppColors.onSurface,
                          ),
                        ),
                        Text(
                          'Use device GPS coordinates',
                          style: FoamText.labelMd(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isDetecting)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Search box
          TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            style: FoamText.bodyMd(color: AppColors.onSurface),
            decoration: InputDecoration(
              hintText: 'Search address or landmark...',
              hintStyle: FoamText.bodyMd(
                color: AppColors.onSurfaceVariant,
              ),
              prefixIcon: const Icon(Icons.search, color: AppColors.primary),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    )
                  : null,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              filled: true,
              fillColor: AppColors.background,
              enabledBorder: OutlineInputBorder(
                borderRadius: FoamRadius.all,
                borderSide: const BorderSide(color: AppColors.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: FoamRadius.all,
                borderSide: const BorderSide(color: AppColors.primary),
              ),
              border: OutlineInputBorder(
                borderRadius: FoamRadius.all,
                borderSide: const BorderSide(color: AppColors.outlineVariant),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_isSearching || _isResolving)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          else
            Expanded(
              child: _suggestions.isEmpty
                  ? (_searchController.text.trim().length >= 2
                      ? Center(
                          child: Text(
                            'No addresses found for "${_searchController.text}"',
                            style: FoamText.labelMd(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            'Type to search Nigeria addresses via Google Places',
                            style: FoamText.labelMd(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ))
                  : ListView.separated(
                      itemCount: _suggestions.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, color: AppColors.outlineVariant),
                      itemBuilder: (context, index) {
                        final item = _suggestions[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 2),
                          leading: const Icon(Icons.location_on_outlined,
                              color: AppColors.primary),
                          title: Text(
                            item.title,
                            style: FoamText.labelLg(
                              color: AppColors.onSurface,
                            ),
                          ),
                          subtitle: Text(
                            item.subtitle.isNotEmpty
                                ? item.subtitle
                                : item.fullAddress,
                            style: FoamText.labelMd(
                              color: AppColors.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _handleSelectSuggestion(item),
                        );
                      },
                    ),
            ),
        ],
      ),
    );
  }
}
