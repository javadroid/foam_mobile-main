import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/history/model/order.dart';
import 'package:foam_mobile/core/Screens/main_screen.dart';
import 'package:foam_mobile/feature/schedule_pickup/views/08_pickup_leg_screen.dart';
import 'package:foam_mobile/feature/schedule_pickup/views/11_delivered_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:intl/intl.dart';

class OrderDetailsScreen extends StatelessWidget {
  static const String id = '/order_details';

  final Order order;

  const OrderDetailsScreen({super.key, required this.order});

  String _getOrdinalDate(DateTime date) {
    int day = date.day;
    String suffix;
    if (day >= 11 && day <= 13) {
      suffix = 'th';
    } else {
      switch (day % 10) {
        case 1:
          suffix = 'st';
          break;
        case 2:
          suffix = 'nd';
          break;
        case 3:
          suffix = 'rd';
          break;
        default:
          suffix = 'th';
          break;
      }
    }
    return '$day$suffix ${DateFormat('MMMM yyyy').format(date)}';
  }

  void _goBack(BuildContext context) {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, MainScreen.id);
    }
  }

  void _openTracking(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScheduleTrackingScreen(orderId: order.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    debugPrint("order is here: ${order.toJson()}");
    final upperStatus = order.status.toUpperCase();
    final upperVendorStatus = (order.vendorStatus ?? '').toUpperCase();

    // Map order status & vendor status to stage matching 08_pickup_leg_screen
    String stage;
    if (upperStatus == 'COMPLETED' ||
        upperStatus == 'DELIVERED' ||
        upperVendorStatus == 'COMPLETED' ||
        upperVendorStatus == 'DELIVERED') {
      stage = 'DELIVERED';
    } else if (upperStatus == 'OUT_FOR_DELIVERY' ||
        upperVendorStatus == 'OUT_FOR_DELIVERY') {
      stage = 'OUT_FOR_DELIVERY';
    } else if (upperStatus == 'ONGOING' ||
        upperStatus == 'IN_PROGRESS' ||
        upperStatus == 'READY' ||
        upperVendorStatus == 'RECEIVED_AT_STORE' ||
        upperVendorStatus == 'WASHING' ||
        upperVendorStatus == 'READY' ||
        upperVendorStatus == 'RIDER_TO_STORE' ||
        upperVendorStatus == 'AT_STORE') {
      stage = 'AT_STORE';
    } else if (upperVendorStatus == 'PICKED_UP') {
      stage = 'PICKED_UP';
    } else {
      // PENDING, ACCEPTED, NEW, EN_ROUTE_TO_STORE
      stage = 'EN_ROUTE_TO_STORE';
    }

    final storeName =
        (order.storeName != null && order.storeName!.trim().isNotEmpty)
            ? order.storeName!
            : 'Laundry Store';

    int stagesLeft = 0;
    if (stage == 'EN_ROUTE_TO_STORE') {
      stagesLeft = 3;
    } else if (stage == 'PICKED_UP' || stage == 'AT_STORE') {
      stagesLeft = 2;
    } else if (stage == 'OUT_FOR_DELIVERY') {
      stagesLeft = 1;
    } else if (stage == 'DELIVERED') {
      stagesLeft = 0;
    }

    String headerText = stagesLeft > 0
        ? '$stagesLeft stage${stagesLeft > 1 ? 's' : ''} left'
        : 'Order completed!';

    final itemCount = order.items.fold(0, (s, i) => s + i.quantity);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _goBack(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: PreferredSize(
          preferredSize:
              Size.fromHeight(64 + MediaQuery.of(context).padding.top),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                children: [
                  _buildHeaderIcon(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => _goBack(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Order #${order.displayOrderNumber}',
                      overflow: TextOverflow.ellipsis,
                      style: FoamText.headlineMd(
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  if (order.status != 'CANCELLED')
                    Material(
                      color: Colors.transparent,
                      borderRadius: FoamRadius.allMd,
                      child: InkWell(
                        borderRadius: FoamRadius.allMd,
                        onTap: () => _openTracking(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          child: Row(
                            children: [
                              Icon(
                                Icons.near_me_outlined,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Track',
                                style: FoamText.labelMd(
                                  color: AppColors.primary,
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
          ),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (order.status == 'CANCELLED') ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.06),
                      borderRadius: FoamRadius.allXl,
                      border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.cancel,
                            color: AppColors.error, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Order Cancelled',
                                style: FoamText.titleMd(
                                  color: AppColors.error,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'This order was cancelled and is not being processed.',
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
                  const SizedBox(height: 20),
                ] else ...[
                  // Order progression card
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
                            Expanded(
                              child: Text(
                                'Order Progression',
                                style: FoamText.titleMd(
                                  color: AppColors.onSurface,
                                ),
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
                                headerText,
                                style: FoamText.labelSm(
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _buildStepperStep(
                          title: 'Order Placed',
                          subtitle: 'Order confirmed and registered',
                          isDone: true,
                          isActive: false,
                          trailing: Text(
                            DateFormat('h:mm a').format(order.createdAt),
                            style: FoamText.labelSm(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildStepperStep(
                          title: 'Picked Up',
                          subtitle: stage == 'EN_ROUTE_TO_STORE'
                              ? 'Rider heading to pick up laundry'
                              : 'Laundry collected from address',
                          isDone: stage != 'EN_ROUTE_TO_STORE',
                          isActive: stage == 'EN_ROUTE_TO_STORE' ||
                              stage == 'PICKED_UP',
                        ),
                        const SizedBox(height: 16),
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
                        ),
                        const SizedBox(height: 16),
                        _buildStepperStep(
                          title: 'Out for Delivery',
                          subtitle: stage == 'OUT_FOR_DELIVERY'
                              ? 'Rider dispatched with clean clothes'
                              : (stage == 'DELIVERED'
                                  ? 'Delivered to your address'
                                  : 'Live GPS tracking will unlock here'),
                          isDone: stage == 'DELIVERED',
                          isActive: stage == 'OUT_FOR_DELIVERY',
                          isGatedLock: stage != 'OUT_FOR_DELIVERY' &&
                              stage != 'DELIVERED',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Track CTA
                  Material(
                    color: Colors.transparent,
                    borderRadius: FoamRadius.allMd,
                    child: Ink(
                      decoration: BoxDecoration(
                        borderRadius: FoamRadius.allMd,
                        gradient: LinearGradient(
                          colors: AppColors.primaryGradient,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: FoamRadius.allMd,
                        onTap: () => _openTracking(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.near_me_outlined,
                                size: 18,
                                color: AppColors.onPrimary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Track Order Progress',
                                style: FoamText.labelLg(
                                  color: AppColors.onPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (stage == 'DELIVERED') ...[
                    const SizedBox(height: 12),
                    // Rate the order once it has been delivered
                    Material(
                      color: Colors.transparent,
                      borderRadius: FoamRadius.allMd,
                      child: Ink(
                        decoration: BoxDecoration(
                          borderRadius: FoamRadius.allMd,
                          color: AppColors.primaryTint,
                        ),
                        child: InkWell(
                          borderRadius: FoamRadius.allMd,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CustomerDeliveredScreen(
                                  orderId: order.id,
                                  orderNumber: order.displayOrderNumber,
                                  storeName: storeName,
                                ),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.star_outline_rounded,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Rate This Order',
                                  style: FoamText.labelLg(
                                    color: AppColors.primary,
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
                const SizedBox(height: 20),

                // Date & total
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _getOrdinalDate(order.createdAt),
                            style: FoamText.titleMd(
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            DateFormat('h:mm a').format(order.createdAt),
                            style: FoamText.bodyMd(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '₦${Constants().currencyFormat(order.totalPrice)}',
                      style: FoamText.headlineMd(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Pickup & service summary
                if (order.pickupAddress != null || order.storeName != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: FoamRadius.allXl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (order.storeName != null &&
                            order.storeName!.isNotEmpty) ...[
                          Row(
                            children: [
                              Icon(Icons.storefront_outlined,
                                  size: 18, color: AppColors.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Vendor: ${order.storeName}',
                                  style: FoamText.bodyMd(
                                      color: AppColors.onSurface),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (order.pickupAddress != null &&
                            order.pickupAddress!.isNotEmpty) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.location_on_outlined,
                                  size: 18, color: AppColors.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Pickup: ${order.pickupAddress}',
                                  style: FoamText.bodyMd(
                                      color: AppColors.onSurface),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                        Row(
                          children: [
                            Icon(Icons.checkroom_outlined,
                                size: 18, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Service: ${order.noFolding ? "No Folding (Hangers)" : "Standard Folding Included"}',
                                style: FoamText.bodyMd(
                                    color: AppColors.onSurface),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Items
                Text(
                  'Items ($itemCount)',
                  style: FoamText.titleMd(color: AppColors.onSurface),
                ),
                const SizedBox(height: 12),
                ...order.items.map((item) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: FoamRadius.allXl,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint,
                            borderRadius: FoamRadius.allLg,
                          ),
                          child: Icon(
                            Icons.local_laundry_service_outlined,
                            size: 22,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.displayName,
                                style: FoamText.titleMd(
                                  color: AppColors.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (item.displayDescription.isNotEmpty)
                                Text(
                                  item.displayDescription,
                                  style: FoamText.monoMd(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '×${item.quantity}',
                              style: FoamText.labelMd(
                                color: AppColors.onSurface,
                              ),
                            ),
                            Text(
                              '₦${Constants().currencyFormat((item.displayPrice * item.quantity).round())}',
                              style: FoamText.labelLg(
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 8),

                // Payment summary
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: FoamRadius.allXl,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Total Amount Paid',
                              style: FoamText.bodyMd(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Text(
                            '₦${Constants().currencyFormat(order.totalPrice)}',
                            style: FoamText.titleMd(
                              color: AppColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Payment Method',
                              style: FoamText.bodyMd(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Text(
                            order.paymentType.isNotEmpty
                                ? order.paymentType.toUpperCase()
                                : 'ONLINE',
                            style: FoamText.labelLg(
                              color: AppColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Payment Status',
                              style: FoamText.bodyMd(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: order.paymentStatus.toUpperCase() ==
                                      'SUCCEEDED'
                                  ? AppColors.primaryTint
                                  : AppColors.error.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Text(
                              order.paymentStatus.toUpperCase(),
                              style: FoamText.labelSm(
                                color: order.paymentStatus.toUpperCase() ==
                                        'SUCCEEDED'
                                    ? AppColors.primary
                                    : AppColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderIcon({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.surfaceContainerLow,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(icon, size: 20, color: AppColors.onSurface),
        ),
      ),
    );
  }

  Widget _buildStepperStep({
    required String title,
    required String subtitle,
    required bool isDone,
    required bool isActive,
    bool isGatedLock = false,
    Widget? trailing,
  }) {
    Color iconBg;
    Color iconColor;
    IconData icon;

    if (isDone) {
      iconBg = AppColors.primary;
      iconColor = AppColors.onPrimary;
      icon = Icons.check_rounded;
    } else if (isActive) {
      iconBg = AppColors.primaryTint;
      iconColor = AppColors.primary;
      icon = Icons.radio_button_checked_rounded;
    } else if (isGatedLock) {
      iconBg = AppColors.surfaceContainerHigh;
      iconColor = AppColors.onSurfaceVariant;
      icon = Icons.lock_outline_rounded;
    } else {
      iconBg = AppColors.surfaceContainerHigh;
      iconColor = AppColors.onSurfaceVariant;
      icon = Icons.radio_button_unchecked_rounded;
    }

    final titleColor = (isDone || isActive)
        ? AppColors.onSurface
        : AppColors.onSurfaceVariant;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: iconBg,
            shape: BoxShape.circle,
            border: isActive
                ? Border.all(color: AppColors.primary, width: 2)
                : null,
          ),
          child: Center(
            child: Icon(icon, color: iconColor, size: 16),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: FoamText.titleMd(color: titleColor),
                    ),
                  ),
                  if (trailing != null) trailing,
                ],
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: FoamText.bodyMd(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
