import 'package:flutter/material.dart';
import 'package:foam_mobile/core/services/location_service.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/cleaning/controller/cleaning_customer_provider.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/cleaning/views/02_provider_detail_screen.dart';
import 'package:foam_mobile/feature/cleaning/views/03_request_form_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class CleaningProvidersScreen extends StatefulWidget {
  static const String id = '/cleaning/providers';

  const CleaningProvidersScreen({super.key});

  @override
  State<CleaningProvidersScreen> createState() => _CleaningProvidersScreenState();
}

class _CleaningProvidersScreenState extends State<CleaningProvidersScreen> {
  String _selectedFilter = 'closest'; // 'closest', 'rating', 'price'
  String _currentAddress = 'Lekki Phase 1, Lagos';
  double _currentLat = 6.4474;
  double _currentLng = 3.4723;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialLocationAndProviders();
    });
  }

  void _loadInitialLocationAndProviders() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.addressStreet.isNotEmpty) {
      _currentAddress = auth.addressStreet;
    }
    final cleaningProvider = Provider.of<CleaningCustomerProvider>(context, listen: false);
    cleaningProvider.fetchNearbyProviders(lat: _currentLat, lng: _currentLng);
  }

  Future<void> _detectLocation() async {
    final result = await LocationService.autoDetectLocation();
    if (result != null && mounted) {
      setState(() {
        _currentAddress = result.formattedAddress;
        _currentLat = result.latitude;
        _currentLng = result.longitude;
      });
      Provider.of<CleaningCustomerProvider>(context, listen: false)
          .fetchNearbyProviders(lat: _currentLat, lng: _currentLng);
    }
  }

  List<NearbyServiceProvider> _getFilteredProviders(List<NearbyServiceProvider> list) {
    final sorted = List<NearbyServiceProvider>.from(list);
    if (_selectedFilter == 'rating') {
      sorted.sort((a, b) => b.rating.compareTo(a.rating));
    } else if (_selectedFilter == 'price') {
      sorted.sort((a, b) => a.priceRangeMin.compareTo(b.priceRangeMin));
    } else {
      sorted.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    }
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CleaningCustomerProvider>(context);
    final displayedProviders = _getFilteredProviders(provider.providers);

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
          'House Cleaning',
          style: GoogleFonts.dmSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF212828),
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Location Header Banner
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: InkWell(
                onTap: _detectLocation,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F3F3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: Color(0xFF00AABC),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Service Location',
                              style: GoogleFonts.dmSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                color: const Color(0xFF5E5E5E),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _currentAddress,
                              style: GoogleFonts.dmSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF212828),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.my_location, color: Color(0xFF00AABC), size: 20),
                    ],
                  ),
                ),
              ),
            ),

            // Filter Chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              child: Row(
                children: [
                  _buildFilterChip('Closest', 'closest'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Top Rated', 'rating'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Best Price', 'price'),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Providers List
            Expanded(
              child: provider.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Color(0xFF00AABC)),
                    )
                  : displayedProviders.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.cleaning_services_outlined, size: 64, color: Colors.grey.shade400),
                              const SizedBox(height: 16),
                              Text(
                                'No cleaning providers found nearby',
                                style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Try expanding your search or selecting another location.',
                                style: GoogleFonts.dmSans(fontSize: 13, color: Colors.grey),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _detectLocation,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF00AABC),
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Refresh Location'),
                              )
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          color: const Color(0xFF00AABC),
                          onRefresh: () => provider.fetchNearbyProviders(lat: _currentLat, lng: _currentLng),
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                            itemCount: displayedProviders.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 14),
                            itemBuilder: (context, index) {
                              final sp = displayedProviders[index];
                              return _buildProviderCard(sp);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return InkWell(
      onTap: () => setState(() => _selectedFilter = value),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF00AABC) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  Widget _buildProviderCard(NearbyServiceProvider sp) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pushNamed(
          ProviderDetailScreen.id,
          arguments: sp.id,
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: sp.photoUrl != null && sp.photoUrl!.isNotEmpty
                      ? Image.network(
                          sp.photoUrl!,
                          width: 58,
                          height: 58,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _buildPlaceholderAvatar(sp.businessName),
                        )
                      : _buildPlaceholderAvatar(sp.businessName),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              sp.businessName,
                              style: GoogleFonts.dmSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0F172A),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Icon(Icons.verified, color: Color(0xFF00AABC), size: 16),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            sp.formattedRating,
                            style: GoogleFonts.dmSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFD97706),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '•  ${sp.distanceKm.toStringAsFixed(1)} km away',
                            style: GoogleFonts.dmSans(
                              fontSize: 12.5,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        sp.startingPriceText,
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF00AABC),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (sp.description != null && sp.description!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                sp.description!,
                style: GoogleFonts.dmSans(
                  fontSize: 12.5,
                  color: const Color(0xFF475569),
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 12),
            // Offerings pills
            if (sp.offerings.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: sp.offerings.take(3).map((o) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      o.name,
                      style: GoogleFonts.dmSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF334155),
                      ),
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).pushNamed(
                        ProviderDetailScreen.id,
                        arguments: sp.id,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0F172A),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: Text(
                      'View Profile',
                      style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pushNamed(
                        RequestFormScreen.id,
                        arguments: sp,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00AABC),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: Text(
                      'Request Quote',
                      style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderAvatar(String name) {
    final initials = name.isNotEmpty ? name[0].toUpperCase() : 'C';
    return Container(
      width: 58,
      height: 58,
      color: const Color(0xFFE0F2FE),
      child: Center(
        child: Text(
          initials,
          style: GoogleFonts.dmSans(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0284C7),
          ),
        ),
      ),
    );
  }
}
