import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/feature/rider/controller/rider_provider.dart';
import 'package:foam_mobile/feature/rider/models/rider_models.dart';
import 'package:foam_mobile/utils/values.dart';

class RiderActiveRideScreen extends StatefulWidget {
  static const String id = '/rider/active-ride';
  final ActiveRide ride;

  const RiderActiveRideScreen({super.key, required this.ride});

  @override
  State<RiderActiveRideScreen> createState() => _RiderActiveRideScreenState();
}

class _RiderActiveRideScreenState extends State<RiderActiveRideScreen> {
  final currencyFormatter = NumberFormat('#,###');
  final _pinController = TextEditingController();
  GoogleMapController? _mapController;
  String? _lastRenderedStage;

  // ── Live navigation state ──
  StreamSubscription<Position>? _positionStream;
  LatLng? _riderPos; // live device position (falls back to coverage center)
  Polyline? _routePolyline; // real driving route to the active target
  double? _routeDistanceKm; // distance along the fetched route
  bool _followRider = true; // camera follows the rider as they move
  bool _isFetchingRoute = false;
  bool _programmaticCameraMove = false; // true while we animate the camera
  String? _routeKey; // "lat,lng->lat,lng" guard so we don't refetch needlessly
  LatLng? _lastRouteOrigin;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startLocationTracking();
    });
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _pinController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  /// Stream the device GPS so the rider marker and camera move in real time.
  Future<void> _startLocationTracking() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null && mounted) {
          _onPositionUpdate(last);
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }

      final last = await Geolocator.getLastKnownPosition();
      if (last != null && mounted) _onPositionUpdate(last);

      _positionStream = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10, // metres before an update is emitted
        ),
      ).listen(
        _onPositionUpdate,
        onError: (Object e) => debugPrint('[RiderNav] position stream error: $e'),
      );
    } catch (e) {
      debugPrint('[RiderNav] could not start location tracking: $e');
    }
  }

  void _onPositionUpdate(Position position) {
    if (!mounted) return;
    final newPos = LatLng(position.latitude, position.longitude);
    setState(() => _riderPos = newPos);

    // Keep the camera locked onto the rider when follow mode is on.
    if (_followRider && _mapController != null) {
      _programmaticCameraMove = true;
      _mapController!
          .animateCamera(CameraUpdate.newLatLng(newPos))
          .catchError((_) {});
    }

    // Refetch the driving route when the rider has moved meaningfully.
    final movedFar = _lastRouteOrigin == null ||
        Geolocator.distanceBetween(
              _lastRouteOrigin!.latitude,
              _lastRouteOrigin!.longitude,
              newPos.latitude,
              newPos.longitude,
            ) >
            40;
    if (movedFar) {
      final provider = Provider.of<RiderProvider>(context, listen: false);
      final ride = provider.currentActiveRide ?? widget.ride;
      final target = _targetForStage(ride, ride.stage);
      if (target != null) _fetchRoute(newPos, target);
    }
  }

  void _fitRouteBounds(LatLng p1, LatLng p2) {
    if (_mapController == null) return;
    final south = math.min(p1.latitude, p2.latitude);
    final north = math.max(p1.latitude, p2.latitude);
    final west = math.min(p1.longitude, p2.longitude);
    final east = math.max(p1.longitude, p2.longitude);

    final bounds = LatLngBounds(
      southwest: LatLng(south, west),
      northeast: LatLng(north, east),
    );

    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted && _mapController != null) {
        _programmaticCameraMove = true;
        if ((north - south).abs() < 0.0005 && (east - west).abs() < 0.0005) {
          _mapController!
              .animateCamera(CameraUpdate.newLatLngZoom(p1, 15.0))
              .catchError((_) {});
        } else {
          _mapController!
              .animateCamera(CameraUpdate.newLatLngBounds(bounds, 50))
              .catchError((_) {});
        }
      }
    });
  }

  double _calculateDistanceKm(LatLng p1, LatLng p2) {
    const earthRadius = 6371.0; // km
    final dLat = (p2.latitude - p1.latitude) * (math.pi / 180.0);
    final dLon = (p2.longitude - p1.longitude) * (math.pi / 180.0);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(p1.latitude * (math.pi / 180.0)) *
            math.cos(p2.latitude * (math.pi / 180.0)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  /// The active navigation target for the current ride stage, or null when the
  /// rider should not be navigating (e.g. delivered / dropped off).
  LatLng? _targetForStage(ActiveRide ride, String stage) {
    if (stage == 'DELIVERED' || stage == 'DROPPED_AT_STORE') return null;

    final riderFallback = _riderPos ?? const LatLng(4.8633, 7.0292);
    final customerPos =
        (ride.customerLatitude != null && ride.customerLongitude != null)
            ? LatLng(ride.customerLatitude!, ride.customerLongitude!)
            : LatLng(riderFallback.latitude + 0.012, riderFallback.longitude + 0.008);
    final storePos = (ride.storeLatitude != null && ride.storeLongitude != null)
        ? LatLng(ride.storeLatitude!, ride.storeLongitude!)
        : const LatLng(4.8156, 7.0498);

    final bool isHeadingToStore =
        (stage == 'PICKED_UP' || stage == 'RIDER_TO_STORE');
    return isHeadingToStore ? storePos : customerPos;
  }

  /// Clear any cached route so the next fetch reflects a new target/stage.
  void _resetRoute() {
    _routeKey = null;
    _routePolyline = null;
    _routeDistanceKm = null;
    _lastRouteOrigin = null;
  }

  /// Fetch the real driving route from Google Directions and update the
  /// polyline, distance and camera. Falls back to a straight line on failure.
  Future<void> _fetchRoute(LatLng origin, LatLng target) async {
    final key =
        '${origin.latitude.toStringAsFixed(5)},${origin.longitude.toStringAsFixed(5)}'
        '->${target.latitude.toStringAsFixed(5)},${target.longitude.toStringAsFixed(5)}';
    if (_routeKey == key || _isFetchingRoute) return;

    _isFetchingRoute = true;
    _lastRouteOrigin = origin;

    final Uri uri = Uri.parse(
      'https://maps.googleapis.com/maps/api/directions/json'
      '?origin=${origin.latitude},${origin.longitude}'
      '&destination=${target.latitude},${target.longitude}'
      '&mode=driving'
      '&key=${Constants.googleMapsApiKey}',
    );

    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final routes = data['routes'];
        if (data['status'] == 'OK' && routes is List && routes.isNotEmpty) {
          final overview = routes[0]['overview_polyline']?['points']?.toString();
          if (overview != null && overview.isNotEmpty) {
            final points = _decodePolylines([overview]);
            if (points.length >= 2 && mounted) {
              double distKm = 0;
              for (int i = 1; i < points.length; i++) {
                distKm += _calculateDistanceKm(points[i - 1], points[i]);
              }
              setState(() {
                _routeKey = key;
                _routePolyline = Polyline(
                  polylineId: const PolylineId('active_route'),
                  points: points,
                  color: AppColors.primary,
                  width: 5,
                  startCap: Cap.roundCap,
                  endCap: Cap.roundCap,
                  jointType: JointType.round,
                );
                _routeDistanceKm = distKm;
              });
            }
          }
        } else {
          debugPrint(
              '[RiderNav] Directions API status: ${data['status']} - ${data['error_message'] ?? ''}');
        }
      }
    } catch (e) {
      debugPrint('[RiderNav] directions fetch error: $e');
    } finally {
      _isFetchingRoute = false;
    }
  }

  /// Decode Google's encoded polyline format into map coordinates.
  List<LatLng> _decodePolylines(List<String> encoded) {
    final List<LatLng> result = <LatLng>[];
    for (final String encodedStr in encoded) {
      int index = 0;
      int lat = 0;
      int lng = 0;
      while (index < encodedStr.length) {
        int shift = 0;
        int result0 = 0;
        int b;
        do {
          b = encodedStr.codeUnitAt(index++) - 63;
          result0 |= (b & 0x1f) << shift;
          shift += 5;
        } while (b >= 0x20);
        final int dLat = (result0 & 1) != 0 ? ~(result0 >> 1) : (result0 >> 1);
        lat += dLat;

        shift = 0;
        result0 = 0;
        do {
          b = encodedStr.codeUnitAt(index++) - 63;
          result0 |= (b & 0x1f) << shift;
          shift += 5;
        } while (b >= 0x20);
        final int dLng = (result0 & 1) != 0 ? ~(result0 >> 1) : (result0 >> 1);
        lng += dLng;

        result.add(LatLng(lat / 1e5, lng / 1e5));
      }
    }
    return result;
  }

  void _promptPinModal({
    required String title,
    required String description,
    required Function(String) onPinConfirmed,
  }) {
    _pinController.clear(); // Always blank; rider must ask customer in person
    final pinStyle = FoamText.monoMd().copyWith(
      fontSize: 24,
      letterSpacing: 8,
      color: AppColors.onSurface,
    );
    showDialog(
      context: context,
      barrierColor: AppColors.onSurface.withValues(alpha: 0.4),
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        insetPadding:
            const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allXl),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primaryTint,
                        borderRadius: FoamRadius.allMd,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.pin,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: FoamText.titleLg()),
                          const SizedBox(height: 4),
                          Text(description, style: FoamText.bodyMd()),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _pinController,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  textAlign: TextAlign.center,
                  style: pinStyle,
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '0000',
                    hintStyle:
                        pinStyle.copyWith(color: AppColors.onSurfaceVariant),
                    filled: true,
                    fillColor: AppColors.surfaceContainerLow,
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
                      borderSide:
                          BorderSide(color: AppColors.primary, width: 2),
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 54,
                  child: Material(
                    color: Colors.transparent,
                    child: Ink(
                      decoration: BoxDecoration(
                        borderRadius: FoamRadius.allMd,
                        gradient: LinearGradient(
                            colors: AppColors.primaryGradient),
                      ),
                      child: InkWell(
                        borderRadius: FoamRadius.allMd,
                        onTap: () {
                          final pin = _pinController.text.trim();
                          if (pin.length == 4) {
                            Navigator.pop(ctx);
                            onPinConfirmed(pin);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content:
                                      Text('Please enter valid 4-digit PIN')),
                            );
                          }
                        },
                        child: Center(
                          child: Text(
                            'Confirm & Advance',
                            style: FoamText.labelLg(color: AppColors.onPrimary),
                          ),
                        ),
                      ),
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

  Future<void> _advanceStage(String nextStage, {String? pin}) async {
    final provider = Provider.of<RiderProvider>(context, listen: false);
    final ok = await provider.progressLifecycle(nextStage, pin: pin);

    if (!mounted) return;

    if (!ok && provider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage!),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<RiderProvider>(context);
    final ride = provider.currentActiveRide ?? widget.ride;
    final stage = ride.stage;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 68,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Center(
            child: Material(
              color: AppColors.surfaceContainerLow,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.pop(context),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(
                    Icons.arrow_back,
                    size: 20,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
        title: Text(
          'Active Ride (${ride.orderNumber})',
          style: FoamText.titleLg(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Interactive Navigation Map (Customer Location on accept -> Store Location after PIN)
              if (stage != 'DELIVERED' && stage != 'DROPPED_AT_STORE') ...[
                _buildNavigationMapCard(ride, stage, provider),
                const SizedBox(height: 24),
              ],

              // 2. Main Action Card or Completion Card
              if (stage == 'DELIVERED' || stage == 'DROPPED_AT_STORE')
                _buildDeliveryCelebrationCard(ride, provider)
              else
                _buildActiveLegCard(ride, stage, provider),

              const SizedBox(height: 24),

              // 4. Trip & Contact Details
              _buildTripDetailsCard(ride),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationMapCard(
      ActiveRide ride, String stage, RiderProvider provider) {
    final rider = provider.currentRider;
    // Prefer the live device GPS; fall back to the rider's coverage center.
    final fallbackPos =
        (rider?.coverageLatitude != null && rider?.coverageLongitude != null)
            ? LatLng(rider!.coverageLatitude!, rider.coverageLongitude!)
            : const LatLng(4.8633, 7.0292);
    final riderPos = _riderPos ?? fallbackPos;

    final customerPos =
        (ride.customerLatitude != null && ride.customerLongitude != null)
            ? LatLng(ride.customerLatitude!, ride.customerLongitude!)
            : LatLng(riderPos.latitude + 0.012, riderPos.longitude + 0.008);

    final storePos = (ride.storeLatitude != null && ride.storeLongitude != null)
        ? LatLng(ride.storeLatitude!, ride.storeLongitude!)
        : const LatLng(4.8156, 7.0498);

    final bool isHeadingToStore =
        (stage == 'PICKED_UP' || stage == 'RIDER_TO_STORE');
    final LatLng targetPos = isHeadingToStore ? storePos : customerPos;

    // Use the road-route distance when a route is loaded, else straight-line.
    final double distanceKm =
        _routeDistanceKm ?? _calculateDistanceKm(riderPos, targetPos);
    final int etaMins = math.max(2, (distanceKm / 25.0 * 60).round() + 1);

    final String targetTitle = stage == 'RIDER_TO_STORE'
        ? 'Store Pickup: ${ride.storeName}'
        : isHeadingToStore
            ? 'Store Drop-off: ${ride.storeName}'
            : 'Customer Pickup: ${ride.customerName}';

    final String targetAddress = isHeadingToStore
        ? (ride.storeAddress.isNotEmpty ? ride.storeAddress : 'Store Location')
        : (ride.pickupAddress.isNotEmpty
            ? ride.pickupAddress
            : 'Customer Pickup Address');

    final String badgeLabel = isHeadingToStore
        ? 'NAVIGATING TO STORE LOCATION'
        : 'NAVIGATING TO CUSTOMER LOCATION';

    final IconData badgeIcon =
        isHeadingToStore ? Icons.storefront_rounded : Icons.location_on_rounded;

    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('rider_pos'),
        position: riderPos,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow:
            const InfoWindow(title: 'You (Rider)', snippet: 'Current Position'),
      ),
      Marker(
        markerId:
            MarkerId(isHeadingToStore ? 'store_target' : 'customer_target'),
        position: targetPos,
        icon: BitmapDescriptor.defaultMarkerWithHue(
          isHeadingToStore
              ? BitmapDescriptor.hueOrange
              : BitmapDescriptor.hueRed,
        ),
        infoWindow: InfoWindow(title: targetTitle, snippet: targetAddress),
      ),
    };

    // Real driving route when available; otherwise a straight dashed connector.
    final polylines = <Polyline>{
      if (_routePolyline != null)
        _routePolyline!
      else
        Polyline(
          polylineId: PolylineId(
              isHeadingToStore ? 'route_to_store' : 'route_to_customer'),
          points: [riderPos, targetPos],
          color: AppColors.primary,
          width: 4,
          patterns: [PatternItem.dash(14), PatternItem.gap(6)],
        ),
    };

    // On first render and whenever the stage/target changes, reset the route
    // and fetch fresh directions from the rider's live position.
    if (_lastRenderedStage != stage) {
      _lastRenderedStage = stage;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _resetRoute();
        _fetchRoute(riderPos, targetPos);
        _fitRouteBounds(riderPos, targetPos);
      });
    }

    return ClipRRect(
      borderRadius: FoamRadius.allLg,
      child: Container(
        width: double.infinity,
        color: AppColors.surfaceContainerLowest,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Icon(badgeIcon, color: AppColors.primary, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      badgeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FoamText.labelSm(color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: _followRider
                        ? AppColors.primary
                        : AppColors.primaryTint,
                    borderRadius: FoamRadius.allMd,
                    child: InkWell(
                      onTap: () {
                        setState(() => _followRider = true);
                        _fitRouteBounds(riderPos, targetPos);
                      },
                      borderRadius: FoamRadius.allMd,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.my_location,
                                size: 14,
                                color: _followRider
                                    ? AppColors.onPrimary
                                    : AppColors.primary),
                            const SizedBox(width: 4),
                            Text(
                              _followRider ? 'Following' : 'Recenter',
                              style: FoamText.labelSm(
                                color: _followRider
                                    ? AppColors.onPrimary
                                    : AppColors.primary,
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
            SizedBox(
              height: 350,
              width: double.infinity,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: riderPos,
                        zoom: 14.0,
                      ),
                      markers: markers,
                      polylines: polylines,
                      zoomControlsEnabled: false,
                      myLocationButtonEnabled: false,
                      compassEnabled: false,
                      mapToolbarEnabled: false,
                      gestureRecognizers:
                          <Factory<OneSequenceGestureRecognizer>>{
                        Factory<OneSequenceGestureRecognizer>(
                            () => EagerGestureRecognizer()),
                      },
                      onMapCreated: (controller) {
                        _mapController = controller;
                        _fetchRoute(riderPos, targetPos);
                        _fitRouteBounds(riderPos, targetPos);
                      },
                      onCameraMoveStarted: () {
                        // A move we triggered (animateCamera / fit bounds)
                        // keeps follow mode; a user pan disengages it.
                        if (_programmaticCameraMove) {
                          _programmaticCameraMove = false;
                        } else if (_followRider) {
                          setState(() => _followRider = false);
                        }
                      },
                    ),
                  ),
                  // Floating ETA pill over the map
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.inverseSurface,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.schedule,
                              color: AppColors.aquaMist, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            'Est. Arrival: ~$etaMins mins',
                            style: FoamText.labelSm(
                                color: AppColors.inverseOnSurface),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${distanceKm.toStringAsFixed(1)} km',
                              style:
                                  FoamText.labelSm(color: AppColors.onPrimary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      isHeadingToStore
                          ? Icons.storefront
                          : Icons.location_on,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          targetTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FoamText.titleMd(),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          targetAddress,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: FoamText.bodyMd(),
                        ),
                      ],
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

  Widget _buildActiveLegCard(
      ActiveRide ride, String stage, RiderProvider provider) {
    String title = '';
    String subtitle = '';
    String buttonText = '';
    IconData buttonIcon = Icons.arrow_forward;
    VoidCallback onAction = () {};

    if (stage == 'EN_ROUTE_TO_STORE') {
      title = 'Head to Pickup Location';
      subtitle =
          'Arrive at ${ride.pickupAddress.isNotEmpty ? ride.pickupAddress : ride.storeName} to collect laundry and input customer PIN.';
      buttonText = 'Arrived at Pickup';
      buttonIcon = Icons.pin;
      onAction = () {
        _promptPinModal(
          title: 'Confirm Pickup from Customer',
          description: 'Ask customer for their 4-digit pickup PIN.',
          onPinConfirmed: (pin) => _advanceStage('PICKED_UP', pin: pin),
        );
      };
    } else if (stage == 'PICKED_UP') {
      title = 'Head to Store Drop-off';
      subtitle =
          'Items collected! Follow the map to ${ride.storeName} (${ride.storeAddress.isNotEmpty ? ride.storeAddress : "Store location"}).';
      buttonText = 'Confirm Drop-off at Store';
      buttonIcon = Icons.storefront;
      onAction = () {
        _promptPinModal(
          title: 'Store Drop-off Code',
          description:
              'Ask the store for their 4-digit drop-off code to confirm you handed over the laundry.',
          onPinConfirmed: (pin) => _advanceStage('DROPPED_AT_STORE', pin: pin),
        );
      };
    } else if (stage == 'RIDER_TO_STORE') {
      title = 'Head to Store Pickup';
      subtitle =
          'Collect the clean laundry from ${ride.storeName} (${ride.storeAddress.isNotEmpty ? ride.storeAddress : "Store location"}).';
      buttonText = 'Confirm Store Pickup';
      buttonIcon = Icons.storefront;
      onAction = () {
        _promptPinModal(
          title: 'Store Pickup Code',
          description:
              'Ask the store for their 4-digit pickup code to confirm you collected the laundry for delivery.',
          onPinConfirmed: (pin) =>
              _advanceStage('OUT_FOR_DELIVERY', pin: pin),
        );
      };
    } else if (stage == 'OUT_FOR_DELIVERY') {
      title = 'Delivering to Destination';
      subtitle =
          'Deliver package to ${ride.customerName} at ${ride.deliveryAddress}.';
      buttonText = 'Confirm Handover & Enter Delivery PIN';
      buttonIcon = Icons.verified;
      onAction = () {
        _promptPinModal(
          title: 'Customer Delivery PIN',
          description: 'Ask customer for the 4-digit delivery PIN to complete.',
          onPinConfirmed: (pin) => _advanceStage('DELIVERED', pin: pin),
        );
      };
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ride.pickupTime != null || ride.scheduledPickupTime != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: FoamRadius.allMd,
              ),
              child: Row(
                children: [
                  Icon(Icons.schedule,
                      color: AppColors.tertiary, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Scheduled Pickup: ${ride.pickupTime ?? "Scheduled"}',
                      style: FoamText.labelMd(color: AppColors.tertiary),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Text(title, style: FoamText.titleLg()),
          const SizedBox(height: 6),
          Text(subtitle, style: FoamText.bodyMd()),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: Material(
              color: Colors.transparent,
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: FoamRadius.allMd,
                  gradient:
                      LinearGradient(colors: AppColors.primaryGradient),
                ),
                child: InkWell(
                  borderRadius: FoamRadius.allMd,
                  onTap: provider.isLoading ? null : onAction,
                  child: Center(
                    child: provider.isLoading
                        ? SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.onPrimary),
                            ),
                          )
                        : Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(buttonIcon,
                                    color: AppColors.onPrimary, size: 20),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    buttonText,
                                    textAlign: TextAlign.center,
                                    style: FoamText.labelLg(
                                        color: AppColors.onPrimary),
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
          if (stage == 'EN_ROUTE_TO_STORE') ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: Material(
                color: AppColors.errorContainer.withValues(alpha: 0.5),
                borderRadius: FoamRadius.allMd,
                child: InkWell(
                  borderRadius: FoamRadius.allMd,
                  onTap: provider.isLoading
                      ? null
                      : () => _confirmCancelRide(ride.orderId),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.close,
                            size: 18, color: AppColors.error),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Cancel Ride (Release to Nearby Riders)',
                            textAlign: TextAlign.center,
                            style: FoamText.labelMd(color: AppColors.error),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _confirmCancelRide(String orderId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allXl),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded,
                color: AppColors.error, size: 26),
            const SizedBox(width: 8),
            Text('Cancel This Ride?', style: FoamText.titleLg()),
          ],
        ),
        content: Text(
          'Are you sure you want to cancel this pickup? The ride will immediately be made available to other nearby riders.',
          style: FoamText.bodyMd(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Keep Ride',
              style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onError,
              shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final provider =
                  Provider.of<RiderProvider>(context, listen: false);
              final ok = await provider.cancelRide(orderId);
              if (!mounted) return;
              if (ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'Ride cancelled. Order released to nearby riders.'),
                    backgroundColor: AppColors.primary,
                  ),
                );
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content:
                        Text(provider.errorMessage ?? 'Failed to cancel ride'),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
            child: Text(
              'Cancel Ride',
              style: FoamText.labelMd(color: AppColors.onError),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryCelebrationCard(
      ActiveRide ride, RiderProvider provider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_circle_rounded,
              color: AppColors.primary,
              size: 48,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            ride.stage == 'DROPPED_AT_STORE'
                ? 'Dropped Off at Store!'
                : 'Delivery Completed!',
            style: FoamText.headlineMd(),
          ),
          const SizedBox(height: 6),
          Text(
            ride.stage == 'DROPPED_AT_STORE'
                ? 'Order ${ride.orderNumber} successfully delivered to ${ride.storeName}. Earnings credited to your wallet.'
                : 'Order ${ride.orderNumber} successfully completed and verified.',
            textAlign: TextAlign.center,
            style: FoamText.bodyMd(),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: FoamRadius.allMd,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Earnings Credited:',
                  style: FoamText.labelLg(),
                ),
                Text(
                  '+ ₦${currencyFormatter.format(ride.earnings)}',
                  style: FoamText.titleLg(color: AppColors.primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: Material(
              color: Colors.transparent,
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: FoamRadius.allMd,
                  gradient:
                      LinearGradient(colors: AppColors.primaryGradient),
                ),
                child: InkWell(
                  borderRadius: FoamRadius.allMd,
                  onTap: () {
                    provider.finishActiveRide();
                    Navigator.pop(context);
                  },
                  child: Center(
                    child: Text(
                      'Return to Rider Dashboard',
                      style: FoamText.labelLg(color: AppColors.onPrimary),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTripDetailsCard(ActiveRide ride) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Delivery Information', style: FoamText.titleMd()),
          const SizedBox(height: 16),
          _buildDetailRow(
            icon: Icons.storefront,
            label: 'Store Pickup',
            title: ride.storeName,
            subtitle: ride.pickupAddress,
          ),
          Divider(height: 24, thickness: 1, color: AppColors.outlineVariant),
          _buildDetailRow(
            icon: Icons.location_on,
            label: 'Customer Drop-off',
            title: ride.customerName,
            subtitle: ride.deliveryAddress,
            phone: ride.customerPhone,
          ),
          Divider(height: 24, thickness: 1, color: AppColors.outlineVariant),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Trip Payout', style: FoamText.bodyMd()),
              Text(
                '₦${currencyFormatter.format(ride.earnings)}',
                style: FoamText.titleLg(color: AppColors.primary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String title,
    required String subtitle,
    String? phone,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: FoamRadius.allMd,
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: FoamText.labelSm()),
              const SizedBox(height: 2),
              Text(title, style: FoamText.titleMd()),
              Text(subtitle, style: FoamText.bodyMd()),
            ],
          ),
        ),
        if (phone != null && phone.isNotEmpty)
          Material(
            color: AppColors.primaryTint,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Calling customer $phone...')),
                );
              },
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(Icons.call, color: AppColors.primary, size: 20),
              ),
            ),
          ),
      ],
    );
  }
}
