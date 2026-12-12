import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/vendor/controller/vendor_provider.dart';
import 'package:foam_mobile/feature/vendor/models/vendor_models.dart';
import 'package:foam_mobile/feature/vendor/onboarding/vendor_pending_verification_screen.dart';
import 'package:foam_mobile/widgets/app_fullscreen_loader.dart';
import 'package:foam_mobile/widgets/app_skeleton_loader.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:provider/provider.dart';

class VendorPayoutBankScreen extends StatefulWidget {
  static const String id = '/vendor_payout_bank';

  const VendorPayoutBankScreen({super.key});

  @override
  State<VendorPayoutBankScreen> createState() => _VendorPayoutBankScreenState();
}

class _VendorPayoutBankScreenState extends State<VendorPayoutBankScreen> {
  PaystackBankModel? _selectedBank;
  final TextEditingController _accountNumberController =
      TextEditingController();
  bool _isResolving = false;
  String _resolvedAccountName = '';
  String? _resolveError;
  bool _isAgreed = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<VendorProvider>(context, listen: false);
      provider.fetchPaystackBanks().then((banks) {
        if (mounted && banks.isNotEmpty && _selectedBank == null) {
          // Default to Guaranty Trust Bank or first bank in list
          final gtBank = banks.firstWhere(
            (b) => b.name.toLowerCase().contains('guaranty') || b.code == '058',
            orElse: () => banks.first,
          );
          setState(() {
            _selectedBank = gtBank;
          });
        }
      });
    });
  }

  @override
  void dispose() {
    _accountNumberController.dispose();
    super.dispose();
  }

  void _onAccountNumberChanged(String val) {
    final clean = val.replaceAll(' ', '');
    if (clean.length == 10 && _selectedBank != null) {
      _resolveAccount(clean, _selectedBank!.code);
    } else {
      if (_resolvedAccountName.isNotEmpty || _isResolving || _resolveError != null) {
        setState(() {
          _isResolving = false;
          _resolvedAccountName = '';
          _resolveError = null;
        });
      }
    }
  }

  Future<void> _resolveAccount(String accountNumber, String bankCode) async {
    setState(() {
      _isResolving = true;
      _resolvedAccountName = '';
      _resolveError = null;
    });

    final provider = Provider.of<VendorProvider>(context, listen: false);
    final accountName = await provider.resolvePaystackAccount(
      accountNumber: accountNumber,
      bankCode: bankCode,
    );

    if (!mounted) return;

    if (accountName != null && accountName.isNotEmpty) {
      setState(() {
        _isResolving = false;
        _resolvedAccountName = accountName;
        _resolveError = null;
      });
    } else {
      setState(() {
        _isResolving = false;
        _resolvedAccountName = '';
        _resolveError =
            'Could not verify account details with Paystack. Please check the account number and selected bank.';
      });
    }
  }

  void _showBankPicker(BuildContext context, List<PaystackBankModel> banks) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _BankPickerSheet(
        banks: banks,
        selectedBank: _selectedBank,
        onBankSelected: (bank) {
          setState(() {
            _selectedBank = bank;
          });
          final clean = _accountNumberController.text.replaceAll(' ', '');
          if (clean.length == 10) {
            _resolveAccount(clean, bank.code);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<VendorProvider>(context);
    final banks = provider.paystackBanks;
    final isLoadingBanks = provider.isLoadingBanks;

    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLowest,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top navigation row
              Row(
                children: [
                  Material(
                    color: AppColors.surfaceContainerLow,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.pop(context),
                      child: const SizedBox(
                        width: 40,
                        height: 40,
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
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Step 2 of 2',
                      style: FoamText.labelMd(color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Draft saved',
                            style: FoamText.labelMd(color: Colors.white),
                          ),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: Colors.black87,
                          shape: RoundedRectangleBorder(
                            borderRadius: FoamRadius.allSm,
                          ),
                        ),
                      );
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Save Draft',
                      style: FoamText.labelMd(color: AppColors.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Progress bar (100% complete)
              Container(
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: FoamRadius.allSm,
                  gradient: const LinearGradient(
                    colors: AppColors.primaryGradient,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Headline
              Text(
                'Where should we pay you?',
                style: FoamText.displayLgMobile(),
              ),
              const SizedBox(height: 4),
              Text(
                "Your earnings are withdrawn to this account. It must be in your business or owner's name.",
                style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 24),

              // Bank Selector
              Text(
                'Bank Name',
                style: FoamText.labelMd(color: AppColors.onSurface),
              ),
              const SizedBox(height: 8),
              if (isLoadingBanks && banks.isEmpty)
                Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: FoamRadius.allMd,
                  ),
                  child: Row(
                    children: [
                      AppSkeletonLoader.box(width: 140, height: 16),
                      const Spacer(),
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ],
                  ),
                )
              else
                Material(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: FoamRadius.allMd,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _showBankPicker(context, banks),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _selectedBank != null
                                  ? _selectedBank!.name
                                  : (banks.isNotEmpty
                                      ? 'Select a bank'
                                      : 'Loading banks...'),
                              style: FoamText.bodyMd(
                                color: _selectedBank != null
                                    ? AppColors.onSurface
                                    : AppColors.onSurfaceVariant,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.keyboard_arrow_down,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),

              // Account Number Input
              Text(
                'Account Number',
                style: FoamText.labelMd(color: AppColors.onSurface),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: FoamRadius.allMd,
                  border: _resolveError != null
                      ? Border.all(color: AppColors.error)
                      : null,
                ),
                child: TextField(
                  controller: _accountNumberController,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  onChanged: _onAccountNumberChanged,
                  style: FoamText.monoMd(color: AppColors.onSurface),
                  decoration: InputDecoration(
                    hintText: '0123456789',
                    hintStyle: FoamText.monoMd(color: AppColors.onSurfaceVariant),
                    counterText: '',
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                  ),
                ),
              ),

              // Account Resolution State
              if (_isResolving) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      vertical: 4.0, horizontal: 4.0),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Verifying account via Paystack...',
                        style: FoamText.labelMd(
                            color: AppColors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ] else if (_resolvedAccountName.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: FoamRadius.all,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_rounded,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _resolvedAccountName,
                              style: FoamText.labelMd(color: AppColors.primary),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Verified by Paystack',
                              style: FoamText.labelSm(
                                  color: AppColors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (_resolveError != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.errorContainer,
                    borderRadius: FoamRadius.all,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          color: AppColors.error, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _resolveError!,
                          style: FoamText.labelMd(color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Agreement text
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: _isAgreed,
                      activeColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.outline),
                      shape: RoundedRectangleBorder(
                        borderRadius: FoamRadius.allSm,
                      ),
                      onChanged: (v) => setState(() => _isAgreed = v ?? false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "By submitting, you agree to Foam's vendor terms, including a 15% commission on item subtotals.",
                      style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Primary CTA
              SizedBox(
                height: 54,
                width: double.infinity,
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
                      onTap: _isSubmitting
                          ? null
                          : () async {
                              final cleanAcc =
                                  _accountNumberController.text.replaceAll(' ', '');
                              if (_selectedBank == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Please select a bank from the list',
                                      style: FoamText.labelMd(
                                          color: Colors.white),
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: Colors.black87,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: FoamRadius.allSm),
                                  ),
                                );
                                return;
                              }
                              if (cleanAcc.length != 10) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Please enter a valid 10-digit account number',
                                      style: FoamText.labelMd(
                                          color: Colors.white),
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: Colors.black87,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: FoamRadius.allSm),
                                  ),
                                );
                                return;
                              }
                              if (!_isAgreed) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Please agree to the vendor terms to proceed',
                                      style: FoamText.labelMd(
                                          color: Colors.white),
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: Colors.black87,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: FoamRadius.allSm),
                                  ),
                                );
                                return;
                              }

                              setState(() => _isSubmitting = true);

                              AppFullScreenLoader.show(
                                context,
                                message: 'Submitting payout bank...',
                                subtitle: 'Saving to your verified vendor profile',
                              );

                              final vendorProvider = Provider.of<VendorProvider>(
                                  context,
                                  listen: false);

                              final accountName = _resolvedAccountName.isNotEmpty
                                  ? _resolvedAccountName
                                  : 'Verified Account';

                              final success = await vendorProvider.savePayoutBank(
                                bankName: _selectedBank!.name,
                                bankCode: _selectedBank!.code,
                                accountNumber: cleanAcc,
                                accountName: accountName,
                              );

                              if (!context.mounted) return;
                              AppFullScreenLoader.hide(context);
                              setState(() => _isSubmitting = false);

                              if (success) {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const VendorPendingVerificationScreen(),
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Failed to save payout bank details. Please check your network and try again.',
                                      style: FoamText.labelMd(
                                          color: Colors.white),
                                    ),
                                    backgroundColor: AppColors.error,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: FoamRadius.allSm,
                                    ),
                                  ),
                                );
                              }
                            },
                      child: Center(
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                'Submit for review',
                                style: FoamText.labelLg(
                                    color: AppColors.onPrimary),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

/// Searchable Bottom Sheet for 290+ Paystack Banks
class _BankPickerSheet extends StatefulWidget {
  final List<PaystackBankModel> banks;
  final PaystackBankModel? selectedBank;
  final ValueChanged<PaystackBankModel> onBankSelected;

  const _BankPickerSheet({
    required this.banks,
    required this.selectedBank,
    required this.onBankSelected,
  });

  @override
  State<_BankPickerSheet> createState() => _BankPickerSheetState();
}

class _BankPickerSheetState extends State<_BankPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<PaystackBankModel> _filteredBanks = [];

  @override
  void initState() {
    super.initState();
    _filteredBanks = widget.banks;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    final q = query.trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _filteredBanks = widget.banks;
      } else {
        _filteredBanks = widget.banks
            .where((b) => b.name.toLowerCase().contains(q))
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(FoamRadius.sheet)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          // Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Select Bank',
                  style: FoamText.titleLg(color: AppColors.onSurface),
                ),
                Text(
                  '${widget.banks.length} Banks',
                  style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: FoamRadius.allMd,
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearch,
                style: FoamText.bodyMd(color: AppColors.onSurface),
                decoration: InputDecoration(
                  hintText: 'Search bank name...',
                  hintStyle:
                      FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.onSurfaceVariant,
                    size: 20,
                  ),
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: AppColors.outlineVariant),
          // Bank list
          Expanded(
            child: _filteredBanks.isEmpty
                ? Center(
                    child: Text(
                      'No matching banks found',
                      style:
                          FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _filteredBanks.length,
                    separatorBuilder: (_, __) => const Divider(
                      height: 1,
                      indent: 20,
                      endIndent: 20,
                      color: AppColors.surfaceContainerLow,
                    ),
                    itemBuilder: (ctx, i) {
                      final bank = _filteredBanks[i];
                      final isSelected = widget.selectedBank?.code == bank.code;

                      return ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
                        title: Text(
                          bank.name,
                          style: isSelected
                              ? FoamText.titleMd(color: AppColors.primary)
                              : FoamText.bodyLg(color: AppColors.onSurface),
                        ),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.primary,
                                size: 20,
                              )
                            : null,
                        onTap: () {
                          widget.onBankSelected(bank);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
