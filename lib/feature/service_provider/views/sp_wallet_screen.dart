import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/core/Screens/home/notifications/notification_screen.dart';
import 'package:foam_mobile/feature/service_provider/controller/service_provider_provider.dart';
import 'package:foam_mobile/feature/service_provider/models/service_provider_models.dart';
import 'package:foam_mobile/utils/values.dart';

class SPWalletScreen extends StatefulWidget {
  static const String id = '/service_provider/wallet';

  const SPWalletScreen({super.key});

  @override
  State<SPWalletScreen> createState() => _SPWalletScreenState();
}

class _SPWalletScreenState extends State<SPWalletScreen> {
  final _currencyFormat = NumberFormat('#,###.00');
  final _amountFormat = NumberFormat('#,###');
  final _amountController = TextEditingController();
  bool _showAll = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ServiceProviderProvider>(context, listen: false).fetchWallet();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  String _money(double value) {
    final hasFraction = value % 1 != 0;
    return hasFraction ? _currencyFormat.format(value) : _amountFormat.format(value);
  }

  double _thisWeek(ServiceProviderProvider provider) {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return provider.transactions
        .where((tx) => tx.isCredit && tx.createdAt.isAfter(cutoff))
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  void _showWithdrawalModal(BuildContext context) {
    final spProvider = Provider.of<ServiceProviderProvider>(context, listen: false);
    final balance = spProvider.walletBalance;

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
                'Withdraw earnings',
                style: FoamText.titleLg(color: AppColors.onSurface),
              ),
              const SizedBox(height: 4),
              Text(
                'Available: ₦${_currencyFormat.format(balance)}',
                style: FoamText.labelLg(color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: FoamText.bodyLg(color: AppColors.onSurface),
                decoration: InputDecoration(
                  labelText: 'Withdrawal amount (₦)',
                  hintText: 'e.g. 20000',
                  prefixText: '₦ ',
                  filled: true,
                  fillColor: AppColors.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: FoamRadius.allLg,
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Funds will be deposited to your verified bank account.',
                style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () async {
                    final amount = double.tryParse(_amountController.text.trim());
                    if (amount == null || amount <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter a valid amount')),
                      );
                      return;
                    }
                    if (amount > balance) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Insufficient wallet balance')),
                      );
                      return;
                    }

                    Navigator.pop(ctx);
                    final ok = await spProvider.requestWithdrawal(amount);
                    if (ok && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Withdrawal submitted successfully!'),
                          backgroundColor: AppColors.primary,
                        ),
                      );
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.onSurface,
                    foregroundColor: AppColors.surface,
                    shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
                    elevation: 0,
                  ),
                  child: Text(
                    'Confirm Withdrawal',
                    style: FoamText.labelLg(color: AppColors.surface),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ServiceProviderProvider>(context);
    final balance = provider.walletBalance;
    final pendingEscrow = provider.pendingEscrow;
    final transactions = provider.transactions;
    final visible = _showAll ? transactions : transactions.take(3).toList();
    final canPop = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => provider.fetchWallet(),
          color: AppColors.primary,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            children: [
              _header(canPop),
              const SizedBox(height: 20),
              _balanceCard(context, balance),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _statCard('This week', '₦${_money(_thisWeek(provider))}'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statCard('Pending payouts', '₦${_money(pendingEscrow)}'),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Recent transactions',
                      style: FoamText.titleLg(color: AppColors.onSurface),
                    ),
                  ),
                  if (transactions.length > 3)
                    GestureDetector(
                      onTap: () => setState(() => _showAll = !_showAll),
                      child: Text(
                        _showAll ? 'Show less' : 'See all',
                        style: FoamText.labelMd(color: AppColors.primary),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (transactions.isEmpty)
                _emptyTransactions()
              else
                for (final tx in visible) _transactionTile(tx),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(bool canPop) {
    return Row(
      children: [
        if (canPop)
          IconButton(
            onPressed: () => Navigator.pop(context),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            icon: Icon(AppIcons.back, size: 20, color: AppColors.onSurface),
          )
        else
          Icon(AppIcons.walletActive, size: 22, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Wallet',
            style: FoamText.headlineMd(color: AppColors.primary),
          ),
        ),
        Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.pushNamed(context, NotificationScreen.id),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(
                AppIcons.notifications,
                size: 22,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _balanceCard(BuildContext context, double balance) {
    return ClipRRect(
      borderRadius: FoamRadius.allXl,
      child: Container(
        width: double.infinity,
        color: AppColors.primary,
        child: Stack(
          children: [
            Positioned(
              right: -40,
              top: -40,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.onPrimary.withValues(alpha: 0.06),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Available balance',
                    style: FoamText.labelMd(
                      color: AppColors.onPrimary.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '₦${_currencyFormat.format(balance)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FoamText.monoMd(color: AppColors.onPrimary)
                        .copyWith(fontSize: 26, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: FilledButton(
                            onPressed: balance > 0
                                ? () => _showWithdrawalModal(context)
                                : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.surfaceContainerLowest,
                              foregroundColor: AppColors.primary,
                              disabledBackgroundColor:
                                  AppColors.onPrimary.withValues(alpha: 0.4),
                              shape: RoundedRectangleBorder(
                                  borderRadius: FoamRadius.allMd),
                              elevation: 0,
                            ),
                            child: Text(
                              'Withdraw',
                              style: FoamText.labelLg(color: AppColors.primary),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: OutlinedButton(
                            onPressed: () =>
                                setState(() => _showAll = !_showAll),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.onPrimary,
                              side: BorderSide(
                                color: AppColors.onPrimary.withValues(alpha: 0.5),
                              ),
                              shape: RoundedRectangleBorder(
                                  borderRadius: FoamRadius.allMd),
                            ),
                            child: Text(
                              'History',
                              style: FoamText.labelLg(color: AppColors.onPrimary),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: FoamRadius.allLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: FoamText.bodyMd(color: AppColors.onSurfaceVariant)),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FoamText.monoMd(color: AppColors.onSurface)
                .copyWith(fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _transactionTile(ProviderTransactionItem tx) {
    final isCredit = tx.isCredit;
    final label = tx.description.isNotEmpty ? tx.description : tx.type;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isCredit ? AppColors.primaryTint : AppColors.surfaceContainerLow,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCredit ? AppIcons.moneyIn : AppIcons.moneyOut,
              color: isCredit ? AppColors.primary : AppColors.onSurfaceVariant,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FoamText.labelLg(color: AppColors.onSurface),
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormat('MMM d, h:mm a').format(tx.createdAt),
                  style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${isCredit ? '+' : '-'}₦${_money(tx.amount)}',
            style: FoamText.monoMd(
              color: isCredit ? AppColors.primary : AppColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyTransactions() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        children: [
          Icon(AppIcons.orders, size: 40, color: AppColors.onSurfaceVariant),
          const SizedBox(height: 10),
          Text(
            'No transactions yet',
            style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
