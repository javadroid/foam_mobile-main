import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/authentication/view/forgot_password_pages/forgot_email_page.dart';
import 'package:foam_mobile/feature/authentication/view/verify_pages/verification_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/gradient_button.dart';
import 'package:foam_mobile/widgets/my_text_field.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

class ForgotPasswordNumber extends StatefulWidget {
  const ForgotPasswordNumber({super.key});

  static const String id = '/forgotnumber';

  @override
  State<ForgotPasswordNumber> createState() => _ForgotPasswordNumberState();
}

class _ForgotPasswordNumberState extends State<ForgotPasswordNumber> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();

  final TextEditingController _numberController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _numberController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline_rounded,
                color: AppColors.onPrimary, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: FoamText.labelLg(color: AppColors.onPrimary),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _handleSendOtp() async {
    final phone = _numberController.text.trim();

    if (phone.isEmpty) {
      _showError('Please enter your phone number');
      return;
    }

    if (phone.length < 10) {
      _showError('Please enter a valid phone number (at least 10 digits)');
      return;
    }

    setState(() => _loading = true);

    try {
      final res = await http.post(
        Uri.parse('${Constants.url}/api/auth/forgotPassword'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'email': phone}),
      );

      final data = json.decode(res.body);

      if (!mounted) return;

      if (res.statusCode == 200) {
        Provider.of<AuthProvider>(context, listen: false).phoneNumber = phone;

        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => VerificationScreen(
              isForgotPassword: true,
              email: phone,
            ),
          ),
        );
      } else {
        _showError(data['error'] ?? 'Could not find an account with that phone number.');
      }
    } catch (e) {
      if (!mounted) return;
      _showError('Unable to connect to server. Please check your connection.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      key: _scaffoldKey,
      child: Scaffold(
        backgroundColor: AppColors.surfaceContainerLowest,
        appBar: AppBar(
          backgroundColor: AppColors.surfaceContainerLowest,
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.onSurface,
              size: 20,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),

                    // Phone Reset Badge Icon
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: AppColors.outlineVariant),
                        ),
                        child: Icon(
                          Icons.phonelink_lock_rounded,
                          size: 40,
                          color: AppColors.primary,
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Title & Description
                    Center(
                      child: Column(
                        children: [
                          Text(
                            'Forgot Password',
                            textAlign: TextAlign.center,
                            style: FoamText.headlineLg(
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Enter your registered phone number and we\'ll send you a verification code to reset your password.',
                            textAlign: TextAlign.center,
                            style: FoamText.bodyLg(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Phone Field
                    MyTextField(
                      controller: _numberController,
                      labelText: 'Phone Number',
                      hinText: '08012345678',
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      obscureText: false,
                      isPassword: false,
                      prefixIcon: Icon(
                        Icons.phone_outlined,
                        color: AppColors.onSurfaceVariant,
                        size: 20,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Switch to Email option
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: () {
                          Navigator.of(context).pushReplacementNamed(
                            ForgotPasswordEmail.id,
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 6.0),
                          child: Text(
                            'Use Email Address instead',
                            style: FoamText.labelLg(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Submit Button (Bounded SizedBox, never unconstrained in Row)
                    SizedBox(
                      width: double.infinity,
                      child: GradientButton(
                        isLoading: _loading,
                        onPressed: _handleSendOtp,
                        text: 'Send Verification Code',
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Remember Password / Back to Login
                    Center(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Remember your password?',
                            style: FoamText.bodyLg(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: Text(
                              'Sign In',
                              style: FoamText.labelLg(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
