import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/core/Screens/home/notifications/notification_screen.dart';
import 'package:foam_mobile/core/Screens/help/help_screen.dart';
import 'package:foam_mobile/core/Screens/main_screen.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/core/services/notification_service.dart';
import 'package:foam_mobile/core/services/socket_service.dart';
import 'package:foam_mobile/feature/disputes/views/my_disputes_screen.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/service_provider/controller/service_provider_provider.dart';
import 'package:foam_mobile/feature/service_provider/views/sp_active_job_screen.dart';
import 'package:foam_mobile/feature/service_provider/views/sp_manage_offerings_screen.dart';
import 'package:foam_mobile/feature/service_provider/views/sp_manage_profile_screen.dart';
import 'package:foam_mobile/feature/service_provider/views/sp_request_detail_screen.dart';
import 'package:foam_mobile/feature/service_provider/views/sp_wallet_screen.dart';
import 'package:foam_mobile/feature/vendor/onboarding/vendor_pending_verification_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/foam_back_scope.dart';
import 'package:foam_mobile/widgets/foam_bottom_nav.dart';

class SPMainScreen extends StatefulWidget {
  static const String id = '/service_provider/main';

  const SPMainScreen({super.key});

  @override
  State<SPMainScreen> createState() => _SPMainScreenState();
}

