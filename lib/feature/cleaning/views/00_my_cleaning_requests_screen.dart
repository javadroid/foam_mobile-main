import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/feature/cleaning/controller/cleaning_customer_provider.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/cleaning/views/04_quote_thread_screen.dart';
import 'package:foam_mobile/feature/cleaning/views/06_job_tracking_screen.dart';
import 'package:foam_mobile/utils/values.dart';

/// Calm list of the customer's cleaning requests, so a quote thread can be
/// reopened at any time (previously reachable only right after submitting).
class MyCleaningRequestsScreen extends StatefulWidget {
  static const String id = '/cleaning/requests';

  const MyCleaningRequestsScreen({super.key});

  @override
  State<MyCleaningRequestsScreen> createState() =>
      _MyCleaningRequestsScreenState();
}

class _MyCleaningRequestsScreenState extends State<MyCleaningRequestsScreen> {
  String _filter = 'All';

  static const _filters = ['All', 'Quoted', 'Scheduled', 'Completed'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CleaningCustomerProvider>(context, listen: false)
          .fetchMyRequests();
    });
  }

  bool _matchesFilter(ServiceRequestModel req) {
    switch (_filter) {
      case 'Quoted':
        return req.status == 'QUOTED';
      case 'Scheduled':
        return req.status == 'ACCEPTED' && req.job != null && !req.job!.isCompleted;
      case 'Completed':
        return req.job?.isCompleted ?? false;
      default:
        return true;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'PENDING_QUOTE':
        return 'Awaiting quote';
      case 'QUOTED':
        return 'Quote received';
      case 'ACCEPTED':
        return 'Accepted';
      case 'DECLINED':
        return 'Declined';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status.replaceAll('_', ' ').toLowerCase();
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'QUOTED':
        return AppColors.tertiary;
      case 'ACCEPTED':
        return AppColors.primary;
      case 'DECLINED':
      case 'CANCELLED':
        return AppColors.error;
      default:
        return AppColors.onSurfaceVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CleaningCustomerProvider>(context);
    final requests = provider.myRequests.where(_matchesFilter).toList();

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(AppIcons.back, color: AppColors.onSurface, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'My Cleaning Requests',
          style: FoamText.titleLg(color: AppColors.onSurface),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final f = _filters[i];
                    final selected = _filter == f;
                    return GestureDetector(
                      onTap: () => setState(() => _filter = f),
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : AppColors.surfaceContainerLow,
                          borderRadius: FoamRadius.allXl,
                        ),
                        child: Text(
                          f,
                          style: FoamText.labelMd(
                            color: selected
                                ? AppColors.onPrimary
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => provider.fetchMyRequests(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  children: [
                    if (provider.isLoading && requests.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 80),
                        child: Center(
                          child: CircularProgressIndicator(
                              color: AppColors.primary, strokeWidth: 2),
                        ),
                      )
                    else if (requests.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLowest,
                          borderRadius: FoamRadius.all,
                        ),
                        child: Column(
                          children: [
                            Icon(AppIcons.cleaningService,
                                size: 40, color: AppColors.onSurfaceVariant),
                            const SizedBox(height: 10),
                            Text(
                              'No cleaning requests yet',
                              style: FoamText.bodyLg(
                                  color: AppColors.onSurfaceVariant),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Requests you send to a cleaning provider will appear here.',
                              textAlign: TextAlign.center,
                              style: FoamText.bodyMd(
                                  color: AppColors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      )
                    else
                      ...requests.map(_buildRequestCard),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestCard(ServiceRequestModel req) {
    final color = _statusColor(req.status);
    final quote = req.latestQuote;
    final job = req.job;
    final providerName = req.provider?.businessName;

    // Primary action for this request, if any.
    String? actionLabel;
    VoidCallback? action;
    if (req.status == 'QUOTED') {
      actionLabel = 'View quote';
      action = () => Navigator.pushNamed(context, QuoteThreadScreen.id, arguments: req.id);
    } else if (job != null && !job.isCompleted) {
      actionLabel = 'Track job';
      action = () => Navigator.pushNamed(context, JobTrackingScreen.id, arguments: job.id);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: FoamRadius.allXl,
          onTap: () => Navigator.pushNamed(
            context,
            QuoteThreadScreen.id,
            arguments: req.id,
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        req.serviceTitle.isNotEmpty ? req.serviceTitle : 'House Cleaning',
                        style: FoamText.titleLg(color: AppColors.onSurface),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: FoamRadius.allXl,
                      ),
                      child: Text(
                        _statusLabel(req.status).toUpperCase(),
                        style: FoamText.labelMd(color: color),
                      ),
                    ),
                  ],
                ),
                if (providerName != null && providerName.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          providerName.substring(0, 1).toUpperCase(),
                          style: FoamText.labelMd(color: AppColors.primary),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        providerName,
                        style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(AppIcons.calendar, size: 14, color: AppColors.onSurfaceVariant),
                    const SizedBox(width: 6),
                    Text(
                      '${DateFormat('EEE, MMM d').format(req.preferredDate)}${req.preferredTime != null ? ' · ${req.preferredTime}' : ''}',
                      style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                    ),
                    const Spacer(),
                    if (quote?.amount != null || req.acceptedAmount != null)
                      Text(
                        '₦${NumberFormat('#,###').format(quote?.amount ?? req.acceptedAmount)}',
                        style: FoamText.monoMd(color: AppColors.onSurface),
                      ),
                  ],
                ),
                if (actionLabel != null) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: action,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: req.status == 'QUOTED'
                            ? AppColors.primaryTint
                            : AppColors.primary,
                        foregroundColor: req.status == 'QUOTED'
                            ? AppColors.primary
                            : AppColors.onPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
                      ),
                      child: Text(
                        actionLabel,
                        style: FoamText.labelLg(
                          color: req.status == 'QUOTED'
                              ? AppColors.primary
                              : AppColors.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
