import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/core/services/foam_payment_service.dart';
import 'package:foam_mobile/core/Screens/billing/payment_success_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/billing_widget.dart';
import 'package:foam_mobile/widgets/foam_payment_sheet.dart';

class BillingScreen extends StatefulWidget {
  static const String id = '/billing_screen';

  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _plans = [];
  Map<String, dynamic>? _userSubscription;

  @override
  void initState() {
    super.initState();
    _fetchPlansAndStatus();
  }

  Map<String, String> get _headers => {
        "Authorization": "Bearer ${HiveClass.getToken()}",
        "Accept": "application/json",
        "Content-Type": "application/json",
      };

  Future<void> _fetchPlansAndStatus() async {
    try {
      final plansRes = await http.get(
        Uri.parse("${Constants.url}/api/subscriptions/plans"),
        headers: _headers,
      );
      if (plansRes.statusCode == 200) {
        final data = jsonDecode(plansRes.body);
        _plans = List<Map<String, dynamic>>.from(data['plans'] ?? []);
      }
    } catch (e) {
      debugPrint('Error fetching plans: $e');
    }

    try {
      final subRes = await http.get(
        Uri.parse("${Constants.url}/api/subscriptions/my-subscription"),
        headers: _headers,
      );
      if (subRes.statusCode == 200) {
        // Keep null for clean buyflow and plan selection
        _userSubscription = null;
      }
    } catch (e) {
      debugPrint('Error fetching current subscription: $e');
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _subscribeToPlan(Map<String, dynamic> plan) async {
    final name = plan['name'] ?? 'Plan';
    final double price = (plan['price'] as num?)?.toDouble() ?? 0.0;

    final result = await FoamPaymentSheet.show(
      context: context,
      title: 'Subscribe to Plan',
      itemTitle: name,
      itemSubtitle: plan['subtitle'] ?? 'Laundry Subscription Plan',
      amount: price,
      cycleLabel: '/ month',
      purpose: FoamPaymentPurpose.subscription,
      plan: plan,
    );

    if (result != null && mounted) {
      if (result.success) {
        _fetchPlansAndStatus();
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PaymentSuccessScreen(
              title: 'Subscription Activated! 🎉',
              subtitle: 'Your $name laundry plan is now active.',
              itemTitle: name,
              amount: price,
              paymentMethod: result.data?['paymentMethod'] ?? 'Google Pay',
              reference: result.reference ?? '',
              details: [
                if (plan['itemQuota'] != null)
                  MapEntry(
                      'Monthly Quota', '${plan['itemQuota']} clothing items'),
                if (plan['turnaroundDays'] != null)
                  MapEntry(
                      'Turnaround', '${plan['turnaroundDays']} business days'),
                if (plan['freePickupsCount'] != null)
                  MapEntry('Free Pickups',
                      '${plan['freePickupsCount']} monthly pickups included'),
              ],
              primaryButtonLabel: 'View Subscription',
              onPrimaryPressed: () {
                Navigator.pop(context);
                _fetchPlansAndStatus();
              },
            ),
          ),
        );
      } else {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surfaceContainerLowest,
            shape: RoundedRectangleBorder(borderRadius: FoamRadius.allLg),
            title: Row(
              children: [
                const Icon(Icons.error_outline_rounded,
                    color: AppColors.error, size: 24),
                const SizedBox(width: 8),
                Text('Payment Failed', style: FoamText.titleMd()),
              ],
            ),
            content: Text(
              result.message,
              style: FoamText.bodyMd(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('OK',
                    style: FoamText.labelLg(color: AppColors.primary)),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> _showHistoryModal() async {
    final history = await FoamPaymentService.fetchSubscriptionHistory();

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.72,
          decoration: const BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.vertical(top: Radius.circular(FoamRadius.sheet)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text('Subscription History',
                        style: FoamText.headlineMd()),
                  ),
                  _buildHeaderIcon(
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.pop(ctx),
                    filled: true,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: history.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: AppColors.primaryTint,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.receipt_long_rounded,
                                  size: 24, color: AppColors.primary),
                            ),
                            const SizedBox(height: 12),
                            Text('No past subscription records found',
                                style: FoamText.titleLg(),
                                textAlign: TextAlign.center),
                            const SizedBox(height: 8),
                            Text(
                              'Your monthly plan renewals and invoices will appear here once you subscribe.',
                              style: FoamText.bodyMd(
                                  color: AppColors.onSurfaceVariant),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        itemCount: history.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (ctx, i) {
                          final sub = history[i];
                          final plan = sub['plan'] ?? {};
                          final status = sub['status'] ?? 'UNKNOWN';
                          final method = sub['paymentMethod'] ?? 'WALLET';
                          final isAct = status == 'ACTIVE';
                          final priceFormatted =
                              NumberFormat('#,###').format(plan['price'] ?? 0);

                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLow,
                              borderRadius: FoamRadius.allLg,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: isAct
                                        ? AppColors.primaryTint
                                        : AppColors.surfaceContainerHigh,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isAct
                                        ? Icons.check_circle_rounded
                                        : Icons.history_rounded,
                                    color: isAct
                                        ? AppColors.primary
                                        : AppColors.onSurfaceVariant,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        plan['name'] ?? 'Subscription',
                                        style: FoamText.titleMd(),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Paid via $method • Status: $status',
                                        style: FoamText.labelSm(
                                            color: AppColors.onSurfaceVariant),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '₦$priceFormatted',
                                  style:
                                      FoamText.labelLg(color: AppColors.primary),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 16),
              Material(
                color: AppColors.primaryTint,
                borderRadius: FoamRadius.allMd,
                child: InkWell(
                  borderRadius: FoamRadius.allMd,
                  onTap: () => Navigator.pop(ctx),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Browse Laundry Plans',
                            style: FoamText.labelLg(color: AppColors.primary)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final GlobalKey<ScaffoldMessengerState> scaffoldKey =
        GlobalKey<ScaffoldMessengerState>();

    return ScaffoldMessenger(
      key: scaffoldKey,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: PreferredSize(
          preferredSize:
              Size.fromHeight(64 + MediaQuery.of(context).padding.top),
          child: Container(
            color: AppColors.background,
            padding: EdgeInsets.fromLTRB(
              24,
              MediaQuery.of(context).padding.top + 16,
              24,
              16,
            ),
            child: Row(
              children: [
                _buildHeaderIcon(
                  icon: Icons.arrow_back_rounded,
                  onTap: () => Navigator.pop(context),
                  filled: true,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Billing & Subscriptions',
                    style: FoamText.headlineMd(),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                _buildHeaderIcon(
                  icon: Icons.history_rounded,
                  onTap: _showHistoryModal,
                ),
              ],
            ),
          ),
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary))
            : RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _fetchPlansAndStatus,
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 32.0),
                  children: [
                    // Active Subscription Card
                    if (_userSubscription != null) ...[
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          borderRadius: FoamRadius.allLg,
                          border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.25),
                              width: 1.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.verified_rounded,
                                        color: AppColors.primary, size: 26),
                                    const SizedBox(width: 8),
                                    Text(
                                      _userSubscription!['plan']?['name'] ??
                                          'Active Plan',
                                      style: FoamText.titleMd(
                                          color: AppColors.primary),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${_userSubscription!['status'] ?? 'ACTIVE'}',
                                    style: FoamText.labelSm(
                                            color: AppColors.onPrimary)
                                        .copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                _buildQuotaChip(
                                  Icons.calendar_today_rounded,
                                  '${_userSubscription!['daysRemaining'] ?? 30} days left',
                                ),
                                const SizedBox(width: 8),
                                _buildQuotaChip(
                                  Icons.checkroom_rounded,
                                  '${_userSubscription!['remainingQuota'] ?? 0} items rem.',
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Payment Method: ${_userSubscription!['paymentMethod'] ?? 'WALLET'}',
                              style: FoamText.labelMd(
                                  color: AppColors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Section Heading
                    Text(
                      _userSubscription != null
                          ? 'Available Plans'
                          : 'Choose a Laundry Plan',
                      style: FoamText.headlineMd(),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Flexible monthly laundry packages built around your routine with priority pickup and free delivery.',
                      style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 20),

                    // Plans List
                    if (_plans.isNotEmpty)
                      ..._plans.asMap().entries.map((entry) {
                        final index = entry.key;
                        final plan = entry.value;
                        final rawServices = plan['features'] as List? ?? [];
                        final services =
                            rawServices.map((e) => e.toString()).toList();
                        final isCurrentPlan = _userSubscription != null &&
                            _userSubscription!['planId'] == plan['id'] &&
                            _userSubscription!['status'] == 'ACTIVE';

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 20.0),
                          child: BillingWidget(
                            title: plan['name'] ?? 'Plan',
                            subtitle:
                                plan['subtitle'] ?? plan['description'] ?? '',
                            price: '${plan['price'] ?? 0}',
                            services: services,
                            isPopular: plan['isPopular'] ?? (index == 0),
                            isCurrentPlan: isCurrentPlan,
                            additionalBenefits: isCurrentPlan
                                ? const [
                                    'Active subscription on your account 🎉'
                                  ]
                                : const [],
                            isComingSoon: false,
                            onGetStarted: () => _subscribeToPlan(plan),
                          ),
                        );
                      })
                    else ...[
                      // Fallback Pro Plan
                      Padding(
                        padding: const EdgeInsets.only(bottom: 20.0),
                        child: BillingWidget(
                          title: 'Standard Plan (Pro)',
                          subtitle:
                              'Complete all-in-one laundry care for busy individuals and families.',
                          price: '74,000',
                          isPopular: true,
                          services: const [
                            '100 items for laundry per month',
                            'Wash & fold + crisp ironing',
                            'Priority 2-day turnaround',
                            '2 free doorstep pickups & deliveries monthly',
                          ],
                          additionalBenefits: const [
                            '10% discount on overflow laundry beyond quota',
                          ],
                          isComingSoon: false,
                          onGetStarted: () => _subscribeToPlan({
                            'id': 1,
                            'name': 'Standard Plan (Pro)',
                            'price': 74000,
                          }),
                        ),
                      ),
                      // Fallback Basic Plan B (Light)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 20.0),
                        child: BillingWidget(
                          title: 'Basic Plan B (Light)',
                          subtitle: 'Flexible care for essential clothing items.',
                          price: '44,000',
                          services: const [
                            '50 items monthly limit',
                            'Standard wash, iron & fold',
                            '3–4 days turnaround',
                            '10% off extra items',
                          ],
                          additionalBenefits: const [],
                          isComingSoon: false,
                          onGetStarted: () => _subscribeToPlan({
                            'id': 3,
                            'name': 'Basic Plan B (Light)',
                            'price': 44000,
                          }),
                        ),
                      ),
                      // Fallback Basic Plan A (Heavy)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 20.0),
                        child: BillingWidget(
                          title: 'Basic Plan A (Heavy)',
                          subtitle: 'Twice monthly regular laundry pickups.',
                          price: '54,000',
                          services: const [
                            '35 items per month',
                            'Standard wash, iron & fold',
                            '3–4 days turnaround',
                            '1 free pickup & return monthly',
                          ],
                          additionalBenefits: const [],
                          isComingSoon: false,
                          onGetStarted: () => _subscribeToPlan({
                            'id': 2,
                            'name': 'Basic Plan A (Heavy)',
                            'price': 54000,
                          }),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildHeaderIcon({
    required IconData icon,
    required VoidCallback onTap,
    bool filled = false,
  }) {
    return Material(
      color: filled
          ? AppColors.surfaceContainerLow
          : AppColors.surfaceContainerLowest,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(icon, size: 20, color: AppColors.onSurface),
        ),
      ),
    );
  }

  Widget _buildQuotaChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allSm,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: FoamText.labelSm(color: AppColors.primary)
                .copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