class _SPMainScreenState extends State<SPMainScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = Provider.of<ServiceProviderProvider>(context, listen: false);
      await provider.fetchProfile();
      if (provider.profile != null && !provider.profile!.isApproved) {
        if (mounted) {
          Navigator.pushReplacementNamed(context, VendorPendingVerificationScreen.id);
          return;
        }
      }
      provider.fetchRequests();
      provider.fetchJobs();
      provider.fetchWallet();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ServiceProviderProvider>(context);

    final tabs = [
      _RequestsTab(provider: provider),
      _JobsTab(provider: provider),
      const SPWalletScreen(),
      _ProfileTab(provider: provider),
    ];

    return FoamBackScope(
      onBackToHome: () {
        if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
          return true;
        }
        return false;
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: IndexedStack(
          index: _currentIndex,
          children: tabs,
        ),
        bottomNavigationBar: FoamBottomNav(
          currentIndex: _currentIndex,
          onTap: (idx) => setState(() => _currentIndex = idx),
          items: const [
            FoamNavItem(
              icon: AppIcons.requests,
              activeIcon: AppIcons.requestsActive,
              label: 'Requests',
            ),
            FoamNavItem(
              icon: AppIcons.jobs,
              activeIcon: AppIcons.jobsActive,
              label: 'Jobs',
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
}

// Tab 0: Requests
class _RequestsTab extends StatelessWidget {
  final ServiceProviderProvider provider;

  const _RequestsTab({required this.provider});

  @override
  Widget build(BuildContext context) {
    final requests = provider.incomingRequests;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => provider.fetchRequests(),
          color: AppColors.primary,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            children: [
              _header(context),
              const SizedBox(height: 20),
              if (requests.isEmpty) ...[
                const SizedBox(height: 80),
                Icon(AppIcons.emptyRequests,
                    size: 54, color: AppColors.onSurfaceVariant),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    'No new quote requests right now.',
                    style: FoamText.titleMd(color: AppColors.onSurfaceVariant),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    'You will see customer quote requests within your coverage radius here.',
                    textAlign: TextAlign.center,
                    style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                  ),
                ),
              ] else
                for (final req in requests) _requestCard(context, req),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Row(
      children: [
        Icon(AppIcons.cleaningService, size: 22, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Client Requests',
            style: FoamText.headlineMd(color: AppColors.primary),
          ),
        ),
        Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.pushNamed(context, NotificationScreen.id),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(AppIcons.notifications,
                  size: 22, color: AppColors.onSurfaceVariant),
            ),
          ),
        ),
      ],
    );
  }

  Widget _requestCard(BuildContext context, ServiceRequestModel req) {
    final quote = req.latestQuote;
    final priceLabel = quote?.amount != null
        ? '₦${NumberFormat('#,###').format(quote!.amount)}'
        : 'Awaiting your quote';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SPRequestDetailScreen(request: req),
            ),
          );
        },
        borderRadius: FoamRadius.allXl,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      req.serviceName,
                      style: FoamText.titleMd(color: AppColors.onSurface),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      req.status.replaceAll('_', ' '),
                      style: FoamText.labelSm(color: AppColors.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(AppIcons.person,
                      size: 15, color: AppColors.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      req.customerName,
                      style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(AppIcons.location, size: 15, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      req.customerAddress,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(AppIcons.calendar,
                      size: 14, color: AppColors.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text(
                    DateFormat('EEE, d MMM').format(req.scheduledDate),
                    style: FoamText.labelLg(color: AppColors.onSurface),
                  ),
                  const Spacer(),
                  Text(
                    priceLabel,
                    style: FoamText.monoMd(color: AppColors.primary),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Tab 1: Jobs
class _JobsTab extends StatefulWidget {
  final ServiceProviderProvider provider;

  const _JobsTab({required this.provider});

  @override
  State<_JobsTab> createState() => _JobsTabState();
}

class _JobsTabState extends State<_JobsTab> {
  int _segment = 0; // 0 = Upcoming, 1 = In progress, 2 = Completed
  bool _sortByPrice = false;

  static const _segments = ['Upcoming', 'In progress', 'Completed'];

  List<ServiceJobModel> _visibleJobs(List<ServiceJobModel> jobs) {
    final filtered = jobs.where((job) {
      switch (_segment) {
        case 1:
          return job.isInProgress || job.isProviderDone;
        case 2:
          return job.isCompleted || job.status == 'CANCELLED';
        default:
          return job.isScheduled;
      }
    }).toList();
    filtered.sort((a, b) => _sortByPrice
        ? b.agreedPrice.compareTo(a.agreedPrice)
        : a.scheduledDate.compareTo(b.scheduledDate));
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final jobs = _visibleJobs(provider.jobs);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => provider.fetchJobs(),
          color: AppColors.primary,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Jobs',
                      style: FoamText.headlineMd(color: AppColors.primary),
                    ),
                  ),
                  PopupMenuButton<bool>(
                    tooltip: 'Sort jobs',
                    onSelected: (byPrice) => setState(() => _sortByPrice = byPrice),
                    itemBuilder: (_) => [
                      CheckedPopupMenuItem(
                        value: false,
                        checked: !_sortByPrice,
                        child: Text('Sort by date',
                            style: FoamText.bodyLg(color: AppColors.onSurface)),
                      ),
                      CheckedPopupMenuItem(
                        value: true,
                        checked: _sortByPrice,
                        child: Text('Sort by price',
                            style: FoamText.bodyLg(color: AppColors.onSurface)),
                      ),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(AppIcons.filter,
                          size: 22, color: AppColors.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (int i = 0; i < _segments.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: _segmentPill(i)),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              if (jobs.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 80),
                  child: Column(
                    children: [
                      Icon(AppIcons.emptyJobs,
                          size: 54, color: AppColors.onSurfaceVariant),
                      const SizedBox(height: 16),
                      Center(
                        child: Text(
                          'No ${_segments[_segment].toLowerCase()} jobs.',
                          style: FoamText.titleMd(
                              color: AppColors.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final job in jobs) _jobCard(context, job),
            ],
          ),
        ),
      ),
    );
  }

  Widget _segmentPill(int index) {
    final selected = _segment == index;
    return Material(
      color: selected ? AppColors.onSurface : AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(100),
      child: InkWell(
        borderRadius: BorderRadius.circular(100),
        onTap: () => setState(() => _segment = index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Center(
            child: Text(
              _segments[index],
              style: FoamText.labelLg(
                color: selected ? AppColors.surface : AppColors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _jobCard(BuildContext context, ServiceJobModel job) {
    final currencyFormat = NumberFormat('#,###');
    final active = job.isInProgress;
    final muted = job.isCompleted || job.status == 'CANCELLED';

    final dateStr = DateUtils.isSameDay(job.scheduledDate, DateTime.now())
        ? 'Today'
        : DateFormat('EEE, d MMM').format(job.scheduledDate);
    final time = job.scheduledTime;
    final dateLabel =
        (time != null && time.isNotEmpty) ? '$dateStr · $time' : dateStr;

    final statusColor = muted
        ? AppColors.onSurfaceVariant
        : (job.isScheduled ? AppColors.onSurfaceVariant : AppColors.primary);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
        border: active
            ? Border.all(color: AppColors.primary, width: 1.5)
            : null,
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SPActiveJobScreen(job: job),
            ),
          );
        },
        borderRadius: FoamRadius.allXl,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      job.serviceTitle ?? 'Cleaning Job',
                      style: FoamText.titleMd(
                        color: muted
                            ? AppColors.onSurfaceVariant
                            : AppColors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: muted
                          ? AppColors.surfaceContainerHigh
                          : AppColors.primaryTint,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      job.readableStatus.toUpperCase(),
                      style: FoamText.labelSm(color: statusColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(AppIcons.person,
                      size: 15, color: AppColors.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      job.customerName,
                      style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(AppIcons.location, size: 15, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      job.customerAddress,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(AppIcons.calendar,
                      size: 14, color: AppColors.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text(
                    dateLabel,
                    style: FoamText.labelLg(color: AppColors.onSurface),
                  ),
                  const Spacer(),
                  Text(
                    '₦${currencyFormat.format(job.agreedPrice)}',
                    style: FoamText.monoMd(
                      color: muted
                          ? AppColors.onSurfaceVariant
                          : AppColors.primary,
                    ),
                  ),
                ],
              ),
              if (active) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    onPressed: () => _markComplete(context, job),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.onSurface,
                      foregroundColor: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(FoamRadius.base),
                      ),
                    ),
                    child: Text(
                      'Mark as Complete',
                      style: FoamText.labelLg(color: AppColors.surface),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _markComplete(BuildContext context, ServiceJobModel job) async {
    final ok = await widget.provider.completeJob(job.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Job marked as finished. Awaiting customer confirmation.'
              : (widget.provider.errorMessage ?? 'Could not complete the job.'),
          style: FoamText.bodyMd(color: AppColors.onPrimary),
        ),
        backgroundColor: ok ? AppColors.primary : AppColors.error,
      ),
    );
  }
}

// Tab 3: Profile
class _ProfileTab extends StatelessWidget {
  final ServiceProviderProvider provider;

  const _ProfileTab({required this.provider});

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'SP';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final profile = provider.profile;
    final businessName = profile?.businessName ?? 'Cleaning Service Provider';

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            Row(
              children: [
                Icon(AppIcons.cleaningService, size: 22, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Profile',
                    style: FoamText.headlineMd(color: AppColors.primary),
                  ),
                ),
                Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.pushNamed(context, NotificationScreen.id),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(AppIcons.notifications,
                          size: 22, color: AppColors.onSurfaceVariant),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: FoamRadius.allXl,
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      _initials(businessName),
                      style: FoamText.titleLg(color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          businessName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FoamText.titleLg(color: AppColors.onSurface),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Cleaning services · ${profile?.coverageRadiusKm.toStringAsFixed(0) ?? '15'} km radius',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint,
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(AppIcons.verified, size: 12, color: AppColors.primary),
                              const SizedBox(width: 4),
                              Text(
                                profile?.status ?? 'Verified',
                                style: FoamText.labelSm(color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: FoamRadius.allXl,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _statItem('Rating', '★ ${profile?.rating.toStringAsFixed(1) ?? '5.0'}'),
                  _statItem('Jobs Done', '${profile?.totalJobs ?? 0}'),
                  _statItem('Wallet', '₦${NumberFormat('#,###').format(provider.walletBalance)}'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _manageTile(
              context,
              icon: AppIcons.stores,
              title: 'Business profile',
              subtitle: 'Name, description, coverage, hours & payout details',
              route: SPManageProfileScreen.id,
            ),
            _manageTile(
              context,
              icon: AppIcons.cleaningService,
              title: 'Services & pricing',
              subtitle: '${profile?.offerings.length ?? 0} services in your catalog',
              route: SPManageOfferingsScreen.id,
            ),
            _manageTile(
              context,
              icon: AppIcons.wallet,
              title: 'Wallet & payouts',
              subtitle: 'Balance, transactions & withdrawals',
              route: SPWalletScreen.id,
            ),
            _manageTile(
              context,
              icon: AppIcons.report,
              title: 'My disputes',
              subtitle: 'Issues raised on jobs, payments or payouts',
              route: MyDisputesScreen.id,
            ),
            _manageTile(
              context,
              icon: AppIcons.notifications,
              title: 'Notifications',
              subtitle: 'Updates on requests, jobs and payouts',
              route: NotificationScreen.id,
            ),
            _manageTile(
              context,
              icon: AppIcons.info,
              title: 'Help & support',
              subtitle: 'FAQs, guides and how to reach us',
              route: HelpScreen.id,
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 54,
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  NotificationService.logoutUser();
                  SocketService.disconnect();
                  HiveClass.clearHive();
                  context.read<ServiceProviderProvider>().clearSession();
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/log_in',
                    (route) => false,
                  );
                },
                icon: Icon(AppIcons.logout, size: 18, color: AppColors.error),
                label: Text(
                  'Sign out',
                  style: FoamText.labelLg(color: AppColors.error),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide.none,
                  backgroundColor: AppColors.errorContainer.withValues(alpha: 0.35),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(FoamRadius.md),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  MainScreen.id,
                  (route) => false,
                );
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(AppIcons.switchApp, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Switch to Customer App',
                    style: FoamText.labelLg(color: AppColors.primary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _manageTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required String route,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: FoamRadius.allXl),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: FoamRadius.allSm),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
        title: Text(title, style: FoamText.titleMd(color: AppColors.onSurface)),
        subtitle: Text(subtitle, style: FoamText.bodyMd(color: AppColors.onSurfaceVariant)),
        trailing: Icon(AppIcons.forward, size: 14, color: AppColors.onSurfaceVariant),
        onTap: () => Navigator.pushNamed(context, route),
      ),
    );
  }

  Widget _statItem(String label, String val) {
    return Column(
      children: [
        Text(val, style: FoamText.titleLg(color: AppColors.onSurface)),
        const SizedBox(height: 2),
        Text(label, style: FoamText.bodyMd(color: AppColors.onSurfaceVariant)),
      ],
    );
  }
}
