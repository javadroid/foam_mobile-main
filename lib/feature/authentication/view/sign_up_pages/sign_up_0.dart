import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:foam_mobile/feature/authentication/controller/social_auth_service.dart';
import 'package:foam_mobile/feature/authentication/model/sign_up_model.dart';
import 'package:foam_mobile/feature/authentication/view/auth_pages/login_or_register_page.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:google_fonts/google_fonts.dart';

class SignUpPage0 extends StatefulWidget {
  final VoidCallback? onTap;

  const SignUpPage0({
    super.key,
    this.onTap,
  });

  static const String id = '/signup';

  @override
  State<SignUpPage0> createState() => _SignUpPage0State();
}

class _SignUpPage0State extends State<SignUpPage0> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();

  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _phoneNumberController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _loading = false;
  bool _isGoogleLoading = false;
  bool _isAppleLoading = false;

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneNumberController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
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
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _handleSignUp() async {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final phone = _phoneNumberController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (firstName.isEmpty) {
      _showError('Please enter your first name');
      return;
    }
    if (lastName.isEmpty) {
      _showError('Please enter your last name');
      return;
    }
    if (phone.isEmpty || phone.length < 10 || phone.length > 15) {
      _showError('Please enter a valid phone number (10-15 digits)');
      return;
    }
    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      _showError('Please enter a valid email address');
      return;
    }
    if (password.length < 8) {
      _showError('Password must be at least 8 characters');
      return;
    }
    if (password != confirmPassword) {
      _showError('Passwords do not match');
      return;
    }

    setState(() {
      _loading = true;
    });

    final bool isVerified = await SignUpModel.signUp(
      context,
      email,
      password,
      phone,
      _scaffoldKey,
    );

    if (!mounted) return;

    if (isVerified) {
      await SignUpModel.getStarted(
        context,
        firstName,
        lastName,
        phone,
        email,
        password,
        _scaffoldKey,
      );
    }

    if (mounted) {
      setState(() {
        _loading = false;
      });
    }
  }

  void _navigateToLogin() {
    if (widget.onTap != null) {
      widget.onTap!();
    } else {
      Navigator.of(context, rootNavigator: true).pushNamed(
        LoginOrRegisterPage.id,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      key: _scaffoldKey,
      child: Scaffold(
        backgroundColor: AppColors.surfaceContainerLowest,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 20.0,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Navigation & Step Pill
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildBackButton(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12.0,
                            vertical: 4.0,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Step 1 of 2',
                            style: FoamText.labelMd(color: AppColors.primary),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Progress Bar (50%)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Container(
                        height: 4,
                        width: double.infinity,
                        color: AppColors.surfaceContainer,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: 0.5,
                            heightFactor: 1,
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: AppColors.primaryGradient,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Headline
                    Text(
                      'Create Account',
                      style: FoamText.displayLgMobile(color: AppColors.onSurface),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Join Foam for fast, premium laundry pickup & delivery.',
                      style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                    ),

                    const SizedBox(height: 24),

                    // First & Last Name
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildField(
                            controller: _firstNameController,
                            label: 'First Name',
                            hint: 'e.g. Ada',
                            icon: Icons.person_outline,
                            textInputAction: TextInputAction.next,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildField(
                            controller: _lastNameController,
                            label: 'Last Name',
                            hint: 'e.g. Okafor',
                            icon: Icons.person_outline,
                            textInputAction: TextInputAction.next,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Phone Number
                    _buildField(
                      controller: _phoneNumberController,
                      label: 'Phone Number',
                      hint: '08012345678',
                      icon: Icons.call_outlined,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                    ),

                    const SizedBox(height: 16),

                    // Email Address
                    _buildField(
                      controller: _emailController,
                      label: 'Email Address',
                      hint: 'name@email.com',
                      icon: Icons.mail_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                    ),

                    const SizedBox(height: 16),

                    // Password
                    _buildField(
                      controller: _passwordController,
                      label: 'Password',
                      hint: 'At least 8 characters',
                      icon: Icons.lock_outline_rounded,
                      obscure: _obscurePassword,
                      isPassword: true,
                      textInputAction: TextInputAction.next,
                      onToggleVisibility: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),

                    const SizedBox(height: 16),

                    // Confirm Password
                    _buildField(
                      controller: _confirmPasswordController,
                      label: 'Confirm Password',
                      hint: 'Re-enter your password',
                      icon: Icons.lock_outline_rounded,
                      obscure: _obscureConfirm,
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                      onToggleVisibility: () {
                        setState(() {
                          _obscureConfirm = !_obscureConfirm;
                        });
                      },
                    ),

                    const SizedBox(height: 24),

                    // Primary CTA
                    Container(
                      width: double.infinity,
                      height: 54,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: AppColors.primaryGradient,
                        ),
                        borderRadius: FoamRadius.allMd,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: FoamRadius.allMd,
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: _loading ? null : _handleSignUp,
                          child: Center(
                            child: _loading
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : Text(
                                    'Continue',
                                    style: FoamText.labelLg(color: Colors.white),
                                  ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Social Section
                    Row(
                      children: [
                        const Expanded(
                          child: Divider(
                            color: AppColors.outlineVariant,
                            thickness: 1,
                            height: 1,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          'or sign up with',
                          style: FoamText.labelMd(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 16),
                        const Expanded(
                          child: Divider(
                            color: AppColors.outlineVariant,
                            thickness: 1,
                            height: 1,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: _buildSocialButton(
                            label: 'Google',
                            asset: 'assets/images/google.svg',
                            isLoading: _isGoogleLoading,
                            onTap: () async {
                              setState(() {
                                _isGoogleLoading = true;
                              });
                              await SocialAuthService.handleGoogleSignIn(
                                context,
                                _scaffoldKey,
                              );
                              if (mounted) {
                                setState(() {
                                  _isGoogleLoading = false;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildSocialButton(
                            label: 'Apple',
                            asset: 'assets/images/apple.svg',
                            isLoading: _isAppleLoading,
                            onTap: () async {
                              setState(() {
                                _isAppleLoading = true;
                              });
                              await SocialAuthService.handleAppleSignIn(
                                context,
                                _scaffoldKey,
                              );
                              if (mounted) {
                                setState(() {
                                  _isAppleLoading = false;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackButton() {
    return IconButton(
      onPressed: () {
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else {
          _navigateToLogin();
        }
      },
      icon: const Icon(
        Icons.arrow_back,
        color: AppColors.onSurfaceVariant,
        size: 20,
      ),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surfaceContainerLow,
        shape: const CircleBorder(),
      ),
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      padding: EdgeInsets.zero,
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    bool obscure = false,
    bool isPassword = false,
    VoidCallback? onToggleVisibility,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: FoamText.labelMd(color: AppColors.onSurface)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: FoamRadius.allMd,
          ),
          child: TextField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            style: FoamText.bodyMd(color: AppColors.onSurface),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 14.0,
              ),
              prefixIcon: Icon(
                icon,
                color: AppColors.onSurfaceVariant,
                size: 20,
              ),
              suffixIcon: isPassword
                  ? IconButton(
                      onPressed: onToggleVisibility,
                      icon: Icon(
                        obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: AppColors.onSurfaceVariant,
                        size: 20,
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSocialButton({
    required String label,
    required String asset,
    required bool isLoading,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.surfaceContainerLow,
      borderRadius: FoamRadius.allMd,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        child: SizedBox(
          height: 52,
          child: Center(
            child: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SvgPicture.asset(asset, height: 20, width: 20),
                      const SizedBox(width: 8),
                      Text(
                        label,
                        style: FoamText.labelLg(color: AppColors.onSurface),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
