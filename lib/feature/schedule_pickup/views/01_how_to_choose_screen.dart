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
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: AppColors.onSurface, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Schedule pickup',
          style: FoamText.titleLg(color: AppColors.onSurface)
              .copyWith(fontSize: 18, letterSpacing: -0.2),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Address banner - Tappable to open location picker modal
              InkWell(
                onTap: () => _showLocationPickerModal(context, provider),
                borderRadius: FoamRadius.allLg,
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: FoamRadius.allLg,
                    border: Border.all(color: AppColors.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: AppColors.aquaCyan,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pickup from',
                              style: FoamText.labelMd(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              provider.pickupAddress,
                              style: FoamText.labelLg(
                                color: AppColors.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.keyboard_arrow_down,
                        color: AppColors.onSurfaceVariant,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              Text(
                'Who should clean your clothes?',
                style: FoamText.headlineMd(color: AppColors.onSurface)
                    .copyWith(fontSize: 20),
              ),

              const SizedBox(height: 16),

              // Option 1: Let Foam choose
              InkWell(
                onTap: () => provider.selectMethod(ScheduleMethod.letFoamChoose),
                borderRadius: FoamRadius.allLg,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isFoamChoose
                        ? AppColors.primaryTint
                        : AppColors.surfaceContainerLowest,
                    borderRadius: FoamRadius.allLg,
                    border: Border.all(
                      color: isFoamChoose
                          ? AppColors.primary
                          : AppColors.outlineVariant,
                      width: isFoamChoose ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Let Foam choose',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FoamText.titleMd(
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Text(
                              'EASIEST',
                              style: FoamText.labelSm(
                                color: AppColors.onPrimary,
                              ).copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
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
              ),

              const SizedBox(height: 14),

              // Option 2: Pick a store
              InkWell(
                onTap: () => provider.selectMethod(ScheduleMethod.pickStore),
                borderRadius: FoamRadius.allLg,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: !isFoamChoose
                        ? AppColors.primaryTint
                        : AppColors.surfaceContainerLowest,
                    borderRadius: FoamRadius.allLg,
                    border: Border.all(
                      color: !isFoamChoose
                          ? AppColors.primary
                          : AppColors.outlineVariant,
                      width: !isFoamChoose ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pick a store',
                        style: FoamText.titleMd(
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
              ),

              const SizedBox(height: 14),

              // Option 3: Book House / Deep Cleaning Service Provider
              InkWell(
                onTap: () => Navigator.pushNamed(context, CleaningProvidersScreen.id),
                borderRadius: FoamRadius.allLg,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: FoamRadius.allLg,
                    border: Border.all(color: AppColors.outlineVariant),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          borderRadius: FoamRadius.all,
                        ),
                        child: const Icon(
                          Icons.cleaning_services_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'House & Deep Cleaning',
                                    style: FoamText.titleMd(
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryTint,
                                    borderRadius: BorderRadius.circular(100),
                                    border: Border.all(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.2),
                                    ),
                                  ),
                                  child: Text(
                                    'NEW',
                                    style: FoamText.labelSm(
                                      color: AppColors.primary,
                                    ).copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 14,
                                  color: AppColors.primary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Find vetted cleaners in your area. Request custom quotes for home, office or post-construction.',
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

              const SizedBox(height: 24),

              // Continue button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: FoamRadius.all,
                    ),
                  ),
                  onPressed: () {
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
                      Navigator.pushNamed(context, ScheduleTiersScreen.id);
                    } else {
                      Navigator.pushNamed(context, NearbyStoresScreen.id);
                    }
                  },
                  child: Text(
                    'Continue',
                    style: FoamText.labelLg(color: AppColors.onPrimary),
                  ),
                ),
              ),
              if (provider.hasTiersLoaded &&
                  !provider.hasStoresWithinMaxRadius) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.5),
                      ),
                      backgroundColor: AppColors.surfaceContainerLowest,
                      shape: RoundedRectangleBorder(
                        borderRadius: FoamRadius.all,
                      ),
                    ),
                    onPressed: () {
                      Navigator.pushNamed(context, ServicesScreen.id);
                    },
                    icon: const Icon(Icons.cleaning_services_rounded,
                        color: AppColors.primary, size: 18),
                    label: Text(
                      'Explore All Services',
                      style: FoamText.labelLg(color: AppColors.primary),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],
          ),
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
