import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/cleaning/controller/cleaning_customer_provider.dart';
import 'package:foam_mobile/feature/cleaning/views/06_job_tracking_screen.dart';
import 'package:foam_mobile/feature/wallet/controller/wallet_provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class CleaningPaymentScreen extends StatefulWidget {
  static const String id = '/cleaning/payment';

  const CleaningPaymentScreen({super.key});

  @override
  State<CleaningPaymentScreen> createState() => _CleaningPaymentScreenState();
}

class _CleaningPaymentScreenState extends State<CleaningPaymentScreen> {
  String _selectedMethod = 'WALLET'; // 'WALLET', 'PAYSTACK', 'APPLE_PAY', 'GOOGLE_PAY'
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

  void _processPayment() async {
    if (_requestId == null) return;
    final cleaningProvider = Provider.of<CleaningCustomerProvider>(context, listen: false);

    final ok = await cleaningProvider.payQuote(
      requestId: _requestId!,
      paymentMethod: _selectedMethod,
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cleaningProvider.errorMessage!),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cleaningProvider = Provider.of<CleaningCustomerProvider>(context);
    final walletProvider = Provider.of<WalletProvider>(context);
    final req = cleaningProvider.currentRequest;
    final totalAmount = req?.acceptedAmount?.toInt() ?? 0;
    final walletBalance = walletProvider.balance.toInt();
    final hasSufficientWallet = walletBalance >= totalAmount;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF212828), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Confirm & Pay',
          style: GoogleFonts.dmSans(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF212828),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Price Summary Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F172A), Color(0xFF00AABC)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      req?.serviceTitle ?? 'House Cleaning Service',
                      style: GoogleFonts.dmSans(fontSize: 14, color: Colors.white70),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '₦${totalAmount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}',
                      style: GoogleFonts.dmSans(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.security, size: 16, color: Color(0xFF38BDF8)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Held securely in escrow until you confirm the job is complete.',
                            style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              Text(
                'Select Payment Method',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),

              // Option 1: In-App Wallet
              _buildPaymentOption(
                title: 'Foam Wallet Balance',
                subtitle: 'Available: ₦${walletBalance.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}',
                icon: Icons.account_balance_wallet_outlined,
                value: 'WALLET',
                isEnabled: hasSufficientWallet,
                trailingWarning: !hasSufficientWallet ? 'Insufficient balance' : null,
              ),

              const SizedBox(height: 10),

              // Option 2: Paystack (Cards & Bank Transfer)
              _buildPaymentOption(
                title: 'Debit Card / Paystack',
                subtitle: 'Pay securely with Mastercard, Visa, Verve or Bank Transfer',
                icon: Icons.credit_card_outlined,
                value: 'PAYSTACK',
              ),

              const SizedBox(height: 10),

              // Option 3: Apple Pay / Google Pay
              _buildPaymentOption(
                title: 'Apple Pay / Google Pay',
                subtitle: 'Fast 1-tap checkout via your device wallet',
                icon: Icons.phone_iphone_outlined,
                value: 'APPLE_PAY',
              ),

              const SizedBox(height: 32),

              // Pay CTA Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: cleaningProvider.isLoading ? null : _processPayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00AABC),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  child: cleaningProvider.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          'Pay ₦$totalAmount & Schedule Service',
                          style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required String value,
    bool isEnabled = true,
    String? trailingWarning,
  }) {
    final isSelected = _selectedMethod == value;
    return InkWell(
      onTap: isEnabled ? () => setState(() => _selectedMethod = value) : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE5F7F8) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF00AABC)
                : const Color(0xFFE2E8F0),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? const Color(0xFF00AABC) : const Color(0xFF64748B), size: 24),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.dmSans(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: isEnabled ? const Color(0xFF0F172A) : Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.dmSans(fontSize: 12, color: const Color(0xFF64748B)),
                  ),
                  if (trailingWarning != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      trailingWarning,
                      style: GoogleFonts.dmSans(fontSize: 11.5, color: Colors.red, fontWeight: FontWeight.w600),
                    ),
                  ]
                ],
              ),
            ),
            Radio<String>(
              value: value,
              groupValue: _selectedMethod,
              activeColor: const Color(0xFF00AABC),
              onChanged: isEnabled ? (val) => setState(() => _selectedMethod = val!) : null,
            ),
          ],
        ),
      ),
    );
  }
}
