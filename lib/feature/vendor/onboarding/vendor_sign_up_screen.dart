import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/core/services/notification_service.dart';
import 'package:foam_mobile/core/services/socket_service.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/authentication/view/login_pages/log_in.dart';
import 'package:foam_mobile/feature/vendor/onboarding/vendor_documents_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/message_handler.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

class VendorSignUpScreen extends StatefulWidget {
  static const String id = '/vendor_sign_up';

  const VendorSignUpScreen({super.key});

  @override
  State<VendorSignUpScreen> createState() => _VendorSignUpScreenState();
}

class _VendorSignUpScreenState extends State<VendorSignUpScreen> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();

  final _businessNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _businessNameController.dispose();
    _ownerNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleSaveDraft() {
    MyMessageHandler.showSnackBar(
        _scaffoldKey, "Draft saved. You can continue anytime.");
  }

  Future<void> _handleSignUp() async {
    final businessName = _businessNameController.text.trim();
    final ownerName = _ownerNameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;

    if (businessName.isEmpty) {
      MyMessageHandler.showSnackBar(
          _scaffoldKey, "Please enter your business name");
      return;
    }
    if (ownerName.isEmpty) {
      MyMessageHandler.showSnackBar(
          _scaffoldKey, "Please enter the owner's full name");
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      MyMessageHandler.showSnackBar(
          _scaffoldKey, "Please enter a valid email address");
      return;
    }
    if (phone.isEmpty) {
      MyMessageHandler.showSnackBar(
          _scaffoldKey, "Please enter your phone number");
      return;
    }
    if (password.length < 6) {
      MyMessageHandler.showSnackBar(
          _scaffoldKey, "Password must be at least 6 characters");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final names = ownerName.split(' ');
      final firstName = names.first;
      final lastName = names.length > 1 ? names.sublist(1).join(' ') : 'Vendor';

      // Call the backend registration endpoint with role: VENDOR
      final res = await http
          .post(
            Uri.parse("${Constants.url}/api/auth/register"),
            headers: {
              "Accept": "application/json",
              "Content-Type": "application/json",
            },
            body: jsonEncode({
              "firstName": firstName,
              "lastName": lastName,
              "email": email,
              "phone": phone.startsWith('+234')
                  ? phone
                  : phone.startsWith('0')
                      ? '+234${phone.substring(1)}'
                      : '+234$phone',
              "password": password,
              "businessName": businessName,
              "role": "VENDOR",
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(res.body);

      if (res.statusCode == 200 || res.statusCode == 201) {
        if (data['token'] != null) {
          HiveClass.insertToken(data['token']);
        }
        if (data['user']?['id'] != null) {
          NotificationService.registerUser(data['user']['id']);
          SocketService.connect();
        }

        if (!mounted) return;

        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        authProvider.fillAuth(
          firstName,
          lastName,
          '',
          email,
          phone,
          role: 'VENDOR',
          businessName: businessName,
          vendorStatus: 'PENDING',
        );

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const VendorDocumentsScreen(),
          ),
        );
      } else {
        final errorMsg = data['error'] ??
            data['message'] ??
            'Registration failed. Please check your details.';
        if (!mounted) return;
        MyMessageHandler.showSnackBar(_scaffoldKey, errorMsg.toString());
      }
    } catch (e) {
      if (!mounted) return;
      MyMessageHandler.showSnackBar(
        _scaffoldKey,
        "Unable to connect to the server. Please check your internet connection.",
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      key: _scaffoldKey,
      child: Scaffold(
        backgroundColor: AppColors.surfaceContainerLowest,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 20.0,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 40.0,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header row
                        Row(
                          children: [
                            if (Navigator.canPop(context))
                              GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceContainerLow,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.arrow_back,
                                    size: 20,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              )
                            else
                              const SizedBox(width: 40),
                            const Spacer(),
                            TextButton(
                              onPressed: _handleSaveDraft,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 4),
                                minimumSize: Size.zero,
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                foregroundColor: AppColors.primary,
                              ),
                              child: Text(
                                'Save Draft',
                                style: FoamText.labelMd(
                                    color: AppColors.primary),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Heading block
                        Text(
                          'FOAM FOR BUSINESS',
                          style: FoamText.labelMd(
                            color: AppColors.primary,
                          ).copyWith(letterSpacing: 1.2),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Create vendor account',
                          style: FoamText.displayLgMobile(
                              color: AppColors.onSurface),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Run your laundry stores on Foam. We'll verify your business before you go live.",
                          style: FoamText.bodyMd(
                              color: AppColors.onSurfaceVariant),
                        ),
                        const SizedBox(height: 24),

                        // Business Name
                        _buildLabel('Business Name'),
                        const SizedBox(height: 8),
                        _buildInputField(
                          hint: 'e.g. Crisp & Clean Laundry',
                          controller: _businessNameController,
                        ),
                        const SizedBox(height: 16),

                        // Owner Full Name
                        _buildLabel('Owner Full Name'),
                        const SizedBox(height: 8),
                        _buildInputField(
                          hint: 'Owner\'s full name',
                          controller: _ownerNameController,
                        ),
                        const SizedBox(height: 16),

                        // Email Address
                        _buildLabel('Email Address'),
                        const SizedBox(height: 8),
                        _buildInputField(
                          hint: 'you@example.com',
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 16),

                        // Phone Number
                        _buildLabel('Phone Number'),
                        const SizedBox(height: 8),
                        _buildPhoneField(),
                        const SizedBox(height: 16),

                        // Password
                        _buildLabel('Password'),
                        const SizedBox(height: 8),
                        _buildPasswordField(),

                        const Spacer(),
                        const SizedBox(height: 32),

                        // Continue Button
                        GestureDetector(
                          onTap: _isLoading ? null : _handleSignUp,
                          child: Container(
                            height: 54,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: FoamRadius.allMd,
                              gradient: LinearGradient(
                                colors: AppColors.primaryGradient,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: _isLoading
                                ? SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        AppColors.onPrimary,
                                      ),
                                    ),
                                  )
                                : Text(
                                    'Continue',
                                    style: FoamText.labelLg(
                                        color: AppColors.onPrimary),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Already a vendor? Log in
                        Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Already a vendor? ',
                                style: FoamText.bodyMd(
                                    color: AppColors.onSurfaceVariant),
                              ),
                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const LoginPage(),
                                    ),
                                  );
                                },
                                child: Text(
                                  'Log in',
                                  style: FoamText.labelMd(
                                      color: AppColors.primary),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: FoamText.labelMd(color: AppColors.onSurface),
    );
  }

  Widget _buildInputField({
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? trailing,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: FoamRadius.allMd,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              obscureText: obscureText,
              style: FoamText.bodyMd(color: AppColors.onSurface),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle:
                    FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing,
          ],
        ],
      ),
    );
  }

  Widget _buildPhoneField() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: FoamRadius.allMd,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Text(
            '+234',
            style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(width: 12),
          Container(
            width: 1,
            height: 20,
            color: AppColors.outlineVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              style: FoamText.bodyMd(color: AppColors.onSurface).copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                hintText: 'Phone number',
                hintStyle:
                    FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordField() {
    return _buildInputField(
      hint: 'At least 6 characters',
      controller: _passwordController,
      obscureText: _obscurePassword,
      trailing: GestureDetector(
        onTap: () => setState(
          () => _obscurePassword = !_obscurePassword,
        ),
        child: Icon(
          _obscurePassword
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          size: 20,
          color: AppColors.onSurfaceVariant,
        ),
      ),
    );
  }
}
