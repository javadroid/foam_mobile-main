import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/service_provider/controller/service_provider_provider.dart';
import 'package:foam_mobile/utils/values.dart';

class SPRequestDetailScreen extends StatefulWidget {
  static const String id = '/service_provider/request_detail';

  final ServiceRequestModel request;

  const SPRequestDetailScreen({super.key, required this.request});

  @override
  State<SPRequestDetailScreen> createState() => _SPRequestDetailScreenState();
}

class _SPRequestDetailScreenState extends State<SPRequestDetailScreen> {
  final _amountController = TextEditingController();
  final _breakdownController = TextEditingController();
  final _messageController = TextEditingController();
  final _notesFocus = FocusNode();
  final _currencyFormat = NumberFormat('#,###');

  int _selectedHours = 3;
  bool _isSubmitting = false;

  static const _hourOptions = [2, 3, 4];

  @override
  void initState() {
    super.initState();
    final latest = widget.request.latestQuote;
    if (latest != null) {
      if (latest.amount != null) {
        _amountController.text = latest.amount!.toStringAsFixed(0);
      }
      if (latest.breakdown != null) {
        _breakdownController.text = latest.breakdown!;
      }
      _messageController.text = latest.message;
      if (latest.estimatedHours != null) {
        _selectedHours = latest.estimatedHours!.round();
      }
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _breakdownController.dispose();
    _messageController.dispose();
    _notesFocus.dispose();
    super.dispose();
  }

  Future<void> _submitQuote() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please enter a valid quote amount.',
            style: FoamText.bodyMd(color: AppColors.onPrimary),
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final provider = Provider.of<ServiceProviderProvider>(context, listen: false);
    final ok = await provider.sendQuote(
      requestId: widget.request.id,
      amount: amount,
      estimatedHours: _selectedHours.toDouble(),
      breakdown: _breakdownController.text.trim().isNotEmpty
          ? _breakdownController.text.trim()
          : null,
      message: _messageController.text.trim().isNotEmpty
          ? _messageController.text.trim()
          : null,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Quote submitted to customer successfully!',
            style: FoamText.bodyMd(color: AppColors.onPrimary),
          ),
          backgroundColor: AppColors.primary,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Could not submit the quote. Try again.',
            style: FoamText.bodyMd(color: AppColors.onPrimary),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.request;
    final quotes = req.quotes;
    final canQuote = req.isPendingQuote || req.isQuoted;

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
                    'Request Details',
                    style: FoamText.titleLg(color: AppColors.onSurface),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(24, 12, 24, canQuote ? 24 : 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (req.isAccepted) _acceptedBanner(),
                    _customerCard(req),
                    const SizedBox(height: 16),
                    _jobDetailsCard(req),
                    if (quotes.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text(
                        'Quote history',
                        style: FoamText.titleMd(color: AppColors.onSurface),
                      ),
                      const SizedBox(height: 10),
                      ...quotes.map((q) => _buildQuoteCard(q)),
                    ],
                    if (canQuote) ...[
                      const SizedBox(height: 8),
                      _quoteForm(req, quotes.isNotEmpty),
                    ],
                  ],
                ),
              ),
            ),
            if (canQuote) _stickySubmit(quotes.isNotEmpty),
          ],
        ),
      ),
    );
  }

  Widget _acceptedBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: FoamRadius.allXl,
      ),
      child: Row(
        children: [
          Icon(AppIcons.accepted, size: 20, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Customer accepted your quote',
              style: FoamText.labelLg(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _customerCard(ServiceRequestModel req) {
    final name = req.customerName;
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
          Text(
            'Customer',
            style: FoamText.titleMd(color: AppColors.onSurface),
          ),
          const SizedBox(height: 12),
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
                    if (req.customerPhone != null &&
                        req.customerPhone!.isNotEmpty)
                      Text(
                        req.customerPhone!,
                        style: FoamText.bodyMd(
                            color: AppColors.onSurfaceVariant),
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
                  req.customerAddress,
                  style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _jobDetailsCard(ServiceRequestModel req) {
    final time = req.scheduledTimeSlot;
    final dateLabel =
        '${DateFormat('EEE, d MMM').format(req.scheduledDate)}${time != null && time.isNotEmpty ? ' · $time' : ''}';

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
          Text(
            'Job details',
            style: FoamText.titleMd(color: AppColors.onSurface),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: FoamRadius.allSm,
                ),
                child: Icon(AppIcons.cleaningService,
                    color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  req.serviceName,
                  style: FoamText.titleMd(color: AppColors.onSurface),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(AppIcons.calendar,
                  size: 14, color: AppColors.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(
                dateLabel,
                style: FoamText.labelLg(color: AppColors.onSurface),
              ),
            ],
          ),
          if (req.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              req.description,
              style: FoamText.bodyLg(color: AppColors.onSurfaceVariant)
                  .copyWith(height: 1.5),
            ),
          ],
        ],
      ),
    );
  }

  Widget _quoteForm(ServiceRequestModel req, bool isRevision) {
    final latest = req.latestQuote;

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  isRevision ? 'Your revised quote' : 'Your quote',
                  style: FoamText.titleMd(color: AppColors.onSurface),
                ),
              ),
              if (latest?.createdAt != null)
                Text(
                  'Submitted ${_relativeTime(latest!.createdAt)}',
                  style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            style: FoamText.monoMd(color: AppColors.onSurface),
            decoration: InputDecoration(
              labelText: 'Your quote (₦)',
              hintText: 'e.g. 25000',
              prefixText: '₦ ',
              filled: true,
              fillColor: AppColors.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: FoamRadius.allLg,
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Estimated duration',
            style: FoamText.labelLg(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final h in _hourOptions)
                _durationChip(h, _selectedHours == h),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _breakdownController,
            decoration: InputDecoration(
              labelText: 'Scope / breakdown',
              hintText: 'e.g. Living room, 2 bedrooms, kitchen, 2 baths',
              filled: true,
              fillColor: AppColors.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: FoamRadius.allLg,
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _messageController,
            focusNode: _notesFocus,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Notes for the customer',
              hintText: 'Anything the customer should know before accepting...',
              filled: true,
              fillColor: AppColors.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: FoamRadius.allLg,
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _durationChip(int hours, bool selected) {
    return Material(
      color: selected ? AppColors.primaryTint : AppColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(100),
      child: InkWell(
        borderRadius: BorderRadius.circular(100),
        onTap: () => setState(() => _selectedHours = hours),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            border: selected
                ? Border.all(color: AppColors.primary, width: 1.5)
                : null,
          ),
          child: Text(
            '$hours hrs',
            style: FoamText.labelLg(
              color: selected ? AppColors.primary : AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _stickySubmit(bool isRevision) {
    return Container(
      width: double.infinity,
      color: AppColors.surface,
      padding: EdgeInsets.fromLTRB(
          24, 12, 24, MediaQuery.paddingOf(context).bottom + 16),
      child: SizedBox(
        height: 54,
        width: double.infinity,
        child: FilledButton(
          onPressed: _isSubmitting ? null : _submitQuote,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.onSurface,
            foregroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(FoamRadius.md),
            ),
          ),
          child: _isSubmitting
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.surface,
                  ),
                )
              : Text(
                  isRevision ? 'Submit Revised Quote' : 'Send Quote',
                  style: FoamText.labelLg(color: AppColors.surface),
                ),
        ),
      ),
    );
  }

  String _relativeTime(DateTime when) {
    final diff = DateTime.now().difference(when);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) {
      return '${diff.inHours} ${diff.inHours == 1 ? 'hour' : 'hours'} ago';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays} ${diff.inDays == 1 ? 'day' : 'days'} ago';
    }
    return DateFormat('d MMM').format(when);
  }

  Widget _buildQuoteCard(QuoteMessage q) {
    Color statusColor;
    String statusLabel;
    switch (q.status) {
      case 'ACCEPTED':
        statusColor = AppColors.primary;
        statusLabel = 'Accepted by customer';
        break;
      case 'DECLINED':
        statusColor = AppColors.error;
        statusLabel = 'Declined / counter requested';
        break;
      default:
        statusColor = AppColors.onSurfaceVariant;
        statusLabel = 'Pending review';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  q.amount != null
                      ? '₦${_currencyFormat.format(q.amount)}'
                      : 'Counter / Note',
                  style: FoamText.monoMd(color: AppColors.onSurface)
                      .copyWith(fontSize: 16),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  statusLabel,
                  style: FoamText.labelMd(color: statusColor),
                ),
              ),
            ],
          ),
          if (q.estimatedHours != null) ...[
            const SizedBox(height: 4),
            Text(
              'Est. duration: ${q.estimatedHours} hrs',
              style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
            ),
          ],
          if (q.breakdown != null && q.breakdown!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Scope: ${q.breakdown}',
              style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
            ),
          ],
          if (q.message.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '"${q.message}"',
              style: FoamText.bodyMd(color: AppColors.onSurfaceVariant)
                  .copyWith(fontStyle: FontStyle.italic),
            ),
          ],
          if (q.declineReason != null && q.declineReason!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.12),
                borderRadius: FoamRadius.allSm,
              ),
              child: Row(
                children: [
                  Icon(AppIcons.info, color: AppColors.error, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Customer reason: ${q.declineReason}',
                      style: FoamText.bodyMd(color: AppColors.error)
                          .copyWith(fontWeight: FontWeight.w600),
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
