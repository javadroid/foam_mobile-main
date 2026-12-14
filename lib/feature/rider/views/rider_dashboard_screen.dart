import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:foam_mobile/feature/rider/widgets/rider_coverage_map_widget.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/feature/rider/controller/rider_provider.dart';
import 'package:foam_mobile/feature/rider/models/rider_models.dart';
import 'package:foam_mobile/feature/rider/views/rider_active_ride_screen.dart';
import 'package:foam_mobile/feature/rider/views/rider_history_screen.dart';
import 'package:foam_mobile/feature/rider/views/rider_profile_screen.dart';
import 'package:foam_mobile/feature/rider/views/rider_wallet_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/foam_back_scope.dart';
import 'package:foam_mobile/widgets/foam_bottom_nav.dart';

class RiderDashboardScreen extends StatefulWidget {
  static const String id = '/rider/dashboard';
  const RiderDashboardScreen({super.key});

  @override
  State<RiderDashboardScreen> createState() => _RiderDashboardScreenState();
}

class _RiderDashboardScreenState extends State<RiderDashboardScreen> {
  final currencyFormatter = NumberFormat('#,###');
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = Provider.of<RiderProvider>(context, listen: false);
      await provider.fetchRiderProfile();
      if (provider.isApproved) {
        provider.fetchAvailableRides();
        provider.fetchWallet();
      }
    });
  }

  Future<void> _handleAcceptRide(AvailableRide ride) async {
    final provider = Provider.of<RiderProvider>(context, listen: false);
    final success = await provider.acceptRide(ride);

    if (!mounted) return;

    if (success && provider.currentActiveRide != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              RiderActiveRideScreen(ride: provider.currentActiveRide!),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Could not accept ride'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<RiderProvider>(context);
    final rider = provider.currentRider;
    final isApproved = provider.isApproved;
    final isOnline = provider.isOnline;

    return FoamBackScope(
      onBackToHome: () {
        if (_tab != 0) {
          setState(() => _tab = 0);
          return true;
        }
        return false;
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: IndexedStack(
          index: _tab,
          children: [
            _buildDashboardTab(
              rider: rider,
              isApproved: isApproved,
              isOnline: isOnline,
              provider: provider,
            ),
            const RiderHistoryScreen(embedded: true),
            const RiderWalletScreen(embedded: true),
            const RiderProfileScreen(embedded: true),
          ],
        ),
        bottomNavigationBar: FoamBottomNav(
          currentIndex: _tab,
          onTap: (index) {
            setState(() => _tab = index);
            if (index == 2) provider.fetchWallet();
          },
          items: const [
            FoamNavItem(
              icon: AppIcons.dashboard,
              activeIcon: AppIcons.dashboardActive,
              label: 'Dashboard',
            ),
            FoamNavItem(
              icon: AppIcons.history,
              activeIcon: AppIcons.historyActive,
              label: 'History',
            ),
            FoamNavItem(
              icon: AppIcons.wallet,
              activeIcon: AppIcons.walletActive,
              label: 'Wallet',
            ),
            FoamNavItem(
              icon: AppIcons.profile,
              activeIcon: AppIcons.profileActive,
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardTab({
    required RiderProfile? rider,
    required bool isApproved,
    required bool isOnline,
    required RiderProvider provider,
  }) {
    return SafeArea(
      child: Column(
        children: [
          _buildHeader(
            rider: rider,
            isApproved: isApproved,
            isOnline: isOnline,
            provider: provider,
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                await provider.fetchRiderProfile();
                if (provider.isApproved) {
                  await provider.fetchAvailableRides();
                  await provider.fetchWallet();
                }
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Pending Approval Banner
                    if (!isApproved) ...[
                      _buildPendingApprovalBanner(),
                      const SizedBox(height: 24),
                    ],

                    // 2. Metrics Summary Row
                    _buildMetricsRow(provider),
                    const SizedBox(height: 24),

                    // Coverage Zone & Radius Adjust Card
                    _buildCoverageZoneCard(provider),
                    const SizedBox(height: 24),

                    // 3. Active Delivery Alert Banner (if ride active)
                    if (provider.currentActiveRide != null) ...[
                      _buildActiveRideBanner(provider.currentActiveRide!),
                      const SizedBox(height: 24),
                    ],

                    // 4. Section Title & Broadcast Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Available Broadcast Rides',
                          style: FoamText.titleLg(),
                        ),
                        if (isApproved)
                          Text(
                            '${provider.availableRides.length} Live',
                            style: FoamText.labelMd(color: AppColors.primary),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 5. Available Rides List or Gated / Empty State
                    if (!isApproved)
                      _buildGatedState()
                    else if (provider.availableRides.isEmpty)
                      _buildEmptyRidesState()
                    else
                      ...provider.availableRides
                          .map((ride) => _buildRideCard(ride, provider)),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // Header
  // ─────────────────────────────────────────────────────────────────

  Widget _buildHeader({
    required RiderProfile? rider,
    required bool isApproved,
    required bool isOnline,
    required RiderProvider provider,
  }) {
    final statusColor = !isApproved
        ? AppColors.tertiary
        : (isOnline ? AppColors.primary : AppColors.outline);
    final statusLabel = !isApproved
        ? 'PENDING APPROVAL'
        : (isOnline ? 'ONLINE & READY' : 'OFFLINE');

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Row(
        children: [
          if (!isApproved) ...[
            _headerIconButton(
              Icons.arrow_back,
              onTap: () {
                if (Navigator.canPop(context)) Navigator.pop(context);
              },
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rider?.name.isNotEmpty == true ? rider!.name : 'Rider Console',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FoamText.titleLg(),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        statusLabel,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: FoamText.labelSm(color: statusColor),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          if (isApproved) ...[
            _onlineToggle(isOnline: isOnline, provider: provider),
            const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }

  Widget _headerIconButton(
    IconData icon, {
    Color? color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 20, color: color ?? AppColors.onSurfaceVariant),
      ),
    );
  }

  Widget _onlineToggle({
    required bool isOnline,
    required RiderProvider provider,
  }) {
    return GestureDetector(
      onTap: () => provider.toggleOnlineStatus(!isOnline),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isOnline ? AppColors.primaryTint : AppColors.surfaceContainerLow,
          borderRadius: const BorderRadius.all(Radius.circular(999)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isOnline ? 'Go Offline' : 'Go Online',
              style: FoamText.labelSm(
                color: isOnline ? AppColors.primary : AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 34,
              height: 18,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: isOnline ? AppColors.primary : AppColors.outline,
                borderRadius: const BorderRadius.all(Radius.circular(999)),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 150),
                alignment:
                    isOnline ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: AppColors.onPrimary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // Shared building blocks
  // ─────────────────────────────────────────────────────────────────

  Widget _gradientCta({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
    bool loading = false,
    double height = 54,
    double horizontalPadding = 0,
  }) {
    final enabled = onTap != null && !loading;
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: AppColors.primaryGradient),
        borderRadius: FoamRadius.allMd,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: FoamRadius.allMd,
        child: InkWell(
          borderRadius: FoamRadius.allMd,
          onTap: enabled ? onTap : null,
          child: Opacity(
            opacity: enabled ? 1 : 0.6,
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: loading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: AppColors.onPrimary,
                          strokeWidth: 2,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 18, color: AppColors.onPrimary),
                          const SizedBox(width: 4),
                          Text(
                            label,
                            style: FoamText.labelLg(color: AppColors.onPrimary),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tintedCta({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    double height = 48,
  }) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: FoamRadius.allMd,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: FoamRadius.allMd,
        child: InkWell(
          borderRadius: FoamRadius.allMd,
          onTap: onTap,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: FoamText.labelLg(color: AppColors.primary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tintPill({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primaryTint,
          borderRadius: FoamRadius.allMd,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AppColors.primary),
            const SizedBox(width: 4),
            Text(label, style: FoamText.labelMd(color: AppColors.primary)),
          ],
        ),
      ),
    );
  }

  Widget _iconChip({
    required IconData icon,
    required Color background,
    required Color foreground,
    double size = 40,
    double iconSize = 18,
  }) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: FoamRadius.allMd,
      ),
      child: Icon(icon, size: iconSize, color: foreground),
    );
  }

  Widget _sectionCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // Pending approval state
  // ─────────────────────────────────────────────────────────────────

  Widget _buildPendingApprovalBanner() {
    return _sectionCard(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _iconChip(
              icon: Icons.hourglass_top,
              background: AppColors.tertiaryContainer.withValues(alpha: 0.15),
              foreground: AppColors.tertiary,
              size: 40,
              iconSize: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Approval In Progress', style: FoamText.titleMd()),
                  const SizedBox(height: 4),
                  Text(
                    'Your rider profile is currently pending verification by Foam Operations. Live customer dispatch alerts will appear automatically as soon as your registration is approved.',
                    style: FoamText.bodyMd(),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: _tintedCta(
            icon: Icons.refresh,
            label: 'Check Approval Status',
            onTap: () async {
              final p = Provider.of<RiderProvider>(context, listen: false);
              final messenger = ScaffoldMessenger.of(context);
              final updated = await p.fetchRiderProfile();
              if (!mounted) return;
              if (updated?.approvalStatus.toUpperCase() == 'APPROVED') {
                await p.fetchAvailableRides();
                await p.fetchWallet();
                messenger.showSnackBar(
                  SnackBar(
                    content: const Text('🎉 Your rider account is now approved!'),
                    backgroundColor: AppColors.primary,
                  ),
                );
              } else {
                messenger.showSnackBar(
                  SnackBar(
                    content: const Text(
                        'Status refreshed. Account is still pending approval.'),
                    backgroundColor: AppColors.tertiary,
                  ),
                );
              }
            },
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // Metrics
  // ─────────────────────────────────────────────────────────────────

  Widget _buildMetricsRow(RiderProvider provider) {
    return Row(
      children: [
        Expanded(
          child: _buildMetricCard(
            title: 'Wallet Balance',
            value: '₦${currencyFormatter.format(provider.walletBalance)}',
            icon: Icons.account_balance_wallet,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMetricCard(
            title: 'Completed',
            value:
                '${provider.currentRider?.totalRides ?? provider.history.length}',
            icon: Icons.check_circle,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMetricCard(
            title: 'Rider Rating',
            value: (provider.currentRider?.isNew ?? true)
                ? 'New'
                : '★ ${provider.currentRider!.rating.toStringAsFixed(1)}',
            icon: Icons.star,
            color: AppColors.tertiary,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FoamText.titleLg(),
          ),
          const SizedBox(height: 2),
          Text(title, style: FoamText.labelSm()),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // Active ride banner
  // ─────────────────────────────────────────────────────────────────

  Widget _buildActiveRideBanner(ActiveRide ride) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.directions_bike,
                        color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Active Delivery (${ride.orderNumber})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FoamText.titleMd(color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: FoamRadius.allSm,
                ),
                child: Text(
                  ride.stage.replaceAll('_', ' '),
                  style: FoamText.labelSm(color: AppColors.onPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Deliver from ${ride.storeName} to ${ride.deliveryAddress}',
            style: FoamText.bodyMd(color: AppColors.onSurface),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: _gradientCta(
              icon: Icons.route,
              label: 'Open Delivery Progress Tracker',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => RiderActiveRideScreen(ride: ride)),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.center,
            child: TextButton.icon(
              onPressed: () => _confirmClearActiveRide(ride),
              icon: Icon(Icons.close, size: 16, color: AppColors.onSurfaceVariant),
              label: Text(
                'Clear stale ride',
                style: FoamText.labelMd(color: AppColors.onSurfaceVariant),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmClearActiveRide(ActiveRide ride) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allXl),
        title: Text('Clear this ride?', style: FoamText.titleLg()),
        content: Text(
          'Only do this if order ${ride.orderNumber} is already finished or was released on the server. It removes the ride from this device.',
          style: FoamText.bodyMd(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Keep',
                style: FoamText.labelMd(color: AppColors.onSurfaceVariant)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onError,
              shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
            ),
            onPressed: () {
              Provider.of<RiderProvider>(context, listen: false)
                  .discardActiveRide();
              Navigator.pop(ctx);
            },
            child: Text('Clear Ride',
                style: FoamText.labelMd(color: AppColors.onError)),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // Ride card (live / approved)
  // ─────────────────────────────────────────────────────────────────

  Widget _buildRideCard(AvailableRide ride, RiderProvider provider) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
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
              Expanded(
                child: Text(
                  ride.orderNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FoamText.monoMd(),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: const BorderRadius.all(Radius.circular(999)),
                ),
                child: Text(
                  '₦${currencyFormatter.format(ride.earnings)} Payout',
                  style: FoamText.labelMd(color: AppColors.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _iconChip(
                icon: Icons.storefront,
                background: AppColors.primaryTint,
                foreground: AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ride.storeName, style: FoamText.titleMd()),
                    Text(ride.pickupAddress, style: FoamText.bodyMd()),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _iconChip(
                icon: Icons.location_on,
                background: AppColors.errorContainer,
                foreground: AppColors.error,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Customer: ${ride.customerName}',
                        style: FoamText.titleMd()),
                    Text(ride.deliveryAddress, style: FoamText.bodyMd()),
                  ],
                ),
              ),
            ],
          ),
          if (ride.pickupTime != null && ride.pickupTime!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: FoamRadius.allMd,
              ),
              child: Row(
                children: [
                  Icon(Icons.schedule,
                      size: 16, color: AppColors.tertiary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Pickup Schedule: ${ride.pickupTime}',
                      style: FoamText.labelMd(),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.route,
                      size: 18, color: AppColors.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(
                    '${ride.distanceKm} km trip',
                    style: FoamText.bodyMd(),
                  ),
                ],
              ),
              _gradientCta(
                icon: Icons.bolt,
                label: 'Accept Ride',
                height: 44,
                horizontalPadding: 20,
                loading: provider.isLoading,
                onTap: provider.isLoading ? null : () => _handleAcceptRide(ride),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // Gated / empty states
  // ─────────────────────────────────────────────────────────────────

  Widget _buildGatedState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.lock_clock,
                size: 24, color: AppColors.tertiary),
          ),
          const SizedBox(height: 12),
          Text('Order Broadcast Locked', style: FoamText.titleMd()),
          const SizedBox(height: 4),
          Text(
            'Live customer dispatch notifications are locked until your rider account is verified and approved by admin.',
            textAlign: TextAlign.center,
            style: FoamText.bodyMd(),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyRidesState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.motorcycle,
                size: 24, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Text('No Rides Currently Available', style: FoamText.titleMd()),
          const SizedBox(height: 4),
          Text(
            'New customer pickups within your coverage zone will broadcast here automatically.',
            textAlign: TextAlign.center,
            style: FoamText.bodyMd(),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // Delivery coverage zone
  // ─────────────────────────────────────────────────────────────────

  Widget _buildCoverageZoneCard(RiderProvider provider) {
    final rider = provider.currentRider;
    final lat = rider?.coverageLatitude ?? 4.8633;
    final lng = rider?.coverageLongitude ?? 7.0292;
    final radius = rider?.coverageRadiusKm ?? 10.0;
    final areaSqKm = (3.14159 * radius * radius).toStringAsFixed(0);

    return _sectionCard(
      children: [
        Row(
          children: [
            _iconChip(
              icon: Icons.radar,
              background: AppColors.primaryTint,
              foreground: AppColors.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Delivery Coverage Zone', style: FoamText.titleMd()),
                  Text(
                    '${radius.toStringAsFixed(1)} km radius (~$areaSqKm km²)',
                    style: FoamText.labelSm(color: AppColors.primary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _tintPill(
              icon: Icons.tune,
              label: 'Adjust',
              onTap: () => _showAdjustCoverageModal(provider),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: FoamRadius.allMd,
          ),
          child: Row(
            children: [
              Icon(Icons.location_on,
                  size: 16, color: AppColors.onSurfaceVariant),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Center: ${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)} · Orders broadcast within this radius',
                  style: FoamText.labelSm(),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAdjustCoverageModal(RiderProvider provider) {
    final rider = provider.currentRider;
    double tempLat = rider?.coverageLatitude ?? 4.8633;
    double tempLng = rider?.coverageLongitude ?? 7.0292;
    double tempRadius = rider?.coverageRadiusKm ?? 10.0;
    String tempRoute = rider?.coverageRoute ?? 'Custom Zone';
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(FoamRadius.sheet)),
      ),
      builder: (modalCtx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(modalCtx).viewInsets.bottom,
        ),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.82,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceDim,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Adjust Coverage Zone', style: FoamText.titleLg()),
                      IconButton(
                        icon: Icon(Icons.close,
                            color: AppColors.onSurfaceVariant),
                        onPressed: () => Navigator.pop(modalCtx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: SingleChildScrollView(
                      child: RiderCoverageMapWidget(
                        initialCenter: LatLng(tempLat, tempLng),
                        initialRadiusKm: tempRadius,
                        height: 280,
                        showHeader: true,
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
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: _gradientCta(
                      icon: Icons.check,
                      label: 'Save Coverage Area',
                      height: 48,
                      loading: isSaving,
                      onTap: () async {
                        final navigator = Navigator.of(modalCtx);
                        final messenger = ScaffoldMessenger.of(context);
                        setModalState(() => isSaving = true);
                        await provider.updateCoverage(
                          latitude: tempLat,
                          longitude: tempLng,
                          radiusKm: tempRadius,
                          routeDescription: tempRoute,
                        );
                        if (!mounted) return;
                        navigator.pop();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Coverage updated to ${tempRadius.toStringAsFixed(1)} km radius',
                            ),
                            backgroundColor: AppColors.primary,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
