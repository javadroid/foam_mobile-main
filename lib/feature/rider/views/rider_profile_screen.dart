import 'package:flutter/material.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/core/services/notification_service.dart';
import 'package:foam_mobile/core/services/socket_service.dart';
import 'package:foam_mobile/feature/disputes/views/my_disputes_screen.dart';
import 'package:foam_mobile/feature/rider/controller/rider_provider.dart';
import 'package:foam_mobile/feature/rider/models/rider_models.dart';
import 'package:foam_mobile/feature/rider/views/rider_wallet_screen.dart';
import 'package:foam_mobile/feature/rider/widgets/rider_coverage_map_widget.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class RiderProfileScreen extends StatefulWidget {
  static const String id = '/rider/profile';

  /// When true the screen is rendered inside the rider shell (bottom nav),
  /// so it hides its own back button.
  final bool embedded;

  const RiderProfileScreen({super.key, this.embedded = false});

  @override
  State<RiderProfileScreen> createState() => _RiderProfileScreenState();
}

class _RiderProfileScreenState extends State<RiderProfileScreen> {
  final currencyFormatter = NumberFormat('#,###');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<RiderProvider>(context, listen: false);
      provider.fetchRiderProfile();
      provider.fetchRiderReviews();
    });
  }

  void _showImageDialog(BuildContext context, String imageUrl, String title) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: FoamRadius.allLg,
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title,
                        style: FoamText.titleMd(),
                      ),
                      IconButton(
                        icon: Icon(Icons.close_rounded,
                            color: AppColors.onSurfaceVariant),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: FoamRadius.all,
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Container(
                        height: 200,
                        color: AppColors.surfaceContainerLow,
                        child: Center(
                          child: Icon(Icons.broken_image,
                              size: 48, color: AppColors.onSurfaceVariant),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openCoverageModal(
      BuildContext context, RiderProfile rider, RiderProvider provider) {
    double tempLat = rider.coverageLatitude ?? 4.8633;
    double tempLng = rider.coverageLongitude ?? 7.0292;
    double tempRadius = rider.coverageRadiusKm;
    String tempRoute = rider.coverageRoute ?? '';
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.onSurface.withValues(alpha: 0.4),
      builder: (modalCtx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
          return Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(FoamRadius.sheet)),
              ),
              child: SafeArea(
                top: false,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(ctx).height * 0.92,
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Drag handle
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Coverage map, search, radius controls & hub summary
                        RiderCoverageMapWidget(
                          initialCenter: LatLng(tempLat, tempLng),
                          initialRadiusKm: tempRadius,
                          height: 224,
                          showHeader: true,
                          showSaveButton: false,
                          onCoverageChanged: ({
                            required double latitude,
                            required double longitude,
                            required double radiusKm,
                            required String routeDescription,
                          }) {
                            tempLat = latitude;
                            tempLng = longitude;
                            tempRadius = radiusKm;
                            tempRoute = routeDescription;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Primary action
                        SizedBox(
                          height: 54,
                          child: Material(
                            color: Colors.transparent,
                            child: Ink(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                    colors: AppColors.primaryGradient),
                                borderRadius: const BorderRadius.all(
                                    Radius.circular(FoamRadius.md)),
                              ),
                              child: InkWell(
                                borderRadius: FoamRadius.allMd,
                                onTap: isSaving
                                    ? null
                                    : () async {
                                        setModalState(() => isSaving = true);
                                        final messenger =
                                            ScaffoldMessenger.of(context);
                                        await provider.updateCoverage(
                                          latitude: tempLat,
                                          longitude: tempLng,
                                          radiusKm: tempRadius,
                                          routeDescription: tempRoute,
                                        );
                                        if (!modalCtx.mounted) return;
                                        Navigator.pop(modalCtx);
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: const Text(
                                                'Coverage zone updated successfully!'),
                                            backgroundColor: AppColors.primary,
                                          ),
                                        );
                                      },
                                child: Center(
                                  child: isSaving
                                      ? SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.4,
                                            color: AppColors.onPrimary,
                                          ),
                                        )
                                      : Text(
                                          'Save Coverage Area',
                                          style: FoamText.labelLg(
                                              color: AppColors.onPrimary),
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<RiderProvider>(context);
    final rider = provider.currentRider;
    final isApproved = provider.isApproved;
    final isOnline = provider.isOnline;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 4,
        leadingWidth: 76,
        leading: widget.embedded
            ? null
            : Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: 24),
            child: _buildCircleIconButton(
              icon: Icons.arrow_back_rounded,
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: Text(
          'Rider Profile',
          style: FoamText.titleLg(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 24, left: 8),
            child: Center(
              child: _buildCircleIconButton(
                icon: Icons.refresh_rounded,
                iconColor: AppColors.primary,
                onPressed: () async {
                  await provider.fetchRiderProfile();
                  await provider.fetchRiderReviews();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Profile refreshed'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  }
                },
              ),
            ),
          ),
        ],
      ),
      body: rider == null
          ? Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                await provider.fetchRiderProfile();
                await provider.fetchRiderReviews();
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Header Card (Avatar, Name, Badges)
                    _buildHeaderCard(rider, isApproved, isOnline),
                    const SizedBox(height: 24),

                    // 2. Account Details Card
                    _buildSectionCard(
                      title: 'Account Information',
                      icon: Icons.person_outline_rounded,
                      children: [
                        _buildInfoRow('Full Name', rider.name),
                        _buildInfoRow('Phone', rider.phone),
                        if (rider.email != null)
                          _buildInfoRow('Email', rider.email!),
                        _buildInfoRow('Rider ID', rider.id, mono: true),
                        _buildInfoRow(
                          'Verification',
                          rider.approvalStatus.toUpperCase(),
                          valueColor: isApproved
                              ? AppColors.primary
                              : AppColors.tertiary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // 3. Vehicle & Documents Card
                    _buildSectionCard(
                      title: 'Vehicle & Documents',
                      icon: Icons.two_wheeler_rounded,
                      children: [
                        _buildInfoRow('Vehicle Type', rider.vehicleType),
                        if (rider.vehiclePlate != null &&
                            rider.vehiclePlate!.isNotEmpty)
                          _buildInfoRow('Plate Number', rider.vehiclePlate!,
                              mono: true),
                        if (rider.licenseNumber != null &&
                            rider.licenseNumber!.isNotEmpty)
                          _buildInfoRow(
                              'Driver\'s License No.', rider.licenseNumber!,
                              mono: true),
                        const SizedBox(height: 12),

                        // Document preview thumbnails
                        Row(
                          children: [
                            if (rider.driverLicenseUrl != null &&
                                rider.driverLicenseUrl!.isNotEmpty)
                              Expanded(
                                child: _buildDocButton(
                                  context,
                                  rider.driverLicenseUrl!,
                                  'Driver\'s License',
                                ),
                              ),
                            if (rider.profileImageUrl != null &&
                                rider.profileImageUrl!.isNotEmpty) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildDocButton(
                                  context,
                                  rider.profileImageUrl!,
                                  'Profile Photo',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // 4. Operations & Coverage Card
                    _buildSectionCard(
                      title: 'Coverage Zone',
                      icon: Icons.radar_rounded,
                      action: TextButton(
                        onPressed: () =>
                            _openCoverageModal(context, rider, provider),
                        child: Text(
                          'Adjust',
                          style: FoamText.labelMd(color: AppColors.primary),
                        ),
                      ),
                      children: [
                        _buildInfoRow('Operating Radius',
                            '${rider.coverageRadiusKm.toStringAsFixed(1)} km'),
                        _buildInfoRow('Total Completed Rides',
                            '${rider.totalRides} deliveries'),
                        _buildInfoRow(
                          'Wallet Balance',
                          '₦${currencyFormatter.format(rider.walletBalance)}',
                          valueColor: AppColors.primary,
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: Material(
                            color: AppColors.primaryTint,
                            borderRadius: FoamRadius.allMd,
                            child: InkWell(
                              borderRadius: FoamRadius.allMd,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const RiderWalletScreen()),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 14),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.account_balance_wallet_outlined,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Open Wallet & Withdrawals',
                                      style: FoamText.labelLg(
                                          color: AppColors.primary),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // 5. Customer Ratings & Reviews Card
                    _buildReviewsCard(provider),
                    const SizedBox(height: 24),

                    // Disputes
                    SizedBox(
                      width: double.infinity,
                      child: Material(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: FoamRadius.allXl,
                        child: InkWell(
                          borderRadius: FoamRadius.allXl,
                          onTap: () => Navigator.pushNamed(
                              context, MyDisputesScreen.id),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 18),
                            child: Row(
                              children: [
                                Icon(Icons.report_problem_outlined,
                                    color: AppColors.onSurfaceVariant,
                                    size: 20),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'My Disputes',
                                    style: FoamText.labelLg(
                                        color: AppColors.onSurface),
                                  ),
                                ),
                                Icon(AppIcons.forward,
                                    size: 14,
                                    color: AppColors.onSurfaceVariant),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 6. Sign Out Button
                    SizedBox(
                      width: double.infinity,
                      child: Material(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: FoamRadius.allXl,
                        child: InkWell(
                          borderRadius: FoamRadius.allXl,
                          onTap: () => _confirmSignOut(context),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 18),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.logout_rounded,
                                    color: AppColors.error, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  'Sign Out',
                                  style: FoamText.labelLg(
                                      color: AppColors.error),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildCircleIconButton({
    required IconData icon,
    required VoidCallback onPressed,
    Color? iconColor,
  }) {
    return SizedBox(
      width: 40,
      height: 40,
      child: Material(
        color: AppColors.surfaceContainerLow,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Center(
            child: Icon(
              icon,
              size: 20,
              color: iconColor ?? AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(
      RiderProfile rider, bool isApproved, bool isOnline) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        children: [
          // Avatar circle
          Stack(
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: AppColors.primaryGradient,
                  ),
                ),
                child: (rider.profileImageUrl != null &&
                        rider.profileImageUrl!.isNotEmpty)
                    ? Image.network(
                        rider.profileImageUrl!,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Text(
                          rider.name.isNotEmpty
                              ? rider.name[0].toUpperCase()
                              : 'R',
                          style:
                              FoamText.headlineMd(color: AppColors.onPrimary),
                        ),
                      )
                    : Text(
                        rider.name.isNotEmpty
                            ? rider.name[0].toUpperCase()
                            : 'R',
                        style: FoamText.headlineMd(color: AppColors.onPrimary),
                      ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: isOnline ? AppColors.primary : AppColors.outline,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: AppColors.surfaceContainerLowest, width: 2.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Text(
            rider.name,
            style: FoamText.titleLg(),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            rider.phone,
            style: FoamText.bodyMd(),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),

          // Badges Row
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              // Approval badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isApproved
                          ? Icons.verified_rounded
                          : Icons.hourglass_top_rounded,
                      size: 14,
                      color: AppColors.tertiary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isApproved ? 'Verified Partner' : 'Pending Approval',
                      style: FoamText.labelSm(color: AppColors.tertiary),
                    ),
                  ],
                ),
              ),

              // Rating pill (No dummy 5 star!)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star_rounded,
                        size: 14, color: AppColors.primary),
                    const SizedBox(width: 3),
                    Text(
                      rider.isNew
                          ? 'New Rider'
                          : '★ ${rider.rating.toStringAsFixed(1)} (${rider.ratingCount})',
                      style: FoamText.labelSm(color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    Widget? action,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: FoamText.titleMd(),
                  ),
                ],
              ),
              if (action != null) action,
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildDocButton(
      BuildContext context, String imageUrl, String title) {
    return Material(
      color: AppColors.surfaceContainerLow,
      borderRadius: FoamRadius.allMd,
      child: InkWell(
        onTap: () => _showImageDialog(context, imageUrl, title),
        borderRadius: FoamRadius.allMd,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: FoamText.labelMd(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.visibility_outlined,
                size: 18,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value,
      {Color? valueColor, bool mono = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: FoamText.bodyMd(),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: mono
                  ? FoamText.monoMd(color: valueColor ?? AppColors.onSurface)
                  : FoamText.titleMd(color: valueColor ?? AppColors.onSurface),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewsCard(RiderProvider provider) {
    final summary = provider.ratingSummary;
    final reviews = provider.reviews;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.star_rate_rounded,
                  color: AppColors.tertiary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Customer Ratings & Reviews',
                style: FoamText.titleMd(),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (summary.isNew && reviews.isEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16.0),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.rate_review_outlined,
                        size: 28, color: AppColors.onSurfaceVariant),
                    const SizedBox(height: 8),
                    Text(
                      'No reviews yet',
                      style: FoamText.titleMd(),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Complete scheduled customer pickups to earn real 5-star ratings!',
                      style: FoamText.bodyMd(),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            // Rating score headline
            Row(
              children: [
                Text(
                  summary.averageRating.toStringAsFixed(1),
                  style: FoamText.headlineLg(),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: List.generate(
                        5,
                        (i) => Icon(
                          (i < summary.averageRating.round())
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 16,
                          color: AppColors.tertiary,
                        ),
                      ),
                    ),
                    Text(
                      'Based on ${summary.ratingCount} customer rating${summary.ratingCount == 1 ? '' : 's'}',
                      style: FoamText.labelSm(),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Review comments
            ...reviews.take(5).map((r) => Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: FoamRadius.allMd,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              r.customerName ?? 'Verified Customer',
                              style: FoamText.labelMd(),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Row(
                            children: [
                              Icon(Icons.star_rounded,
                                  size: 14, color: AppColors.tertiary),
                              const SizedBox(width: 2),
                              Text(
                                r.rating.toStringAsFixed(1),
                                style: FoamText.labelMd(),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (r.comment != null && r.comment!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          r.comment!,
                          style: FoamText.bodyMd(),
                        ),
                      ],
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }

  void _confirmSignOut(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
        title: Text(
          'Sign Out',
          style: FoamText.titleMd(),
        ),
        content: Text(
          'Are you sure you want to sign out of your rider account?',
          style: FoamText.bodyMd(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel',
                style: FoamText.labelMd(color: AppColors.primary)),
          ),
          ElevatedButton(
            onPressed: () {
              NotificationService.logoutUser();
              SocketService.disconnect();
              HiveClass.clearHive();
              context.read<RiderProvider>().clearSession();
              Navigator.pop(ctx);
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/log_in',
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onError,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
            ),
            child: Text('Sign Out',
                style: FoamText.labelMd(color: AppColors.onError)),
          ),
        ],
      ),
    );
  }
}
