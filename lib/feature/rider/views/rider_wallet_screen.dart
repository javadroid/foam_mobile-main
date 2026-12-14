import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/feature/rider/controller/rider_provider.dart';
import 'package:foam_mobile/feature/rider/models/rider_models.dart';
import 'package:foam_mobile/utils/values.dart';

class RiderWalletScreen extends StatefulWidget {
  static const String id = '/rider/wallet';

  /// When true the screen is rendered inside the rider shell (bottom nav),
  /// so it hides its own back button.
  final bool embedded;

  const RiderWalletScreen({super.key, this.embedded = false});

  @override
  State<RiderWalletScreen> createState() => _RiderWalletScreenState();
}

class _RiderWalletScreenState extends State<RiderWalletScreen> {
  final currencyFormatter = NumberFormat('#,###');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<RiderProvider>(context, listen: false).fetchWallet();
    });
  }

  void _openWithdrawalBottomSheet(RiderProvider provider) {
    final amountController = TextEditingController();
    final accountNumberController = TextEditingController();
    final accountNameController = TextEditingController();
    String selectedBank = 'Access Bank';
    final banks = [
      'Access Bank',
      'GTBank (Guaranty Trust)',
      'Zenith Bank',
      'United Bank for Africa (UBA)',
      'First Bank of Nigeria',
      'Kuda Microfinance Bank',
      'OPay Digital Services',
      'Moniepoint Microfinance',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Withdraw Earnings',
                    style: FoamText.titleLg(),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Available Balance: ₦${currencyFormatter.format(provider.walletBalance)}',
                style: FoamText.labelLg(color: AppColors.primary),
              ),
              const SizedBox(height: 16),

              // Amount Input
              Text('Withdrawal Amount (₦)', style: FoamText.labelLg()),
              const SizedBox(height: 6),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: '5000',
                  prefixText: '₦ ',
                  suffixIcon: TextButton(
                    onPressed: () {
                      setModalState(() {
                        amountController.text = provider.walletBalance.toInt().toString();
                      });
                    },
                    child: Text('MAX', style: FoamText.labelLg(color: AppColors.primary)),
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 14),

              // Bank Name Dropdown
              Text('Select Destination Bank', style: FoamText.labelLg()),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: selectedBank,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                items: banks.map((b) => DropdownMenuItem(value: b, child: Text(b, style: FoamText.bodyLg()))).toList(),
                onChanged: (val) {
                  if (val != null) setModalState(() => selectedBank = val);
                },
              ),
              const SizedBox(height: 14),

              // Account Number
              Text('Account Number (10 Digits)', style: FoamText.labelLg()),
              const SizedBox(height: 6),
              TextField(
                controller: accountNumberController,
                keyboardType: TextInputType.number,
                maxLength: 10,
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '0123456789',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 14),

              // Account Name
              Text('Account Name', style: FoamText.labelLg()),
              const SizedBox(height: 6),
              TextField(
                controller: accountNameController,
                decoration: InputDecoration(
                  hintText: 'e.g. Emeka Okafor',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 24),

              // Submit Payout Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () async {
                    final amount = double.tryParse(amountController.text) ?? 0.0;
                    final accountNum = accountNumberController.text.trim();
                    final accountName = accountNameController.text.trim();

                    if (amount <= 0 || amount > provider.walletBalance) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter a valid amount within balance')),
                      );
                      return;
                    }
                    if (accountNum.length < 10) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter a valid 10-digit account number')),
                      );
                      return;
                    }
                    if (accountName.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter account name')),
                      );
                      return;
                    }

                    Navigator.pop(ctx);
                    final messenger = ScaffoldMessenger.of(context);
                    final ok = await provider.requestWithdrawal(
                      amount: amount,
                      bankName: selectedBank,
                      accountNumber: accountNum,
                      accountName: accountName,
                    );

                    if (!mounted) return;
                    if (ok) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: const Text('Withdrawal request submitted successfully!'),
                          backgroundColor: AppColors.primary,
                        ),
                      );
                    } else {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(provider.errorMessage ?? 'Withdrawal failed'),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    }
                  },
                  child: Text(
                    'Confirm Payout Request',
                    style: FoamText.titleMd(color: AppColors.onPrimary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<RiderProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(
          'Rider Wallet & Payouts',
          style: FoamText.titleLg(),
        ),
        backgroundColor: AppColors.surfaceContainerLowest,
        elevation: 0.5,
        leading: widget.embedded
            ? null
            : IconButton(
                icon: Icon(Icons.arrow_back, color: AppColors.onSurface),
                onPressed: () => Navigator.pop(context),
              ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async => provider.fetchWallet(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Wallet Balance Hero Card
                _buildWalletHeroCard(provider),
                const SizedBox(height: 24),

                // 2. Transaction History Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Transaction History',
                      style: FoamText.titleLg(),
                    ),
                    Text(
                      '${provider.transactions.length} Records',
                      style: FoamText.bodyMd(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (provider.isLoading && provider.transactions.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: CircularProgressIndicator(color: AppColors.primary),
                    ),
                  )
                else if (provider.transactions.isEmpty)
                  _buildEmptyTransactions()
                else
                  ...provider.transactions.map((tx) => _buildTransactionCard(tx)),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWalletHeroCard(RiderProvider provider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: AppColors.primaryGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Available Rider Balance',
                style: FoamText.bodyMd(color: AppColors.onPrimary),
              ),
              Icon(Icons.shield_outlined, color: AppColors.onPrimary, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '₦${currencyFormatter.format(provider.walletBalance)}',
            style: FoamText.headlineMd(color: AppColors.onPrimary),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.surfaceContainerLowest,
                foregroundColor: AppColors.primary,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => _openWithdrawalBottomSheet(provider),
              icon: const Icon(Icons.arrow_upward_rounded, size: 18),
              label: Text(
                'Withdraw to Bank Account',
                style: FoamText.titleMd(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard(RiderTransactionItem tx) {
    final isCredit = tx.type.toUpperCase() == 'CREDIT';
    final formattedDate = DateFormat('MMM dd, yyyy · hh:mm a').format(tx.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isCredit ? AppColors.primaryTint : AppColors.errorContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCredit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
              color: isCredit ? AppColors.primary : AppColors.error,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.description,
                  style: FoamText.labelLg(),
                ),
                const SizedBox(height: 2),
                Text(
                  formattedDate,
                  style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isCredit ? '+' : '-'} ₦${currencyFormatter.format(tx.amount)}',
                style: FoamText.titleMd(
                  color: isCredit ? AppColors.primary : AppColors.error,
                ),
              ),
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: tx.status == 'COMPLETED'
                      ? AppColors.primaryTint
                      : AppColors.tertiaryContainer,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  tx.status,
                  style: FoamText.labelSm(
                    color: tx.status == 'COMPLETED'
                        ? AppColors.primary
                        : AppColors.onTertiaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyTransactions() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(Icons.receipt_long_outlined, size: 48, color: AppColors.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            'No Transactions Found',
            style: FoamText.titleLg(),
          ),
          const SizedBox(height: 6),
          Text(
            'Credits from completed rides and withdrawal payout debits will appear here.',
            textAlign: TextAlign.center,
            style: FoamText.bodyMd(),
          ),
        ],
      ),
    );
  }
}
