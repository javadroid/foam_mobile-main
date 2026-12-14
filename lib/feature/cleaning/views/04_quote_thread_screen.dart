import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/cleaning/controller/cleaning_customer_provider.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/cleaning/views/05_payment_screen.dart';
import 'package:foam_mobile/feature/cleaning/views/06_job_tracking_screen.dart';
import 'package:foam_mobile/utils/values.dart';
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
        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
        title: Text(
          'Decline or Counter Quote',
          style: FoamText.titleLg(color: AppColors.onSurface),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Let the provider know why or suggest a counter price (e.g. "Can we do ₦30,000?").',
              style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              style: FoamText.bodyLg(color: AppColors.onSurface),
              decoration: InputDecoration(
                hintText: 'Enter reason or counter offer...',
                border: OutlineInputBorder(borderRadius: FoamRadius.allSm),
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
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onError,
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
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(AppIcons.back, color: AppColors.onSurface, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          req?.provider?.businessName ?? req?.serviceTitle ?? 'Quote conversation',
                          style: FoamText.titleLg(color: AppColors.onSurface),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Quote conversation',
                          style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(AppIcons.refresh, color: AppColors.onSurface, size: 22),
                    onPressed: () {
                      if (_requestId != null) {
                        provider.fetchThread(_requestId!);
                      }
                    },
                  ),
                ],
              ),
            ),

            if (provider.isLoading && req == null)
              Expanded(child: Center(child: CircularProgressIndicator(color: AppColors.primary)))
            else ...[
              // Top Status Banner
              if (req != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: _getStatusBgColor(req.status),
                    borderRadius: FoamRadius.all,
                  ),
                  child: Row(
                    children: [
                      Icon(_getStatusIcon(req.status), size: 18, color: _getStatusTextColor(req.status)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _getStatusMessage(req),
                          style: FoamText.labelLg(color: _getStatusTextColor(req.status)),
                        ),
                      ),
                    ],
                  ),
                ),

              // Messages list
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    if (_requestId != null) await provider.fetchThread(_requestId!);
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: [
                      // 1. Initial Customer Request Card
                      if (req != null) _buildRequestSummaryCard(req),

                      const SizedBox(height: 16),

                      // 2. Thread of Negotiation Messages
                      ...messages.map((msg) => _buildMessageBubble(msg, req)),
                    ],
                  ),
                ),
              ),

              // Bottom Action Bar based on request status
              if (req != null) _buildBottomBar(context, provider, req, latestQuote),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRequestSummaryCard(ServiceRequestModel req) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'YOUR REQUEST',
                style: FoamText.labelMd(color: AppColors.onSurfaceVariant)
                    .copyWith(fontWeight: FontWeight.w800, letterSpacing: 0.8),
              ),
              Text(
                DateFormat('EEE, d MMM').format(req.preferredDate),
                style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            req.description,
            style: FoamText.bodyLg(color: AppColors.onSurface),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(AppIcons.location, size: 14, color: AppColors.onSurfaceVariant),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  req.serviceAddress,
                  style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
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

  Widget _avatar(String name, {double size = 30}) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final initials = words.take(2).map((w) => w[0].toUpperCase()).join();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          initials.isEmpty ? 'P' : initials,
          style: FoamText.labelLg(color: AppColors.primary),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(QuoteMessage msg, ServiceRequestModel? req) {
    final providerName = req?.provider?.businessName ?? 'Service provider';

    if (msg.isProviderQuote) {
      // Provider quote bubble with avatar
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _avatar(providerName),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: FoamRadius.allLg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    providerName,
                    style: FoamText.labelLg(color: AppColors.onSurface),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    msg.message,
                    style: FoamText.bodyMd(color: AppColors.onSurface),
                  ),
                  if (msg.breakdown != null && msg.breakdown!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      msg.breakdown!,
                      style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: FoamRadius.all,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total quote',
                          style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
                        ),
                        Text(
                          '₦${msg.amount?.toInt() ?? 0}',
                          style: FoamText.monoMd(color: AppColors.onSurface),
                        ),
                      ],
                    ),
                  ),
                  if (msg.estimatedHours != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Estimated duration: ${msg.estimatedHours} hours',
                      style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    DateFormat('h:mm a').format(msg.createdAt),
                    style: FoamText.labelSm(color: AppColors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    } else if (msg.isCustomerDecline) {
      // Customer decline message
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.errorContainer,
            borderRadius: FoamRadius.allLg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                msg.message,
                style: FoamText.bodyMd(color: AppColors.onErrorContainer),
              ),
              const SizedBox(height: 2),
              Text(
                DateFormat('h:mm a').format(msg.createdAt),
                style: FoamText.labelSm(color: AppColors.onErrorContainer),
              ),
            ],
          ),
        ),
      );
    } else {
      // General chat message
      final isCustomer = msg.senderType == 'CUSTOMER';
      if (isCustomer) {
        return Align(
          alignment: Alignment.centerRight,
          child: Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: FoamRadius.allLg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  msg.message,
                  style: FoamText.bodyMd(color: AppColors.onPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormat('h:mm a').format(msg.createdAt),
                  style: FoamText.labelSm(
                    color: AppColors.onPrimary.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _avatar(providerName),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: FoamRadius.allLg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    msg.message,
                    style: FoamText.bodyMd(color: AppColors.onSurface),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('h:mm a').format(msg.createdAt),
                    style: FoamText.labelSm(color: AppColors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ],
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
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        color: AppColors.surface,
        child: SizedBox(
          width: double.infinity,
          height: 52,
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
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
            ),
            child: Text(
              'Track Service Job',
              style: FoamText.titleMd(color: AppColors.onPrimary),
            ),
          ),
        ),
      );
    }

    if (req.isQuoted && latestQuote != null) {
      // Provider sent quote -> Customer can accept or decline
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        color: AppColors.surface,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: () => _showDeclineDialog(context, provider, req.id),
              child: Text(
                'Decline or counter quote',
                style: FoamText.labelLg(color: AppColors.error),
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              height: 52,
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
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
                ),
                child: Text(
                  'Accept & Pay ₦${latestQuote.amount?.toInt() ?? 0}',
                  style: FoamText.titleMd(color: AppColors.onPrimary),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (req.isAccepted) {
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        color: AppColors.surface,
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: () {
              Navigator.of(context).pushNamed(
                CleaningPaymentScreen.id,
                arguments: req.id,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
            ),
            child: Text(
              'Pay ₦${req.acceptedAmount?.toInt() ?? 0}',
              style: FoamText.titleMd(color: AppColors.onPrimary),
            ),
          ),
        ),
      );
    }

    // Default / Pending quote
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: AppColors.surface,
      child: Text(
        'Waiting for provider to review and submit quote...',
        style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
        textAlign: TextAlign.center,
      ),
    );
  }

  Color _getStatusBgColor(String status) {
    switch (status) {
      case 'QUOTED':
        return AppColors.tertiaryContainer.withValues(alpha: 0.15);
      case 'ACCEPTED':
      case 'PAID':
        return AppColors.primaryTint;
      case 'DECLINED':
        return AppColors.errorContainer;
      default:
        return AppColors.surfaceContainerHigh;
    }
  }

  Color _getStatusTextColor(String status) {
    switch (status) {
      case 'QUOTED':
        return AppColors.tertiary;
      case 'ACCEPTED':
      case 'PAID':
        return AppColors.primary;
      case 'DECLINED':
        return AppColors.onErrorContainer;
      default:
        return AppColors.onSurfaceVariant;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'QUOTED':
        return AppIcons.quote;
      case 'ACCEPTED':
      case 'PAID':
        return AppIcons.accepted;
      case 'DECLINED':
        return AppIcons.declined;
      default:
        return AppIcons.pending;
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
