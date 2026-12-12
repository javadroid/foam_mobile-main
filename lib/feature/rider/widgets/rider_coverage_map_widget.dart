
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:foam_mobile/core/services/location_service.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class RiderCoverageMapWidget extends StatefulWidget {
  final LatLng? initialCenter;
  final double initialRadiusKm;
  final Function({
    required double latitude,
    required double longitude,
    required double radiusKm,
    required String routeDescription,
  }) onCoverageChanged;
  final double height;
  final bool showHeader;
  final bool showSaveButton;

  const RiderCoverageMapWidget({
    super.key,
    this.initialCenter,
    this.initialRadiusKm = 5.0,
    required this.onCoverageChanged,
    this.height = 300.0,
    this.showHeader = true,
    this.showSaveButton = true,
  });

  @override
  State<RiderCoverageMapWidget> createState() => _RiderCoverageMapWidgetState();
}

class _RiderCoverageMapWidgetState extends State<RiderCoverageMapWidget> {
  late LatLng _center;
  late double _radiusKm;
  GoogleMapController? _mapController;
  bool _isLocating = false;
  bool _isSaving = false;
  String _areaDescription = 'Detecting coverage zone...';

  // Location search state
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _searchDebounce;
  Timer? _saveResetTimer;
  List<AddressSuggestion> _addressSuggestions = <AddressSuggestion>[];
  bool _isSearchingSuggestions = false;
  bool _showSuggestions = false;
  String? _lastSelectedAddress;

