import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/service_provider/controller/service_provider_provider.dart';

class SPActiveJobScreen extends StatelessWidget {
  static const String id = '/service_provider/active_job';

  final ServiceJobModel job;

  const SPActiveJobScreen({super.key, required this.job});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat('#,###');
    final provider = Provider.of<ServiceProviderProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF0F172A), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Job #${job.id.substring(0, 8)}',
          style: GoogleFonts.dmSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0F172A),
          ),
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
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: _statusColor(job.status).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _statusText(job.status),
                        style: GoogleFonts.dmSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: _statusColor(job.status),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '₦${currencyFormat.format(job.agreedPrice)}',
                      style: GoogleFonts.dmSans(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Funds Secured in Foam Escrow',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF00AABC),
                      ),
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
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'On-Site Details',
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _detailTile(Icons.person_rounded, 'Client', job.customerName),
                    const SizedBox(height: 10),
                    _detailTile(Icons.location_on_rounded, 'Service Address', job.customerAddress),
                    if (job.startedAt != null) ...[
                      const SizedBox(height: 10),
                      _detailTile(
                        Icons.play_circle_outline_rounded,
                        'Started At',
                        DateFormat('hh:mm a, MMM d').format(job.startedAt!),
                      ),
                    ],
                    if (job.completedAt != null) ...[
                      const SizedBox(height: 10),
                      _detailTile(
                        Icons.check_circle_outline_rounded,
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
                                const SnackBar(
                                  content: Text('Job started! Status updated for customer.'),
                                  backgroundColor: Color(0xFF10B981),
                                ),
                              );
                              Navigator.pop(context);
                            }
                          },
                    icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                    label: Text(
                      'I Have Arrived & Started Job',
                      style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00AABC),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                                const SnackBar(
                                  content: Text('Job marked completed! Awaiting client confirmation.'),
                                  backgroundColor: Color(0xFF10B981),
                                ),
                              );
                              Navigator.pop(context);
                            }
                          },
                    icon: const Icon(Icons.task_alt_rounded, color: Colors.white),
                    label: Text(
                      'Mark Job as Finished',
                      style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                  ),
                ),
              ] else if (job.status == 'PROVIDER_COMPLETED') ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.hourglass_bottom_rounded, color: Color(0xFFD97706), size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'You have completed the job. Once the client verifies and releases payment, funds will appear in your wallet.',
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (job.status == 'CUSTOMER_CONFIRMED') ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF10B981).withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_rounded, color: Color(0xFF10B981), size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Job confirmed and settled! Earnings have been credited to your wallet.',
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF065F46),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'IN_PROGRESS':
        return const Color(0xFF3B82F6);
      case 'PROVIDER_COMPLETED':
        return const Color(0xFFF59E0B);
      case 'CUSTOMER_CONFIRMED':
        return const Color(0xFF10B981);
      default:
        return const Color(0xFF00AABC);
    }
  }

  String _statusText(String status) {
    switch (status) {
      case 'SCHEDULED':
        return 'Scheduled & Booked';
      case 'IN_PROGRESS':
        return 'Job In Progress';
      case 'PROVIDER_COMPLETED':
        return 'Awaiting Client Release';
      case 'CUSTOMER_CONFIRMED':
        return 'Completed & Paid';
      default:
        return status;
    }
  }

  Widget _detailTile(IconData icon, String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFF00AABC), size: 18),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: GoogleFonts.dmSans(fontSize: 12, color: const Color(0xFF64748B))),
            Text(value, style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF0F172A))),
          ],
        ),
      ],
    );
  }
}
