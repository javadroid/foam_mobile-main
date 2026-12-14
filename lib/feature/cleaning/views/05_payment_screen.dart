import 'package:flutter/material.dart';
import 'package:foam_mobile/core/services/foam_payment_service.dart';
import 'package:foam_mobile/feature/cleaning/controller/cleaning_customer_provider.dart';
import 'package:foam_mobile/feature/cleaning/views/06_job_tracking_screen.dart';
import 'package:foam_mobile/feature/wallet/controller/wallet_provider.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class CleaningPaymentScreen extends StatefulWidget {
  static const String id = '/cleaning/payment';

  const CleaningPaymentScreen({super.key});

  @override
  State<CleaningPaymentScreen> createState() => _CleaningPaymentScreenState();
}

class _CleaningPaymentScreenState extends State<CleaningPaymentScreen> {
  String _selectedMethod = 'WALLET'; // 'WALLET', 'PAYSTACK', 'APPLE_PAY'
  String? _requestId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is String) {
      _requestId = args;
    }
    // Refresh wallet balance
    Provider.of<WalletProvider>(context, listen: false).fetchWallet();
  }

  void _processPayment(String method) async {
    if (_requestId == null) return;
    final cleaningProvider = Provider.of<CleaningCustomerProvider>(context, listen: false);

    String? paystackReference;

    // Card payments must actually be collected through Paystack checkout
    // before the backend is told the quote was paid.
    if (method == 'PAYSTACK') {
      final init = await cleaningProvider.initializeQuotePayment(_requestId!);
      if (init == null || init['authorization_url'] == null) {
        if (mounted) {
          _showError(cleaningProvider.errorMessage ?? 'Could not start card payment');
        }
        return;
      }
      if (!mounted) return;

      final paid = await FoamPaymentService.showPaystackCheckoutModal(
        context: context,
        title: 'Pay for Cleaning Service',
        planName: cleaningProvider.currentRequest?.serviceTitle ?? 'Cleaning Service',
        amount: (cleaningProvider.currentRequest?.acceptedAmount ?? 0).toDouble(),
        authUrl: init['authorization_url'] as String?,
        reference: init['reference'] as String,
      );
      if (!paid) return;
      paystackReference = init['reference'] as String;
    }

    final ok = await cleaningProvider.payQuote(
      requestId: _requestId!,
      paymentMethod: method,
      reference: paystackReference,
    );

    if (ok && mounted) {
      final job = cleaningProvider.currentJob;
      if (job != null) {
        Navigator.of(context).pushReplacementNamed(
          JobTrackingScreen.id,
          arguments: job.id,
        );
      } else {
        Navigator.of(context).pop();
      }
    } else if (mounted && cleaningProvider.errorMessage != null) {
      _showError(cleaningProvider.errorMessage!);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  String _naira(int amount) => NumberFormat.decimalPattern().format(amount);

  String _scheduleText(DateTime date, String? time) {
    final day = DateFormat('EEE, d MMM').format(date);
    if (time == null || time.isEmpty) return day;
    final displayTime =
        RegExp(r'\(([^)]+)\)').firstMatch(time)?.group(1) ?? time;
    return '$day · $displayTime';
  }

  Widget _initialsAvatar(String name) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        shape: BoxShape.circle,
      ),
      child: Text(
        initials.isEmpty ? '•' : initials,
        style: FoamText.labelMd(color: AppColors.primary)
            .copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _priceRow(String label, int amount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: FoamText.bodyMd(color: AppColors.onSurfaceVariant)),
        Text('₦${_naira(amount)}', style: FoamText.monoMd(color: AppColors.onSurface)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cleaningProvider = Provider.of<CleaningCustomerProvider>(context);
    final walletProvider = Provider.of<WalletProvider>(context);
    final req = cleaningProvider.currentRequest;
    final totalAmount = req?.acceptedAmount?.toInt() ?? 0;
    final walletBalance = walletProvider.balance.toInt();
    final hasSufficientWallet = walletBalance >= totalAmount;
    final selectedMethod = !hasSufficientWallet && _selectedMethod == 'WALLET'
        ? 'PAYSTACK'
        : _selectedMethod;
    final providerName = req?.provider?.businessName ?? 'Cleaning provider';

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 20, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(AppIcons.back, color: AppColors.onSurface, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Pay for Cleaning Service',
                      style: FoamText.headlineMd(color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Order summary
                    Container(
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
                            children: [
                              _initialsAvatar(providerName),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  providerName,
                                  style: FoamText.labelLg(color: AppColors.onSurface),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            req?.serviceTitle ?? 'House Cleaning Service',
                            style: FoamText.titleMd(color: AppColors.onSurface),
                          ),
                          if (req != null) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  AppIcons.calendar,
                                  size: 16,
                                  color: AppColors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _scheduleText(req.preferredDate, req.preferredTime),
                                    style: FoamText.bodyLg(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLow,
                              borderRadius: FoamRadius.all,
                            ),
                            child: Column(
                              children: [
                                _priceRow('Service fee', totalAmount),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Total',
                                      style: FoamText.titleMd(color: AppColors.onSurface),
                                    ),
                                    Text(
                                      '₦${_naira(totalAmount)}',
                                      style: FoamText.monoMd(color: AppColors.primary)
                                          .copyWith(fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 12),
                      child: Text(
                        'Payment method',
                        style: FoamText.labelLg(color: AppColors.onSurface),
                      ),
                    ),
                    _buildPaymentOption(
                      title: 'Foam Wallet',
                      subtitle: 'Balance ₦${_naira(walletBalance)}',
                      icon: AppIcons.wallet,
                      value: 'WALLET',
                      isSelected: selectedMethod == 'WALLET',
                      isEnabled: hasSufficientWallet,
                      trailingWarning:
                          hasSufficientWallet ? null : 'Insufficient balance',
                    ),
                    const SizedBox(height: 12),
                    _buildPaymentOption(
                      title: 'Debit Card / Paystack',
                      subtitle: 'Mastercard, Visa, Verve or bank transfer',
                      icon: AppIcons.card,
                      value: 'PAYSTACK',
                      isSelected: selectedMethod == 'PAYSTACK',
                    ),
                    const SizedBox(height: 12),
                    _buildPaymentOption(
                      title: 'Apple Pay / Google Pay',
                      subtitle: 'Not available yet',
                      icon: AppIcons.mobilePay,
                      value: 'APPLE_PAY',
                      isSelected: false,
                      isEnabled: false,
                    ),
                  ],
                ),
              ),
            ),
            // Sticky footer
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              color: AppColors.surface,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: cleaningProvider.isLoading
                          ? null
                          : () => _processPayment(selectedMethod),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        disabledBackgroundColor:
                            AppColors.primary.withValues(alpha: 0.5),
                        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
                        elevation: 0,
                      ),
                      child: cleaningProvider.isLoading
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: AppColors.onPrimary,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              'Pay ₦${_naira(totalAmount)}',
                              style: FoamText.labelLg(color: AppColors.onPrimary),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        AppIcons.secure,
                        size: 14,
                        color: AppColors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        selectedMethod == 'PAYSTACK'
                            ? 'Secured by Paystack'
                            : 'Held in escrow until the job is done',
                        style: FoamText.labelSm(color: AppColors.onSurfaceVariant),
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

  Widget _buildPaymentOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required String value,
    required bool isSelected,
    bool isEnabled = true,
    String? trailingWarning,
  }) {
    return InkWell(
      onTap: isEnabled ? () => setState(() => _selectedMethod = value) : null,
      borderRadius: FoamRadius.allXl,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryTint
              : isEnabled
                  ? AppColors.surfaceContainerLowest
                  : AppColors.surfaceContainerLow.withValues(alpha: 0.6),
          borderRadius: FoamRadius.allXl,
          border: isSelected
              ? Border.all(color: AppColors.primary, width: 1.5)
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.surfaceContainerLowest
                    : AppColors.surfaceContainerLow,
                borderRadius: FoamRadius.all,
              ),
              child: Icon(
                icon,
                size: 22,
                color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: FoamText.titleMd(
                      color: isEnabled
                          ? AppColors.onSurface
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                  ),
                  if (trailingWarning != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      trailingWarning,
                      style: FoamText.labelMd(color: AppColors.error),
                    ),
                  ],
                ],
              ),
            ),
            if (isSelected)
              Icon(AppIcons.completed, size: 22, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}