  @override
  void initState() {
    super.initState();
    // Default to Port Harcourt (Eneka) if no initialCenter supplied
    _center = widget.initialCenter ?? const LatLng(4.8633, 7.0292);
    _radiusKm = widget.initialRadiusKm.clamp(1.0, 35.0);
    _updateAreaDescription();

    // Automatically attempt to locate rider on first load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _detectCurrentLocation(silent: true);
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _saveResetTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    final String trimmed = query.trim();
    if (_lastSelectedAddress != null && trimmed == _lastSelectedAddress) {
      return;
    }
    _lastSelectedAddress = null;

    _searchDebounce?.cancel();

    if (trimmed.length < 2) {
      setState(() {
        _addressSuggestions = <AddressSuggestion>[];
        _isSearchingSuggestions = false;
        _showSuggestions = false;
      });
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 280), () async {
      setState(() => _isSearchingSuggestions = true);
      final List<AddressSuggestion> results =
          await LocationService.searchAddressSuggestions(trimmed);
      if (!mounted) return;
      setState(() {
        _addressSuggestions = results;
        _isSearchingSuggestions = false;
        _showSuggestions = results.isNotEmpty;
      });
    });
  }

  Future<void> _selectSuggestion(AddressSuggestion suggestion) async {
    _searchFocusNode.unfocus();
    setState(() {
      _showSuggestions = false;
      _addressSuggestions = <AddressSuggestion>[];
      _isSearchingSuggestions = true;
    });

    _searchController.text = suggestion.fullAddress.isNotEmpty
        ? suggestion.fullAddress
        : suggestion.title;
    _lastSelectedAddress = _searchController.text;

    final UserLocationDetails details =
        await LocationService.resolveSuggestionDetails(suggestion);

    if (!mounted) return;
    setState(() => _isSearchingSuggestions = false);

    if (details.latitude == 0.0 && details.longitude == 0.0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not resolve coordinates for this location.')),
      );
      return;
    }

    _setCenter(LatLng(details.latitude, details.longitude), animateCamera: true);
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    _lastSelectedAddress = null;
    setState(() {
      _addressSuggestions = <AddressSuggestion>[];
      _showSuggestions = false;
      _isSearchingSuggestions = false;
    });
  }

  void _updateAreaDescription() {
    final areaSqKm = (math.pi * _radiusKm * _radiusKm).toStringAsFixed(0);
    // Derive sensible neighborhood name based on latitude/longitude proximity
    String regionName = 'Custom Zone';
    if ((_center.latitude - 4.86).abs() < 0.1 && (_center.longitude - 7.03).abs() < 0.1) {
      regionName = 'Port Harcourt · Eneka Hub';
    } else if ((_center.latitude - 4.82).abs() < 0.1 && (_center.longitude - 7.01).abs() < 0.1) {
      regionName = 'Port Harcourt · Town & GRA';
    } else if ((_center.latitude - 6.45).abs() < 0.2 && (_center.longitude - 3.48).abs() < 0.2) {
      regionName = 'Lagos · Lekki & Island';
    } else if ((_center.latitude - 9.08).abs() < 0.2 && (_center.longitude - 7.48).abs() < 0.2) {
      regionName = 'Abuja · Central Metro';
    } else {
      regionName = 'Coverage Center (${_center.latitude.toStringAsFixed(3)}, ${_center.longitude.toStringAsFixed(3)})';
    }

    _areaDescription = '$regionName · ${_radiusKm.toStringAsFixed(1)} km radius (~$areaSqKm km²)';

    widget.onCoverageChanged(
      latitude: _center.latitude,
      longitude: _center.longitude,
      radiusKm: _radiusKm,
      routeDescription: _areaDescription,
    );
  }

  double _calculateZoomForRadius(double radiusKm) {
    // Dynamic camera zoom formula so the full circle remains visible
    // 1km ~ 14.8, 5km ~ 12.8, 10km ~ 11.8, 20km ~ 10.8, 30km ~ 10.0
    final zoom = 14.8 - (math.log(radiusKm) / math.ln2) * 0.72;
    return zoom.clamp(9.5, 15.5);
  }

  Future<void> _detectCurrentLocation({bool silent = false}) async {
    if (!mounted) return;
    setState(() => _isLocating = true);

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!silent && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location services are disabled on device.')),
          );
        }
        setState(() => _isLocating = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (!silent && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Location permissions denied.')),
            );
          }
          setState(() => _isLocating = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!silent && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permissions permanently denied in settings.')),
          );
        }
        setState(() => _isLocating = false);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 4),
        ),
      );

      final newCenter = LatLng(position.latitude, position.longitude);
      _setCenter(newCenter, animateCamera: true);

      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Centered to your GPS location: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}',
              style: FoamText.bodyMd(color: AppColors.onPrimary),
            ),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      debugPrint('[CoverageMap] Could not auto-detect location: $e');
      // Keep existing center gracefully
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _setCenter(LatLng newCenter, {bool animateCamera = false}) {
    setState(() {
      _center = newCenter;
      _updateAreaDescription();
    });

    if (animateCamera && _mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: newCenter,
            zoom: _calculateZoomForRadius(_radiusKm),
          ),
        ),
      );
    }
  }

  void _setRadius(double newRadiusKm) {
    final clamped = newRadiusKm.clamp(1.0, 35.0);
    setState(() {
      _radiusKm = clamped;
      _updateAreaDescription();
    });
    // Do not animateCamera / zoom map when adjusting radius, keeping user's camera zoom level stable
  }

  void _handleSave() {
    _saveResetTimer?.cancel();
    setState(() => _isSaving = true);
    // Re-emit latest coverage so the parent can persist it.
    _updateAreaDescription();
    _saveResetTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _isSaving = false);
    });
  }

  Set<Circle> _buildCircles() {
    return {
      // 1. Shaded coverage circle with brand teal fill and defined boundary
      Circle(
        circleId: const CircleId('coverage_radius_circle'),
        center: _center,
        radius: _radiusKm * 1000, // in meters
        fillColor: AppColors.aquaCyan.withValues(alpha: 0.18), // clear shaded portion
        strokeColor: AppColors.aquaCyan, // defined teal border
        strokeWidth: 3,
      ),
      // 2. Inner core circle highlighting the center coordinate
      Circle(
        circleId: const CircleId('coverage_center_anchor'),
        center: _center,
        radius: math.min(180.0, _radiusKm * 1000 * 0.08),
        fillColor: AppColors.primary.withValues(alpha: 0.65),
        strokeColor: AppColors.surfaceContainerLowest,
        strokeWidth: 2,
      ),
    };
  }

  Set<Marker> _buildMarkers() {
    // Calculate perimeter handle position to the East of center
    final cosLat = math.cos(_center.latitude * math.pi / 180.0);
    final effectiveCos = cosLat.abs() < 0.001 ? 1.0 : cosLat;
    final deltaLng = _radiusKm / (111.32 * effectiveCos);
    final perimeterPoint = LatLng(_center.latitude, _center.longitude + deltaLng);

    return {
      // 1. Center Pin: Can be dragged to MOVE the entire shaded coverage zone
      Marker(
        markerId: const MarkerId('coverage_center_marker'),
        position: _center,
        draggable: true,
        onDrag: (newPosition) {
          setState(() {
            _center = newPosition;
            _updateAreaDescription();
          });
        },
        onDragEnd: (newPosition) => _setCenter(newPosition),
        infoWindow: InfoWindow(
          title: 'Coverage Center Point',
          snippet: 'Drag to move center • ${_center.latitude.toStringAsFixed(4)}, ${_center.longitude.toStringAsFixed(4)}',
        ),
      ),

      // 2. Perimeter Handle Pin: Can be dragged to EXPAND or CONTRACT radius directly on the map!
      Marker(
        markerId: const MarkerId('coverage_perimeter_handle'),
        position: perimeterPoint,
        draggable: true,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan),
        infoWindow: InfoWindow(
          title: 'Coverage Radius: ${_radiusKm.toStringAsFixed(1)} km',
          snippet: 'Drag outward to expand, inward to contract radius',
        ),
        onDrag: (newPosition) {
          final distMeters = Geolocator.distanceBetween(
            _center.latitude,
            _center.longitude,
            newPosition.latitude,
            newPosition.longitude,
          );
          final km = (distMeters / 1000.0).clamp(1.0, 35.0);
          setState(() {
            _radiusKm = km;
            _updateAreaDescription();
          });
        },
        onDragEnd: (newPosition) {
          final distMeters = Geolocator.distanceBetween(
            _center.latitude,
            _center.longitude,
            newPosition.latitude,
            newPosition.longitude,
          );
          _setRadius(distMeters / 1000.0);
        },
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final areaSqKm = (math.pi * _radiusKm * _radiusKm).toStringAsFixed(0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showHeader) ...[
          Text(
            'Adjust Coverage Zone',
            style: FoamText.headlineMd(),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Coverage Route & Radius',
                  overflow: TextOverflow.ellipsis,
                  style: FoamText.titleMd(),
                ),
              ),
              const SizedBox(width: 12),
              _buildZonePill(),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Tap or drag on the map to shift your coverage center. Use the slider to adjust your delivery perimeter.',
            style: FoamText.bodyMd(),
          ),
          const SizedBox(height: 16),
        ],

        // Location search field with autocomplete suggestions
        _buildSearchField(),

        const SizedBox(height: 12),

        // Google Map View with Circular Coverage Area
        Container(
          height: widget.height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: FoamRadius.allLg,
          ),
          child: Stack(
            children: [
              GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: _center,
                  zoom: _calculateZoomForRadius(_radiusKm),
                ),
                onMapCreated: (controller) {
                  _mapController = controller;
                },
                onTap: (tappedPos) => _setCenter(tappedPos),
                circles: _buildCircles(),
                markers: _buildMarkers(),
                gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                  Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
                },
                myLocationEnabled: false,
                myLocationButtonEnabled: false,
                zoomGesturesEnabled: true,
                zoomControlsEnabled: false,
                scrollGesturesEnabled: true,
                rotateGesturesEnabled: true,
                tiltGesturesEnabled: false,
                mapToolbarEnabled: false,
              ),

              // Map Overlay: Zoom In / Zoom Out / Auto-Fit Buttons
              Positioned(
                top: 12,
                left: 12,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildMapIconButton(
                      icon: Icons.add,
                      tooltip: 'Zoom In',
                      color: AppColors.onSurface,
                      onTap: () => _mapController?.animateCamera(CameraUpdate.zoomIn()),
                    ),
                    const SizedBox(height: 8),
                    _buildMapIconButton(
                      icon: Icons.remove,
                      tooltip: 'Zoom Out',
                      color: AppColors.onSurface,
                      onTap: () => _mapController?.animateCamera(CameraUpdate.zoomOut()),
                    ),
                    const SizedBox(height: 8),
                    _buildMapIconButton(
                      icon: Icons.fit_screen,
                      tooltip: 'Fit Coverage Area',
                      color: AppColors.primary,
                      onTap: () {
                        if (_mapController != null) {
                          _mapController!.animateCamera(
                            CameraUpdate.newCameraPosition(
                              CameraPosition(
                                target: _center,
                                zoom: _calculateZoomForRadius(_radiusKm),
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),

              // Map Overlay: Center on My GPS Button
              Positioned(
                top: 12,
                right: 12,
                child: Material(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: _isLocating ? null : () => _detectCurrentLocation(silent: false),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _isLocating
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary,
                                  ),
                                )
                              : const Icon(Icons.my_location, size: 16, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Text(
                            'My Location',
                            style: FoamText.labelSm(color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Map Overlay: Coordinates Pill
              Positioned(
                bottom: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.inverseSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.radar, size: 14, color: AppColors.aquaMist),
                      const SizedBox(width: 6),
                      Text(
                        'Center: ${_center.latitude.toStringAsFixed(4)}, ${_center.longitude.toStringAsFixed(4)}',
                        style: FoamText.monoMd(color: AppColors.inverseOnSurface),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Radius Slider & Presets
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: FoamRadius.allXl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.route, size: 18, color: AppColors.primary),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Coverage Radius',
                            overflow: TextOverflow.ellipsis,
                            style: FoamText.labelLg(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_radiusKm.toStringAsFixed(1)} km (~$areaSqKm km²)',
                    style: FoamText.monoMd(color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Slider with Stepper Buttons on Ends
              Row(
                children: [
                  _buildStepperButton(
                    icon: Icons.remove,
                    onPressed: _radiusKm > 1.5 ? () => _setRadius(_radiusKm - 1.0) : null,
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.primary,
                        inactiveTrackColor: AppColors.surfaceVariant,
                        thumbColor: AppColors.primary,
                        overlayColor: AppColors.primary.withValues(alpha: 0.12),
                        trackHeight: 4,
                      ),
                      child: Slider(
                        value: _radiusKm,
                        min: 1.0,
                        max: 30.0,
                        divisions: 29,
                        label: '${_radiusKm.toStringAsFixed(1)} km',
                        onChanged: (val) => _setRadius(val),
                      ),
                    ),
                  ),
                  _buildStepperButton(
                    icon: Icons.add,
                    onPressed: _radiusKm < 29.5 ? () => _setRadius(_radiusKm + 1.0) : null,
                  ),
                ],
              ),

              const SizedBox(height: 4),

              // Quick Preset Radius Chips (2 x 2 grid)
              Row(
                children: [
                  Expanded(child: _buildPresetChip(3.0, '3 km · Local')),
                  const SizedBox(width: 8),
                  Expanded(child: _buildPresetChip(5.0, '5 km · City')),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _buildPresetChip(10.0, '10 km · Town')),
                  const SizedBox(width: 8),
                  Expanded(child: _buildPresetChip(20.0, '20 km · Metro')),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Hub Summary Pill
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: FoamRadius.allMd,
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _areaDescription,
                  style: FoamText.labelMd(color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),

        if (widget.showSaveButton) ...[
          const SizedBox(height: 16),

          // Primary Action
          _buildConfirmCta(),
        ],
      ],
    );
  }

  Widget _buildZonePill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${_radiusKm.toStringAsFixed(1)} km Zone',
        style: FoamText.labelSm(color: AppColors.primary),
      ),
    );
  }

  Widget _buildConfirmCta() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: AppColors.primaryGradient),
          borderRadius: FoamRadius.allMd,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: FoamRadius.allMd,
            onTap: _isSaving ? null : _handleSave,
            child: Center(
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.onPrimary,
                      ),
                    )
                  : Text(
                      'Save Coverage Area',
                      style: FoamText.labelLg(color: AppColors.onPrimary),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepperButton({required IconData icon, required VoidCallback? onPressed}) {
    final enabled = onPressed != null;
    return Material(
      color: AppColors.surfaceContainerLowest,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 18,
            color: enabled ? AppColors.primary : AppColors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          focusNode: _searchFocusNode,
          onChanged: _onSearchChanged,
          textInputAction: TextInputAction.search,
          style: FoamText.bodyMd(color: AppColors.onSurface),
          decoration: InputDecoration(
            hintText: 'Search a location, area or address...',
            hintStyle: FoamText.bodyMd(),
            prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.onSurfaceVariant),
            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            suffixIcon: _isSearchingSuggestions
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                  )
                : (_searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18, color: AppColors.onSurfaceVariant),
                        onPressed: _clearSearch,
                        tooltip: 'Clear search',
                      )
                    : null),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            filled: true,
            fillColor: AppColors.surfaceContainerLowest,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
        ),
        if (_showSuggestions && _addressSuggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 180),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: FoamRadius.allLg,
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: _addressSuggestions.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: AppColors.outlineVariant),
              itemBuilder: (context, index) {
                final AddressSuggestion suggestion = _addressSuggestions[index];
                return ListTile(
                  dense: true,
                  leading: const Icon(
                    Icons.location_on_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    suggestion.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FoamText.labelMd(),
                  ),
                  subtitle: suggestion.subtitle.isNotEmpty
                      ? Text(
                          suggestion.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FoamText.labelSm(),
                        )
                      : null,
                  onTap: () => _selectSuggestion(suggestion),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMapIconButton({
    required IconData icon,
    required String tooltip,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.surfaceContainerLowest,
      borderRadius: FoamRadius.all,
      child: InkWell(
        borderRadius: FoamRadius.all,
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: color),
          ),
        ),
      ),
    );
  }

  Widget _buildPresetChip(double km, String label) {
    final isSelected = (_radiusKm - km).abs() < 0.2;
    return GestureDetector(
      onTap: () => _setRadius(km),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surfaceContainerLowest,
          borderRadius: FoamRadius.allMd,
        ),
        child: Text(
          label,
          style: FoamText.labelSm(
            color: isSelected ? AppColors.onPrimary : AppColors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
