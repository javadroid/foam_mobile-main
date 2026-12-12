import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/cleaning/controller/cleaning_customer_provider.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/cleaning/views/05_payment_screen.dart';
import 'package:foam_mobile/feature/cleaning/views/06_job_tracking_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class QuoteThreadScreen extends StatefulWidget {
  static const String id = '/cleaning/request/thread';

  const QuoteThreadScreen({super.key});

  @override
  State<QuoteThreadScreen> createState() => _QuoteThreadScreenState();
}

class _QuoteThreadScreenState extends State<QuoteThreadScreen> {
  String? _requestId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is String && _requestId != args) {
      _requestId = args;
      Provider.of<CleaningCustomerProvider>(context, listen: false).fetchThread(args);
    }
  }

  void _showDeclineDialog(BuildContext context, CleaningCustomerProvider provider, String requestId) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          'Decline or Counter Quote',
          style: GoogleFonts.dmSans(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Let the provider know why or suggest a counter price (e.g. "Can we do ₦30,000?").',
              style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF64748B)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              style: GoogleFonts.dmSans(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Enter reason or counter offer...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final reason = reasonController.text.trim();
              if (reason.isNotEmpty) {
                Navigator.pop(ctx);
                await provider.declineQuote(requestId: requestId, reason: reason);
              }
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CleaningCustomerProvider>(context);
    final req = provider.currentRequest;
    final messages = provider.currentThread;
    final latestQuote = req?.latestQuote;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF212828), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              req?.serviceTitle ?? 'Quote Negotiation',
              style: GoogleFonts.dmSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0F172A),
              ),
            ),
            if (req != null)
              Text(
                req.requestNumber,
                style: GoogleFonts.dmSans(fontSize: 11, color: const Color(0xFF64748B)),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF00AABC)),
            onPressed: () {
              if (_requestId != null) {
                provider.fetchThread(_requestId!);
              }
            },
          ),
        ],
      ),
      body: provider.isLoading && req == null
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00AABC)))
          : SafeArea(
              child: Column(
                children: [
                  // Top Status Banner
                  if (req != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      color: _getStatusBgColor(req.status),
                      child: Row(
                        children: [
                          Icon(_getStatusIcon(req.status), size: 18, color: _getStatusTextColor(req.status)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _getStatusMessage(req),
                              style: GoogleFonts.dmSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _getStatusTextColor(req.status),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Messages list
                  Expanded(
                    child: RefreshIndicator(
                      color: const Color(0xFF00AABC),
                      onRefresh: () async {
                        if (_requestId != null) await provider.fetchThread(_requestId!);
                      },
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          // 1. Initial Customer Request Card
                          if (req != null) _buildRequestSummaryCard(req),

                          const SizedBox(height: 16),

                          // 2. Thread of Negotiation Messages
                          ...messages.map((msg) => _buildMessageBubble(msg)),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Action Bar based on request status
                  if (req != null) _buildBottomBar(context, provider, req, latestQuote),
                ],
              ),
            ),
    );
  }

  Widget _buildRequestSummaryCard(ServiceRequestModel req) {
    return Container(
      padding: const EdgeInsets.all(14),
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
                'YOUR REQUEST',
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF00AABC),
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                DateFormat('MMM d, yyyy').format(req.preferredDate),
                style: GoogleFonts.dmSans(fontSize: 12, color: const Color(0xFF64748B)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            req.description,
            style: GoogleFonts.dmSans(fontSize: 13.5, color: const Color(0xFF1E293B)),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on, size: 14, color: Color(0xFF94A3B8)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  req.serviceAddress,
                  style: GoogleFonts.dmSans(fontSize: 12, color: const Color(0xFF64748B)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(QuoteMessage msg) {
    if (msg.isProviderQuote) {
      // Highlighted Provider Quote Card
      return Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF00AABC), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00AABC).withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5F7F8),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'OFFICIAL QUOTE',
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF00AABC),
                    ),
                  ),
                ),
                Text(
                  DateFormat('h:mm a').format(msg.createdAt),
                  style: GoogleFonts.dmSans(fontSize: 11, color: const Color(0xFF94A3B8)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '₦${msg.amount?.toInt() ?? 0}',
              style: GoogleFonts.dmSans(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F172A),
              ),
            ),
            if (msg.breakdown != null && msg.breakdown!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                msg.breakdown!,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF334155),
                ),
              ),
            ],
            if (msg.estimatedHours != null) ...[
              const SizedBox(height: 4),
              Text(
                'Estimated duration: ${msg.estimatedHours} hours',
                style: GoogleFonts.dmSans(fontSize: 12, color: const Color(0xFF64748B)),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              msg.message,
              style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF475569)),
            ),
          ],
        ),
      );
    } else if (msg.isCustomerDecline) {
      // Customer decline message
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFEE2E2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                msg.message,
                style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF991B1B)),
              ),
              const SizedBox(height: 2),
              Text(
                DateFormat('h:mm a').format(msg.createdAt),
                style: GoogleFonts.dmSans(fontSize: 10, color: const Color(0xFFB91C1C)),
              ),
            ],
          ),
        ),
      );
    } else {
      // General chat message
      final isCustomer = msg.senderType == 'CUSTOMER';
      return Align(
        alignment: isCustomer ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isCustomer ? const Color(0xFF00AABC) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: isCustomer ? null : Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Text(
            msg.message,
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color: isCustomer ? Colors.white : const Color(0xFF1E293B),
            ),
          ),
        ),
      );
    }
  }

  Widget _buildBottomBar(
    BuildContext context,
    CleaningCustomerProvider provider,
    ServiceRequestModel req,
    QuoteMessage? latestQuote,
  ) {
    if (req.job != null || req.isPaid) {
      // Order already paid & job active
      return Container(
        padding: const EdgeInsets.all(16),
        color: Colors.white,
        child: ElevatedButton(
          onPressed: () {
            if (req.job != null) {
              Navigator.of(context).pushNamed(
                JobTrackingScreen.id,
                arguments: req.job!.id,
              );
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00AABC),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(
            'Track Service Job',
            style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    if (req.isQuoted && latestQuote != null) {
      // Provider sent quote -> Customer can accept or decline
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              flex: 1,
              child: OutlinedButton(
                onPressed: () => _showDeclineDialog(context, provider, req.id),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                  side: const BorderSide(color: Color(0xFFFCA5A5)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(
                  'Decline / Counter',
                  style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: () async {
                  final ok = await provider.acceptQuote(
                    requestId: req.id,
                    quoteId: latestQuote.id,
                  );
                  if (ok && context.mounted) {
                    Navigator.of(context).pushNamed(
                      CleaningPaymentScreen.id,
                      arguments: req.id,
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00AABC),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: Text(
                  'Accept & Pay ₦${latestQuote.amount?.toInt() ?? 0}',
                  style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (req.isAccepted) {
      return Container(
        padding: const EdgeInsets.all(16),
        color: Colors.white,
        child: ElevatedButton(
          onPressed: () {
            Navigator.of(context).pushNamed(
              CleaningPaymentScreen.id,
              arguments: req.id,
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00AABC),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(
            'Complete Payment (₦${req.acceptedAmount?.toInt() ?? 0})',
            style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    // Default / Pending quote
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Text(
        'Waiting for provider to review and submit quote...',
        style: GoogleFonts.dmSans(
          fontSize: 13,
          color: const Color(0xFF64748B),
          fontWeight: FontWeight.w500,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Color _getStatusBgColor(String status) {
    switch (status) {
      case 'QUOTED':
        return const Color(0xFFFEF3C7);
      case 'ACCEPTED':
      case 'PAID':
        return const Color(0xFFDCFCE7);
      case 'DECLINED':
        return const Color(0xFFFEE2E2);
      default:
        return const Color(0xFFE2E8F0);
    }
  }

  Color _getStatusTextColor(String status) {
    switch (status) {
      case 'QUOTED':
        return const Color(0xFF92400E);
      case 'ACCEPTED':
      case 'PAID':
        return const Color(0xFF166534);
      case 'DECLINED':
        return const Color(0xFF991B1B);
      default:
        return const Color(0xFF475569);
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'QUOTED':
        return Icons.request_quote_outlined;
      case 'ACCEPTED':
      case 'PAID':
        return Icons.check_circle_outline;
      case 'DECLINED':
        return Icons.cancel_outlined;
      default:
        return Icons.hourglass_empty;
    }
  }

  String _getStatusMessage(ServiceRequestModel req) {
    switch (req.status) {
      case 'QUOTED':
        return 'Provider submitted a quote! Review and accept or counter below.';
      case 'ACCEPTED':
        return 'Quote agreed. Proceed to payment to confirm schedule.';
      case 'DECLINED':
        return 'Quote declined. Waiting for provider to send revised quote.';
      default:
        return 'Request sent to provider. Waiting for initial quote.';
    }
  }
}
