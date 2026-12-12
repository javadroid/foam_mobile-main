import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:foam_mobile/core/Screens/history/model/order.dart';
import 'package:foam_mobile/utils/values.dart';

class HistoryWidget extends StatelessWidget {
  final Order? order;
  final String? date;
  final String? details;
  final VoidCallback onTap;
  final VoidCallback? onTrack;

  const HistoryWidget({
    super.key,
    this.order,
    this.date,
    this.details,
    required this.onTap,
    this.onTrack,
  });

  @override
  Widget build(BuildContext context) {
    if (order != null) {
      return _buildModernOrderCard(context, order!);
    }
    return _buildLegacyRow(context);
  }

  Widget _buildModernOrderCard(BuildContext context, Order o) {
    final status = o.status.toUpperCase();
    final vendorStatus = (o.vendorStatus ?? '').toUpperCase();
    final isCompleted = status == 'COMPLETED' ||
        status == 'DELIVERED' ||
        vendorStatus == 'COMPLETED';
    final isCancelled = status == 'CANCELLED' || vendorStatus == 'DECLINED';
    final isAccepted = status == 'ACCEPTED' || vendorStatus == 'ACCEPTED';
    final isOngoing = status == 'ONGOING' ||
        status == 'IN_PROGRESS' ||
        ['WASHING', 'READY', 'OUT_FOR_DELIVERY'].contains(vendorStatus);

    Color badgeBg = AppColors.primaryTint;
    Color badgeText = AppColors.primary;
    String statusLabel;

    if (isCompleted) {
      statusLabel = status == 'DELIVERED' ? 'Delivered' : 'Completed';
    } else if (isCancelled) {
      badgeBg = AppColors.error.withValues(alpha: 0.1);
      badgeText = AppColors.error;
      statusLabel = vendorStatus == 'DECLINED' ? 'Declined' : 'Cancelled';
    } else if (isAccepted) {
      statusLabel = 'Accepted';
    } else if (isOngoing) {
      statusLabel = vendorStatus == 'WASHING'
          ? 'Washing'
          : (vendorStatus == 'READY'
              ? 'Ready'
              : (vendorStatus == 'OUT_FOR_DELIVERY'
                  ? 'Out for Delivery'
                  : 'In Progress'));
    } else {
      badgeBg = AppColors.surfaceContainerHigh;
      badgeText = AppColors.onSurfaceVariant;
      statusLabel = 'Pending';
    }

    final totalItems = o.items.fold<int>(0, (sum, item) => sum + item.quantity);
    final itemsCountText =
        totalItems > 0 ? '$totalItems items' : '${o.items.length} items';
    final formattedDate =
        DateFormat('MMM dd, yyyy · hh:mm a').format(o.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: FoamRadius.allXl,
        child: InkWell(
          borderRadius: FoamRadius.allXl,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: icon + order number + status chip
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.primaryTint,
                        borderRadius: FoamRadius.all,
                      ),
                      child: const Icon(
                        Icons.local_laundry_service_outlined,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Order #${o.displayOrderNumber}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FoamText.titleMd(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        statusLabel,
                        style: FoamText.labelSm(color: badgeText),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Store name
                if (o.storeName != null && o.storeName!.isNotEmpty) ...[
                  Row(
                    children: [
                      const Icon(Icons.storefront_outlined,
                          size: 16, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          o.storeName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FoamText.labelMd(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],

                // Date
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded,
                        size: 16, color: AppColors.onSurfaceVariant),
                    const SizedBox(width: 6),
                    Text(
                      formattedDate,
                      style: FoamText.bodyMd(
                          color: AppColors.onSurfaceVariant),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Tags
                Row(
                  children: [
                    _buildTag(
                      itemsCountText,
                      AppColors.surfaceContainerLow,
                      AppColors.onSurface,
                    ),
                    const SizedBox(width: 8),
                    _buildTag(
                      o.noFolding ? 'No Folding' : 'Folded',
                      AppColors.primaryTint,
                      AppColors.primary,
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                const Divider(height: 1, color: AppColors.outlineVariant),
                const SizedBox(height: 12),

                // Footer: total + actions
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total',
                          style: FoamText.labelSm(
                              color: AppColors.onSurfaceVariant),
                        ),
                        Text(
                          '₦${Constants().currencyFormat(o.totalPrice)}',
                          style: FoamText.headlineMd(),
                        ),
                      ],
                    ),
                    const Spacer(),
                    if (!isCancelled && onTrack != null) ...[
                      Material(
                        color: AppColors.primaryTint,
                        borderRadius: FoamRadius.all,
                        child: InkWell(
                          borderRadius: FoamRadius.all,
                          onTap: onTrack,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.near_me_outlined,
                                    size: 16, color: AppColors.primary),
                                const SizedBox(width: 4),
                                Text(
                                  'Track',
                                  style: FoamText.labelMd(
                                      color: AppColors.primary),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    InkWell(
                      borderRadius: FoamRadius.allSm,
                      onTap: onTap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 8),
                        child: Row(
                          children: [
                            Text(
                              'View Details',
                              style: FoamText.labelMd(
                                  color: AppColors.onSurfaceVariant),
                            ),
                            const Icon(Icons.chevron_right_rounded,
                                size: 16,
                                color: AppColors.onSurfaceVariant),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTag(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(text, style: FoamText.labelSm(color: fg)),
    );
  }

  Widget _buildLegacyRow(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      date ?? '',
                      style: FoamText.titleMd(),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      details ?? '',
                      style: FoamText.labelMd(color: AppColors.primary),
                    ),
                    AppSpaces.verticalSpace5,
                    Text(
                      'View Receipt',
                      style: FoamText.labelSm(color: AppColors.primary),
                    ),
                  ],
                ),
              ],
            ),
            AppSpaces.verticalSpace10,
            const Divider(color: AppColors.outlineVariant),
          ],
        ),
      ),
    );
  }
}
