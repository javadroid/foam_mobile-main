import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/core/services/location_service.dart';
import 'package:foam_mobile/feature/service_provider/controller/service_provider_provider.dart';
import 'package:foam_mobile/feature/vendor/models/vendor_models.dart';
import 'package:foam_mobile/utils/values.dart';

/// Management screen where a service provider edits their business profile,
/// coverage areas, availability schedule and payout details.
class SPManageProfileScreen extends StatefulWidget {
  static const String id = '/service_provider/manage-profile';

  const SPManageProfileScreen({super.key});

  @override
  State<SPManageProfileScreen> createState() => _SPManageProfileScreenState();
}

class _SPManageProfileScreenState extends State<SPManageProfileScreen> {
  final _businessName = TextEditingController();
  final _description = TextEditingController();
  final _monFri = TextEditingController(text: '8:00 AM – 6:00 PM');
  final _sat = TextEditingController(text: '9:00 AM – 4:00 PM');
  final _sun = TextEditingController(text: 'Closed');
  final _bankAccountNumber = TextEditingController();
  final _bankAccountName = TextEditingController();

  List<Map<String, dynamic>> _coverageAreas = [];
  List<PaystackBankModel> _banks = [];
  String? _bankCode;
  bool _initialized = false;
  bool _saving = false;
  bool _resolving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = context.read<ServiceProviderProvider>();
      if (provider.profile == null) await provider.fetchProfile();
      final banks = await provider.fetchPaystackBanks();
      if (!mounted) return;
      setState(() {
        _banks = banks;
        _hydrate(provider);
      });
    });
  }

  void _hydrate(ServiceProviderProvider provider) {
    if (_initialized) return;
    final profile = provider.profile;
    if (profile == null) return;

    _businessName.text = profile.businessName;
    _description.text = profile.description ?? '';
    _bankAccountNumber.text = profile.bankAccountNumber ?? '';
    _bankAccountName.text = profile.bankAccountName ?? '';
    _bankCode = profile.bankCode;

    final hours = profile.operatingHours ?? const <String, dynamic>{};
    if (hours['monFri']?.toString().trim().isNotEmpty == true) {
      _monFri.text = hours['monFri'].toString();
    }
    if (hours['sat']?.toString().trim().isNotEmpty == true) {
      _sat.text = hours['sat'].toString();
    }
    if (hours['sun']?.toString().trim().isNotEmpty == true) {
      _sun.text = hours['sun'].toString();
    }

    _coverageAreas = [
      {
        'label': hours['primaryLabel']?.toString() ?? 'Primary area',
        'latitude': profile.coverageLatitude,
        'longitude': profile.coverageLongitude,
        'radiusKm': profile.coverageRadiusKm,
      },
      ...profile.extraCoverageAreas,
    ];
    _initialized = true;
  }

  @override
  void dispose() {
    _businessName.dispose();
    _description.dispose();
    _monFri.dispose();
    _sat.dispose();
    _sun.dispose();
    _bankAccountNumber.dispose();
    _bankAccountName.dispose();
    super.dispose();
  }

  void _showSnack(String msg, {bool isError = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? AppIcons.error : AppIcons.accepted,
              color: AppColors.onPrimary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(msg, style: FoamText.labelMd(color: AppColors.onPrimary))),
          ],
        ),
        backgroundColor: isError ? AppColors.error : AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allSm),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _detectLocation(int index) async {
    final result = await LocationService.autoDetectLocation();
    if (!mounted || result == null) return;
    setState(() {
      _coverageAreas[index]['latitude'] = result.latitude;
      _coverageAreas[index]['longitude'] = result.longitude;
      _coverageAreas[index]['label'] = result.formattedAddress;
    });
    _showSnack('Coverage location updated');
  }

  Future<void> _resolveAccount() async {
    final provider = context.read<ServiceProviderProvider>();
    final account = _bankAccountNumber.text.trim();
    if (_bankCode == null || account.length < 6) {
      _showSnack('Select a bank and enter a valid account number', isError: true);
      return;
    }
    setState(() => _resolving = true);
    final name = await provider.resolvePaystackAccount(
      accountNumber: account,
      bankCode: _bankCode!,
    );
    if (!mounted) return;
    setState(() {
      _resolving = false;
      if (name != null) _bankAccountName.text = name;
    });
    _showSnack(
      name != null ? 'Account verified: $name' : (provider.lastResolveError ?? 'Could not verify account'),
      isError: name == null,
    );
  }

  Future<void> _save() async {
    final provider = context.read<ServiceProviderProvider>();
    final name = _businessName.text.trim();
    if (name.isEmpty) {
      _showSnack('Business name is required', isError: true);
      return;
    }

    if (_coverageAreas.isEmpty) {
      _showSnack('Add a coverage area first', isError: true);
      return;
    }
    final primary = _coverageAreas.first;
    setState(() => _saving = true);

    final ok = await provider.updateProfile(
      businessName: name,
      description: _description.text.trim(),
      coverageLatitude: (primary['latitude'] as num?)?.toDouble(),
      coverageLongitude: (primary['longitude'] as num?)?.toDouble(),
      coverageRadiusKm: (primary['radiusKm'] as num?)?.toDouble(),
      operatingHours: {
        'monFri': _monFri.text.trim(),
        'sat': _sat.text.trim(),
        'sun': _sun.text.trim(),
        'primaryLabel': primary['label'],
        'coverageAreas': _coverageAreas.length > 1 ? _coverageAreas.sublist(1) : <Map<String, dynamic>>[],
      },
      bankName: _selectedBankName,
      bankCode: _bankCode,
      bankAccountNumber: _bankAccountNumber.text.trim(),
      bankAccountName: _bankAccountName.text.trim(),
    );

    if (!mounted) return;
    setState(() => _saving = false);
    _showSnack(
      ok ? 'Profile updated successfully' : (provider.errorMessage ?? 'Failed to update profile'),
      isError: !ok,
    );
  }

  String? get _selectedBankName {
    for (final b in _banks) {
      if (b.code == _bankCode) return b.name;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ServiceProviderProvider>();
    if (!_initialized && provider.profile != null) _hydrate(provider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: Icon(AppIcons.back, color: AppColors.onSurface, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Business profile',
                    style: FoamText.headlineMd(color: AppColors.primary),
                  ),
                ],
              ),
            ),
            Expanded(
              child: !_initialized
                  ? Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionTitle('Business details'),
                          _field(label: 'Business name', controller: _businessName, hint: 'e.g. Sparkle Home Cleaning'),
                          const SizedBox(height: 12),
                          _field(
                            label: 'About your service',
                            controller: _description,
                            hint: 'Describe your specialties…',
                            maxLines: 3,
                          ),
                          const SizedBox(height: 28),

                          _sectionTitle('Coverage'),
                          _coverageSection(),
                          const SizedBox(height: 28),

                          _sectionTitle('Working hours'),
                          _field(label: 'Monday – Friday', controller: _monFri, hint: '8:00 AM – 6:00 PM'),
                          const SizedBox(height: 12),
                          _field(label: 'Saturday', controller: _sat, hint: '9:00 AM – 4:00 PM'),
                          const SizedBox(height: 12),
                          _field(label: 'Sunday', controller: _sun, hint: 'Closed'),
                          const SizedBox(height: 28),

                          _sectionTitle('Payout details'),
                          _bankField(),
                          const SizedBox(height: 12),
                          _field(
                            label: 'Account number',
                            controller: _bankAccountNumber,
                            keyboardType: TextInputType.number,
                            hint: '0123456789',
                          ),
                          const SizedBox(height: 12),
                          _field(
                            label: 'Account name',
                            controller: _bankAccountName,
                            hint: 'Resolved account name',
                            suffix: _resolving
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    ),
                                  )
                                : IconButton(
                                    onPressed: _resolveAccount,
                                    icon: Icon(AppIcons.verified, size: 18, color: AppColors.primary),
                                  ),
                          ),
                        ],
                      ),
                    ),
            ),
            if (_initialized)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: _saveButton(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(text, style: FoamText.titleMd(color: AppColors.onSurface)),
    );
  }

  Widget _coverageSection() {
    if (_coverageAreas.isEmpty) {
      return Text(
        'No coverage area set yet.',
        style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
      );
    }
    final primary = _coverageAreas.first;
    final radius = (primary['radiusKm'] as num?)?.toDouble() ?? 5.0;
    final label = primary['label']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: FoamRadius.allLg,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.12),
                  ),
                ),
                Icon(AppIcons.location, size: 22, color: AppColors.primary),
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(AppIcons.location, size: 12, color: AppColors.primary),
                        const SizedBox(width: 4),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 180),
                          child: Text(
                            label.isNotEmpty ? label : 'Primary area',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FoamText.labelMd(color: AppColors.onSurface),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _coverageAreas.length; i++)
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 120),
                        child: Text(
                          (_coverageAreas[i]['label']?.toString().isNotEmpty ?? false)
                              ? _coverageAreas[i]['label'].toString()
                              : 'Area ${i + 1}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FoamText.labelMd(color: AppColors.onSurface),
                        ),
                      ),
                      if (i > 0)
                        GestureDetector(
                          onTap: () => setState(() => _coverageAreas.removeAt(i)),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Icon(AppIcons.close, size: 14, color: AppColors.onSurfaceVariant),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: () {
              setState(() {
                _coverageAreas.add({
                  'label': 'Additional area',
                  'latitude': primary['latitude'],
                  'longitude': primary['longitude'],
                  'radiusKm': 5.0,
                });
              });
            },
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: Icon(AppIcons.add, size: 16, color: AppColors.primary),
            label: Text('Add coverage area', style: FoamText.labelMd(color: AppColors.primary)),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Coverage radius',
                  style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                ),
              ),
              Text(
                '${radius.toStringAsFixed(0)} km',
                style: FoamText.monoMd(color: AppColors.primary),
              ),
              TextButton(
                onPressed: () => _detectLocation(0),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text('Use GPS', style: FoamText.labelMd(color: AppColors.primary)),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: AppColors.outlineVariant,
              thumbColor: AppColors.primary,
              overlayColor: AppColors.primary.withValues(alpha: 0.12),
              trackHeight: 3,
            ),
            child: Slider(
              value: radius.clamp(1.0, 50.0),
              min: 1.0,
              max: 50.0,
              divisions: 49,
              onChanged: (val) => setState(() => primary['radiusKm'] = val),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bankField() {
    final hasCurrent = _bankCode != null && _banks.any((b) => b.code == _bankCode);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Bank', style: FoamText.labelMd(color: AppColors.onSurfaceVariant)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: FoamRadius.allLg,
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: hasCurrent ? _bankCode : null,
              hint: Text('Select your bank', style: FoamText.bodyMd(color: AppColors.onSurfaceVariant)),
              dropdownColor: AppColors.surfaceContainerLowest,
              icon: Icon(AppIcons.expandMore, color: AppColors.onSurfaceVariant),
              items: _banks
                  .map((b) => DropdownMenuItem(
                        value: b.code,
                        child: Text(b.name, style: FoamText.bodyLg(color: AppColors.onSurface)),
                      ))
                  .toList(),
              onChanged: (val) => setState(() => _bankCode = val),
            ),
          ),
        ),
      ],
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    String? hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    Widget? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: FoamText.labelMd(color: AppColors.onSurfaceVariant)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: FoamRadius.allLg,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines,
            style: FoamText.bodyLg(color: AppColors.onSurface),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
              border: InputBorder.none,
              isDense: true,
              suffixIcon: suffix,
            ),
          ),
        ),
      ],
    );
  }

  Widget _saveButton() {
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: FilledButton(
        onPressed: _saving ? null : _save,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
        ),
        child: _saving
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary),
              )
            : Text('Save changes', style: FoamText.labelLg(color: AppColors.onPrimary)),
      ),
    );
  }
}
