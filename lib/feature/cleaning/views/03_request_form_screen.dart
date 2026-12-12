import 'package:flutter/material.dart';
import 'package:foam_mobile/core/services/location_service.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/cleaning/controller/cleaning_customer_provider.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/cleaning/views/04_quote_thread_screen.dart';
import 'package:google_fonts/google_fonts.dart';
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
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF00AABC),
              onPrimary: Colors.white,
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

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CleaningCustomerProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF212828), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Request a Quote',
          style: GoogleFonts.dmSans(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF212828),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Provider Badge
              if (_provider != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5F7F8),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF00AABC).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.cleaning_services, color: Color(0xFF00AABC), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Sending request to ${_provider!.businessName}',
                          style: GoogleFonts.dmSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF007A87),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 20),

              // 1. Services Required
              Text(
                '1. What type of service do you need?',
                style: GoogleFonts.dmSans(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 10),
              if (_provider != null && _provider!.offerings.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _provider!.offerings.map((off) {
                    final isSelected = _selectedOfferingNames.contains(off.name);
                    return FilterChip(
                      selected: isSelected,
                      label: Text('${off.name} (${off.formattedPrice})'),
                      labelStyle: GoogleFonts.dmSans(
                        fontSize: 12.5,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? Colors.white : const Color(0xFF334155),
                      ),
                      selectedColor: const Color(0xFF00AABC),
                      backgroundColor: const Color(0xFFF1F5F9),
                      checkmarkColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            _selectedOfferingNames.add(off.name);
                          } else {
                            _selectedOfferingNames.remove(off.name);
                          }
                        });
                      },
                    );
                  }).toList(),
                )
              else
                Wrap(
                  spacing: 8,
                  children: [
                    FilterChip(
                      selected: true,
                      label: const Text('General House Cleaning'),
                      onSelected: (_) {},
                    )
                  ],
                ),

              const SizedBox(height: 24),

              // 2. Specific Requirements & Room Breakdown
              Text(
                '2. Describe your home & requirements',
                style: GoogleFonts.dmSans(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'E.g., Number of bedrooms, bathrooms, special attention areas (kitchen degrease, oven, windows, balcony, pet hair, etc.).',
                style: GoogleFonts.dmSans(fontSize: 12.5, color: const Color(0xFF64748B)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _descController,
                maxLines: 4,
                style: GoogleFonts.dmSans(fontSize: 14),
                decoration: InputDecoration(
                  hintText: '3-bedroom flat, 2 bathrooms. Need deep scrub of the kitchen tiles and master bathroom...',
                  hintStyle: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF94A3B8)),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF00AABC), width: 1.5),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.all(14),
                ),
              ),

              const SizedBox(height: 24),

              // 3. Service Address
              Text(
                '3. Service Address',
                style: GoogleFonts.dmSans(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _addressController,
                      style: GoogleFonts.dmSans(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Enter street address, building / flat #',
                        prefixIcon: const Icon(Icons.location_on_outlined, color: Color(0xFF00AABC)),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFF00AABC), width: 1.5),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _autoDetectAddress,
                    icon: const Icon(Icons.my_location, color: Color(0xFF00AABC)),
                    tooltip: 'Use current GPS location',
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // 4. Preferred Date & Time Window
              Text(
                '4. Preferred Service Date & Time',
                style: GoogleFonts.dmSans(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today, size: 16, color: Color(0xFF00AABC)),
                            const SizedBox(width: 10),
                            Text(
                              DateFormat('EEE, MMM d, yyyy').format(_preferredDate),
                              style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _preferredTime,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.access_time, size: 18, color: Color(0xFF00AABC)),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                style: GoogleFonts.dmSans(fontSize: 13.5, color: const Color(0xFF0F172A), fontWeight: FontWeight.w600),
                items: _timeSlots.map((slot) {
                  return DropdownMenuItem(value: slot, child: Text(slot));
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _preferredTime = val);
                },
              ),

              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: provider.isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00AABC),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  child: provider.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          'Submit Request for Quote',
                          style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                ),
              ),

              const SizedBox(height: 12),
              Center(
                child: Text(
                  'No upfront payment required. You pay only after agreeing on a quote.',
                  style: GoogleFonts.dmSans(fontSize: 12, color: const Color(0xFF94A3B8)),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
