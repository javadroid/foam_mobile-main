import 'package:flutter/material.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:intl/intl.dart';

class VendorWithdrawalSentScreen extends StatelessWidget {
  final double amount;
  final String reference;
  final double newBalance;
  final String bankName;
  final String last4;

  const VendorWithdrawalSentScreen({
    super.key,
    required this.amount,
    required this.reference,
    required this.newBalance,
    required this.bankName,
    required this.last4,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat('#,###');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: const BoxDecoration(
                                color: AppColors.primaryTint,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                color: AppColors.primary,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '₦${currencyFormatter.format(amount.toInt())} is on its way',
                              style: FoamText.headlineLg(
                                  color: AppColors.onSurface),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Sent to $bankName ···· $last4. Most transfers arrive within minutes.',
                              style: FoamText.bodyMd(
                                  color: AppColors.onSurfaceVariant),
                            ),
                            const SizedBox(height: 24),

                            // Transfer receipt
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerLowest,
                                borderRadius: FoamRadius.allXl,
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'Reference',
                                          style: FoamText.bodyMd(
                                              color:
                                                  AppColors.onSurfaceVariant),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Flexible(
                                        child: Text(
                                          reference,
                                          textAlign: TextAlign.right,
                                          style: FoamText.monoMd(
                                              color: AppColors.onSurface),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.only(top: 12),
                                    child: Divider(
                                      height: 1,
                                      color: AppColors.surfaceContainerLow,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'New balance',
                                          style: FoamText.bodyMd(
                                              color:
                                                  AppColors.onSurfaceVariant),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        '₦${currencyFormatter.format(newBalance.toInt())}',
                                        style: FoamText.titleMd(
                                            color: AppColors.onSurface),
                                      ),
                                    ],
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
                          Navigator.pop(context);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 16),
                          child: Center(
                            child: Text(
                              'Back to wallet',
                              style: FoamText.labelLg(
                                color: AppColors.onPrimary,
                              ),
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
        ),
      ),
    );
  }
}
