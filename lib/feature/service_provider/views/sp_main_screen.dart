import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/core/Screens/main_screen.dart';
import 'package:foam_mobile/core/hive/hive.dart';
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
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Row(
          children: [
            Icon(AppIcons.cleaningService, size: 22, color: AppColors.primary),
            const SizedBox(width: 10),
            Text(
              'Client Requests',
              style: FoamText.headlineMd(
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.fetchRequests(),
        color: AppColors.primary,
        child: requests.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 100),
                  Icon(AppIcons.emptyRequests, size: 54, color: AppColors.onSurfaceVariant),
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
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: requests.length,
                itemBuilder: (ctx, i) {
                  final req = requests[i];
                  return _requestCard(context, req);
                },
              ),
      ),
    );
  }

  Widget _requestCard(BuildContext context, ServiceRequestModel req) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    req.serviceName,
                    style: FoamText.titleMd(
                      color: AppColors.onSurface,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: FoamRadius.allXl,
                    ),
                    child: Text(
                      req.status,
                      style: FoamText.labelMd(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(AppIcons.person, size: 15, color: AppColors.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text(
                    req.customerName,
                    style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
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
                  Icon(AppIcons.calendar, size: 14, color: AppColors.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text(
                    DateFormat('MMM d, yyyy').format(req.scheduledDate),
                    style: FoamText.labelLg(color: AppColors.onSurface),
                  ),
                  const Spacer(),
                  Text(
                    '${req.quotes.length} Quotes • View & Reply',
                    style: FoamText.monoMd(
                      color: AppColors.primary,
                    ),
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
class _JobsTab extends StatelessWidget {
  final ServiceProviderProvider provider;

  const _JobsTab({required this.provider});

  @override
  Widget build(BuildContext context) {
    final jobs = provider.jobs;
    final currencyFormat = NumberFormat('#,###');

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Assigned Jobs',
          style: FoamText.headlineMd(
            color: AppColors.primary,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.fetchJobs(),
        color: AppColors.primary,
        child: jobs.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 100),
                  Icon(AppIcons.emptyJobs, size: 54, color: AppColors.onSurfaceVariant),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      'No active or past jobs yet.',
                      style: FoamText.titleMd(color: AppColors.onSurfaceVariant),
                    ),
                  ),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: jobs.length,
                itemBuilder: (ctx, i) {
                  final job = jobs[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: FoamRadius.allXl,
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
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '₦${currencyFormat.format(job.agreedPrice)}',
                                  style: FoamText.titleLg(
                                    color: AppColors.onSurface,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryTint,
                                    borderRadius: FoamRadius.allXl,
                                  ),
                                  child: Text(
                                    job.status,
                                    style: FoamText.labelMd(
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Client: ${job.customerName}',
                              style: FoamText.titleMd(color: AppColors.onSurface),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              job.customerAddress,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

// Tab 3: Profile
class _ProfileTab extends StatelessWidget {
  final ServiceProviderProvider provider;

  const _ProfileTab({required this.provider});

  @override
  Widget build(BuildContext context) {
    final profile = provider.profile;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Provider Profile',
          style: FoamText.headlineMd(
            color: AppColors.primary,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(AppIcons.cleaningService, size: 40, color: AppColors.onPrimary),
            ),
            const SizedBox(height: 14),
            Text(
              profile?.businessName ?? 'Cleaning Service Provider',
              style: FoamText.headlineMd(color: AppColors.onSurface),
            ),
            const SizedBox(height: 4),
            Text(
              'Operating Radius: ${profile?.coverageRadiusKm.toStringAsFixed(0) ?? '15'} km',
              style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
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
                  _statItem('Status', profile?.status ?? 'APPROVED'),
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
            const SizedBox(height: 24),
            SizedBox(
              height: 54,
              width: double.infinity,
              child: Material(
                color: Colors.transparent,
                borderRadius: FoamRadius.allMd,
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: AppColors.primaryGradient,
                    ),
                    borderRadius: FoamRadius.allMd,
                  ),
                  child: InkWell(
                    borderRadius: FoamRadius.allMd,
                    onTap: () {
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        MainScreen.id,
                        (route) => false,
                      );
                    },
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(AppIcons.switchApp,
                              color: AppColors.onPrimary, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Switch to Customer App',
                            style: FoamText.labelLg(
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 54,
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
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
                  'Log Out',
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
