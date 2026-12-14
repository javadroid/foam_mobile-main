import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/history/history_screen.dart';
import 'package:foam_mobile/core/Screens/main_screen.dart';
import 'package:foam_mobile/feature/schedule_pickup/controller/schedule_pickup_provider.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class ScheduleOrderPlacedScreen extends StatelessWidget {
  static const String id = '/schedule_pickup/order_placed';

  const ScheduleOrderPlacedScreen({super.key});

  DateTime _parseDate(dynamic value, DateTime fallback) {
    if (value == null) return fallback;
    return DateTime.tryParse(value.toString())?.toLocal() ?? fallback;
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SchedulePickupProvider>(context);
    final order = provider.lastCreatedOrder ?? {};
    String formattedNum = '';
    if (order['orderNumber'] != null &&
        order['orderNumber'].toString().isNotEmpty) {
      formattedNum = order['orderNumber'].toString();
    } else if (order['id'] != null) {
      final clean = order['id'].toString().replaceAll('-', '').trim();
      final short =
          clean.length > 8 ? clean.substring(0, 8).toUpperCase() : clean.toUpperCase();
      formattedNum = 'FM-$short';
    }
    final orderNumber = formattedNum;
    final pickupPin = order['pickupPin'] as String? ?? '';
    final pickupTime = order['pickupTime'] as String? ?? provider.pickupSlot;
    final pickupAddress =
        (order['pickupAddress'] as String?)?.trim().isNotEmpty == true
            ? order['pickupAddress'] as String
            : provider.pickupAddress;
    final paymentMethod =
        (order['paymentType'] ?? order['paymentMethod'] ?? 'ONLINE')
            .toString()
            .toUpperCase();

    final createdAt = _parseDate(order['createdAt'], DateTime.now());
    final pickupDate = _parseDate(order['pickupDate'], DateTime.now());

    final rawTotal = order['totalPrice'];
    final totalAmount = rawTotal is num ? rawTotal.round() : provider.grandTotal;
    final itemCount = order['items'] is List
        ? (order['items'] as List).fold<int>(
            0,
            (sum, item) =>
                sum +
                (item is Map && item['quantity'] is num
                    ? (item['quantity'] as num).toInt()
                    : 1),
          )
        : provider.totalBasketCount;

    final pickupDay = DateFormat('MMM d').format(pickupDate);
    final pickupWhen =
        pickupTime.isEmpty ? pickupDay : '$pickupDay, $pickupTime';
    final orderSummary = orderNumber.isEmpty
        ? 'Your laundry order is confirmed. We\'ll send a rider for pickup on $pickupWhen.'
        : 'Your order #$orderNumber is confirmed. We\'ll send a rider for pickup on $pickupWhen.';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pushNamedAndRemoveUntil(
          context,
          MainScreen.id,
          (route) => false,
        );
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 448),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Close button
                    Align(
                      alignment: Alignment.centerRight,
                      child: Material(
                        color: AppColors.surfaceContainerLow,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            Navigator.pushNamedAndRemoveUntil(
                              context,
                              MainScreen.id,
                              (route) => false,
                            );
                          },
                          child: SizedBox(
                            width: 32,
                            height: 32,
                            child: Icon(Icons.close_rounded,
                                size: 20, color: AppColors.onSurfaceVariant),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Success badge
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          size: 32,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Confirmation heading
                    Text(
                      'Order placed',
                      textAlign: TextAlign.center,
                      style: FoamText.headlineLg(color: AppColors.onSurface),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      orderSummary,
                      textAlign: TextAlign.center,
                      style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 24),

                    // Pickup PIN card
                    if (pickupPin.isNotEmpty) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 24),
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          borderRadius: FoamRadius.allXl,
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Your pickup PIN',
                              style: FoamText.labelMd(
                                  color: AppColors.onSurfaceVariant),
                            ),
                            const SizedBox(height: 8),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                pickupPin
                                    .replaceAll(' ', '')
                                    .split('')
                                    .join(' '),
                                style: FoamText.monoMd(
                                  color: AppColors.onSurface,
                                ).copyWith(
                                  fontSize: 30,
                                  height: 36 / 30,
                                  letterSpacing: 6,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Give this to the rider when they collect your clothes.',
                              textAlign: TextAlign.center,
                              style: FoamText.bodyMd(
                                  color: AppColors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Receipt card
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
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Amount Paid',
                                      style: FoamText.labelMd(
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '₦${Constants().currencyFormat(totalAmount)}',
                                      style: FoamText.headlineMd(
                                        color: AppColors.onSurface,
                                      ),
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
                                  'CONFIRMED',
                                  style: FoamText.labelSm(
                                    color: AppColors.primary,
                                  ).copyWith(letterSpacing: 0.6),
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Divider(
                              height: 1,
                              color: AppColors.surfaceContainerLow,
                            ),
                          ),
                          _receiptRow(
                            label: 'Plan / Service',
                            value: '$itemCount Laundry Items',
                          ),
                          const SizedBox(height: 12),
                          _receiptRow(
                            label: 'Payment Method',
                            value: paymentMethod,
                          ),
                          const SizedBox(height: 12),
                          _receiptRow(
                            label: 'Date & Time',
                            value: DateFormat('MMM d, yyyy · h:mm a')
                                .format(createdAt),
                          ),
                          const SizedBox(height: 12),
                          _receiptRow(
                            label: 'Reference',
                            value: '#$orderNumber',
                            mono: true,
                            valueColor: AppColors.primary,
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Divider(
                              height: 1,
                              color: AppColors.surfaceContainerLow,
                            ),
                          ),
                          _receiptRow(
                            label: 'Pickup Address',
                            value: pickupAddress,
                            alignTop: true,
                          ),
                          const SizedBox(height: 12),
                          _receiptRow(
                            label: 'Pickup Date',
                            value: DateFormat('d MMM yyyy').format(pickupDate),
                          ),
                          const SizedBox(height: 12),
                          _receiptRow(
                            label: 'Pickup Time',
                            value: pickupTime,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Primary action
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
                          onTap: () {
                            Navigator.pushNamedAndRemoveUntil(
                              context,
                              HistoryScreen.id,
                              (route) => route.isFirst,
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 16),
                            child: Center(
                              child: Text(
                                'Track order',
                                style: FoamText.labelLg(
                                  color: AppColors.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Secondary action
                    Material(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: FoamRadius.allMd,
                      child: InkWell(
                        borderRadius: FoamRadius.allMd,
                        onTap: () {
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            MainScreen.id,
                            (route) => false,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 16),
                          decoration: BoxDecoration(
                            borderRadius: FoamRadius.allMd,
                            border: Border.all(color: AppColors.primary),
                          ),
                          child: Center(
                            child: Text(
                              'Go to Dashboard',
                              style: FoamText.labelLg(
                                color: AppColors.primary,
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
        ),
      ),
    );
  }

  Widget _receiptRow({
    required String label,
    required String value,
    bool mono = false,
    Color? valueColor,
    bool alignTop = false,
  }) {
    final valueText = Text(
      value,
      textAlign: TextAlign.right,
      style: mono
          ? FoamText.monoMd(color: valueColor ?? AppColors.onSurface)
          : FoamText.titleMd(color: valueColor ?? AppColors.onSurface),
    );

    return Row(
      crossAxisAlignment:
          alignTop ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(width: 16),
        Expanded(child: Align(alignment: Alignment.centerRight, child: valueText)),
      ],
    );
  }
}
