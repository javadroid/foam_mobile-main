import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:foam_mobile/core/Screens/main_screen.dart';
import 'package:foam_mobile/utils/values.dart';

class PaymentSuccessScreen extends StatelessWidget {
  static const String id = '/payment/success';

  final String title;
  final String subtitle;
  final String itemTitle;
  final double amount;
  final String? paymentMethod;
  final String? reference;
  final List<MapEntry<String, String>> details;
  final VoidCallback? onPrimaryPressed;
  final String primaryButtonLabel;

  const PaymentSuccessScreen({
    super.key,
    this.title = 'Subscription Activated',
    this.subtitle = 'Your laundry plan is now active.',
    required this.itemTitle,
    required this.amount,
    this.paymentMethod,
    this.reference,
    this.details = const [],
    this.onPrimaryPressed,
    this.primaryButtonLabel = 'View Subscription',
  });

  @override
  Widget build(BuildContext context) {
    final formattedAmount = NumberFormat('#,###').format(amount);
    final nowFormatted =
        DateFormat('MMM dd, yyyy · hh:mm a').format(DateTime.now());

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleClose(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              // Header close button
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                child: Align(
                  alignment: Alignment.topRight,
                  child: Material(
                    color: AppColors.surfaceContainerLow,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _handleClose(context),
                      child: const SizedBox(
                        width: 32,
                        height: 32,
                        child: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24.0, vertical: 8.0),
                  child: Column(
                    children: [
                      // Confirmation hero
                      Container(
                        width: 80,
                        height: 80,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryTint,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: AppColors.primaryGradient,
                              ),
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              size: 28,
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      Text(
                        title,
                        style: FoamText.displayLgMobile(),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        subtitle,
                        style: FoamText.bodyMd(
                            color: AppColors.onSurfaceVariant),
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 24),

                      // Receipt card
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Amount Paid',
                                  style: FoamText.labelMd(
                                      color: AppColors.onSurfaceVariant),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryTint,
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Text(
                                    'CONFIRMED',
                                    style: FoamText.labelSm(
                                            color: AppColors.primary)
                                        .copyWith(letterSpacing: 0.6),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '₦$formattedAmount',
                              style: FoamText.headlineLg(),
                            ),

                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Divider(
                                height: 1,
                                color: AppColors.surfaceContainerLow,
                              ),
                            ),

                            _buildReceiptRow('Plan / Service', itemTitle),

                            if (paymentMethod != null &&
                                paymentMethod!.isNotEmpty)
                              _buildReceiptRow('Payment Method',
                                  _formatMethod(paymentMethod!)),

                            _buildReceiptRow('Date & Time', nowFormatted),

                            if (reference != null && reference!.isNotEmpty)
                              _buildReceiptRow('Reference', reference!,
                                  isMono: true),

                            for (final detail in details)
                              _buildReceiptRow(detail.key, detail.value),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),

              // Bottom actions
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  children: [
                    Material(
                      color: Colors.transparent,
                      borderRadius: FoamRadius.allMd,
                      child: Ink(
                        decoration: BoxDecoration(
                          borderRadius: FoamRadius.allMd,
                          gradient: const LinearGradient(
                            colors: AppColors.primaryGradient,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: FoamRadius.allMd,
                          onTap: () {
                            if (onPrimaryPressed != null) {
                              onPrimaryPressed!();
                            } else {
                              _handleClose(context);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: Text(
                                primaryButtonLabel,
                                style: FoamText.labelLg(
                                    color: AppColors.onPrimary),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () {
                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          MainScreen.id,
                          (route) => false,
                        );
                      },
                      child: Text(
                        'Go to Dashboard',
                        style: FoamText.labelLg(
                            color: AppColors.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleClose(BuildContext context) {
    if (onPrimaryPressed != null) {
      onPrimaryPressed!();
    } else if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  String _formatMethod(String method) {
    final upper = method.toUpperCase();
    if (upper.contains('GOOGLE')) return 'Google Pay';
    if (upper.contains('APPLE')) return 'Apple Pay';
    if (upper.contains('PAYSTACK')) return 'Paystack (Card/Bank)';
    if (upper.contains('WALLET')) return 'Foam Wallet';
    return method;
  }

  Widget _buildReceiptRow(String label, String value, {bool isMono = false}) {
    final isGooglePay = value.contains('Google Pay');
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (isGooglePay) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.outlineVariant),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SvgPicture.asset(
                          'assets/images/google_pay_mark.svg',
                          height: 14,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 4),
                        Text('Pay', style: FoamText.labelSm()),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: isMono
                        ? FoamText.monoMd()
                        : FoamText.titleMd(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
