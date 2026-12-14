import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/cleaning/controller/cleaning_customer_provider.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/cleaning/views/07_review_screen.dart';
import 'package:foam_mobile/feature/disputes/views/01_create_dispute_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class JobTrackingScreen extends StatefulWidget {
  static const String id = '/cleaning/job/tracking';

  const JobTrackingScreen({super.key});

  @override
  State<JobTrackingScreen> createState() => _JobTrackingScreenState();
}

class _JobTrackingScreenState extends State<JobTrackingScreen> {
  String? _jobId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is String && _jobId != args) {
      _jobId = args;
      Provider.of<CleaningCustomerProvider>(context, listen: false).fetchJob(args);
    }
  }

  void _confirmJobComplete(CleaningCustomerProvider provider, String jobId) async {
    final ok = await provider.confirmJob(jobId);
    if (ok && mounted) {
      Navigator.of(context).pushReplacementNamed(
        CleaningReviewScreen.id,
        arguments: jobId,
      );
    }
  }

  String _naira(num amount) => '₦${NumberFormat.decimalPattern().format(amount.round())}';

  String _scheduleText(ServiceJobModel job) {
    final day = DateFormat('EEE, d MMM').format(job.scheduledDate);
    final time = job.scheduledTime;
    if (time == null || time.isEmpty) return day;
    final displayTime = RegExp(r'\(([^)]+)\)').firstMatch(time)?.group(1) ?? time;
    return '$day · $displayTime';
  }

  ({String title, String subtitle}) _heroCopy(ServiceJobModel job) {
    final providerName = job.provider?.businessName ?? 'Your provider';
    if (job.isProviderDone) {
      return (
        title: 'Cleaning complete',
        subtitle: '$providerName marked the job as done. Please confirm.',
      );
    }
    if (job.isCompleted) {
      return (
        title: 'All done',
        subtitle: 'Service confirmed. Payment has been released to the provider.',
      );
    }
    if (job.isInProgress) {
      return (
        title: 'Cleaning in progress',
        subtitle: '$providerName is working on your job right now.',
      );
    }
    if (job.status == 'CANCELLED') {
      return (title: 'Job cancelled', subtitle: 'This job is no longer active.');
    }
    return (
      title: 'Job scheduled',
      subtitle: 'Your cleaner is booked. We will update you when the job starts.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CleaningCustomerProvider>(context);
    final job = provider.currentJob;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(provider),
            Expanded(
              child: provider.isLoading && job == null
                  ? Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : job == null
                      ? Center(
                          child: Text(
                            'Job not found',
                            style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                          ),
                        )
                      : RefreshIndicator(
                          color: AppColors.primary,
                          onRefresh: () => provider.fetchJob(job.id),
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildStatusHero(job),
                                const SizedBox(height: 16),
                                _buildTimeline(job),
                                if (job.provider != null) ...[
                                  const SizedBox(height: 16),
                                  _buildProviderCard(job.provider!),
                                ],
                                const SizedBox(height: 16),
                                _buildSummaryCard(job),
                              ],
                            ),
                          ),
                        ),
            ),
            if (job != null) _buildFooter(context, provider, job),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(CleaningCustomerProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 24, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(AppIcons.back, color: AppColors.onSurface, size: 20),
            style: IconButton.styleFrom(
              backgroundColor: Colors.transparent,
              minimumSize: const Size(40, 40),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              'Track Job',
              style: FoamText.headlineMd(color: AppColors.primary),
            ),
          ),
          IconButton(
            onPressed: () {
              if (_jobId != null) provider.fetchJob(_jobId!);
            },
            icon: Icon(AppIcons.refresh, color: AppColors.primary, size: 20),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.surfaceContainerLow,
              minimumSize: const Size(40, 40),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusHero(ServiceJobModel job) {
    final copy = _heroCopy(job);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.aquaMist, AppColors.secondaryContainer],
        ),
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              job.readableStatus.toUpperCase(),
              style: FoamText.labelSm(color: AppColors.primary)
                  .copyWith(letterSpacing: 1.2, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            copy.title,
            style: FoamText.headlineMd(color: AppColors.primary),
          ),
          const SizedBox(height: 4),
          Text(
            copy.subtitle,
            style: FoamText.bodyMd(color: AppColors.primary.withValues(alpha: 0.8)),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeline(ServiceJobModel job) {
    final steps = [
      (
        title: 'Payment confirmed & scheduled',
        subtitle: job.isScheduled ? 'Your job is booked with the provider' : null,
        isDone: !job.isScheduled || job.isCompleted,
        isActive: job.isScheduled,
      ),
      (
        title: 'Cleaner en route / arrived',
        subtitle: null,
        isDone: job.startedAt != null,
        isActive: job.isInProgress && job.startedAt == null,
      ),
      (
        title: 'Cleaning in progress',
        subtitle: job.startedAt != null
            ? 'Started at ${DateFormat('h:mm a').format(job.startedAt!)}'
            : null,
        isDone: job.completedAt != null,
        isActive: job.isInProgress && job.startedAt != null,
      ),
      (
        title: 'Cleaning complete',
        subtitle: job.isProviderDone
            ? 'Awaiting your confirmation'
            : job.completedAt != null
                ? 'Finished at ${DateFormat('h:mm a').format(job.completedAt!)}'
                : null,
        isDone: job.isCompleted,
        isActive: job.isProviderDone,
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++)
            _buildStep(
              title: steps[i].title,
              subtitle: steps[i].subtitle,
              isDone: steps[i].isDone,
              isActive: steps[i].isActive,
              isLast: i == steps.length - 1,
            ),
        ],
      ),
    );
  }

  Widget _buildStep({
    required String title,
    String? subtitle,
    required bool isDone,
    required bool isActive,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                if (isActive && !isDone)
                  const _PulsingDot()
                else
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: isDone ? AppColors.primary : AppColors.surfaceContainerHigh,
                      shape: BoxShape.circle,
                    ),
                    child: isDone
                        ? Icon(AppIcons.check, size: 14, color: AppColors.onPrimary)
                        : null,
                  ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: isDone
                          ? AppColors.primary.withValues(alpha: 0.2)
                          : AppColors.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 2, bottom: isLast ? 0 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: FoamText.labelLg(
                      color: isActive
                          ? AppColors.primary
                          : isDone
                              ? AppColors.onSurface
                              : AppColors.onSurfaceVariant,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: FoamText.bodyMd(
                        color: isActive ? AppColors.aquaCyan : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProviderCard(NearbyServiceProvider provider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              _initials(provider.businessName),
              style: FoamText.titleMd(color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  provider.businessName,
                  style: FoamText.titleMd(color: AppColors.onSurface),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      provider.isNew ? 'New provider' : provider.rating.toStringAsFixed(1),
                      style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
                    ),
                    if (!provider.isNew) ...[
                      const SizedBox(width: 4),
                      Icon(AppIcons.star, size: 14, color: AppColors.aquaCyan),
                    ],
                    if (provider.totalJobs > 0) ...[
                      const SizedBox(width: 8),
                      Text(
                        '${provider.totalJobs} jobs',
                        style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(ServiceJobModel job) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _summaryRow(AppIcons.cleaningService, job.serviceTitle ?? 'Cleaning Service'),
          const SizedBox(height: 12),
          _summaryRow(AppIcons.calendar, _scheduleText(job)),
          const SizedBox(height: 12),
          _summaryRow(AppIcons.location, job.serviceAddress),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: FoamRadius.allMd,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total',
                  style: FoamText.labelLg(color: AppColors.onSurface),
                ),
                Text(
                  _naira(job.agreedPrice),
                  style: FoamText.monoMd(color: AppColors.primary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.onSurfaceVariant),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: FoamText.bodyMd(color: AppColors.onSurface),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(
    BuildContext context,
    CleaningCustomerProvider provider,
    ServiceJobModel job,
  ) {
    final showPrimary = job.isProviderDone || job.isCompleted;
    return Container(
      width: double.infinity,
      color: AppColors.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showPrimary) ...[
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: provider.isLoading
                        ? null
                        : () {
                            if (job.isProviderDone) {
                              _confirmJobComplete(provider, job.id);
                            } else {
                              Navigator.of(context).pushReplacementNamed(
                                CleaningReviewScreen.id,
                                arguments: job.id,
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
                    ),
                    child: provider.isLoading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onPrimary,
                            ),
                          )
                        : Text(
                            job.isProviderDone ? 'Confirm Service Completed' : 'Leave a Review',
                            style: FoamText.labelLg(color: AppColors.onPrimary),
                          ),
                  ),
                ),
                const SizedBox(height: 4),
              ],
              TextButton(
                onPressed: () => Navigator.pushNamed(
                  context,
                  CreateDisputeScreen.id,
                  arguments: {
                    'serviceJobId': job.id,
                    'serviceRequestId': job.requestId,
                    'againstUserName': job.serviceTitle,
                    'amount': job.agreedPrice,
                  },
                ),
                child: Text(
                  "Something's wrong? Report",
                  style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

/// Active-step indicator: solid dot with a soft expanding ring.
class _PulsingDot extends StatefulWidget {
  const _PulsingDot();

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 24,
      height: 24,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final t = _controller.value;
              return Container(
                width: 8 + 16 * t,
                height: 8 + 16 * t,
                decoration: BoxDecoration(
                  color: AppColors.aquaMist.withValues(alpha: 0.75 * (1 - t)),
                  shape: BoxShape.circle,
                ),
              );
            },
          ),
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: AppColors.aquaCyan,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryTint, width: 3),
            ),
          ),
        ],
      ),
    );
  }
}
