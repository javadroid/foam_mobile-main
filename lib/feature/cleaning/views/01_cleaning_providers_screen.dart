import 'package:flutter/material.dart';
import 'package:foam_mobile/core/services/location_service.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/cleaning/controller/cleaning_customer_provider.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/cleaning/views/02_provider_detail_screen.dart';
import 'package:foam_mobile/utils/values.dart';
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

  Future<void> _loadInitialLocationAndProviders() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.addressStreet.isNotEmpty) {
      _currentAddress = auth.addressStreet;
    }
    // Prefer the device's real location; fall back to the saved profile address
    // (never to stale hardcoded coordinates, which hide nearby providers).
    final result = await LocationService.autoDetectLocation();
    if (result != null && mounted) {
      _currentAddress = result.formattedAddress;
      _currentLat = result.latitude;
      _currentLng = result.longitude;
      setState(() {});
    } else if (auth.addressLatitude != null &&
        auth.addressLongitude != null) {
      _currentLat = auth.addressLatitude!;
      _currentLng = auth.addressLongitude!;
    }
    if (!mounted) return;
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
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(AppIcons.back, color: AppColors.onSurface, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Text(
                      'Cleaning providers',
                      textAlign: TextAlign.center,
                      style: FoamText.titleLg(color: AppColors.onSurface),
                    ),
                  ),
                  IconButton(
                    icon: Icon(AppIcons.filter, color: AppColors.onSurface, size: 22),
                    onPressed: () => setState(() {
                      const order = ['closest', 'rating', 'price'];
                      _selectedFilter =
                          order[(order.indexOf(_selectedFilter) + 1) % order.length];
                    }),
                  ),
                ],
              ),
            ),

            // Location row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: InkWell(
                      onTap: _detectLocation,
                      borderRadius: FoamRadius.allXl,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: FoamRadius.allXl,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(AppIcons.location, color: AppColors.primary, size: 16),
                            const SizedBox(width: 6),
                            Flexible(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 190),
                                child: Text(
                                  _currentAddress,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: FoamText.bodyMd(color: AppColors.onSurface),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: _detectLocation,
                    child: Text(
                      'Refresh location',
                      style: FoamText.labelLg(color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),

            // Segmented filter
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: FoamRadius.all,
                ),
                child: Row(
                  children: [
                    _buildFilterChip('Nearest', 'closest'),
                    _buildFilterChip('Top rated', 'rating'),
                    _buildFilterChip('Price', 'price'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Providers List
            Expanded(
              child: provider.isLoading
                  ? Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    )
                  : displayedProviders.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(AppIcons.cleaningService, size: 64, color: AppColors.onSurfaceVariant),
                              const SizedBox(height: 16),
                              Text(
                                'No cleaning providers found nearby',
                                style: FoamText.titleLg(color: AppColors.onSurface),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Try expanding your search or selecting another location.',
                                style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _detectLocation,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: AppColors.onPrimary,
                                ),
                                child: const Text('Refresh Location'),
                              )
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          color: AppColors.primary,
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
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedFilter = value),
        borderRadius: FoamRadius.allSm,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.surfaceContainerLowest : Colors.transparent,
            borderRadius: FoamRadius.allSm,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: FoamText.labelLg(
              color: isSelected ? AppColors.onSurface : AppColors.onSurfaceVariant,
            ),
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
      borderRadius: FoamRadius.allXl,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: FoamRadius.allXl,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: FoamRadius.all,
              child: sp.photoUrl != null && sp.photoUrl!.isNotEmpty
                  ? Image.network(
                      sp.photoUrl!,
                      width: 64,
                      height: 64,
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
                      Flexible(
                        child: Text(
                          sp.businessName,
                          style: FoamText.titleMd(color: AppColors.onSurface),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(AppIcons.verified, color: AppColors.primary, size: 16),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(AppIcons.star, color: AppColors.tertiary, size: 14),
                      const SizedBox(width: 3),
                      Text(
                        sp.isNew ? 'New' : sp.rating.toStringAsFixed(1),
                        style: FoamText.labelMd(color: AppColors.onSurface)
                            .copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (!sp.isNew) ...[
                        const SizedBox(width: 4),
                        Text(
                          '(${sp.ratingCount})',
                          style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                  if (sp.offerings.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: sp.offerings.take(2).map((o) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: FoamRadius.allSm,
                          ),
                          child: Text(
                            o.name,
                            style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    '${sp.distanceKm.toStringAsFixed(1)} km away · ${sp.startingPriceText}',
                    style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(AppIcons.chevronRight, color: AppColors.onSurfaceVariant, size: 22),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderAvatar(String name) {
    final initials = name.isNotEmpty ? name[0].toUpperCase() : 'C';
    return Container(
      width: 64,
      height: 64,
      color: AppColors.primaryTint,
      child: Center(
        child: Text(
          initials,
          style: FoamText.headlineMd(color: AppColors.primary),
        ),
      ),
    );
  }
}
