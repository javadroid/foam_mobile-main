import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/feature/service_provider/controller/service_provider_provider.dart';
import 'package:foam_mobile/utils/values.dart';

class SPWalletScreen extends StatefulWidget {
  static const String id = '/service_provider/wallet';

  const SPWalletScreen({super.key});

  @override
  State<SPWalletScreen> createState() => _SPWalletScreenState();
}

class _SPWalletScreenState extends State<SPWalletScreen> {
  final _currencyFormat = NumberFormat('#,###.00');
  final _amountController = TextEditingController();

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
                'Withdraw Earnings',
                style: FoamText.titleLg(color: AppColors.onSurface),
              ),
              const SizedBox(height: 4),
              Text(
                'Available: ₦${_currencyFormat.format(balance)}',
                style: FoamText.labelLg(color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Withdrawal Amount (₦)',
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
                child: ElevatedButton(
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
                    elevation: 0,
                  ),
                  child: Text(
                    'Confirm Withdrawal',
                    style: FoamText.titleLg(color: AppColors.onPrimary),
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

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Provider Wallet',
          style: FoamText.headlineMd(color: AppColors.primary),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => provider.fetchWallet(),
          color: AppColors.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Balance Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: AppColors.primaryGradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: FoamRadius.allLg,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Available Balance',
                        style: FoamText.labelLg(
                          color: AppColors.onPrimary.withValues(alpha: 0.9),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '₦${_currencyFormat.format(balance)}',
                        style: FoamText.displayLgMobile(
                            color: AppColors.onPrimary),
                      ),
                      if (pendingEscrow > 0) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(AppIcons.escrow,
                                size: 14,
                                color: AppColors.onPrimary.withValues(alpha: 0.9)),
                            const SizedBox(width: 6),
                            Text(
                              '₦${_currencyFormat.format(pendingEscrow)} pending escrow',
                              style: FoamText.bodyMd(
                                color: AppColors.onPrimary.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 42,
                        child: ElevatedButton(
                          onPressed: balance > 0 ? () => _showWithdrawalModal(context) : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.surfaceContainerLowest,
                            foregroundColor: AppColors.primary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
                          ),
                          child: Text(
                            'Withdraw to Bank',
                            style: FoamText.labelLg(color: AppColors.primary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Transactions Header
                Text(
                  'Transaction History',
                  style: FoamText.titleLg(color: AppColors.onSurface),
                ),
                const SizedBox(height: 12),

                if (transactions.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: FoamRadius.allXl,
                    ),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(AppIcons.orders,
                              size: 40, color: AppColors.onSurfaceVariant),
                          const SizedBox(height: 10),
                          Text(
                            'No transactions yet',
                            style: FoamText.bodyLg(
                                color: AppColors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...transactions.map((tx) {
                    final isEarning = tx.isCredit;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: FoamRadius.allXl,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isEarning
                                  ? AppColors.primary.withValues(alpha: 0.12)
                                  : AppColors.error.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isEarning ? AppIcons.moneyIn : AppIcons.moneyOut,
                              color: isEarning ? AppColors.primary : AppColors.error,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tx.description.isNotEmpty ? tx.description : tx.type,
                                  style: FoamText.labelLg(
                                      color: AppColors.onSurface),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  DateFormat('MMM d, yyyy • hh:mm a').format(tx.createdAt),
                                  style: FoamText.bodyMd(
                                      color: AppColors.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${isEarning ? '+' : '-'}₦${_currencyFormat.format(tx.amount)}',
                            style: FoamText.titleMd(
                              color: isEarning
                                  ? AppColors.primary
                                  : AppColors.error,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
