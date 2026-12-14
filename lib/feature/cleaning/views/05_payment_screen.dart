import 'package:flutter/material.dart';
import 'package:foam_mobile/core/services/foam_payment_service.dart';
import 'package:foam_mobile/feature/cleaning/controller/cleaning_customer_provider.dart';
import 'package:foam_mobile/feature/cleaning/views/06_job_tracking_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/foam_payment_sheet.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class CleaningPaymentScreen extends StatefulWidget {
  static const String id = '/cleaning/payment';

  const CleaningPaymentScreen({super.key});

  @override
  State<CleaningPaymentScreen> createState() => _CleaningPaymentScreenState();
}

class _CleaningPaymentScreenState extends State<CleaningPaymentScreen> {
  String? _requestId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is String) {
      _requestId = args;
    }
  }

  String _naira(num? amount) => NumberFormat.decimalPattern().format(amount ?? 0);

  String _scheduleText(DateTime date, String? time) {
    final day = DateFormat('EEE, d MMM').format(date);
    if (time == null || time.isEmpty) return day;
    final displayTime =
        RegExp(r'\(([^)]+)\)').firstMatch(time)?.group(1) ?? time;
    return '$day · $displayTime';
  }

  /// Opens the shared [FoamPaymentSheet] and routes each selected method
  /// through the cleaning quote payment endpoints.
  Future<void> _openPaymentSheet() async {
    if (_requestId == null || !mounted) return;
    final cleaningProvider =
        Provider.of<CleaningCustomerProvider>(context, listen: false);
    final req = cleaningProvider.currentRequest;
    final amount = (req?.acceptedAmount ?? 0).toDouble();

    final result = await FoamPaymentSheet.show(
      context: context,
      title: 'Pay for Cleaning Service',
      itemTitle: req?.provider?.businessName ?? 'Cleaning provider',
      itemSubtitle: req == null
          ? null
          : '${req.serviceTitle} · ${_scheduleText(req.preferredDate, req.preferredTime)}',
      amount: amount,
      purpose: FoamPaymentPurpose.order,
      onProcessPayment: (method) => _processPayment(method, amount),
    );

    if (!mounted || result == null) return;

    if (result.success) {
      final job = cleaningProvider.currentJob;
      if (job != null) {
        Navigator.of(context).pushReplacementNamed(
          JobTrackingScreen.id,
          arguments: job.id,
        );
      } else {
        Navigator.of(context).pop();
      }
      return;
    }

    if (result.message.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<PaymentProcessResult> _processPayment(
    FoamPaymentMethod method,
    double amount,
  ) async {
    final cleaningProvider =
        Provider.of<CleaningCustomerProvider>(context, listen: false);

    switch (method) {
      case FoamPaymentMethod.wallet:
        return PaymentProcessResult(
          success: false,
          message: 'Foam Wallet is not available for this service.',
        );

      case FoamPaymentMethod.paystack:
        final init = await cleaningProvider.initializeQuotePayment(_requestId!);
        if (init == null || init['authorization_url'] == null) {
          return PaymentProcessResult(
            success: false,
            message:
                cleaningProvider.errorMessage ?? 'Could not start card payment',
          );
        }
        if (!mounted) {
          return PaymentProcessResult(
            success: false,
            message: 'Payment cancelled',
          );
        }
        final paid = await FoamPaymentService.showPaystackCheckoutModal(
          context: context,
          title: 'Pay for Cleaning Service',
          planName:
              cleaningProvider.currentRequest?.serviceTitle ?? 'Cleaning Service',
          amount: amount,
          authUrl: init['authorization_url'] as String?,
          reference: init['reference'] as String,
        );
        if (!paid) {
          return PaymentProcessResult(
            success: false,
            message: 'Card payment cancelled',
          );
        }
        final reference = init['reference'] as String;
        final ok = await cleaningProvider.payQuote(
          requestId: _requestId!,
          paymentMethod: 'PAYSTACK',
          reference: reference,
        );
        if (!ok) {
          return PaymentProcessResult(
            success: false,
            message: cleaningProvider.errorMessage ?? 'Payment failed',
          );
        }
        return PaymentProcessResult(
          success: true,
          message: 'Paid with card',
          reference: reference,
          data: {'paymentMethod': 'Paystack'},
        );

      case FoamPaymentMethod.googlePay:
      case FoamPaymentMethod.applePay:
        return PaymentProcessResult(
          success: false,
          message:
              '${method == FoamPaymentMethod.googlePay ? 'Google Pay' : 'Apple Pay'} is not available for this service yet. Use Paystack.',
        );
    }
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
        Text('₦${_naira(amount)}',
            style: FoamText.monoMd(color: AppColors.onSurface)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cleaningProvider = Provider.of<CleaningCustomerProvider>(context);
    final req = cleaningProvider.currentRequest;
    final totalAmount = req?.acceptedAmount?.toInt() ?? 0;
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
                    icon: Icon(AppIcons.back,
                        color: AppColors.onSurface, size: 20),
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
                                  style: FoamText.labelLg(
                                      color: AppColors.onSurface),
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
                                    _scheduleText(
                                        req.preferredDate, req.preferredTime),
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
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Total',
                                      style: FoamText.titleMd(
                                          color: AppColors.onSurface),
                                    ),
                                    Text(
                                      '₦${_naira(totalAmount)}',
                                      style: FoamText.monoMd(
                                              color: AppColors.primary)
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
                  ],
                ),
              ),
            ),
            // Sticky footer: opens the shared payment sheet.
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
                      onPressed:
                          cleaningProvider.isLoading ? null : _openPaymentSheet,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        disabledBackgroundColor:
                            AppColors.primary.withValues(alpha: 0.5),
                        shape: RoundedRectangleBorder(
                            borderRadius: FoamRadius.allMd),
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
                        'Held in escrow until the job is done',
                        style:
                            FoamText.labelSm(color: AppColors.onSurfaceVariant),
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
}
