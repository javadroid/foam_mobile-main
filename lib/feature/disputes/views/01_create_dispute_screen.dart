import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/core/services/upload_service.dart';
import 'package:foam_mobile/feature/disputes/controller/dispute_provider.dart';
import 'package:foam_mobile/feature/disputes/views/my_disputes_screen.dart';
import 'package:foam_mobile/utils/values.dart';

/// Universal dispute form: reachable from every role, with optional context
/// links (order / service job / payment) passed in via [DisputeContext].
class CreateDisputeScreen extends StatefulWidget {
  static const String id = '/disputes/create';

  final String? orderId;
  final String? serviceRequestId;
  final String? serviceJobId;
  final String? againstUserId;
  final String? againstUserName;
  final String? paymentRef;
  final double? amount;

  const CreateDisputeScreen({
    super.key,
    this.orderId,
    this.serviceRequestId,
    this.serviceJobId,
    this.againstUserId,
    this.againstUserName,
    this.paymentRef,
    this.amount,
  });

  @override
  State<CreateDisputeScreen> createState() => _CreateDisputeScreenState();
}

class _DisputeCategoryOption {
  final String value;
  final String label;
  final IconData icon;

  const _DisputeCategoryOption(this.value, this.label, this.icon);
}

const List<_DisputeCategoryOption> _categories = [
  _DisputeCategoryOption('SERVICE_JOB', 'Service job', Icons.work_outline_rounded),
  _DisputeCategoryOption('ORDER', 'Order', Icons.receipt_long_outlined),
  _DisputeCategoryOption('PAYMENT', 'Payment', Icons.payments_outlined),
  _DisputeCategoryOption('WALLET', 'Wallet', Icons.account_balance_wallet_outlined),
  _DisputeCategoryOption('WITHDRAWAL', 'Withdrawal', Icons.atm_outlined),
  _DisputeCategoryOption('OTHER', 'Other', Icons.more_horiz_rounded),
];

