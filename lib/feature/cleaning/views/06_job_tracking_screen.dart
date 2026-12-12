import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/cleaning/controller/cleaning_customer_provider.dart';
import 'package:foam_mobile/feature/cleaning/views/07_review_screen.dart';
import 'package:google_fonts/google_fonts.dart';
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

  void _confirmJobComplete(BuildContext context, CleaningCustomerProvider provider, String jobId) async {
    final ok = await provider.confirmJob(jobId);
    if (ok && mounted) {
      Navigator.of(context).pushReplacementNamed(
        CleaningReviewScreen.id,
        arguments: jobId,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CleaningCustomerProvider>(context);
    final job = provider.currentJob;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF212828), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Service Job Status',
          style: GoogleFonts.dmSans(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF212828),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF00AABC)),
            onPressed: () {
              if (_jobId != null) provider.fetchJob(_jobId!);
            },
          ),
        ],
      ),
      body: provider.isLoading && job == null
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00AABC)))
          : job == null
              ? const Center(child: Text('Job not found'))
              : SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Scheduled Summary Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE5F7F8),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFF00AABC).withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SCHEDULED APPOINTMENT',
                                style: GoogleFonts.dmSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF007A87),
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                DateFormat('EEEE, MMMM d, yyyy').format(job.scheduledDate),
                                style: GoogleFonts.dmSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              if (job.scheduledTime != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  job.scheduledTime!,
                                  style: GoogleFonts.dmSans(
                                    fontSize: 13.5,
                                    color: const Color(0xFF334155),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Icon(Icons.location_on, size: 14, color: Color(0xFF007A87)),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      job.serviceAddress,
                                      style: GoogleFonts.dmSans(
                                        fontSize: 12.5,
                                        color: const Color(0xFF475569),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 28),

                        Text(
                          'Service Progression',
                          style: GoogleFonts.dmSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Timeline Stepper
                        _buildStep(
                          title: 'Payment Confirmed & Scheduled',
                          subtitle: 'Your job is booked with the provider',
                          isDone: true,
                          isActive: job.isScheduled,
                        ),
                        _buildStep(
                          title: 'Cleaner En Route / Arrived',
                          subtitle: 'Service provider heads to your address',
                          isDone: job.isInProgress || job.isProviderDone || job.isCompleted,
                          isActive: job.isInProgress,
                        ),
                        _buildStep(
                          title: 'Cleaning In Progress',
                          subtitle: job.startedAt != null
                              ? 'Started at ${DateFormat('h:mm a').format(job.startedAt!)}'
                              : 'Cleaning will begin upon arrival',
                          isDone: job.isProviderDone || job.isCompleted,
                          isActive: job.isInProgress,
                        ),
                        _buildStep(
                          title: 'Cleaning Complete',
                          subtitle: job.completedAt != null
                              ? 'Finished at ${DateFormat('h:mm a').format(job.completedAt!)}'
                              : 'Provider completes all requested rooms',
                          isDone: job.isCompleted,
                          isActive: job.isProviderDone,
                          isLast: true,
                        ),

                        const SizedBox(height: 32),

                        // Provider Done notice & Customer Confirmation button
                        if (job.isProviderDone) ...[
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFF59E0B)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.stars, color: Color(0xFFD97706), size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Cleaner has finished the work!',
                                      style: GoogleFonts.dmSans(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF92400E),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Please inspect your home. Once satisfied, tap below to confirm and release payment to the service provider.',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 12.5,
                                    color: const Color(0xFF78350F),
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () => _confirmJobComplete(context, provider, job.id),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF16A34A),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: Text(
                                'Confirm Service Completed ✨',
                                style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ] else if (job.isCompleted) ...[
                          Center(
                            child: Column(
                              children: [
                                const Icon(Icons.check_circle, size: 48, color: Color(0xFF16A34A)),
                                const SizedBox(height: 8),
                                Text(
                                  'Service Completed & Confirmed',
                                  style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.of(context).pushReplacementNamed(
                                      CleaningReviewScreen.id,
                                      arguments: job.id,
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF00AABC),
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Leave a Review'),
                                )
                              ],
                            ),
                          )
                        ],
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildStep({
    required String title,
    required String subtitle,
    required bool isDone,
    required bool isActive,
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isDone
                    ? const Color(0xFF16A34A)
                    : (isActive ? const Color(0xFF00AABC) : const Color(0xFFE2E8F0)),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: isDone
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isActive ? Colors.white : const Color(0xFF94A3B8),
                          shape: BoxShape.circle,
                        ),
                      ),
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 44,
                color: isDone ? const Color(0xFF16A34A) : const Color(0xFFE2E8F0),
              ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: (isDone || isActive) ? const Color(0xFF0F172A) : const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.dmSans(fontSize: 12, color: const Color(0xFF64748B)),
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ],
    );
  }
}
