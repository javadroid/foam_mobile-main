import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/schedule_pickup/controller/schedule_pickup_provider.dart';
import 'package:foam_mobile/feature/schedule_pickup/models/customer_schedule_models.dart';
import 'package:foam_mobile/feature/schedule_pickup/views/11_delivered_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

class CustomerDeliveryLegScreen extends StatefulWidget {
  static const String id = '/schedule_pickup/delivery_leg';

  const CustomerDeliveryLegScreen({super.key});

  @override
  State<CustomerDeliveryLegScreen> createState() => _CustomerDeliveryLegScreenState();
}

class _CustomerDeliveryLegScreenState extends State<CustomerDeliveryLegScreen> {
  GoogleMapController? _mapController;

  static const LatLng _fallbackStore = LatLng(6.4520, 3.4800);
  static const LatLng _fallbackRider = LatLng(6.4495, 3.4750);
  static const LatLng _fallbackCustomer = LatLng(6.4474, 3.4723);

  LatLng _parseCoordinate(LocationCoordinate? coord, LatLng fallback) {
    if (coord == null || (coord.latitude == 0.0 && coord.longitude == 0.0)) {
      return fallback;
    }
    return LatLng(coord.latitude, coord.longitude);
  }

  void _onMapCreated(GoogleMapController controller, LatLng p1, LatLng p2) {
    _mapController = controller;
    _animateToBounds(p1, p2);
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
          _mapController!.animateCamera(CameraUpdate.newLatLngZoom(p1, 15.0)).catchError((_) {});
        } else {
          _mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 60)).catchError((_) {});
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
    final deliveryPin = tracking?.deliveryPin.isNotEmpty == true
        ? tracking!.deliveryPin
        : (provider.lastCreatedOrder?['deliveryPin'] as String? ?? '');
    final rider = tracking?.deliveryRider;

    final customerPos = _parseCoordinate(tracking?.customerLocation, _fallbackCustomer);
    final storePos = _parseCoordinate(tracking?.storeLocation, _fallbackStore);
    final riderPos = _parseCoordinate(tracking?.riderLocation, _fallbackRider);

    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('store'),
        position: storePos,
        infoWindow: InfoWindow(title: tracking?.storeName ?? 'Laundry Store'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
      ),
      Marker(
        markerId: const MarkerId('deliveryRider'),
        position: riderPos,
        infoWindow: InfoWindow(
          title: rider?.name != null ? 'Delivery Rider: ${rider!.name}' : 'Delivery Rider',
          snippet: rider?.vehicle ?? rider?.subtitle,
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan),
      ),
      Marker(
        markerId: const MarkerId('customer'),
        position: customerPos,
        infoWindow: InfoWindow(
          title: 'Your Address',
          snippet: tracking?.customerLocation?.address,
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      ),
    };

    final polylines = <Polyline>{
      Polyline(
        polylineId: const PolylineId('deliveryRoute'),
        points: [storePos, riderPos, customerPos],
        color: AppColors.primary,
        width: 4,
        patterns: [PatternItem.dash(16), PatternItem.gap(8)],
      ),
    };

    final orderNum = tracking?.orderNumber.isNotEmpty == true
        ? tracking!.orderNumber
        : (provider.lastCreatedOrder?['orderNumber']?.toString() ?? '');
    final riderName = rider?.name ?? 'Delivery Rider';
    final ratingLine = rider == null
        ? 'Foam Rider'
        : rider.isNew
            ? 'New Rider · Foam Rider'
            : '${rider.rating.toStringAsFixed(1)} · Foam Rider';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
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
                              onTap: () => Navigator.pop(context),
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
                                  orderNum.isNotEmpty
                                      ? 'Order #$orderNum'
                                      : 'Order Details',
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
                                Text('Arriving in 11 mins',
                                    style: FoamText.headlineMd()),
                                const SizedBox(height: 4),
                                Text(
                                  tracking?.deliveryEta != null &&
                                          tracking!.deliveryEta!.isNotEmpty
                                      ? 'By ${tracking.deliveryEta}'
                                      : 'Your clean clothes are coming',
                                  style: FoamText.bodyMd(
                                      color: AppColors.onSurfaceVariant),
                                ),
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

                      // Delivery Rider Card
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
                                  rider?.initials ?? 'KA',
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
                      Text('Order Progression', style: FoamText.titleLg()),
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
                        subtitle: 'Collected from your address',
                        isDone: true,
                        isActive: false,
                        connectorColor: AppColors.primary,
                      ),
                      _buildStepperStep(
                        title: 'At Store / Washing',
                        subtitle:
                            'Cleaned & packed by ${tracking?.storeName ?? 'the store'}',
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

                      const SizedBox(height: 8),

                      // Complete Delivery simulation action
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () {
                            Navigator.pushNamed(
                                context, CustomerDeliveredScreen.id);
                          },
                          icon: const Icon(Icons.check_circle_rounded,
                              color: AppColors.primary, size: 18),
                          label: Text(
                            'Mark as Delivered',
                            style: FoamText.labelLg(color: AppColors.primary),
                          ),
                        ),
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

  Widget _buildStepperStep({
    required String title,
    required String subtitle,
    required bool isDone,
    required bool isActive,
    Color? connectorColor,
  }) {
    Widget marker;
    if (isDone) {
      marker = Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
            color: AppColors.primary, shape: BoxShape.circle),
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
                color: AppColors.primary, shape: BoxShape.circle),
          ),
        ),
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
                Text(subtitle,
                    style: FoamText.bodyMd(color: AppColors.onSurfaceVariant)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
