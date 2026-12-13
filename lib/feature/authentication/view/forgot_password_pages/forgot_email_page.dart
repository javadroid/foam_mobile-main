import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/authentication/view/verify_pages/verification_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

class ForgotPasswordEmail extends StatefulWidget {
  const ForgotPasswordEmail({super.key});

  static const String id = '/forgotemail';

  @override
  State<ForgotPasswordEmail> createState() => _ForgotPasswordEmailState();
}

class _ForgotPasswordEmailState extends State<ForgotPasswordEmail> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();

  final TextEditingController _emailController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded,
                color: AppColors.onError, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: FoamText.labelLg(color: AppColors.onError),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline_rounded,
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
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _handleSendOtp() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      _showError('Please enter your email address');
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      _showError('Please enter a valid email address');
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
        body: jsonEncode({'email': email.toLowerCase()}),
      );

      final data = json.decode(res.body);

      if (!mounted) return;

      if (res.statusCode == 200) {
        // Store email in AuthProvider for downstream verification screens
        Provider.of<AuthProvider>(context, listen: false).email =
            email.toLowerCase();

        _showSuccess(data['message'] ?? 'Verification code sent to your email');

        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => VerificationScreen(
              isForgotPassword: true,
              email: email.toLowerCase(),
            ),
          ),
        );
      } else {
        _showError(
            data['error'] ?? 'Could not find an account with that email.');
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
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleSpacing: 0,
          leading: Padding(
            padding: const EdgeInsets.only(left: 24),
            child: Center(
              child: Material(
                color: AppColors.surfaceContainerLowest,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).pop(),
                  child: const SizedBox(
                    width: 32,
                    height: 32,
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: AppColors.onSurfaceVariant,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding:
                  const EdgeInsets.fromLTRB(24.0, 24.0, 24.0, 32.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Icon & Heading
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryTint,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock_reset_rounded,
                          size: 28,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Forgot Password',
                      textAlign: TextAlign.center,
                      style: FoamText.headlineLg(color: AppColors.onSurface),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Enter your registered email address and we\'ll send you a 6-digit verification code to reset your password.',
                      textAlign: TextAlign.center,
                      style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                    ),

                    const SizedBox(height: 32),

                    // Email Field
                    Text(
                      'Email Address',
                      style: FoamText.labelMd(color: AppColors.onSurface),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: FoamRadius.allXl,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.mail_outline_rounded,
                            color: AppColors.onSurfaceVariant,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.done,
                              style: FoamText.bodyLg(
                                  color: AppColors.onSurface),
                              decoration: InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                hintText: 'ada.okafor@foam.ng',
                                hintStyle: FoamText.bodyLg(
                                    color: AppColors.onSurfaceVariant),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Submit Button
                    Material(
                      color: Colors.transparent,
                      borderRadius: FoamRadius.allMd,
                      child: Ink(
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: FoamRadius.allMd,
                        ),
                        child: InkWell(
                          borderRadius: FoamRadius.allMd,
                          onTap: _loading ? null : _handleSendOtp,
                          child: SizedBox(
                            height: 52,
                            child: Center(
                              child: _loading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: AppColors.onPrimary,
                                      ),
                                    )
                                  : Text(
                                      'Send Verification Code',
                                      style: FoamText.labelLg(
                                          color: AppColors.onPrimary),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Remember Password / Back to Login
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Remember your password?',
                          style: FoamText.bodyMd(
                              color: AppColors.onSurfaceVariant),
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: Text(
                            'Sign In',
                            style: FoamText.labelMd(color: AppColors.primary),
                          ),
                        ),
                      ],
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
