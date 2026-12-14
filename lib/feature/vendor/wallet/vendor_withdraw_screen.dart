import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/profile/vendor_bank_settings_screen.dart';
import 'package:foam_mobile/feature/vendor/wallet/vendor_withdrawal_sent_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class VendorWithdrawScreen extends StatefulWidget {
  const VendorWithdrawScreen({super.key});

  @override
  State<VendorWithdrawScreen> createState() => _VendorWithdrawScreenState();
}

class _VendorWithdrawScreenState extends State<VendorWithdrawScreen> {
  final TextEditingController _amountController = TextEditingController();
  final NumberFormat _currencyFormatter = NumberFormat('#,###');
  bool _isSubmitting = false;

  final List<int> _quickAmounts = [5000, 10000, 20000, 50000];

  @override
  void initState() {
    super.initState();
    _amountController.addListener(() {
      setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = Provider.of<VendorProvider>(context, listen: false);
      provider.fetchVendorWallet();
      if (provider.kycStatus.bankName.isEmpty) {
        provider.fetchVendorProfile();
      }
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  double get _enteredAmount {
    final cleaned = _amountController.text.replaceAll(',', '').trim();
    return double.tryParse(cleaned) ?? 0.0;
  }

  Future<void> _handleWithdraw() async {
    final provider = Provider.of<VendorProvider>(context, listen: false);
    final kyc = provider.kycStatus;
    final amount = _enteredAmount;

    if (kyc.bankName.isEmpty || kyc.accountNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please add your payout bank account before withdrawing.',
            style: FoamText.bodyMd(color: AppColors.onError),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Add Bank',
            textColor: AppColors.onError,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const VendorBankSettingsScreen(),
                ),
              );
            },
          ),
        ),
      );
      return;
    }

    if (amount < 5000) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Minimum withdrawal is ₦5,000',
            style: FoamText.bodyMd(color: AppColors.onError),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (amount > provider.availableBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Amount exceeds available balance',
            style: FoamText.bodyMd(color: AppColors.onError),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    // The backend issues the withdrawal reference and moves funds; never fabricate one locally.
    String? ref;
    String? errorMessage;

    try {
      final token = HiveClass.getToken();
      if (token.isEmpty) {
        errorMessage = 'You are not signed in. Please log in again.';
      } else {
        final response = await http
            .post(
              Uri.parse('${Constants.url}/api/vendor/wallet/withdraw'),
              headers: {
                'Authorization': 'Bearer $token',
                'Content-Type': 'application/json',
                'Accept': 'application/json',
              },
              body: jsonEncode({'amount': amount}),
            )
            .timeout(const Duration(seconds: 20));

        final body = response.body.isNotEmpty
            ? jsonDecode(response.body) as Map<String, dynamic>
            : <String, dynamic>{};

        if (response.statusCode == 200) {
          ref = body['reference'] as String?;
          final newBalance = (body['newBalance'] as num?)?.toDouble();
          await provider.refreshWallet();
          if (newBalance != null) provider.applyServerBalance(newBalance);
        } else {
          errorMessage = (body['error'] as String?) ??
              'Withdrawal failed (${response.statusCode})';
        }
      }
    } catch (e) {
      debugPrint('Backend withdraw call error: $e');
      errorMessage = 'Could not reach the server. Please try again.';
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (ref != null) {
      final bankName = kyc.bankName.isNotEmpty ? kyc.bankName : 'Bank';
      final acc = kyc.accountNumber;
      final last4 = acc.length >= 4 ? acc.substring(acc.length - 4) : acc;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => VendorWithdrawalSentScreen(
            amount: amount,
            reference: ref!,
            newBalance: provider.availableBalance,
            bankName: bankName,
            last4: last4,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            errorMessage ?? 'Withdrawal could not be processed',
            style: FoamText.bodyMd(color: AppColors.onError),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openBankSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const VendorBankSettingsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<VendorProvider>(context);
    final available = provider.availableBalance;
    final kyc = provider.kycStatus;
    final hasBank = kyc.bankName.isNotEmpty && kyc.accountNumber.isNotEmpty;
    final bankName = kyc.bankName;
    final acc = kyc.accountNumber;
    final last4 = acc.length >= 4 ? acc.substring(acc.length - 4) : acc;
    final accName = kyc.accountName;

    final amount = _enteredAmount;
    final bool isValidAmount = amount >= 5000 && amount <= available;
    final double netAmount = amount > 50 ? amount - 50 : 0.0;

    final String submitLabel = _isSubmitting
        ? 'Processing...'
        : (amount <= 0
            ? 'Enter an amount'
            : (amount < 5000
                ? 'Min. withdrawal is ₦5,000'
                : (amount > available
                    ? 'Insufficient balance'
                    : 'Withdraw ₦${_currencyFormatter.format(amount.toInt())}')));

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Top navigation
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              child: Row(
                children: [
                  Material(
                    color: AppColors.surfaceContainerLowest,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: () => Navigator.pop(context),
                      customBorder: const CircleBorder(),
                      child: Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(
                          Icons.arrow_back,
                          size: 20,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Withdraw Earnings',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FoamText.headlineMd(),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Available balance card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: FoamRadius.allXl,
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Available to withdraw',
                                style: FoamText.labelMd(
                                    color: AppColors.onPrimaryContainer),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '₦${_currencyFormatter.format(available.toInt())}',
                                style: FoamText.headlineLg(
                                    color: AppColors.onPrimary),
                              ),
                            ],
                          ),
                          Material(
                            color: AppColors.primaryContainer,
                            borderRadius: BorderRadius.circular(999),
                            child: InkWell(
                              onTap: () {
                                _amountController.text =
                                    available.toInt().toString();
                              },
                              borderRadius: BorderRadius.circular(999),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                child: Text(
                                  'Withdraw all',
                                  style: FoamText.labelMd(
                                      color: AppColors.onPrimary),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Amount input
                    Text('Amount', style: FoamText.titleMd()),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: FoamRadius.allXl,
                        border: Border.all(
                          color: amount > available
                              ? AppColors.error
                              : Colors.transparent,
                          width: amount > available ? 1.5 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Text('₦', style: FoamText.headlineMd()),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _amountController,
                              keyboardType: TextInputType.number,
                              style: FoamText.headlineMd(),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                hintText: '5,000',
                                hintStyle: FoamText.headlineMd(
                                  color: AppColors.onSurfaceVariant
                                      .withValues(alpha: 0.5),
                                ),
                              ),
                            ),
                          ),
                          if (_amountController.text.isNotEmpty)
                            InkWell(
                              onTap: () => _amountController.clear(),
                              customBorder: const CircleBorder(),
                              child: Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.close,
                                  size: 18,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Quick amount chips
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _quickAmounts.map((qAmount) {
                        final isSelected = amount == qAmount;
                        return Material(
                          color: isSelected
                              ? AppColors.primaryTint
                              : AppColors.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(999),
                          child: InkWell(
                            onTap: () {
                              _amountController.text = qAmount.toString();
                            },
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : Colors.transparent,
                                ),
                              ),
                              child: Text(
                                '₦${_currencyFormatter.format(qAmount)}',
                                style: FoamText.labelMd(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 28),

                    // Destination bank account header
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Destination bank account',
                            style: FoamText.titleMd(),
                          ),
                        ),
                        if (hasBank) ...[
                          const SizedBox(width: 12),
                          InkWell(
                            onTap: _openBankSettings,
                            child: Text(
                              'Change',
                              style: FoamText.labelMd(
                                  color: AppColors.primary),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Bank account card
                    if (hasBank)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLowest,
                          borderRadius: FoamRadius.allXl,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.primaryTint,
                                borderRadius: FoamRadius.allSm,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Padding(
                                  padding: const EdgeInsets.all(6),
                                  child: Text(
                                    bankName.length >= 2
                                        ? bankName.substring(0, 2).toUpperCase()
                                        : 'BK',
                                    style: FoamText.labelMd(
                                        color: AppColors.primary),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$bankName •••• $last4',
                                    style: FoamText.titleMd(),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    accName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FoamText.labelMd(
                                        color: AppColors.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.check_circle,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ],
                        ),
                      )
                    else
                      Material(
                        color: AppColors.primaryTint,
                        borderRadius: FoamRadius.allXl,
                        child: InkWell(
                          onTap: _openBankSettings,
                          borderRadius: FoamRadius.allXl,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceContainerLowest,
                                    borderRadius: FoamRadius.allSm,
                                  ),
                                  child: Icon(
                                    Icons.account_balance_outlined,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('No payout bank linked',
                                          style: FoamText.titleMd()),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Add your verified Nigerian bank account to withdraw',
                                        style: FoamText.labelMd(
                                            color: AppColors
                                                .onSurfaceVariant),
                                      ),
                                      const SizedBox(height: 10),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          'Add Bank',
                                          style: FoamText.labelMd(
                                              color: AppColors.onPrimary),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                    const SizedBox(height: 24),

                    // Fee & settlement summary
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: FoamRadius.allXl,
                      ),
                      child: Column(
                        children: [
                          _buildInfoRow('Transfer fee', '₦50'),
                          _buildDivider(),
                          _buildInfoRow('Settlement speed', 'Within minutes'),
                          _buildDivider(),
                          _buildInfoRow('Minimum withdrawal', '₦5,000'),
                          _buildDivider(strong: true),
                          _buildInfoRow(
                            'Net amount to receive',
                            '₦${_currencyFormatter.format(netAmount.toInt())}',
                            isHighlight: true,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Withdraw CTA
                    Opacity(
                      opacity:
                          (!hasBank || !isValidAmount || _isSubmitting) ? 0.5 : 1,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: FoamRadius.allMd,
                        clipBehavior: Clip.antiAlias,
                        child: Ink(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: AppColors.primaryGradient,
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            borderRadius: FoamRadius.allMd,
                          ),
                          child: InkWell(
                            onTap: (!hasBank || !isValidAmount || _isSubmitting)
                                ? null
                                : _handleWithdraw,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 24, vertical: 16),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (_isSubmitting) ...[
                                    SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.onPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  Flexible(
                                    child: Text(
                                      submitLabel,
                                      textAlign: TextAlign.center,
                                      style: FoamText.labelLg(
                                          color: AppColors.onPrimary),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider({bool strong = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Divider(
        height: 1,
        thickness: 1,
        color: strong
            ? AppColors.outlineVariant
            : AppColors.surfaceContainerLow,
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isHighlight = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: isHighlight
                ? FoamText.titleMd()
                : FoamText.bodyMd(color: AppColors.onSurfaceVariant),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: isHighlight
                ? FoamText.titleLg(color: AppColors.primary)
                : FoamText.titleMd(),
          ),
        ),
      ],
    );
  }
}
