import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/disputes/views/01_create_dispute_screen.dart';
import 'package:foam_mobile/feature/service_provider/controller/service_provider_provider.dart';
import 'package:foam_mobile/utils/values.dart';

class SPActiveJobScreen extends StatelessWidget {
  static const String id = '/service_provider/active_job';

  final ServiceJobModel job;

  const SPActiveJobScreen({super.key, required this.job});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat('#,###');
    final provider = Provider.of<ServiceProviderProvider>(context);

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
          'Job #${job.id.substring(0, 8)}',
          style: FoamText.titleLg(color: AppColors.onSurface),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Status Hero Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: FoamRadius.allXl,
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: _statusColor(job.status).withValues(alpha: 0.12),
                        borderRadius: FoamRadius.allXl,
                      ),
                      child: Text(
                        _statusText(job.status),
                        style: FoamText.labelLg(
                            color: _statusColor(job.status)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '₦${currencyFormat.format(job.agreedPrice)}',
                      style:
                          FoamText.headlineLg(color: AppColors.onSurface),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Funds Secured in Foam Escrow',
                      style: FoamText.labelLg(color: AppColors.primary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Job Location & Client details
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: FoamRadius.allXl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'On-Site Details',
                      style: FoamText.titleLg(color: AppColors.onSurface),
                    ),
                    const SizedBox(height: 14),
                    _detailTile(AppIcons.person, 'Client', job.customerName),
                    const SizedBox(height: 10),
                    _detailTile(AppIcons.location, 'Service Address', job.customerAddress),
                    if (job.startedAt != null) ...[
                      const SizedBox(height: 10),
                      _detailTile(
                        AppIcons.play,
                        'Started At',
                        DateFormat('hh:mm a, MMM d').format(job.startedAt!),
                      ),
                    ],
                    if (job.completedAt != null) ...[
                      const SizedBox(height: 10),
                      _detailTile(
                        AppIcons.completed,
                        'Marked Done',
                        DateFormat('hh:mm a, MMM d').format(job.completedAt!),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Actions based on job status
              if (job.status == 'SCHEDULED') ...[
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: provider.isLoading
                        ? null
                        : () async {
                            final ok = await provider.startJob(job.id);
                            if (ok && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Job started! Status updated for customer.'),
                                  backgroundColor: AppColors.primary,
                                ),
                              );
                              Navigator.pop(context);
                            }
                          },
                    icon: Icon(AppIcons.play, color: AppColors.onPrimary),
                    label: Text(
                      'I Have Arrived & Started Job',
                      style: FoamText.titleLg(color: AppColors.onPrimary),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                          borderRadius: FoamRadius.allMd),
                      elevation: 0,
                    ),
                  ),
                ),
              ] else if (job.status == 'IN_PROGRESS') ...[
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: provider.isLoading
                        ? null
                        : () async {
                            final ok = await provider.completeJob(job.id);
                            if (ok && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Job marked completed! Awaiting client confirmation.'),
                                  backgroundColor: AppColors.primary,
                                ),
                              );
                              Navigator.pop(context);
                            }
                          },
                    icon: Icon(AppIcons.finish, color: AppColors.onPrimary),
                    label: Text(
                      'Mark Job as Finished',
                      style: FoamText.titleLg(color: AppColors.onPrimary),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                          borderRadius: FoamRadius.allMd),
                      elevation: 0,
                    ),
                  ),
                ),
              ] else if (job.status == 'PROVIDER_DONE') ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.tertiaryContainer.withValues(alpha: 0.35),
                    borderRadius: FoamRadius.allXl,
                  ),
                  child: Row(
                    children: [
                      Icon(AppIcons.waiting,
                          color: AppColors.tertiary, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'You have completed the job. Once the client verifies and releases payment, funds will appear in your wallet.',
                          style: FoamText.bodyMd(
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (job.status == 'COMPLETED') ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: FoamRadius.allXl,
                  ),
                  child: Row(
                    children: [
                      Icon(AppIcons.verified,
                          color: AppColors.primary, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Job confirmed and settled! Earnings have been credited to your wallet.',
                          style: FoamText.labelLg(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Raise a dispute with this job's context attached
              Center(
                child: TextButton.icon(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    CreateDisputeScreen.id,
                    arguments: {
                      'serviceJobId': job.id,
                      'serviceRequestId': job.requestId,
                      'againstUserName': job.customerName,
                      'amount': job.agreedPrice,
                    },
                  ),
                  icon: Icon(AppIcons.report,
                      size: 18, color: AppColors.onSurfaceVariant),
                  label: Text(
                    'Report an issue with this job',
                    style: FoamText.labelMd(
                        color: AppColors.onSurfaceVariant),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'IN_PROGRESS':
        return AppColors.secondary;
      case 'PROVIDER_DONE':
        return AppColors.tertiary;
      case 'COMPLETED':
        return AppColors.primary;
      default:
        return AppColors.primary;
    }
  }

  String _statusText(String status) {
    switch (status) {
      case 'SCHEDULED':
        return 'Scheduled & Booked';
      case 'IN_PROGRESS':
        return 'Job In Progress';
      case 'PROVIDER_DONE':
        return 'Awaiting Client Release';
      case 'COMPLETED':
        return 'Completed & Paid';
      default:
        return status;
    }
  }

  Widget _detailTile(IconData icon, String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primary, size: 18),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: FoamText.bodyMd(color: AppColors.onSurfaceVariant)),
            Text(value, style: FoamText.titleMd(color: AppColors.onSurface)),
          ],
        ),
      ],
    );
  }
}
