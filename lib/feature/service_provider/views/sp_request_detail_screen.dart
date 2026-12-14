﻿﻿import 'package:flutter/material.dart';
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
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(FoamRadius.sheet)),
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
                      color: AppColors.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Submit Quote to Customer',
                  style: FoamText.titleLg(color: AppColors.onSurface),
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter your proposed price and turnaround time for this job.',
                  style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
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
                    fillColor: AppColors.surfaceContainerLow,
                    border: OutlineInputBorder(
                      borderRadius: FoamRadius.allLg,
                      borderSide: BorderSide.none,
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
                    fillColor: AppColors.surfaceContainerLow,
                    border: OutlineInputBorder(
                      borderRadius: FoamRadius.allLg,
                      borderSide: BorderSide.none,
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
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Message to Client (Optional)',
                    hintText: 'e.g. We will arrive with industrial scrubbers and vacuum...',
                    filled: true,
                    fillColor: AppColors.surfaceContainerLow,
                    border: OutlineInputBorder(
                      borderRadius: FoamRadius.allLg,
                      borderSide: BorderSide.none,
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
                          SnackBar(
                            content: Text('Quote submitted to customer successfully!'),
                            backgroundColor: AppColors.primary,
                          ),
                        );
                        Navigator.pop(context);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: FoamRadius.all),
                      elevation: 0,
                    ),
                    child: Text(
                      'Send Binding Quote',
                      style: FoamText.labelLg(color: AppColors.onPrimary),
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
          'Request Details',
          style: FoamText.titleLg(color: AppColors.onSurface),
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
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: FoamRadius.allXl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint,
                            borderRadius: FoamRadius.allSm,
                          ),
                          child: Icon(AppIcons.cleaningService, color: AppColors.primary, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                req.serviceName,
                                style: FoamText.titleLg(color: AppColors.onSurface),
                              ),
                              Text(
                                'Status: ${req.status}',
                                style: FoamText.bodyMd(color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Divider(height: 24, color: AppColors.outlineVariant),
                    _infoRow(AppIcons.person, 'Client', req.customerName),
                    const SizedBox(height: 8),
                    _infoRow(AppIcons.location, 'Location', req.customerAddress),
                    const SizedBox(height: 8),
                    _infoRow(
                      AppIcons.calendar,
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
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: FoamRadius.allXl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Client Requirements',
                      style: FoamText.titleMd(color: AppColors.onSurface),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      req.description.isNotEmpty ? req.description : 'No additional description provided.',
                      style: FoamText.bodyLg(color: AppColors.onSurfaceVariant).copyWith(height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Quote History Thread
              Text(
                'Quote History & Negotiation',
                style: FoamText.titleMd(color: AppColors.onSurface),
              ),
              const SizedBox(height: 10),

              if (quotes.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: FoamRadius.allXl,
                  ),
                  child: Center(
                    child: Text(
                      'No quotes sent yet. Submit your first quote below.',
                      style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                    ),
                  ),
                )
              else
                ...quotes.map((q) => _buildQuoteCard(q)),

              const SizedBox(height: 24),

              // Action button to send / revise quote if not completed/accepted
              if (req.isPendingQuote || req.isQuoted)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () => _showQuoteModal(context),
                    icon: Icon(AppIcons.send, color: AppColors.onPrimary, size: 18),
                    label: Text(
                      quotes.isEmpty ? 'Send Quote' : 'Submit Revised Quote',
                      style: FoamText.labelLg(color: AppColors.onPrimary),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: FoamRadius.all),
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
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: FoamText.labelLg(color: AppColors.onSurfaceVariant),
        ),
        Expanded(
          child: Text(
            value,
            style: FoamText.bodyMd(color: AppColors.onSurface),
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
        statusColor = AppColors.primary;
        statusLabel = 'Accepted by Customer';
        break;
      case 'DECLINED':
        statusColor = AppColors.error;
        statusLabel = 'Declined / Counter Requested';
        break;
      case 'SUPERSEDED':
        statusColor = AppColors.onSurfaceVariant;
        statusLabel = 'Superseded';
        break;
      default:
        statusColor = AppColors.primary;
        statusLabel = 'Pending Review';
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                q.amount != null ? '₦${_currencyFormat.format(q.amount)}' : 'Counter / Note',
                style: FoamText.titleLg(color: AppColors.onSurface),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: FoamRadius.allXl,
                ),
                child: Text(
                  statusLabel,
                  style: FoamText.labelLg(color: statusColor),
                ),
              ),
            ],
          ),
          if (q.estimatedHours != null) ...[
            const SizedBox(height: 4),
            Text(
              'Est. Duration: ${q.estimatedHours} hours',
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
              'Message: "${q.message}"',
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

