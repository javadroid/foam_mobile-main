import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/disputes/views/01_create_dispute_screen.dart';
import 'package:foam_mobile/feature/service_provider/controller/service_provider_provider.dart';
import 'package:foam_mobile/utils/values.dart';

class SPActiveJobScreen extends StatefulWidget {
  static const String id = '/service_provider/active_job';

  final ServiceJobModel job;

  const SPActiveJobScreen({super.key, required this.job});

  @override
  State<SPActiveJobScreen> createState() => _SPActiveJobScreenState();
}

class _SPActiveJobScreenState extends State<SPActiveJobScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    if (widget.job.startedAt != null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  ServiceJobModel get job => widget.job;

  String get _jobRef =>
      '#FM-${job.id.length >= 4 ? job.id.substring(0, 4).toUpperCase() : job.id.toUpperCase()}';

  int get _stepIndex {
    switch (job.status) {
      case 'IN_PROGRESS':
        return 1;
      case 'PROVIDER_DONE':
        return 2;
      case 'COMPLETED':
        return 3;
      default:
        return 0;
    }
  }

  static const _steps = ['Scheduled', 'In progress', 'Provider done', 'Confirmed'];

  String _elapsed() {
    final started = job.startedAt;
    if (started == null) return '00:00:00';
    final end = job.completedAt ?? DateTime.now();
    final d = end.difference(started);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ServiceProviderProvider>(context);
    final canAct = job.isScheduled || job.isInProgress;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 24, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(AppIcons.back, color: AppColors.onSurface, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Text(
                    'Active Job',
                    style: FoamText.titleLg(color: AppColors.onSurface),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      _jobRef,
                      style: FoamText.monoMd(color: AppColors.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _heroCard(),
                    if (job.startedAt != null) ...[
                      const SizedBox(height: 16),
                      _timerCard(),
                    ],
                    const SizedBox(height: 16),
                    _customerCard(),
                    const SizedBox(height: 16),
                    _payCard(),
                    if (job.isProviderDone) ...[
                      const SizedBox(height: 16),
                      _noteCard(
                        icon: AppIcons.waiting,
                        text:
                            'You have completed the job. Once the client verifies and releases payment, funds will appear in your wallet.',
                        background: AppColors.tertiaryContainer.withValues(alpha: 0.35),
                        color: AppColors.tertiary,
                      ),
                    ],
                    if (job.isCompleted) ...[
                      const SizedBox(height: 16),
                      _noteCard(
                        icon: AppIcons.verified,
                        text:
                            'Job confirmed and settled! Earnings have been credited to your wallet.',
                        background: AppColors.primaryTint,
                        color: AppColors.primary,
                      ),
                    ],
                    const SizedBox(height: 24),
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
                          'Report an issue',
                          style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (canAct) _stickyAction(provider),
          ],
        ),
      ),
    );
  }

  Widget _heroCard() {
    final dateStr = DateUtils.isSameDay(job.scheduledDate, DateTime.now())
        ? 'Today'
        : DateFormat('EEE, d MMM').format(job.scheduledDate);
    final time = job.scheduledTime;
    final dateLabel = (time != null && time.isNotEmpty) ? '$dateStr, $time' : dateStr;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.primaryGradient,
        ),
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.onPrimary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  job.readableStatus.toUpperCase(),
                  style: FoamText.labelSm(color: AppColors.onPrimary),
                ),
              ),
              const Spacer(),
              Text(
                dateLabel,
                style: FoamText.labelMd(color: AppColors.onPrimary),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            job.serviceTitle ?? 'Cleaning Job',
            style: FoamText.headlineMd(color: AppColors.onPrimary),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              for (int i = 0; i < _steps.length; i++) ...[
                if (i > 0)
                  Expanded(
                    child: Container(
                      height: 2,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      color: AppColors.onPrimary.withValues(
                          alpha: i <= _stepIndex ? 0.9 : 0.25),
                    ),
                  ),
                _stepDot(i),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (int i = 0; i < _steps.length; i++)
                Expanded(
                  child: Text(
                    _steps[i],
                    textAlign: i == 0
                        ? TextAlign.left
                        : (i == _steps.length - 1
                            ? TextAlign.right
                            : TextAlign.center),
                    style: FoamText.labelSm(
                      color: AppColors.onPrimary.withValues(
                          alpha: i <= _stepIndex ? 1 : 0.55),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepDot(int index) {
    final done = index < _stepIndex || job.isCompleted;
    final current = index == _stepIndex && !job.isCompleted;
    return Container(
      width: 18,
      height: 18,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: done || current
            ? AppColors.onPrimary
            : AppColors.onPrimary.withValues(alpha: 0.25),
        shape: BoxShape.circle,
      ),
      child: done
          ? Icon(AppIcons.check, size: 12, color: AppColors.primary)
          : (current
              ? Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                )
              : null),
    );
  }

  Widget _timerCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        children: [
          Text(
            job.completedAt != null ? 'Time on site' : 'Elapsed time',
            style: FoamText.labelLg(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 6),
          Text(
            _elapsed(),
            style: FoamText.displayLgMobile(color: AppColors.onSurface)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
          const SizedBox(height: 4),
          Text(
            'Started ${DateFormat('hh:mm a').format(job.startedAt!)}',
            style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _customerCard() {
    final name = job.customerName;
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();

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
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  initials.isEmpty ? 'C' : initials,
                  style: FoamText.labelLg(color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: FoamText.titleMd(color: AppColors.onSurface),
                    ),
                    if (job.customerPhone != null && job.customerPhone!.isNotEmpty)
                      Text(
                        job.customerPhone!,
                        style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(AppIcons.location, size: 15, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  job.customerAddress,
                  style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _payCard() {
    final currencyFormat = NumberFormat('#,###');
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
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: FoamRadius.allSm,
            ),
            child: Icon(AppIcons.escrow, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Agreed price',
                  style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                ),
                Text(
                  '₦${currencyFormat.format(job.agreedPrice)}',
                  style: FoamText.titleLg(color: AppColors.onSurface),
                ),
              ],
            ),
          ),
          Text(
            'In Foam escrow',
            style: FoamText.labelMd(color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _noteCard({
    required IconData icon,
    required String text,
    required Color background,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: FoamRadius.allXl,
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: FoamText.bodyMd(color: AppColors.onSurface),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stickyAction(ServiceProviderProvider provider) {
    final starting = job.isScheduled;
    return Container(
      width: double.infinity,
      color: AppColors.surface,
      padding: EdgeInsets.fromLTRB(
          24, 12, 24, MediaQuery.paddingOf(context).bottom + 16),
      child: SizedBox(
        height: 54,
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: provider.isLoading
              ? null
              : () async {
                  final scaffold = ScaffoldMessenger.of(context);
                  final navigator = Navigator.of(context);
                  final ok = starting
                      ? await provider.startJob(job.id)
                      : await provider.completeJob(job.id);
                  if (!mounted) return;
                  scaffold.showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? (starting
                                ? 'Job started! Status updated for customer.'
                                : 'Job marked finished! Awaiting client confirmation.')
                            : (provider.errorMessage ??
                                'Could not update the job. Try again.'),
                        style: FoamText.bodyMd(color: AppColors.onPrimary),
                      ),
                      backgroundColor: ok ? AppColors.primary : AppColors.error,
                    ),
                  );
                  if (ok) navigator.pop();
                },
          icon: Icon(
            starting ? AppIcons.play : AppIcons.finish,
            color: AppColors.surface,
            size: 18,
          ),
          label: Text(
            starting ? 'I Have Arrived & Started Job' : 'Mark as Complete',
            style: FoamText.labelLg(color: AppColors.surface),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.onSurface,
            foregroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(FoamRadius.md),
            ),
          ),
        ),
      ),
    );
  }
}
