import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/service_provider/controller/service_provider_provider.dart';

class SPRequestDetailScreen extends StatefulWidget {
  static const String id = '/service_provider/request_detail';

  final ServiceRequestModel request;

  const SPRequestDetailScreen({super.key, required this.request});

  @override
  State<SPRequestDetailScreen> createState() => _SPRequestDetailScreenState();
}

class _SPRequestDetailScreenState extends State<SPRequestDetailScreen> {
  final _amountController = TextEditingController();
  final _hoursController = TextEditingController();
  final _breakdownController = TextEditingController();
  final _messageController = TextEditingController();
  final _currencyFormat = NumberFormat('#,###');

  @override
  void dispose() {
    _amountController.dispose();
    _hoursController.dispose();
    _breakdownController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _showQuoteModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.all(24.0),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Submit Quote to Customer',
                  style: GoogleFonts.dmSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter your proposed price and turnaround time for this job.',
                  style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF64748B)),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Total Price (₦) *',
                    hintText: 'e.g. 25000',
                    prefixText: '₦ ',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFB),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _hoursController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Estimated Duration (Hours)',
                    hintText: 'e.g. 3.5',
                    suffixText: 'hrs',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFB),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _breakdownController,
                  decoration: InputDecoration(
                    labelText: 'Scope / Breakdown (Optional)',
                    hintText: 'e.g. Living room, 2 bedrooms, kitchen, 2 baths',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFB),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _messageController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Message to Client (Optional)',
                    hintText: 'e.g. We will arrive with industrial scrubbers and vacuum...',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFB),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () async {
                      final amount = double.tryParse(_amountController.text.trim());
                      if (amount == null || amount <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please enter a valid price amount')),
                        );
                        return;
                      }

                      final hours = double.tryParse(_hoursController.text.trim());
                      final provider = Provider.of<ServiceProviderProvider>(context, listen: false);

                      Navigator.pop(ctx);

                      final ok = await provider.sendQuote(
                        requestId: widget.request.id,
                        amount: amount,
                        estimatedHours: hours,
                        breakdown: _breakdownController.text.trim().isNotEmpty
                            ? _breakdownController.text.trim()
                            : null,
                        message: _messageController.text.trim().isNotEmpty
                            ? _messageController.text.trim()
                            : null,
                      );

                      if (ok && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Quote submitted to customer successfully!'),
                            backgroundColor: Color(0xFF10B981),
                          ),
                        );
                        Navigator.pop(context);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00AABC),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: Text(
                      'Send Binding Quote',
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.request;
    final quotes = req.quotes;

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
          'Request Details',
          style: GoogleFonts.dmSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0F172A),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Client Info & Service Summary
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE5F7F8),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.cleaning_services_rounded, color: Color(0xFF00AABC), size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                req.serviceName,
                                style: GoogleFonts.dmSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                'Status: ${req.status}',
                                style: GoogleFonts.dmSans(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: req.status == 'ACCEPTED'
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFF00AABC),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24, color: Color(0xFFE2E8F0)),
                    _infoRow(Icons.person_outline_rounded, 'Client', req.customerName),
                    const SizedBox(height: 8),
                    _infoRow(Icons.location_on_outlined, 'Location', req.customerAddress),
                    const SizedBox(height: 8),
                    _infoRow(
                      Icons.calendar_today_outlined,
                      'Preferred Date',
                      '${DateFormat('EEE, MMM d, yyyy').format(req.scheduledDate)} (${req.scheduledTimeSlot ?? 'Flexible'})',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Customer Instructions
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Client Requirements',
                      style: GoogleFonts.dmSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      req.description.isNotEmpty ? req.description : 'No additional description provided.',
                      style: GoogleFonts.dmSans(fontSize: 13.5, height: 1.5, color: const Color(0xFF475569)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Quote History Thread
              Text(
                'Quote History & Negotiation',
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 10),

              if (quotes.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Center(
                    child: Text(
                      'No quotes sent yet. Submit your first quote below.',
                      style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF64748B)),
                    ),
                  ),
                )
              else
                ...quotes.map((q) => _buildQuoteCard(q)),

              const SizedBox(height: 24),

              // Action button to send / revise quote if not completed/accepted
              if (req.status == 'PENDING' || req.status == 'QUOTE_SENT')
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () => _showQuoteModal(context),
                    icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                    label: Text(
                      quotes.isEmpty ? 'Send Quote' : 'Submit Revised Quote',
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00AABC),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: const Color(0xFF00AABC)),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF64748B)),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF0F172A)),
          ),
        ),
      ],
    );
  }

  Widget _buildQuoteCard(QuoteMessage q) {
    Color statusColor;
    String statusLabel;
    switch (q.status) {
      case 'ACCEPTED':
        statusColor = const Color(0xFF10B981);
        statusLabel = 'Accepted by Customer';
        break;
      case 'DECLINED':
        statusColor = const Color(0xFFEF4444);
        statusLabel = 'Declined / Counter Requested';
        break;
      case 'SUPERSEDED':
        statusColor = const Color(0xFF94A3B8);
        statusLabel = 'Superseded';
        break;
      default:
        statusColor = const Color(0xFF00AABC);
        statusLabel = 'Pending Review';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '₦${_currencyFormat.format(q.amount)}',
                style: GoogleFonts.dmSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  style: GoogleFonts.dmSans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          if (q.estimatedHours != null) ...[
            const SizedBox(height: 4),
            Text(
              'Est. Duration: ${q.estimatedHours} hours',
              style: GoogleFonts.dmSans(fontSize: 12.5, color: const Color(0xFF64748B)),
            ),
          ],
          if (q.breakdown != null && q.breakdown!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Scope: ${q.breakdown}',
              style: GoogleFonts.dmSans(fontSize: 12.5, color: const Color(0xFF475569)),
            ),
          ],
          if (q.message.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Message: "${q.message}"',
              style: GoogleFonts.dmSans(fontSize: 12.5, fontStyle: FontStyle.italic, color: const Color(0xFF64748B)),
            ),
          ],
          if (q.declineReason != null && q.declineReason!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Color(0xFFEF4444), size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Customer reason: ${q.declineReason}',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF991B1B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