class _CreateDisputeScreenState extends State<CreateDisputeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _detailsController = TextEditingController();
  final _amountController = TextEditingController();
  final _paymentRefController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String _category = 'SERVICE_JOB';
  final List<File> _evidenceFiles = [];
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    if (widget.amount != null) {
      _amountController.text = widget.amount!.toStringAsFixed(2);
    }
    if (widget.paymentRef != null) {
      _paymentRefController.text = widget.paymentRef!;
    }
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _detailsController.dispose();
    _amountController.dispose();
    _paymentRefController.dispose();
    super.dispose();
  }

  Future<void> _pickEvidence() async {
    if (_evidenceFiles.length >= 5) {
      _showMessage('You can attach up to 5 files');
      return;
    }
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (picked == null) return;
    setState(() => _evidenceFiles.add(File(picked.path)));
  }

  Future<List<String>> _uploadEvidence() async {
    if (_evidenceFiles.isEmpty) return [];
    setState(() => _isUploading = true);
    final urls = <String>[];
    for (final file in _evidenceFiles) {
      final url = await UploadService.uploadImage(file);
      if (url != null) urls.add(url);
    }
    setState(() => _isUploading = false);
    return urls;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = Provider.of<DisputeProvider>(context, listen: false);
    final evidence = await _uploadEvidence();
    if (!mounted) return;

    if (_evidenceFiles.isNotEmpty && evidence.isEmpty) {
      _showMessage('Evidence upload failed. Please retry or remove the files.');
      return;
    }

    final amount = double.tryParse(_amountController.text.trim());
    final created = await provider.createDispute(
      category: _category,
      subject: _subjectController.text.trim(),
      details: _detailsController.text.trim(),
      evidenceUrls: evidence,
      againstUserId: widget.againstUserId,
      orderId: widget.orderId,
      serviceRequestId: widget.serviceRequestId,
      serviceJobId: widget.serviceJobId,
      paymentRef: _paymentRefController.text.trim().isEmpty
          ? widget.paymentRef
          : _paymentRefController.text.trim(),
      amount: amount,
    );

    if (!mounted) return;
    if (created != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Dispute ${created.disputeNumber} submitted'),
          backgroundColor: AppColors.primary,
        ),
      );
      Navigator.pushReplacementNamed(context, MyDisputesScreen.id);
    } else {
      _showMessage(provider.errorMessage ?? 'Could not submit your dispute');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  InputDecoration _fieldDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: FoamText.labelMd(color: AppColors.onSurfaceVariant),
      hintStyle: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
      filled: true,
      fillColor: AppColors.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: FoamRadius.allMd,
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: FoamRadius.allMd,
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: FoamRadius.allMd,
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: FoamRadius.allMd,
        borderSide: BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: FoamRadius.allMd,
        borderSide: BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DisputeProvider>(context);
    final isBusy = provider.isSubmitting || _isUploading;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0.5,
        leading: IconButton(
          icon: Icon(AppIcons.back, color: AppColors.onSurface, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Raise a Dispute',
          style: FoamText.titleLg(color: AppColors.onSurface),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Tell us what happened',
                style: FoamText.headlineMd(color: AppColors.onSurface),
              ),
              const SizedBox(height: 4),
              Text(
                'Our admin team reviews every dispute and keeps you updated on its status.',
                style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 20),

              // Category
              Text('Category',
                  style: FoamText.labelMd(color: AppColors.onSurfaceVariant)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _categories.map((option) {
                  final selected = _category == option.value;
                  return ChoiceChip(
                    label: Text(option.label),
                    avatar: Icon(
                      option.icon,
                      size: 16,
                      color: selected
                          ? AppColors.onPrimary
                          : AppColors.onSurfaceVariant,
                    ),
                    selected: selected,
                    showCheckmark: false,
                    labelStyle: FoamText.labelMd(
                      color: selected
                          ? AppColors.onPrimary
                          : AppColors.onSurface,
                    ),
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surfaceContainerLowest,
                    side: BorderSide(color: AppColors.outlineVariant),
                    onSelected: (_) => setState(() => _category = option.value),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Context summary
              if (widget.againstUserName != null ||
                  widget.serviceJobId != null ||
                  widget.orderId != null ||
                  widget.serviceRequestId != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: FoamRadius.all,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Regarding',
                          style: FoamText.labelMd(color: AppColors.primary)),
                      const SizedBox(height: 6),
                      if (widget.againstUserName != null)
                        _contextRow(AppIcons.person, widget.againstUserName!),
                      if (widget.serviceJobId != null)
                        _contextRow(AppIcons.jobs, 'Job ${_shortId(widget.serviceJobId!)}'),
                      if (widget.serviceRequestId != null)
                        _contextRow(AppIcons.requests,
                            'Request ${_shortId(widget.serviceRequestId!)}'),
                      if (widget.orderId != null)
                        _contextRow(AppIcons.orders, 'Order ${_shortId(widget.orderId!)}'),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Subject
              TextFormField(
                controller: _subjectController,
                textCapitalization: TextCapitalization.sentences,
                decoration: _fieldDecoration('Subject',
                    hint: 'Short title, e.g. "Provider did not arrive"'),
                style: FoamText.bodyLg(color: AppColors.onSurface),
                validator: (value) {
                  if (value == null || value.trim().length < 3) {
                    return 'Please enter a subject (at least 3 characters)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Details
              TextFormField(
                controller: _detailsController,
                maxLines: 6,
                minLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: _fieldDecoration('What happened?',
                    hint: 'Describe the issue with as much detail as possible'),
                style: FoamText.bodyLg(color: AppColors.onSurface),
                validator: (value) {
                  if (value == null || value.trim().length < 10) {
                    return 'Please describe the issue (at least 10 characters)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: _fieldDecoration('Amount (₦, optional)'),
                      style: FoamText.bodyLg(color: AppColors.onSurface),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _paymentRefController,
                      decoration: _fieldDecoration('Payment ref (optional)'),
                      style: FoamText.bodyLg(color: AppColors.onSurface),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Evidence
              Row(
                children: [
                  Expanded(
                    child: Text('Evidence (optional)',
                        style: FoamText.labelMd(
                            color: AppColors.onSurfaceVariant)),
                  ),
                  Text('${_evidenceFiles.length}/5',
                      style: FoamText.labelSm(
                          color: AppColors.onSurfaceVariant)),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ..._evidenceFiles.asMap().entries.map((entry) {
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: FoamRadius.allSm,
                          child: Image.file(
                            entry.value,
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: GestureDetector(
                            onTap: () => setState(
                                () => _evidenceFiles.removeAt(entry.key)),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: AppColors.error,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(AppIcons.close,
                                  size: 12, color: AppColors.onError),
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                  InkWell(
                    onTap: _pickEvidence,
                    borderRadius: FoamRadius.allSm,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: FoamRadius.allSm,
                        border: Border.all(
                          color: AppColors.outlineVariant,
                          style: BorderStyle.solid,
                        ),
                      ),
                      child: Icon(Icons.add_photo_alternate_outlined,
                          color: AppColors.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: isBusy ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor:
                        AppColors.primary.withOpacity(0.5),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: FoamRadius.allMd),
                  ),
                  child: isBusy
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(AppIcons.send,
                                size: 18, color: AppColors.onPrimary),
                            const SizedBox(width: 8),
                            Text('Submit Dispute',
                                style: FoamText.labelLg(
                                    color: AppColors.onPrimary)),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  _isUploading
                      ? 'Uploading evidence…'
                      : 'Submitting is reviewed by Foam admins.',
                  style: FoamText.labelSm(color: AppColors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contextRow(IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FoamText.bodyMd(color: AppColors.onSurface)),
          ),
        ],
      ),
    );
  }

  String _shortId(String id) =>
      id.length > 8 ? id.substring(0, 8).toUpperCase() : id.toUpperCase();
}
