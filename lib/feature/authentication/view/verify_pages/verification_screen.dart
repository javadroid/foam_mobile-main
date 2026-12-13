import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/authentication/model/verification_model.dart';
import 'package:foam_mobile/feature/authentication/view/sign_up_pages/sign_up_0.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class VerificationScreen extends StatefulWidget {
  final bool isForgotPassword;
  final String? email;

  const VerificationScreen({
    super.key,
    this.isForgotPassword = false,
    this.email,
  });

  static const String id = 'verification_screen';

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();

  final List<TextEditingController> controllers =
      List.generate(6, (index) => TextEditingController());

  bool loading = false;
  bool resending = false;

  @override
  void dispose() {
    for (final c in controllers) {
      c.dispose();
    }
    super.dispose();
  }

  String _getEffectiveEmail(AuthProvider authProvider) {
    if (widget.email != null && widget.email!.trim().isNotEmpty) {
      return widget.email!.trim();
    }
    return authProvider.email.trim();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.dmSans(color: Colors.white, fontSize: 13.5),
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

  Future<void> _handleVerify(String effectiveEmail) async {
    final code = controllers.map((e) => e.text).join().trim();
    if (code.length < 6) {
      _showError('Please enter all 6 digits of the verification code');
      return;
    }

    setState(() => loading = true);

    if (widget.isForgotPassword) {
      await VerifyClass.verifyForgotPassword(
        code,
        context,
        _scaffoldKey,
        email: effectiveEmail,
      );
    } else {
      await VerifyClass.verify(code, context, _scaffoldKey);
    }

    if (mounted) {
      setState(() => loading = false);
    }
  }

  Future<void> _handleResend(String effectiveEmail) async {
    setState(() => resending = true);
    await VerifyClass.resend(
      context,
      _scaffoldKey,
      isForgotPassword: widget.isForgotPassword,
      email: effectiveEmail,
    );
    if (mounted) {
      setState(() => resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final effectiveEmail = _getEffectiveEmail(authProvider);

    return ScaffoldMessenger(
      key: _scaffoldKey,
      child: Scaffold(
        backgroundColor: AppColors.surfaceContainerLowest,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildBackButton(),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Icon badge
                            Center(
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryTint,
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.mark_email_read_outlined,
                                    size: 24,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Headline
                            Text(
                              'Verify Your Identity',
                              textAlign: TextAlign.center,
                              style: FoamText.displayLgMobile(),
                            ),
                            const SizedBox(height: 8),

                            // Body
                            Text.rich(
                              TextSpan(
                                style: FoamText.bodyMd(
                                  color: AppColors.onSurfaceVariant,
                                ),
                                children: [
                                  TextSpan(
                                    text: effectiveEmail.isNotEmpty
                                        ? 'We sent a 6-digit confirmation code to '
                                        : 'Enter the 6-digit verification code sent to your email.',
                                  ),
                                  if (effectiveEmail.isNotEmpty)
                                    TextSpan(
                                      text: effectiveEmail,
                                      style: FoamText.bodyMd(
                                        color: AppColors.onSurface,
                                      ).copyWith(fontWeight: FontWeight.w600),
                                    ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 32),

                            // 6-digit OTP row
                            _OtpInput(controllers: controllers),
                            const SizedBox(height: 24),

                            // Resend action
                            Center(
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 6,
                                children: [
                                  Text(
                                    'Didn\'t receive a code?',
                                    style: FoamText.bodyMd(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                  if (resending)
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 2,
                                      ),
                                      child: SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    )
                                  else
                                    GestureDetector(
                                      onTap: () => _handleResend(effectiveEmail),
                                      behavior: HitTestBehavior.opaque,
                                      child: Text(
                                        'Resend Code',
                                        style: FoamText.labelMd(
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Primary CTA
                            _buildPrimaryButton(
                              onPressed: () => _handleVerify(effectiveEmail),
                              label: widget.isForgotPassword
                                  ? 'Continue to Reset'
                                  : 'Verify Account',
                            ),
                            const SizedBox(height: 24),

                            // Footer
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              children: [
                                Text(
                                  'Don\'t have an account?',
                                  style: FoamText.bodyMd(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => Navigator.of(context)
                                      .pushNamed(SignUpPage0.id),
                                  behavior: HitTestBehavior.opaque,
                                  child: Text(
                                    'Sign Up',
                                    style: FoamText.labelMd(
                                      color: AppColors.primary,
                                    ),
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackButton() {
    return Material(
      color: AppColors.surfaceContainerLow,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => Navigator.of(context).pop(),
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: Icon(
              Icons.arrow_back,
              size: 20,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryButton({
    required VoidCallback onPressed,
    required String label,
  }) {
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        borderRadius: FoamRadius.allMd,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: AppColors.primaryGradient,
            ),
            borderRadius: FoamRadius.allMd,
          ),
          child: InkWell(
            borderRadius: FoamRadius.allMd,
            onTap: loading ? null : onPressed,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      label,
                      style: FoamText.labelLg(color: Colors.white),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Minimalist calm 6-box OTP input bound to the shared [controllers].
class _OtpInput extends StatefulWidget {
  const _OtpInput({required this.controllers});

  final List<TextEditingController> controllers;

  @override
  State<_OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<_OtpInput> {
  late final List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _focusNodes = List.generate(widget.controllers.length, (index) {
      final node = FocusNode();
      node.addListener(_onFocusChange);
      return node;
    });
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final node in _focusNodes) {
      node.removeListener(_onFocusChange);
      node.dispose();
    }
    super.dispose();
  }

  void _handleChanged(int index, String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.isEmpty) {
      widget.controllers[index].text = '';
      return;
    }

    if (digits.length == 1) {
      if (widget.controllers[index].text != digits) {
        widget.controllers[index].text = digits;
      }
      if (index < widget.controllers.length - 1) {
        _focusNodes[index + 1].requestFocus();
      }
      return;
    }

    // Paste / fast typing: spread digits across the remaining boxes.
    var i = index;
    for (final ch in digits.split('')) {
      if (i >= widget.controllers.length) break;
      widget.controllers[i].text = ch;
      i++;
    }
    final last = (i - 1).clamp(0, widget.controllers.length - 1);
    _focusNodes[last].requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < widget.controllers.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: _buildBox(i),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBox(int index) {
    final focused = _focusNodes[index].hasFocus;
    return Focus(
      canRequestFocus: false,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace &&
            widget.controllers[index].text.isEmpty &&
            index > 0) {
          _focusNodes[index - 1].requestFocus();
        }
        return KeyEventResult.ignored;
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: focused
              ? AppColors.surfaceContainerLowest
              : AppColors.surfaceContainerLow,
          borderRadius: FoamRadius.allMd,
          border: Border.all(
            color: focused ? AppColors.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: Center(
          child: TextField(
            controller: widget.controllers[index],
            focusNode: _focusNodes[index],
            onChanged: (value) => _handleChanged(index, value),
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            cursorColor: AppColors.primary,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
            ],
            style: FoamText.titleLg(color: AppColors.onSurface),
            decoration: InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              hintText: '0',
              hintStyle: FoamText.titleLg(color: AppColors.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }
}
