import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/feature/disputes/controller/dispute_provider.dart';
import 'package:foam_mobile/feature/disputes/models/dispute_models.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/safe_network_image.dart';

/// Read-only view of a single dispute with its status timeline, admin
/// resolution and the evidence the user attached.
class DisputeDetailScreen extends StatefulWidget {
  static const String id = '/disputes/detail';

  final DisputeModel dispute;

  const DisputeDetailScreen({super.key, required this.dispute});

  @override
  State<DisputeDetailScreen> createState() => _DisputeDetailScreenState();
}

class _DisputeDetailScreenState extends State<DisputeDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<DisputeProvider>(context, listen: false)
          .fetchDispute(widget.dispute.id);
    });
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'OPEN':
        return AppColors.tertiary;
      case 'UNDER_REVIEW':
        return AppColors.secondary;
      case 'RESOLVED':
        return AppColors.primary;
      case 'REJECTED':
        return AppColors.error;
      default:
        return AppColors.onSurfaceVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DisputeProvider>(context);
    final fresh = provider.selected?.id == widget.dispute.id
        ? provider.selected!
        : widget.dispute;
    final color = _statusColor(fresh.status);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0.5,
        leading: IconButton(
          icon: Icon(AppIcons.back, color: AppColors.onSurface, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          fresh.disputeNumber.isNotEmpty ? fresh.disputeNumber : 'Dispute',
          style: FoamText.titleLg(color: AppColors.onSurface),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => provider.fetchDispute(fresh.id),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              // Status header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.08),
                  borderRadius: FoamRadius.all,
                  border: Border.all(color: color.withOpacity(0.25)),
                ),
                child: Row(
                  children: [
                    Icon(AppIcons.info, color: color),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(fresh.statusLabel,
                              style: FoamText.titleMd(color: color)),
                          const SizedBox(height: 2),
                          Text(
                            fresh.isOpen
                                ? 'Our admin team is reviewing this dispute.'
                                : 'This dispute has been closed.',
                            style: FoamText.bodyMd(
                                color: AppColors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              Text(fresh.subject,
                  style: FoamText.headlineMd(color: AppColors.onSurface)),
              const SizedBox(height: 4),
              Text(
                '${fresh.categoryLabel} · raised ${DateFormat('MMM d, yyyy • hh:mm a').format(fresh.createdAt)}',
                style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 18),

              _sectionCard('Details', [
                Text(fresh.details,
                    style: FoamText.bodyLg(color: AppColors.onSurface)),
              ]),

              if (fresh.againstUserName != null) ...[
                const SizedBox(height: 12),
                _sectionCard('Against', [
                  _infoRow(AppIcons.person, fresh.againstUserName!),
                ]),
              ],

              if (fresh.orderId != null ||
                  fresh.serviceRequestId != null ||
                  fresh.serviceJobId != null) ...[
                const SizedBox(height: 12),
                _sectionCard('Linked to', [
                  if (fresh.orderId != null)
                    _infoRow(AppIcons.orders, 'Order ${_shortId(fresh.orderId!)}'),
                  if (fresh.serviceRequestId != null)
                    _infoRow(AppIcons.requests,
                        'Request ${_shortId(fresh.serviceRequestId!)}'),
                  if (fresh.serviceJobId != null)
                    _infoRow(AppIcons.jobs, 'Job ${_shortId(fresh.serviceJobId!)}'),
                ]),
              ],

              if (fresh.amount != null || fresh.paymentRef != null) ...[
                const SizedBox(height: 12),
                _sectionCard('Payment', [
                  if (fresh.amount != null)
                    _infoRow(AppIcons.wallet,
                        '₦${NumberFormat('#,###.00').format(fresh.amount)}'),
                  if (fresh.paymentRef != null)
                    _infoRow(AppIcons.orders, fresh.paymentRef!),
                ]),
              ],

              if (fresh.evidenceUrls.isNotEmpty) ...[
                const SizedBox(height: 12),
                _sectionCard('Evidence', [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: fresh.evidenceUrls
                        .map((url) => SafeNetworkImage(
                              imageUrl: url,
                              width: 88,
                              height: 88,
                              borderRadius: FoamRadius.allSm,
                            ))
                        .toList(),
                  ),
                ]),
              ],

              if (fresh.resolution != null &&
                  fresh.resolution!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                _sectionCard('Resolution', [
                  Text(fresh.resolution!,
                      style: FoamText.bodyLg(color: AppColors.onSurface)),
                  if (fresh.resolvedAt != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Resolved ${DateFormat('MMM d, yyyy • hh:mm a').format(fresh.resolvedAt!)}'
                      '${fresh.resolvedByName != null ? ' by ${fresh.resolvedByName}' : ''}',
                      style:
                          FoamText.labelMd(color: AppColors.onSurfaceVariant),
                    ),
                  ],
                ]),
              ],

              if (fresh.adminNotes != null &&
                  fresh.adminNotes!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                _sectionCard('Admin notes', [
                  Text(fresh.adminNotes!,
                      style: FoamText.bodyMd(
                          color: AppColors.onSurfaceVariant)),
                ]),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionCard(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.all,
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: FoamText.labelMd(color: AppColors.onSurfaceVariant)),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Text(label,
                style: FoamText.bodyMd(color: AppColors.onSurface)),
          ),
        ],
      ),
    );
  }

  String _shortId(String id) =>
      id.length > 8 ? id.substring(0, 8).toUpperCase() : id.toUpperCase();
}
