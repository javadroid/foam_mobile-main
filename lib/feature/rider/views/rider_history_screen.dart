import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/feature/rider/controller/rider_provider.dart';
import 'package:foam_mobile/feature/rider/models/rider_models.dart';
import 'package:foam_mobile/utils/values.dart';

class RiderHistoryScreen extends StatefulWidget {
  static const String id = '/rider/history';

  /// When true the screen is rendered inside the rider shell (bottom nav),
  /// so it hides its own back button.
  final bool embedded;

  const RiderHistoryScreen({super.key, this.embedded = false});

  @override
  State<RiderHistoryScreen> createState() => _RiderHistoryScreenState();
}

class _RiderHistoryScreenState extends State<RiderHistoryScreen> {
  final currencyFormatter = NumberFormat('#,###');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<RiderProvider>(context, listen: false).fetchHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<RiderProvider>(context);
    final history = provider.history;
    final totalEarnings = history.fold<double>(0.0, (sum, item) => sum + item.earnings);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(
          'Delivery History',
          style: FoamText.titleLg(),
        ),
        backgroundColor: AppColors.surfaceContainerLowest,
        elevation: 0.5,
        leading: widget.embedded
            ? null
            : IconButton(
                icon: Icon(Icons.arrow_back, color: AppColors.onSurface),
                onPressed: () => Navigator.pop(context),
              ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async => provider.fetchHistory(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Summary Stat Cards
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        title: 'Total Deliveries',
                        value: '${history.length}',
                        icon: Icons.check_circle_outline,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSummaryCard(
                        title: 'Total Earnings',
                        value: '₦${currencyFormatter.format(totalEarnings)}',
                        icon: Icons.payments_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                Text(
                  'Completed Rides',
                  style: FoamText.titleLg(),
                ),
                const SizedBox(height: 12),

                if (provider.isLoading && history.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: CircularProgressIndicator(color: AppColors.primary),
                    ),
                  )
                else if (history.isEmpty)
                  _buildEmptyHistory()
                else
                  ...history.map((item) => _buildHistoryCard(item)),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 10),
          Text(
            value,
            style: FoamText.titleLg(),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: FoamText.bodyMd(),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(RiderDeliveryHistoryItem item) {
    String formattedDate = item.date;
    try {
      final parsed = DateTime.parse(item.date);
      formattedDate = DateFormat('MMM dd, yyyy · hh:mm a').format(parsed);
    } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  item.orderNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FoamText.labelLg(),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '+ ₦${currencyFormatter.format(item.earnings)}',
                  style: FoamText.labelLg(color: AppColors.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            formattedDate,
            style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
          ),
          const Divider(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.storefront_outlined, size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${item.storeName} (${item.pickupAddress})',
                  style: FoamText.bodyMd(color: AppColors.onSurface),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.location_on_outlined, size: 16, color: AppColors.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.deliveryAddress,
                  style: FoamText.bodyMd(color: AppColors.onSurface),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.route, size: 14, color: AppColors.onSurfaceVariant),
              const SizedBox(width: 4),
              Text(
                '${item.distanceKm} km',
                style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyHistory() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(Icons.history_outlined, size: 48, color: AppColors.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            'No Deliveries Yet',
            style: FoamText.titleLg(),
          ),
          const SizedBox(height: 6),
          Text(
            'Your completed customer deliveries will appear here with detailed earnings per ride.',
            textAlign: TextAlign.center,
            style: FoamText.bodyMd(),
          ),
        ],
      ),
    );
  }
}
