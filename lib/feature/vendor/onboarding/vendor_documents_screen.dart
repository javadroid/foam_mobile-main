import 'dart:io';
import 'package:flutter/material.dart';
import 'package:foam_mobile/core/services/upload_service.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/models/vendor_models.dart';
import 'package:foam_mobile/feature/vendor/onboarding/vendor_payout_bank_screen.dart';
import 'package:foam_mobile/feature/vendor/widgets/vendor_ui_components.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class VendorDocumentsScreen extends StatefulWidget {
  static const String id = '/vendor_documents';

  const VendorDocumentsScreen({super.key});

  @override
  State<VendorDocumentsScreen> createState() => _VendorDocumentsScreenState();
}

class _VendorDocumentsScreenState extends State<VendorDocumentsScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;
  bool _isSubmitting = false;
  bool _isSavingDraft = false;

  String _formatFileSize(int bytes) {
    if (bytes <= 0) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  bool _isDocUploaded(VendorKycStatus kyc, String docType) {
    if (docType == 'CAC') return kyc.cacUploaded && kyc.cacFileName.isNotEmpty;
    if (docType == 'OWNER_ID') return kyc.ownerIdUploaded && kyc.ownerIdFileName.isNotEmpty;
    if (docType == 'ADDRESS') return kyc.proofOfAddressUploaded && kyc.proofOfAddressFileName.isNotEmpty;
    return false;
  }

  Future<void> _executePick(String docType, ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(source: source);
      if (file != null) {
        setState(() {
          _isUploading = true;
        });

        final length = await file.length();
        final sizeStr = _formatFileSize(length);
        final displayName = sizeStr.isNotEmpty ? '${file.name} · $sizeStr' : file.name;

        // Upload to backend Cloudinary service
        final uploadUrl = await UploadService.uploadImage(File(file.path));

        if (!mounted) return;
        final vendorProvider = Provider.of<VendorProvider>(context, listen: false);
        vendorProvider.setKycDocument(docType, displayName, url: uploadUrl);

        setState(() {
          _isUploading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              uploadUrl != null
                  ? '$displayName uploaded successfully'
                  : '$displayName attached',
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w500),
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: uploadUrl != null ? const Color(0xFF10B981) : Colors.black87,
            duration: const Duration(seconds: 2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error picking or uploading file: $e');
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to process file: $e',
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w500),
            ),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  void _showDocumentOptions(String docType, String docTitle) {
    final vendorProvider = Provider.of<VendorProvider>(context, listen: false);
    final isUploaded = _isDocUploaded(vendorProvider.kycStatus, docType);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Text(
                  isUploaded ? 'Update $docTitle' : 'Upload $docTitle',
                  style: GoogleFonts.dmSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: VendorColors.textMain,
                  ),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: VendorColors.primary),
                title: Text(
                  'Choose from Gallery',
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.w600,
                    color: VendorColors.textMain,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _executePick(docType, ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: VendorColors.primary),
                title: Text(
                  'Take a Photo',
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.w600,
                    color: VendorColors.textMain,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _executePick(docType, ImageSource.camera);
                },
              ),
              if (isUploaded)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  title: Text(
                    'Remove Document',
                    style: GoogleFonts.dmSans(
                      fontWeight: FontWeight.w600,
                      color: Colors.redAccent,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    vendorProvider.removeKycDocument(docType);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onSaveDraft() async {
    final vendorProvider = Provider.of<VendorProvider>(context, listen: false);
    setState(() {
      _isSavingDraft = true;
    });

    final success = await vendorProvider.saveOnboardingDraft(isFinalSubmit: false);

    if (!mounted) return;
    setState(() {
      _isSavingDraft = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Draft saved successfully.'
              : (vendorProvider.lastError ?? 'Draft saved locally.'),
          style: GoogleFonts.dmSans(fontWeight: FontWeight.w500),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: success ? const Color(0xFF10B981) : Colors.black87,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vendorProvider = Provider.of<VendorProvider>(context);
    final kyc = vendorProvider.kycStatus;

    final hasCac = kyc.cacUploaded && kyc.cacFileName.isNotEmpty;
    final hasOwnerId = kyc.ownerIdUploaded && kyc.ownerIdFileName.isNotEmpty;
    final hasAddress = kyc.proofOfAddressUploaded && kyc.proofOfAddressFileName.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLowest,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 20.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top navigation
                        Row(
                          children: [
                            Material(
                              color: AppColors.surfaceContainerLow,
                              shape: const CircleBorder(),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => Navigator.pop(context),
                                child: const SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Icon(
                                    Icons.arrow_back,
                                    size: 20,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryTint,
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: Text(
                                'Step 1 of 2',
                                style:
                                    FoamText.labelMd(color: AppColors.primary),
                              ),
                            ),
                            const SizedBox(width: 12),
                            TextButton(
                              onPressed: _isSavingDraft ? null : _onSaveDraft,
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(0, 0),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                foregroundColor: AppColors.primary,
                              ),
                              child: Text(
                                'Save Draft',
                                style:
                                    FoamText.labelMd(color: AppColors.primary),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Progress bar: Step 1 of 2 (50%)
                        Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainer,
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: 0.5,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: AppColors.primaryGradient,
                                ),
                                borderRadius: BorderRadius.circular(100),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Headline + supporting copy
                        Text(
                          'Verify your business',
                          style: FoamText.displayLgMobile(),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Upload clear photos or PDFs. Foam reviews every vendor before approval.',
                          style: FoamText.bodyMd(),
                        ),
                        const SizedBox(height: 24),

                        // CAC Registration
                        _buildDocItem(
                          title: 'CAC registration',
                          subtitle: hasCac
                              ? kyc.cacFileName
                              : 'Company or business name certificate',
                          isUploaded: hasCac,
                          onAction: () =>
                              _showDocumentOptions('CAC', 'CAC Registration'),
                        ),
                        const SizedBox(height: 12),

                        // Owner's ID
                        _buildDocItem(
                          title: "Owner's ID",
                          subtitle: hasOwnerId
                              ? kyc.ownerIdFileName
                              : 'NIN slip, Driver’s license, or Int’l passport',
                          isUploaded: hasOwnerId,
                          onAction: () =>
                              _showDocumentOptions('OWNER_ID', "Owner's ID"),
                        ),
                        const SizedBox(height: 12),

                        // Proof of address
                        _buildDocItem(
                          title: 'Proof of address',
                          subtitle: hasAddress
                              ? kyc.proofOfAddressFileName
                              : 'Utility bill or tenancy, last 3 months',
                          isUploaded: hasAddress,
                          onAction: () => _showDocumentOptions(
                              'ADDRESS', 'Proof of Address'),
                        ),

                        const Spacer(),
                        const SizedBox(height: 24),

                        // Primary CTA
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: AppColors.primaryGradient,
                              ),
                              borderRadius: FoamRadius.allMd,
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: FoamRadius.allMd,
                                onTap: (_isSubmitting || _isUploading)
                                    ? null
                                    : () async {
                                        if (!hasCac || !hasOwnerId) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Please upload your CAC registration and Owner\'s ID to proceed',
                                                style: GoogleFonts.dmSans(
                                                    fontWeight: FontWeight.w500),
                                              ),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              backgroundColor:
                                                  const Color(0xFFEF4444),
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(10)),
                                            ),
                                          );
                                          return;
                                        }

                                        setState(() {
                                          _isSubmitting = true;
                                        });

                                        final success =
                                            await vendorProvider.submitKyc();

                                        if (!mounted) return;
                                        setState(() {
                                          _isSubmitting = false;
                                        });

                                        if (!context.mounted) return;

                                        if (!success) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Failed to submit documents. Please verify your connection and try again.',
                                                style: GoogleFonts.dmSans(
                                                    fontWeight: FontWeight.w500),
                                              ),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              backgroundColor:
                                                  const Color(0xFFEF4444),
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(10)),
                                            ),
                                          );
                                          return;
                                        }

                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const VendorPayoutBankScreen(),
                                          ),
                                        );
                                      },
                                child: Center(
                                  child: (_isSubmitting || _isUploading)
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Text(
                                          'Continue',
                                          style: FoamText.labelLg(
                                              color: AppColors.onPrimary),
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDocItem({
    required String title,
    required String subtitle,
    required bool isUploaded,
    required VoidCallback onAction,
  }) {
    return Material(
      color: AppColors.surfaceContainerLow,
      borderRadius: FoamRadius.allXl,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onAction,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color:
                      isUploaded ? AppColors.primary : AppColors.primaryTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isUploaded ? Icons.check : Icons.add,
                  color: isUploaded ? AppColors.onPrimary : AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: FoamText.titleMd()),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: FoamText.bodyMd(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: isUploaded
                      ? AppColors.primaryTint
                      : AppColors.surfaceContainerLowest,
                  borderRadius: FoamRadius.all,
                ),
                child: Text(
                  isUploaded ? 'Uploaded' : 'Upload',
                  style: FoamText.labelMd(color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
