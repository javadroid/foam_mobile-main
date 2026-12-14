import 'package:flutter/material.dart';
import 'package:foam_mobile/core/services/location_service.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/cleaning/controller/cleaning_customer_provider.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/cleaning/views/04_quote_thread_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class RequestFormScreen extends StatefulWidget {
  static const String id = '/cleaning/request/create';

  const RequestFormScreen({super.key});

  @override
  State<RequestFormScreen> createState() => _RequestFormScreenState();
}

class _RequestFormScreenState extends State<RequestFormScreen> {
  NearbyServiceProvider? _provider;
  final _descController = TextEditingController();
  final _addressController = TextEditingController();

  final Set<String> _selectedOfferingNames = {};
  DateTime _preferredDate = DateTime.now().add(const Duration(days: 1));
  String _preferredTime = 'Morning (8:00 AM – 12:00 PM)';
  double? _latitude;
  double? _longitude;

  final List<String> _timeSlots = [
    'Morning (8:00 AM – 12:00 PM)',
    'Afternoon (12:00 PM – 4:00 PM)',
    'Evening (4:00 PM – 7:00 PM)',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is NearbyServiceProvider && _provider == null) {
      _provider = args;
      if (args.offerings.isNotEmpty) {
        _selectedOfferingNames.add(args.offerings.first.name);
      }
    }
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (_addressController.text.isEmpty && auth.addressStreet.isNotEmpty) {
      _addressController.text = auth.addressStreet;
    }
  }

  @override
  void dispose() {
    _descController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _preferredDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.primary,
              primary: AppColors.primary,
              onPrimary: AppColors.onPrimary,
              surface: AppColors.surfaceContainerLowest,
              onSurface: AppColors.onSurface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _preferredDate = picked);
    }
  }

  Future<void> _autoDetectAddress() async {
    final result = await LocationService.autoDetectLocation();
    if (result != null && mounted) {
      setState(() {
        _addressController.text = result.formattedAddress;
        _latitude = result.latitude;
        _longitude = result.longitude;
      });
    }
  }

  void _submit() async {
    if (_selectedOfferingNames.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one service type')),
      );
      return;
    }

    if (_descController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please describe the rooms or areas you need cleaned')),
      );
      return;
    }

    if (_addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide your service address')),
      );
      return;
    }

    final provider = Provider.of<CleaningCustomerProvider>(context, listen: false);
    final serviceTitle = _selectedOfferingNames.join(', ');

    final req = await provider.submitRequest(
      providerId: _provider!.id,
      serviceTitle: serviceTitle,
      description: _descController.text.trim(),
      serviceAddress: _addressController.text.trim(),
      latitude: _latitude,
      longitude: _longitude,
      preferredDate: _preferredDate,
      preferredTime: _preferredTime,
    );

    if (req != null && mounted) {
      Navigator.of(context).pushReplacementNamed(
        QuoteThreadScreen.id,
        arguments: req.id,
      );
    }
  }

  OutlineInputBorder _fieldBorder({Color? color, double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(FoamRadius.lg),
      borderSide: color == null
          ? BorderSide.none
          : BorderSide(color: color, width: width),
    );
  }

  String get _timeDisplay {
    final m = RegExp(r'\(([^)]+)\)').firstMatch(_preferredTime);
    return m?.group(1) ?? _preferredTime;
  }

  Future<void> _pickTime() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: FoamRadius.allSheet),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text('Preferred time window',
                  style: FoamText.titleLg(color: AppColors.onSurface)),
            ),
            ..._timeSlots.map((slot) {
              final selected = slot == _preferredTime;
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                title: Text(slot, style: FoamText.bodyLg(color: AppColors.onSurface)),
                trailing: selected
                    ? Icon(AppIcons.check, color: AppColors.primary, size: 20)
                    : null,
                onTap: () => Navigator.pop(ctx, slot),
              );
            }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _preferredTime = picked);
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text, style: FoamText.titleMd(color: AppColors.onSurface)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CleaningCustomerProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(AppIcons.back, color: AppColors.onSurface, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Text(
                    'Request a cleaning',
                    style: FoamText.titleLg(color: AppColors.onSurface),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Provider card
                    if (_provider != null)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLowest,
                          borderRadius: FoamRadius.allXl,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.primaryTint,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  _initials(_provider!.businessName),
                                  style: FoamText.titleMd(color: AppColors.primary),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _provider!.businessName,
                                    style: FoamText.titleMd(color: AppColors.onSurface),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Icon(AppIcons.star,
                                          color: AppColors.tertiary, size: 13),
                                      const SizedBox(width: 3),
                                      Text(
                                        _provider!.isNew
                                            ? 'New'
                                            : _provider!.rating.toStringAsFixed(1),
                                        style: FoamText.labelMd(
                                            color: AppColors.onSurfaceVariant),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text('Change',
                                  style: FoamText.labelLg(color: AppColors.primary)),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 22),

                    // What do you need
                    _sectionLabel('What do you need?'),
                    if (_provider != null && _provider!.offerings.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _provider!.offerings.map((off) {
                          final isSelected = _selectedOfferingNames.contains(off.name);
                          return _choicePill(
                            off.name,
                            isSelected,
                            () => setState(() {
                              _selectedOfferingNames.clear();
                              if (!isSelected) _selectedOfferingNames.add(off.name);
                            }),
                          );
                        }).toList(),
                      )
                    else
                      _choicePill('General House Cleaning', true, () {}),

                    const SizedBox(height: 22),

                    // Pick a service
                    if (_provider != null && _provider!.offerings.isNotEmpty) ...[
                      _sectionLabel('Pick a service'),
                      ..._provider!.offerings.map((off) {
                        final isSelected = _selectedOfferingNames.contains(off.name);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            borderRadius: FoamRadius.allMd,
                            onTap: () => setState(() {
                              _selectedOfferingNames.clear();
                              if (!isSelected) _selectedOfferingNames.add(off.name);
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primaryTint
                                    : AppColors.surfaceContainerLow,
                                borderRadius: FoamRadius.allMd,
                                border: isSelected
                                    ? Border.all(
                                        color: AppColors.primary, width: 1.5)
                                    : null,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      off.name,
                                      style: FoamText.bodyLg(
                                          color: AppColors.onSurface),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    '₦${off.priceRangeMin.toInt()}',
                                    style: FoamText.monoMd(
                                      color: isSelected
                                          ? AppColors.primary
                                          : AppColors.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 14),
                    ],

                    // Describe the space
                    _sectionLabel('Describe the space'),
                    TextField(
                      controller: _descController,
                      maxLines: 4,
                      style: FoamText.bodyLg(color: AppColors.onSurface),
                      decoration: InputDecoration(
                        hintText:
                            '3 bedrooms, 2 bathrooms, kitchen and living area...',
                        hintStyle: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                        border: _fieldBorder(),
                        enabledBorder: _fieldBorder(),
                        focusedBorder: _fieldBorder(color: AppColors.primary, width: 1.5),
                        filled: true,
                        fillColor: AppColors.surfaceContainerLow,
                        contentPadding: const EdgeInsets.all(14),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Address
                    Row(
                      children: [
                        Expanded(child: _sectionLabel('Service address')),
                        InkWell(
                          onTap: _autoDetectAddress,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Icon(AppIcons.myLocation,
                                    color: AppColors.primary, size: 14),
                                const SizedBox(width: 4),
                                Text('Use GPS',
                                    style:
                                        FoamText.labelLg(color: AppColors.primary)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    TextField(
                      controller: _addressController,
                      style: FoamText.bodyLg(color: AppColors.onSurface),
                      decoration: InputDecoration(
                        hintText: 'Street address, building / flat #',
                        hintStyle: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                        prefixIcon:
                            Icon(AppIcons.location, color: AppColors.primary, size: 18),
                        border: _fieldBorder(),
                        enabledBorder: _fieldBorder(),
                        focusedBorder: _fieldBorder(color: AppColors.primary, width: 1.5),
                        filled: true,
                        fillColor: AppColors.surfaceContainerLow,
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Date & time
                    _sectionLabel('Preferred date & time'),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: _pickDate,
                            borderRadius: FoamRadius.all,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 14),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerLow,
                                borderRadius: FoamRadius.all,
                              ),
                              child: Row(
                                children: [
                                  Icon(AppIcons.calendar,
                                      size: 16, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      DateFormat('EEE, MMM d')
                                          .format(_preferredDate),
                                      style: FoamText.labelLg(
                                          color: AppColors.onSurface),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            onTap: _pickTime,
                            borderRadius: FoamRadius.all,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 14),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerLow,
                                borderRadius: FoamRadius.all,
                              ),
                              child: Row(
                                children: [
                                  Icon(AppIcons.clock,
                                      size: 16, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _timeDisplay,
                                      style: FoamText.labelLg(
                                          color: AppColors.onSurface),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Sticky footer
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              color: AppColors.surface,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: provider.isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        disabledBackgroundColor: AppColors.surfaceContainerHigh,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
                      ),
                      child: provider.isLoading
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  color: AppColors.onPrimary, strokeWidth: 2),
                            )
                          : Text('Send Request',
                              style: FoamText.titleMd(color: AppColors.onPrimary)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "You'll get quotes from the provider",
                    style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _choicePill(String label, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: FoamRadius.allXl,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryTint : AppColors.surfaceContainerLow,
          borderRadius: FoamRadius.allXl,
          border: selected ? Border.all(color: AppColors.primary, width: 1.5) : null,
        ),
        child: Text(
          label,
          style: FoamText.labelMd(
            color: selected ? AppColors.primary : AppColors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return words.take(2).map((w) => w[0].toUpperCase()).join();
  }
}
