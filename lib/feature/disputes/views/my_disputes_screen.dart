import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/core/services/socket_service.dart';
import 'package:foam_mobile/feature/disputes/controller/dispute_provider.dart';
import 'package:foam_mobile/feature/disputes/models/dispute_models.dart';
import 'package:foam_mobile/feature/disputes/views/01_create_dispute_screen.dart';
import 'package:foam_mobile/feature/disputes/views/dispute_detail_screen.dart';
import 'package:foam_mobile/utils/values.dart';

/// Universal list of disputes the signed-in user raised or is a party to,
/// shared by customers, vendors, riders and service providers.
class MyDisputesScreen extends StatefulWidget {
  static const String id = '/disputes';

  const MyDisputesScreen({super.key});

  @override
  State<MyDisputesScreen> createState() => _MyDisputesScreenState();
}

class _MyDisputesScreenState extends State<MyDisputesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<DisputeProvider>(context, listen: false).fetchMyDisputes();
      SocketService.onDisputeUpdated((data) {
        if (!mounted) return;
        Provider.of<DisputeProvider>(context, listen: false)
            .upsertFromSocket(data);
      });
    });
  }

  @override
  void dispose() {
    SocketService.offDisputeUpdated();
    super.dispose();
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
    final disputes = provider.disputes;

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
          'My Disputes',
          style: FoamText.titleLg(color: AppColors.onSurface),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        onPressed: () =>
            Navigator.pushNamed(context, CreateDisputeScreen.id),
        icon: Icon(AppIcons.info, size: 18, color: AppColors.onPrimary),
        label: Text('Raise a dispute',
            style: FoamText.labelLg(color: AppColors.onPrimary)),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => provider.fetchMyDisputes(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            children: [
              if (provider.isLoading && disputes.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 80),
                  child: Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primary, strokeWidth: 2),
                  ),
                )
              else if (disputes.isEmpty)
                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: FoamRadius.all,
                    border: Border.all(color: AppColors.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      Icon(AppIcons.info,
                          size: 40, color: AppColors.onSurfaceVariant),
                      const SizedBox(height: 10),
                      Text(
                        'No disputes yet',
                        style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Disputes you raise on an order, job or payment will appear here.',
                        textAlign: TextAlign.center,
                        style:
                            FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                      ),
                    ],
                  ),
                )
              else
                ...disputes.map(_buildDisputeCard),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDisputeCard(DisputeModel dispute) {
    final color = _statusColor(dispute.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.all,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: FoamRadius.all,
          onTap: () => Navigator.pushNamed(
            context,
            DisputeDetailScreen.id,
            arguments: dispute,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dispute.subject,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: FoamText.titleLg(color: AppColors.onSurface),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${dispute.disputeNumber.isNotEmpty ? dispute.disputeNumber : 'Dispute'} · ${DateFormat('MMM d, yyyy').format(dispute.createdAt)}',
                            style: FoamText.bodyMd(
                                color: AppColors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    Icon(AppIcons.forward,
                        size: 14, color: AppColors.onSurfaceVariant),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        dispute.statusLabel,
                        style: FoamText.labelMd(color: color),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        dispute.categoryLabel,
                        style: FoamText.labelMd(
                            color: AppColors.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
