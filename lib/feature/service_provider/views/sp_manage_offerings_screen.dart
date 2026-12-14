import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/service_provider/controller/service_provider_provider.dart';
import 'package:foam_mobile/utils/values.dart';

/// Management screen where a service provider manages their service catalog:
/// add, edit, toggle availability and delete offerings with pricing.
class SPManageOfferingsScreen extends StatefulWidget {
  static const String id = '/service_provider/manage-offerings';

  const SPManageOfferingsScreen({super.key});

  @override
  State<SPManageOfferingsScreen> createState() => _SPManageOfferingsScreenState();
}

class _SPManageOfferingsScreenState extends State<SPManageOfferingsScreen> {
  static const _pricingUnits = ['per_job', 'per_hour', 'per_sqm'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ServiceProviderProvider>();
      if (provider.profile == null) provider.fetchProfile();
    });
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

  Future<void> _openEditor({ServiceOffering? existing}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: FoamRadius.allSheet),
      builder: (_) => _OfferingEditorSheet(
        existing: existing,
        pricingUnits: _pricingUnits,
        onSaved: (payload) async {
          final provider = context.read<ServiceProviderProvider>();
          if (existing == null) {
            return provider.addOffering(
              name: payload['name'] as String,
              description: payload['description'] as String?,
              priceRangeMin: payload['priceRangeMin'] as double,
              priceRangeMax: payload['priceRangeMax'] as double?,
              pricingUnit: payload['pricingUnit'] as String,
              estimatedHours: payload['estimatedHours'] as double?,
            );
          }
          return provider.updateOffering(
            id: existing.id,
            name: payload['name'] as String,
            description: payload['description'] as String?,
            priceRangeMin: payload['priceRangeMin'] as double,
            priceRangeMax: payload['priceRangeMax'] as double?,
            pricingUnit: payload['pricingUnit'] as String,
            estimatedHours: payload['estimatedHours'] as double?,
          );
        },
      ),
    );

    if (!mounted) return;
    final provider = context.read<ServiceProviderProvider>();
    if (saved == true) {
      _showSnack(existing == null ? 'Service added' : 'Service updated');
    } else if (saved == false) {
      _showSnack(provider.errorMessage ?? 'Could not save service', isError: true);
    }
  }

  Future<void> _toggleActive(ServiceOffering offering) async {
    final provider = context.read<ServiceProviderProvider>();
    final ok = await provider.updateOffering(id: offering.id, isActive: !offering.isActive);
    if (!mounted) return;
    _showSnack(
      ok
          ? (offering.isActive ? 'Service hidden from customers' : 'Service is now active')
          : (provider.errorMessage ?? 'Could not update service'),
      isError: !ok,
    );
  }

  Future<void> _delete(ServiceOffering offering) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allLg),
        title: Text('Delete service?', style: FoamText.titleLg(color: AppColors.onSurface)),
        content: Text(
          '"${offering.name}" will be removed from your catalog. This cannot be undone.',
          style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: FoamText.labelLg(color: AppColors.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete', style: FoamText.labelLg(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final provider = context.read<ServiceProviderProvider>();
    final ok = await provider.deleteOffering(offering.id);
    if (!mounted) return;
    _showSnack(
      ok ? 'Service deleted' : (provider.errorMessage ?? 'Could not delete service'),
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ServiceProviderProvider>();
    final offerings = provider.profile?.offerings ?? const <ServiceOffering>[];

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(AppIcons.back, color: AppColors.onSurface, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Services & pricing',
                        style: FoamText.headlineMd(color: AppColors.primary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Customers see these when requesting a quote',
                    style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: !provider.profileLoaded
                  ? Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : offerings.isEmpty
                      ? _emptyState()
                      : RefreshIndicator(
                          onRefresh: () => provider.fetchProfile(),
                          color: AppColors.primary,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                            itemCount: offerings.length,
                            itemBuilder: (ctx, i) => _offeringCard(offerings[i]),
                          ),
                        ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: SizedBox(
                height: 54,
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: provider.isLoading ? null : () => _openEditor(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
                  ),
                  icon: const Icon(AppIcons.add, size: 20),
                  label: Text(
                    'Add service',
                    style: FoamText.labelLg(color: AppColors.onPrimary),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        Icon(AppIcons.cleaningService, size: 54, color: AppColors.onSurfaceVariant),
        const SizedBox(height: 16),
        Center(child: Text('No services yet', style: FoamText.titleMd(color: AppColors.onSurfaceVariant))),
        const SizedBox(height: 6),
        Center(
          child: Text(
            'Add the services you offer with their prices so customers can book you.',
            textAlign: TextAlign.center,
            style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
          ),
        ),
      ],
    );
  }

  Widget _offeringCard(ServiceOffering offering) {
    final active = offering.isActive;
    final foreground = active ? AppColors.onSurface : AppColors.onSurfaceVariant;
    final hours = offering.estimatedHours;
    final meta = hours != null
        ? '≈ ${hours.toStringAsFixed(hours % 1 == 0 ? 0 : 1)} hrs'
        : offering.pricingUnit.replaceAll('_', ' ');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(offering.name, style: FoamText.titleLg(color: foreground)),
                    if (!active)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          'Paused',
                          style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
                        ),
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(AppIcons.expandMore, size: 20, color: AppColors.onSurfaceVariant),
                padding: EdgeInsets.zero,
                color: AppColors.surfaceContainerLowest,
                shape: RoundedRectangleBorder(borderRadius: FoamRadius.allLg),
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      _openEditor(existing: offering);
                    case 'toggle':
                      _toggleActive(offering);
                    case 'delete':
                      _delete(offering);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit', style: FoamText.bodyLg(color: AppColors.onSurface)),
                  ),
                  PopupMenuItem(
                    value: 'toggle',
                    child: Text(
                      active ? 'Pause service' : 'Activate service',
                      style: FoamText.bodyLg(color: AppColors.onSurface),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete', style: FoamText.bodyLg(color: AppColors.error)),
                  ),
                ],
              ),
            ],
          ),
          if (offering.description?.trim().isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                offering.description!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
              ),
            ),
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: active ? AppColors.primaryTint : AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    offering.formattedPrice,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FoamText.monoMd(
                      color: active ? AppColors.primary : AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet form used for both creating and editing an offering.
class _OfferingEditorSheet extends StatefulWidget {
  final ServiceOffering? existing;
  final List<String> pricingUnits;
  final Future<bool> Function(Map<String, dynamic> payload) onSaved;

  const _OfferingEditorSheet({
    this.existing,
    required this.pricingUnits,
    required this.onSaved,
  });

  @override
  State<_OfferingEditorSheet> createState() => _OfferingEditorSheetState();
}

class _OfferingEditorSheetState extends State<_OfferingEditorSheet> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _minPrice;
  late final TextEditingController _maxPrice;
  late final TextEditingController _hours;
  late String _unit;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _description = TextEditingController(text: e?.description ?? '');
    _minPrice = TextEditingController(text: e != null ? e.priceRangeMin.toStringAsFixed(0) : '');
    _maxPrice = TextEditingController(
      text: e?.priceRangeMax != null ? e!.priceRangeMax!.toStringAsFixed(0) : '',
    );
    _hours = TextEditingController(text: e?.estimatedHours?.toString() ?? '');
    _unit = e?.pricingUnit ?? widget.pricingUnits.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _minPrice.dispose();
    _maxPrice.dispose();
    _hours.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final min = double.tryParse(_minPrice.text.trim());
    final max = _maxPrice.text.trim().isEmpty ? null : double.tryParse(_maxPrice.text.trim());

    if (name.isEmpty) {
      _inlineError('Service name is required');
      return;
    }
    if (min == null || min <= 0) {
      _inlineError('Enter a valid starting price');
      return;
    }
    if (max != null && max < min) {
      _inlineError('Maximum price cannot be lower than the minimum');
      return;
    }

    setState(() => _saving = true);
    final ok = await widget.onSaved({
      'name': name,
      'description': _description.text.trim().isEmpty ? null : _description.text.trim(),
      'priceRangeMin': min,
      'priceRangeMax': max,
      'pricingUnit': _unit,
      'estimatedHours': double.tryParse(_hours.text.trim()),
    });
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.pop(context, ok);
  }

  void _inlineError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: FoamText.labelMd(color: AppColors.onPrimary)),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allSm),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              widget.existing == null ? 'Add service' : 'Edit service',
              style: FoamText.titleLg(color: AppColors.onSurface),
            ),
            const SizedBox(height: 20),
            _field(label: 'Service name', controller: _name, hint: 'e.g. Deep cleaning'),
            const SizedBox(height: 16),
            _field(label: 'Description', controller: _description, hint: 'What is included…', maxLines: 2),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _field(label: 'Min price (₦)', controller: _minPrice, numeric: true)),
                const SizedBox(width: 12),
                Expanded(child: _field(label: 'Max price (₦)', controller: _maxPrice, numeric: true)),
              ],
            ),
            const SizedBox(height: 16),
            Text('Pricing unit', style: FoamText.labelMd(color: AppColors.onSurfaceVariant)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: FoamRadius.allLg,
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _unit,
                  dropdownColor: AppColors.surfaceContainerLowest,
                  icon: Icon(AppIcons.expandMore, color: AppColors.onSurfaceVariant),
                  items: widget.pricingUnits
                      .map((u) => DropdownMenuItem(
                            value: u,
                            child: Text(u.replaceAll('_', ' '), style: FoamText.bodyLg(color: AppColors.onSurface)),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _unit = v ?? _unit),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _field(label: 'Estimated hours', controller: _hours, hint: 'e.g. 2', numeric: true),
            const SizedBox(height: 24),
            SizedBox(
              height: 54,
              width: double.infinity,
              child: Material(
                color: Colors.transparent,
                borderRadius: FoamRadius.allMd,
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: AppColors.primaryGradient),
                    borderRadius: FoamRadius.allMd,
                  ),
                  child: InkWell(
                    borderRadius: FoamRadius.allMd,
                    onTap: _saving ? null : _submit,
                    child: Center(
                      child: _saving
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary),
                            )
                          : Text(
                              widget.existing == null ? 'Add service' : 'Save changes',
                              style: FoamText.labelLg(color: AppColors.onPrimary),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    String? hint,
    int maxLines = 1,
    bool numeric = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: FoamText.labelMd(color: AppColors.onSurfaceVariant)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: FoamRadius.allLg,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: numeric ? const TextInputType.numberWithOptions(decimal: true) : null,
            style: FoamText.bodyLg(color: AppColors.onSurface),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
      ],
    );
  }
}
