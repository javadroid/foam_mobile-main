import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/main_screen.dart';
import 'package:foam_mobile/feature/schedule_pickup/controller/schedule_pickup_provider.dart';
import 'package:foam_mobile/feature/schedule_pickup/models/customer_schedule_models.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

class ScheduleTrackingScreen extends StatefulWidget {
  static const String id = '/schedule_pickup/tracking';
  final String? orderId;

  const ScheduleTrackingScreen({super.key, this.orderId});

  @override
  State<ScheduleTrackingScreen> createState() => _ScheduleTrackingScreenState();
}

class _ScheduleTrackingScreenState extends State<ScheduleTrackingScreen> {
  GoogleMapController? _mapController;

  static const LatLng _fallbackCustomer = LatLng(6.4474, 3.4723);
  static const LatLng _fallbackRider = LatLng(6.4510, 3.4755);
  static const LatLng _fallbackStore = LatLng(6.4550, 3.4800);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = Provider.of<SchedulePickupProvider>(context, listen: false);
      final id = widget.orderId ?? (p.lastCreatedOrder?['id']?.toString());
      if (id != null && id.isNotEmpty) {
        p.loadTrackingInfo(id);
      }
    });
  }

  LatLng _parseCoordinate(LocationCoordinate? coord, LatLng fallback) {
    if (coord == null || (coord.latitude == 0.0 && coord.longitude == 0.0)) {
      return fallback;
    }
    return LatLng(coord.latitude, coord.longitude);
  }

  void _onMapCreated(
      GoogleMapController controller, LatLng rider, LatLng customer) {
    _mapController = controller;
    _animateToBounds(rider, customer);
  }

  void _animateToBounds(LatLng p1, LatLng p2) {
    if (_mapController == null) return;
    final south = p1.latitude < p2.latitude ? p1.latitude : p2.latitude;
    final north = p1.latitude > p2.latitude ? p1.latitude : p2.latitude;
    final west = p1.longitude < p2.longitude ? p1.longitude : p2.longitude;
    final east = p1.longitude > p2.longitude ? p1.longitude : p2.longitude;

    final bounds = LatLngBounds(
      southwest: LatLng(south, west),
      northeast: LatLng(north, east),
    );

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted && _mapController != null) {
        if ((north - south).abs() < 0.001 && (east - west).abs() < 0.001) {
          _mapController!
              .animateCamera(CameraUpdate.newLatLngZoom(p1, 15.0))
              .catchError((_) {});
        } else {
          _mapController!
              .animateCamera(CameraUpdate.newLatLngBounds(bounds, 60))
              .catchError((_) {});
        }
      }
    });
  }

  @override
  void dispose() {
    _mapController?.dispose();
    _mapController = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SchedulePickupProvider>(context);
    final tracking = provider.trackingData;

    if (provider.isLoading && tracking == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final isUnlocked = tracking?.isTrackingUnlocked ?? false;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else {
          Navigator.pushReplacementNamed(context, MainScreen.id);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: isUnlocked
            ? _buildLiveMapView(context, provider, tracking)
            : _buildGatedLockedView(context, provider, tracking),
      ),
    );
  }

  /// Gated View: Rendered when order is not yet marked OUT_FOR_DELIVERY
  /// Does NOT instantiate GoogleMap widget to ensure zero crashes and clear customer guidance
  Widget _buildGatedLockedView(
    BuildContext context,
    SchedulePickupProvider provider,
    OrderTrackingData? tracking,
  ) {
    final orderNum = tracking?.orderNumber ??
        (provider.lastCreatedOrder?['orderNumber'] as String? ?? '');
    final storeName = tracking?.storeName ??
        (provider.lastCreatedOrder?['storeName'] as String? ??
            (provider.selectedStore?.name ?? 'Laundry Store'));
    final turnaroundOpt = provider.selectedTurnaroundOption;
    final turnaroundName =
        turnaroundOpt?.name ?? provider.currentStore.turnaroundText;
    final pickupPin = tracking?.pickupPin.isNotEmpty == true
        ? tracking!.pickupPin
        : (provider.lastCreatedOrder?['pickupPin'] as String? ?? '');
    final stage = tracking?.currentStage ?? 'AT_STORE';

    return SafeArea(
      child: Column(
        children: [
          // Top Header Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Material(
                  color: AppColors.surfaceContainerLowest,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      } else {
                        Navigator.pushReplacementNamed(context, MainScreen.id);
                      }
                    },
                    child: const SizedBox(
                      width: 32,
                      height: 32,
                      child: Icon(Icons.arrow_back_rounded,
                          color: AppColors.onSurfaceVariant, size: 20),
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    'Order #$orderNum',
                    style: FoamText.monoMd(color: AppColors.onSurface),
                  ),
                ),
              ],
            ),
          ),

          // Scrollable Body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Informative Order Status Card with Lock Badge
                  Container(
                    key: const Key('gated_locked_card'),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: FoamRadius.allXl,
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Icon(Icons.lock_outline_rounded,
                                color: AppColors.onSurfaceVariant, size: 22),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Live Tracking Locked',
                          textAlign: TextAlign.center,
                          style: FoamText.titleLg(color: AppColors.onSurface),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Live GPS tracking will unlock automatically once your laundry is marked \'Out for Delivery\'.',
                          textAlign: TextAlign.center,
                          style: FoamText.bodyMd(
                              color: AppColors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Progress Stepper: Order Placed -> Picked Up -> At Store / Washing -> Out for Delivery
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: FoamRadius.allXl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Order Progression',
                          style: FoamText.titleLg(color: AppColors.onSurface),
                        ),
                        const SizedBox(height: 20),
                        _buildStepperStep(
                          title: 'Order Placed',
                          subtitle: 'Order confirmed and registered',
                          isDone: true,
                          isActive: false,
                          connectorColor: AppColors.primary,
                        ),
                        _buildStepperStep(
                          title: 'Picked Up',
                          subtitle: stage == 'EN_ROUTE_TO_STORE'
                              ? 'Rider heading to pick up laundry'
                              : 'Laundry collected from address',
                          isDone: stage != 'EN_ROUTE_TO_STORE',
                          isActive: stage == 'EN_ROUTE_TO_STORE' ||
                              stage == 'PICKED_UP',
                          connectorColor: stage == 'AT_STORE' ||
                                  stage == 'OUT_FOR_DELIVERY' ||
                                  stage == 'DELIVERED'
                              ? AppColors.primary
                              : AppColors.outlineVariant,
                        ),
                        _buildStepperStep(
                          title: 'At Store / Washing',
                          subtitle: stage == 'AT_STORE'
                              ? 'Washing & processing at $storeName'
                              : (stage == 'OUT_FOR_DELIVERY' ||
                                      stage == 'DELIVERED'
                                  ? 'Cleaned and packed'
                                  : 'Waiting to arrive at store'),
                          isDone: stage == 'OUT_FOR_DELIVERY' ||
                              stage == 'DELIVERED',
                          isActive: stage == 'AT_STORE',
                          connectorColor: stage == 'DELIVERED'
                              ? AppColors.primary
                              : AppColors.outlineVariant,
                        ),
                        _buildStepperStep(
                          title: 'Out for Delivery',
                          subtitle: stage == 'OUT_FOR_DELIVERY'
                              ? 'Rider dispatched with clean clothes'
                              : 'Live GPS tracking will unlock here',
                          isDone: stage == 'DELIVERED',
                          isActive: stage == 'OUT_FOR_DELIVERY',
                          isGatedLock: stage != 'OUT_FOR_DELIVERY' &&
                              stage != 'DELIVERED',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Store & PIN Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: FoamRadius.allXl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: AppColors.primaryTint,
                                borderRadius: FoamRadius.allMd,
                              ),
                              child: const Icon(Icons.storefront_rounded,
                                  color: AppColors.primary, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Laundry Partner Store',
                                    style: FoamText.labelMd(
                                        color: AppColors.onSurfaceVariant),
                                  ),
                                  Text(
                                    storeName,
                                    style: FoamText.titleMd(
                                        color: AppColors.onSurface),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: FoamRadius.allMd,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.schedule,
                                      size: 18, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Turnaround Speed',
                                    style: FoamText.bodyMd(
                                        color: AppColors.onSurfaceVariant),
                                  ),
                                ],
                              ),
                              Flexible(
                                child: Text(
                                  '$turnaroundName (${turnaroundOpt?.days ?? provider.currentStore.turnaroundDays}d)',
                                  overflow: TextOverflow.ellipsis,
                                  style: FoamText.titleMd(
                                      color: AppColors.onSurface),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint,
                            borderRadius: FoamRadius.allMd,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Pickup PIN',
                                    style:
                                        FoamText.labelMd(color: AppColors.primary),
                                  ),
                                  Text(
                                    'Share with rider at pickup',
                                    style: FoamText.labelSm(
                                        color: AppColors.onSurfaceVariant),
                                  ),
                                ],
                              ),
                              Text(
                                pickupPin.isNotEmpty ? pickupPin : '••••',
                                style: FoamText.titleLg(color: AppColors.primary)
                                    .copyWith(letterSpacing: 2),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Refresh Status Button
                  ElevatedButton.icon(
                    key: const Key('refresh_status_button'),
                    onPressed: () async {
                      final orderId = tracking?.orderId ??
                          (provider.lastCreatedOrder?['id']?.toString() ?? '');
                      if (orderId.isNotEmpty) {
                        await provider.loadTrackingInfo(orderId);
                      }
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Order status refreshed'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: FoamRadius.allMd),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(
                      'Refresh Status',
                      style: FoamText.labelLg(color: AppColors.onPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepperStep({
    required String title,
    required String subtitle,
    required bool isDone,
    required bool isActive,
    bool isGatedLock = false,
    Color? connectorColor,
  }) {
    Widget marker;

    if (isDone) {
      marker = Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check_rounded,
            size: 16, color: AppColors.onPrimary),
      );
    } else if (isActive) {
      marker = Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: AppColors.primaryTint,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary, width: 2),
        ),
        child: Center(
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    } else if (isGatedLock) {
      marker = Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          color: AppColors.surfaceContainerLow,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.lock_outline_rounded,
            size: 14, color: AppColors.onSurfaceVariant),
      );
    } else {
      marker = Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.outlineVariant),
        ),
      );
    }

    final bool isReached = isDone || isActive;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            marker,
            if (connectorColor != null)
              Container(width: 4, height: 32, color: connectorColor),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: FoamText.titleMd(
                    color: isReached
                        ? AppColors.onSurface
                        : AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Live Map View: Rendered once order is marked OUT_FOR_DELIVERY
  Widget _buildLiveMapView(
    BuildContext context,
    SchedulePickupProvider provider,
    OrderTrackingData? tracking,
  ) {
    final customerPos =
        _parseCoordinate(tracking?.customerLocation, _fallbackCustomer);
    final riderPos = _parseCoordinate(tracking?.riderLocation, _fallbackRider);
    final storePos = _parseCoordinate(tracking?.storeLocation, _fallbackStore);

    final deliveryPin = tracking?.deliveryPin.isNotEmpty == true
        ? tracking!.deliveryPin
        : (provider.lastCreatedOrder?['deliveryPin'] as String? ?? '');
    final rider = tracking?.deliveryRider ?? tracking?.pickupRider;
    final orderNum = tracking?.orderNumber ??
        (provider.lastCreatedOrder?['orderNumber'] as String? ?? '');
    final storeName = tracking?.storeName ?? 'the store';
    final riderName = rider?.name ?? 'Your rider';
    final pickupAddress = tracking?.customerLocation?.address ?? 'your address';
    final double distanceKm = _distanceKm(riderPos, customerPos);
    final int etaMins = math.max(3, (distanceKm / 25.0 * 60).round() + 2);
    final etaText = tracking?.deliveryEta;
    final etaSubtitle = etaText != null && etaText.isNotEmpty
        ? 'By $etaText · ${distanceKm.toStringAsFixed(1)} km away'
        : '${distanceKm.toStringAsFixed(1)} km away';
    final ratingLine = rider == null
        ? 'Foam Rider'
        : rider.isNew
            ? 'New Rider · Foam Rider'
            : '${rider.rating.toStringAsFixed(1)} · Foam Rider';

    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('store'),
        position: storePos,
        infoWindow: InfoWindow(title: tracking?.storeName ?? 'Laundry Store'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
      ),
      Marker(
        markerId: const MarkerId('rider'),
        position: riderPos,
        infoWindow: InfoWindow(
          title: rider?.name != null
              ? 'Rider: ${rider!.name}'
              : 'Rider: Out for Delivery',
          snippet: rider?.vehicle,
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan),
      ),
      Marker(
        markerId: const MarkerId('customer'),
        position: customerPos,
        infoWindow: InfoWindow(
            title: 'Your Location',
            snippet: tracking?.customerLocation?.address),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      ),
    };

    final polylines = <Polyline>{
      Polyline(
        polylineId: const PolylineId('route'),
        points: [storePos, riderPos, customerPos],
        color: AppColors.primary,
        width: 4,
        patterns: [PatternItem.dash(16), PatternItem.gap(8)],
      ),
    };

    return Container(
      key: const Key('live_tracking_unlocked_view'),
      color: AppColors.background,
      child: Column(
        children: [
          // 1. Live Map Header
          SizedBox(
            height: 320,
            child: Stack(
              children: [
                Positioned.fill(
                  child: GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: riderPos,
                      zoom: 15.0,
                    ),
                    markers: markers,
                    polylines: polylines,
                    zoomControlsEnabled: false,
                    myLocationButtonEnabled: false,
                    compassEnabled: false,
                    onMapCreated: (controller) =>
                        _onMapCreated(controller, riderPos, customerPos),
                  ),
                ),

                // Floating Top Navigation Bar
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Material(
                            color: AppColors.surfaceContainerLowest,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () {
                                if (Navigator.canPop(context)) {
                                  Navigator.pop(context);
                                } else {
                                  Navigator.pushReplacementNamed(
                                      context, MainScreen.id);
                                }
                              },
                              child: const SizedBox(
                                width: 32,
                                height: 32,
                                child: Icon(Icons.arrow_back_rounded,
                                    color: AppColors.onSurfaceVariant,
                                    size: 20),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Order #$orderNum',
                                  style: FoamText.monoMd(
                                      color: AppColors.onSurface),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryTint,
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Text(
                                    'LIVE',
                                    style: FoamText.labelSm(
                                            color: AppColors.primary)
                                        .copyWith(letterSpacing: 0.8),
                                  ),
                                ),
                              ],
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

          // 2. Elevated Tracking Sheet
          Expanded(
            child: Transform.translate(
              offset: const Offset(0, -16),
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.vertical(
                      top: Radius.circular(FoamRadius.sheet)),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Handle
                      Center(
                        child: Container(
                          width: 32,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.outlineVariant,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // ETA Summary
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Arriving in $etaMins mins',
                                    style: FoamText.headlineMd()),
                                const SizedBox(height: 4),
                                Text(etaSubtitle,
                                    style: FoamText.bodyMd(
                                        color: AppColors.onSurfaceVariant)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primaryTint,
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Text(
                              'Out for Delivery',
                              style:
                                  FoamText.labelSm(color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Rider Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: FoamRadius.allXl,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  rider?.initials ?? 'RD',
                                  style: FoamText.titleMd(
                                      color: AppColors.onPrimary),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    riderName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FoamText.titleMd(),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.star_rounded,
                                          size: 14, color: AppColors.primary),
                                      const SizedBox(width: 4),
                                      Text(
                                        ratingLine,
                                        style: FoamText.labelMd(
                                            color:
                                                AppColors.onSurfaceVariant),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            _buildRiderActionIcon(Icons.chat_bubble_outline),
                            const SizedBox(width: 8),
                            _buildRiderActionIcon(Icons.call_outlined),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Delivery PIN
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          borderRadius: FoamRadius.allMd,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Delivery PIN',
                                      style: FoamText.labelMd(
                                          color: AppColors.primary)),
                                  const SizedBox(height: 2),
                                  Text('Share with rider at drop-off',
                                      style: FoamText.labelSm(
                                          color:
                                              AppColors.onSurfaceVariant)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              deliveryPin,
                              style: FoamText.titleLg(
                                      color: AppColors.primary)
                                  .copyWith(letterSpacing: 4),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Order Progression
                      Text('Order Progression',
                          style: FoamText.titleLg()),
                      const SizedBox(height: 20),
                      _buildStepperStep(
                        title: 'Order Placed',
                        subtitle: 'Order confirmed and registered',
                        isDone: true,
                        isActive: false,
                        connectorColor: AppColors.primary,
                      ),
                      _buildStepperStep(
                        title: 'Picked Up',
                        subtitle: 'Collected from $pickupAddress',
                        isDone: true,
                        isActive: false,
                        connectorColor: AppColors.primary,
                      ),
                      _buildStepperStep(
                        title: 'At Store / Washing',
                        subtitle: 'Cleaned & packed by $storeName',
                        isDone: true,
                        isActive: false,
                        connectorColor: AppColors.primary,
                      ),
                      _buildStepperStep(
                        title: 'Out for Delivery',
                        subtitle: '$riderName is on the way to your address',
                        isDone: false,
                        isActive: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiderActionIcon(IconData icon) {
    return Container(
      width: 32,
      height: 32,
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 18, color: AppColors.primary),
    );
  }

  double _distanceKm(LatLng a, LatLng b) {
    const earthRadiusKm = 6371.0;
    final dLat = (b.latitude - a.latitude) * math.pi / 180;
    final dLng = (b.longitude - a.longitude) * math.pi / 180;
    final lat1 = a.latitude * math.pi / 180;
    final lat2 = b.latitude * math.pi / 180;
    final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) * math.cos(lat2) * math.sin(dLng / 2) * math.sin(dLng / 2);
    return earthRadiusKm * 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h));
  }
}
