import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/main_screen.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/controllers/remote_services.dart';
import 'package:foam_mobile/core/Screens/history/model/order.dart';
import 'package:foam_mobile/core/Screens/history/order_details_screen.dart';
import 'package:foam_mobile/feature/schedule_pickup/views/08_pickup_leg_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/app_skeleton_loader.dart';
import 'package:foam_mobile/widgets/history_widget.dart';

class HistoryScreen extends StatefulWidget {
  static const String id = '/history_page';
  final VoidCallback? toHome;

  const HistoryScreen({super.key, this.toHome});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String selectedHistory = "Ongoing";
  final List<String> differentHistory = [
    "Ongoing",
    "Completed",
    "Cancelled",
  ];
  List<Order> orders = [];
  bool isLoading = true;
  final GlobalKey<ScaffoldMessengerState> scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    fetchOrders();
  }

  Future<void> fetchOrders() async {
    final fetchedOrders = await ServicesClass.getOrders(scaffoldKey);
    if (!mounted) return;
    if (fetchedOrders != null) {
      setState(() {
        orders = fetchedOrders;
        isLoading = false;
      });
    } else {
      setState(() {
        isLoading = false;
      });
    }
  }

  List<Order> getFilteredOrders() {
    switch (selectedHistory) {
      case "Pending":
      case "Ongoing":
        return orders.where((order) {
          final s = order.status.toUpperCase();
          final vs = (order.vendorStatus ?? '').toUpperCase();
          final isCompleted =
              s == "COMPLETED" || s == "DELIVERED" || vs == "COMPLETED";
          final isCancelled = s == "CANCELLED" || vs == "DECLINED";
          return !isCompleted && !isCancelled;
        }).toList();
      case "Completed":
        return orders.where((order) {
          final s = order.status.toUpperCase();
          final vs = (order.vendorStatus ?? '').toUpperCase();
          return s == "COMPLETED" || s == "DELIVERED" || vs == "COMPLETED";
        }).toList();
      case "Cancelled":
        return orders.where((order) {
          final s = order.status.toUpperCase();
          final vs = (order.vendorStatus ?? '').toUpperCase();
          return s == "CANCELLED" || vs == "DECLINED";
        }).toList();
      default:
        return orders;
    }
  }

  void _goBack() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else if (widget.toHome != null) {
      widget.toHome!();
    } else {
      Navigator.pushReplacementNamed(context, MainScreen.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredOrders = getFilteredOrders();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _goBack();
      },
      child: ScaffoldMessenger(
        key: scaffoldKey,
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 16),
                  child: Row(
                    children: [
                      Material(
                        color: AppColors.surfaceContainerLow,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _goBack,
                          child: const SizedBox(
                            width: 32,
                            height: 32,
                            child: Icon(Icons.arrow_back_rounded,
                                size: 20, color: AppColors.onSurface),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text('Order History', style: FoamText.headlineMd()),
                    ],
                  ),
                ),

                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: fetchOrders,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Segmented tabs
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLow,
                              borderRadius: FoamRadius.allXl,
                            ),
                            child: Row(
                              children: [
                                for (String history in differentHistory)
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          selectedHistory = history;
                                        });
                                      },
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 12),
                                        decoration: BoxDecoration(
                                          color: history == selectedHistory
                                              ? AppColors
                                                  .surfaceContainerLowest
                                              : Colors.transparent,
                                          borderRadius: FoamRadius.allMd,
                                        ),
                                        child: Center(
                                          child: Text(
                                            history,
                                            style: FoamText.labelMd(
                                              color: history == selectedHistory
                                                  ? AppColors.primary
                                                  : AppColors.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          if (isLoading)
                            AppSkeletonLoader.list(
                              count: 4,
                              padding: EdgeInsets.zero,
                              itemBuilder: (_, __) =>
                                  AppSkeletonLoader.orderCard(),
                            )
                          else if (filteredOrders.isEmpty)
                            _buildEmptyState(context)
                          else
                            Column(
                              children: filteredOrders.map((order) {
                                return HistoryWidget(
                                  order: order,
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            OrderDetailsScreen(order: order),
                                      ),
                                    ).then((_) => fetchOrders());
                                  },
                                  onTrack: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            ScheduleTrackingScreen(
                                                orderId: order.id),
                                      ),
                                    );
                                  },
                                );
                              }).toList(),
                            ),
                          const SizedBox(height: 40),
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
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    String message;
    String submessage;
    IconData icon;

    if (selectedHistory == 'Ongoing') {
      message = 'No active orders';
      submessage =
          'When you place an order, track its live pickup and laundry progress here.';
      icon = Icons.local_laundry_service_outlined;
    } else if (selectedHistory == 'Completed') {
      message = 'No completed orders yet';
      submessage =
          'Your finished laundry orders and receipts will show up here.';
      icon = Icons.check_circle_outline_rounded;
    } else {
      message = 'No cancelled orders';
      submessage = 'You have not cancelled any laundry orders.';
      icon = Icons.cancel_outlined;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: AppColors.primaryTint,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 36),
          ),
          const SizedBox(height: 16),
          Text(message, style: FoamText.titleLg(), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            submessage,
            style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          if (selectedHistory == 'Ongoing') ...[
            const SizedBox(height: 24),
            Material(
              color: AppColors.primaryTint,
              borderRadius: FoamRadius.allMd,
              child: InkWell(
                borderRadius: FoamRadius.allMd,
                onTap: () {
                  Navigator.pushReplacementNamed(context, MainScreen.id);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  child: Text(
                    'Schedule Pickup',
                    style: FoamText.labelLg(color: AppColors.primary),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
