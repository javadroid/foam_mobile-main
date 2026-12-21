import 'package:foam_mobile/feature/schedule_pickup/views/01_how_to_choose_screen.dart';
import 'package:foam_mobile/feature/cleaning/views/01_cleaning_providers_screen.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:foam_mobile/core/Screens/billing/billing_screen.dart';
import 'package:foam_mobile/core/Screens/billing/payment_success_screen.dart';
import 'package:foam_mobile/core/Screens/drawer.dart';
import 'package:foam_mobile/core/Screens/home/notifications/notification_screen.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/views/services_screen.dart';
import 'package:foam_mobile/core/Screens/profile/profile_image/controller/profile_pic_auth.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/discount_tile.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/widgets/foam_payment_sheet.dart';
import 'package:foam_mobile/widgets/safe_network_image.dart';
import 'package:foam_mobile/core/services/foam_payment_service.dart';

class HomePage extends StatefulWidget {
  final VoidCallback? toProfile;

  const HomePage({
    super.key,
    this.toProfile,
  });

  static const String id = '/homepage';

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentDiscountIndex = 0;
  Timer? _sliderTimer;
  final PageController _discountController = PageController(initialPage: 0);

  List<Map<String, dynamic>> _promotions = [];
  List<Map<String, dynamic>> _subscriptionPlans = [];

  final List<Map<String, String>> defaultDiscountDeals = [
    {
      'title': 'Save up to 30% this week',
      'promoPrefix': 'Special Offer',
      'promoValue': 'Save 30%',
      'description': 'On all wash & fold laundry services.',
    },
    {
      'title': 'Express doorstep pickup',
      'promoPrefix': 'From only',
      'promoValue': '₦800',
      'description': 'Clean clothes delivered right back to your door.',
    },
    {
      'title': 'Refer a friend',
      'promoPrefix': 'Get',
      'promoValue': '₦1,500',
      'description': 'Credit towards your next dry cleaning order.',
    },
  ];

  final GlobalKey<ScaffoldMessengerState> _scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    _fetchPromotions();
    _fetchSubscriptionPlans();
    _startAutoSlider();
  }

  Future<void> _fetchPromotions() async {
    try {
      final res =
          await http.get(Uri.parse("${Constants.url}/api/promotions/active"));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = List<Map<String, dynamic>>.from(data['promotions'] ?? []);
        if (list.isNotEmpty && mounted) {
          setState(() {
            _promotions = list;
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching promotions: $e");
    }
  }

  Future<void> _fetchSubscriptionPlans() async {
    try {
      final res =
          await http.get(Uri.parse("${Constants.url}/api/subscriptions/plans"));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = List<Map<String, dynamic>>.from(data['plans'] ?? []);
        if (list.isNotEmpty && mounted) {
          setState(() {
            _subscriptionPlans = list;
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching plans: $e");
    }
  }

  void _startAutoSlider() {
    _sliderTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      final count = _promotions.isNotEmpty
          ? _promotions.length
          : defaultDiscountDeals.length;
      if (count <= 1) return;

      if (_currentDiscountIndex < count - 1) {
        _currentDiscountIndex++;
      } else {
        _currentDiscountIndex = 0;
      }

      if (_discountController.hasClients) {
        _discountController.animateToPage(
          _currentDiscountIndex,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _sliderTimer?.cancel();
    _discountController.dispose();
    super.dispose();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final profilePicAuth = Provider.of<ProfilePicAuth>(context);
    final File profileImg = profilePicAuth.image;
    final bool hasValidImg =
        profileImg.path.isNotEmpty && profileImg.existsSync();

    final String firstName =
        auth.firstName.isNotEmpty ? auth.firstName : 'Friend';
    final String lastName = auth.lastName;
    final String addressStreet = auth.addressStreet.isNotEmpty
        ? auth.addressStreet
        : 'Set delivery address';

    final String initials = firstName.isNotEmpty && lastName.isNotEmpty
        ? '${firstName[0]}${lastName[0]}'.toUpperCase()
        : (firstName.isNotEmpty ? firstName[0].toUpperCase() : 'U');

    final int promoCount = _promotions.isNotEmpty
        ? _promotions.length
        : defaultDiscountDeals.length;

    return ScaffoldMessenger(
      key: _scaffoldKey,
      child: Scaffold(
        backgroundColor: AppColors.background,
        drawer: MyDrawer(
          firstName: firstName,
          scaffoldKey: _scaffoldKey,
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  // 1. Header
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: widget.toProfile,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [AppColors.aquaCyan, AppColors.primary],
                              ),
                              image: hasValidImg
                                  ? DecorationImage(
                                      image: FileImage(profileImg),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: !hasValidImg
                                ? Center(
                                    child: Text(
                                      initials,
                                      style: FoamText.titleMd(
                                          color: AppColors.onPrimary),
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_getGreeting()}, $firstName',
                                style: FoamText.titleLg(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              InkWell(
                                onTap: widget.toProfile,
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.location_on,
                                      size: 14,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        addressStreet,
                                        style: FoamText.labelSm(
                                            color: AppColors.onSurfaceVariant),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right,
                                      size: 14,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildHeaderIcon(
                          icon: Icons.notifications_none,
                          onTap: () => Navigator.of(context)
                              .pushNamed(NotificationScreen.id),
                        ),
                        const SizedBox(width: 4),
                        Builder(
                          builder: (ctx) => _buildHeaderIcon(
                            icon: Icons.menu,
                            onTap: () => Scaffold.of(ctx).openDrawer(),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 2. Quick Pickup Hero
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.primary, AppColors.aquaCyan],
                        ),
                        borderRadius: FoamRadius.allXl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'QUICK & RELIABLE',
                                  style: FoamText.labelSm(
                                          color: AppColors.onPrimary)
                                      .copyWith(letterSpacing: 0.4),
                                ),
                              ),
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.local_laundry_service_outlined,
                                  size: 20,
                                  color: AppColors.aquaMist,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Fresh Clothes in 24h',
                            style:
                                FoamText.headlineMd(color: AppColors.onPrimary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Doorstep laundry pickup and fast delivery across your city.',
                            style: FoamText.bodyMd(color: AppColors.onPrimary),
                          ),
                          const SizedBox(height: 16),
                          Material(
                            color: AppColors.surfaceContainerLowest,
                            borderRadius: FoamRadius.allMd,
                            child: InkWell(
                              borderRadius: FoamRadius.allMd,
                              onTap: () => Navigator.of(context)
                                  .pushNamed(HowToChooseScreen.id),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Schedule Pickup',
                                        style: FoamText.labelLg(
                                            color: AppColors.primary),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      Icons.arrow_forward,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 3. Promo Carousel
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final textScaler = MediaQuery.textScalerOf(context);
                      double textHeight(String text, TextStyle style, int lines,
                          double width) {
                        final painter = TextPainter(
                          text: TextSpan(text: text, style: style),
                          textDirection: Directionality.of(context),
                          textScaler: textScaler,
                          maxLines: lines,
                          ellipsis: '…',
                        )..layout(maxWidth: width);
                        final height = painter.height.ceilToDouble();
                        painter.dispose();
                        return height;
                      }

                      final claim = TextPainter(
                        text:
                            TextSpan(text: 'Claim', style: FoamText.labelMd()),
                        textDirection: Directionality.of(context),
                        textScaler: textScaler,
                      )..layout();
                      final textWidth = math.max(
                          1.0, constraints.maxWidth - 124 - claim.width);
                      final claimHeight = claim.height + 16;
                      claim.dispose();
                      double promoHeight = 0;
                      // Keep pages equal-height without stretching short offers.
                      for (var index = 0; index < promoCount; index++) {
                        final promo = _promotions.isNotEmpty
                            ? _promotions[index]
                            : defaultDiscountDeals[index];
                        final contentHeight = textHeight(
                              'SPECIAL OFFER',
                              FoamText.labelSm(),
                              1,
                              textWidth,
                            ) +
                            textHeight(promo['title'] ?? 'Special Offer',
                                FoamText.titleLg(), 2, textWidth) +
                            textHeight(
                                promo['subtitle'] ?? promo['description'] ?? '',
                                FoamText.bodyMd(),
                                2,
                                textWidth) +
                            8;
                        promoHeight = math.max(promoHeight,
                            40 + math.max(contentHeight, claimHeight));
                      }
                      return SizedBox(
                        height: promoHeight.ceilToDouble(),
                        child: PageView.builder(
                          controller: _discountController,
                          itemCount: promoCount,
                          onPageChanged: (idx) {
                            setState(() => _currentDiscountIndex = idx);
                          },
                          itemBuilder: (context, idx) {
                            if (_promotions.isNotEmpty) {
                              final promo = _promotions[idx];
                              final isAd = promo['type'] == 'SPONSORED_AD';
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                child: DiscountSlider(
                                  onPressed: () {
                                    final target = promo['targetAction'] ?? '';
                                    if (target == 'SERVICE_DRY_CLEANING') {
                                      Navigator.of(context).pushNamed(
                                        ServicesScreen.id,
                                        arguments: 'dry cleaning',
                                      );
                                    } else if (target == 'SUBSCRIPTION_PLANS') {
                                      Navigator.of(context)
                                          .pushNamed(BillingScreen.id);
                                    } else {
                                      Navigator.of(context).pushNamed(
                                        ServicesScreen.id,
                                        arguments: 'laundry',
                                      );
                                    }
                                  },
                                  isLoading: false,
                                  title: promo['title'] ?? 'Special Offer',
                                  promoPrefix:
                                      isAd ? 'Sponsored' : 'Special Offer',
                                  promoValue: promo['badgeText'] ?? '',
                                  description: promo['subtitle'] ?? '',
                                ),
                              );
                            }

                            final deal = defaultDiscountDeals[idx];
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              child: DiscountSlider(
                                onPressed: () {
                                  Navigator.of(context).pushNamed(
                                    ServicesScreen.id,
                                    arguments: 'laundry',
                                  );
                                },
                                isLoading: false,
                                title: deal['title']!,
                                promoPrefix: deal['promoPrefix']!,
                                promoValue: deal['promoValue']!,
                                description: deal['description']!,
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(promoCount, (i) {
                      final active = i == _currentDiscountIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        width: active ? 20 : 8,
                        height: 4,
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.primary
                              : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(100),
                        ),
                      );
                    }),
                  ),

                  const SizedBox(height: 24),

                  // 4. Choose a Service
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text('Choose a Service',
                              style: FoamText.titleLg()),
                        ),
                        // TextButton(
                        //   onPressed: () => Navigator.of(context)
                        //       .pushNamed(ServicesScreen.id),
                        //   child: Text(
                        //     'See All',
                        //     style: FoamText.labelMd(color: AppColors.primary),
                        //   ),
                        // ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Pick a service to get started — pickup and delivery included.',
                      style: FoamText.bodyMd(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        _buildWideServiceCard(
                          index: 0,
                          badge: 'Most Popular',
                          title: 'Laundry',
                          subtitle:
                              'Everyday wash, iron & fold with doorstep pickup.',
                          imageUrl: 'https://foamlaundryapp.com/service1.png',
                          onTap: () => Navigator.of(context).pushNamed(
                            ServicesScreen.id,
                            arguments: 'laundry',
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildWideServiceCard(
                          index: 1,
                          badge: 'Delicate Care',
                          title: 'Dry Cleaning',
                          subtitle: 'Delicate care for fine garments.',
                          imageUrl: 'https://foamlaundryapp.com/service3.png',
                          fallbackIcon: Icons.dry_cleaning,
                          onTap: () => Navigator.of(context).pushNamed(
                            ServicesScreen.id,
                            arguments: 'dry cleaning',
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildWideServiceCard(
                          index: 2,
                          badge: 'Home & Office',
                          title: 'House Cleaning',
                          subtitle: 'Home, office & deep sanitation.',
                          imageUrl: 'https://foamlaundryapp.com/service2.png',
                          fallbackIcon: Icons.cleaning_services,
                          onTap: () => Navigator.of(context).pushNamed(
                            CleaningProvidersScreen.id,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 5. Subscriptions
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child:
                              Text('Subscriptions', style: FoamText.titleLg()),
                        ),
                        TextButton(
                          onPressed: () =>
                              Navigator.of(context).pushNamed(BillingScreen.id),
                          child: Text(
                            'View Plans',
                            style: FoamText.labelMd(color: AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Get access to streamlined service with a plan built around how often you wash.',
                      style: FoamText.bodyMd(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: _subscriptionPlans.isNotEmpty
                          ? _subscriptionPlans.map((plan) {
                              final price = NumberFormat('#,###')
                                  .format(plan['price'] ?? 0);
                              return _buildPlanCard(
                                title: plan['name'] ?? 'Plan',
                                price: price,
                                subtitle: plan['subtitle'] ?? '',
                                isPopular: plan['isPopular'] ?? false,
                                features:
                                    List<String>.from(plan['features'] ?? []),
                                onGetStarted: () async {
                                  final double planPrice =
                                      (plan['price'] as num?)?.toDouble() ??
                                          0.0;
                                  final result = await FoamPaymentSheet.show(
                                    context: context,
                                    title: 'Subscribe to Plan',
                                    itemTitle: plan['name'] ?? 'Plan',
                                    itemSubtitle: plan['subtitle'] ??
                                        'Laundry Subscription Plan',
                                    amount: planPrice,
                                    cycleLabel: '/ month',
                                    purpose: FoamPaymentPurpose.subscription,
                                    plan: plan,
                                  );
                                  if (result != null && context.mounted) {
                                    if (result.success) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => PaymentSuccessScreen(
                                            title: 'Subscription Activated! 🎉',
                                            subtitle:
                                                'Your ${plan['name'] ?? 'Plan'} laundry plan is now active.',
                                            itemTitle: plan['name'] ?? 'Plan',
                                            amount: planPrice,
                                            paymentMethod:
                                                result.data?['paymentMethod'] ??
                                                    'Google Pay',
                                            reference: result.reference ?? '',
                                            primaryButtonLabel:
                                                'View Subscription',
                                            onPrimaryPressed: () {
                                              Navigator.pop(context);
                                              Navigator.pushNamed(
                                                  context, BillingScreen.id);
                                            },
                                          ),
                                        ),
                                      );
                                    } else {
                                      ScaffoldMessenger.maybeOf(context)
                                          ?.showSnackBar(
                                        SnackBar(
                                          content: Text(result.message),
                                          backgroundColor: AppColors.error,
                                        ),
                                      );
                                    }
                                  }
                                },
                              );
                            }).toList()
                          : [
                              _buildPlanCard(
                                title: 'Standard Plan (Pro)',
                                price: '74,000',
                                subtitle:
                                    'Complete all-in-one recurring laundry care',
                                isPopular: true,
                                features: const [
                                  '80 items monthly limit',
                                  'Wash, iron, fold & dry cleaning',
                                  '48 hours express turnaround',
                                  'Priority pickup & delivery',
                                ],
                              ),
                              _buildPlanCard(
                                title: 'Basic Plan B (Light)',
                                price: '44,000',
                                subtitle:
                                    'Flexible care for essential clothing items',
                                features: const [
                                  '50 items monthly limit',
                                  'Standard wash, iron & fold',
                                  '3–4 days turnaround',
                                  '10% discount on overflow laundry',
                                ],
                              ),
                              _buildPlanCard(
                                title: 'Basic Plan A (Heavy)',
                                price: '54,000',
                                subtitle:
                                    'Twice monthly regular laundry pickups',
                                features: const [
                                  '35 items per month',
                                  'Standard wash, iron & fold',
                                  '1 free pickup & return monthly',
                                  '10% discount on overflow laundry',
                                ],
                              ),
                            ],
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

  Widget _buildHeaderIcon(
      {required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 20, color: AppColors.onSurfaceVariant),
      ),
    );
  }

  Widget _buildWideServiceCard({
    required int index,
    required String badge,
    required String title,
    required String subtitle,
    required String imageUrl,
    required VoidCallback onTap,
    IconData fallbackIcon = Icons.local_laundry_service,
  }) {
    return _AnimatedServiceCard(
      index: index,
      badge: badge,
      title: title,
      subtitle: subtitle,
      imageUrl: imageUrl,
      fallbackIcon: fallbackIcon,
      onTap: onTap,
    );
  }

  Widget _buildPlanCard({
    required String title,
    required String price,
    required String subtitle,
    required List<String> features,
    bool isPopular = false,
    VoidCallback? onGetStarted,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: FoamRadius.allXl,
        border: isPopular ? Border.all(color: AppColors.primary) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isPopular) ...[
            Text('MOST POPULAR',
                style: FoamText.labelSm(color: AppColors.primary)),
            const SizedBox(height: 8),
          ],
          Text(title, style: FoamText.titleMd()),
          const SizedBox(height: 4),
          Text(subtitle, style: FoamText.bodyMd()),
          if (features.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(features.first,
                style: FoamText.labelMd(color: AppColors.primary)),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text.rich(TextSpan(
                text: '₦$price',
                style: FoamText.titleLg(color: AppColors.primary),
                children: [
                  TextSpan(text: ' / month', style: FoamText.labelMd()),
                ],
              )),
              OutlinedButton(
                onPressed: onGetStarted ??
                    () => Navigator.of(context).pushNamed(BillingScreen.id),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(0, 44),
                  side: BorderSide.none,
                  backgroundColor: AppColors.primaryTint,
                  shape: RoundedRectangleBorder(borderRadius: FoamRadius.allMd),
                ),
                child: Text('Get Started',
                    style: FoamText.labelMd(color: AppColors.primary)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnimatedServiceCard extends StatefulWidget {
  final int index;
  final String badge;
  final String title;
  final String subtitle;
  final String imageUrl;
  final IconData fallbackIcon;
  final VoidCallback onTap;

  const _AnimatedServiceCard({
    required this.index,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.fallbackIcon,
    required this.onTap,
  });

  @override
  State<_AnimatedServiceCard> createState() => _AnimatedServiceCardState();
}

class _AnimatedServiceCardState extends State<_AnimatedServiceCard>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _driftController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _driftScaleAnimation;

  Timer? _startTimer;
  bool _isPressed = false;
  bool _driftStarted = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );

    final curvedEntrance = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    _fadeAnimation = curvedEntrance;
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(curvedEntrance);
    _scaleAnimation = Tween<double>(
      begin: 0.96,
      end: 1.0,
    ).animate(curvedEntrance);

    _driftController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 9000),
    );
    _driftScaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(
      CurvedAnimation(
        parent: _driftController,
        curve: Curves.easeInOutSine,
      ),
    );

    _startTimer = Timer(Duration(milliseconds: widget.index * 90), () {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _entranceController.value = 1.0;
      } else {
        _entranceController.forward();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      if (_driftController.isAnimating) {
        _driftController.stop();
      }
      _driftController.value = 0.0;
      _entranceController.value = 1.0;
    } else if (!_driftStarted) {
      _driftStarted = true;
      _driftController.value = (widget.index * 0.3) % 1.0;
      _driftController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _entranceController.dispose();
    _driftController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: AnimatedScale(
            scale: _isPressed ? 0.975 : 1.0,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutCubic,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: FoamRadius.allXl,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: FoamRadius.allXl,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _driftScaleAnimation,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: _driftScaleAnimation.value,
                            child: child,
                          );
                        },
                        child: SafeNetworkImage(
                          imageUrl: widget.imageUrl,
                          fit: BoxFit.cover,
                          fallbackBuilder: (_) => Container(
                            color: AppColors.surfaceContainerHighest,
                            child: Center(
                              child: Icon(
                                widget.fallbackIcon,
                                color: AppColors.onSurfaceVariant,
                                size: 40,
                              ),
                            ),
                          ),
                          placeholder:
                              Container(color: AppColors.surfaceContainerHigh),
                        ),
                      ),
                    ),
                    // Layered gradient scrims for strong readability across all photos
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              Colors.black.withValues(alpha: 0.86),
                              Colors.black.withValues(alpha: 0.60),
                              Colors.black.withValues(alpha: 0.22),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.55),
                              Colors.black.withValues(alpha: 0.12),
                              Colors.black.withValues(alpha: 0.08),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Content
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 144),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.24),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                widget.badge,
                                style: FoamText.labelMd(color: Colors.white)
                                    .copyWith(fontSize: 11),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Text(
                                        widget.title,
                                        style: FoamText.headlineMd(
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        widget.subtitle,
                                        style: FoamText.bodyMd(
                                          color: Colors.white
                                              .withValues(alpha: 0.88),
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: AppColors.primaryGradient,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.45),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: AnimatedSlide(
                                    offset: _isPressed
                                        ? const Offset(0.18, 0)
                                        : Offset.zero,
                                    duration:
                                        const Duration(milliseconds: 160),
                                    curve: Curves.easeOutCubic,
                                    child: Icon(
                                      Icons.arrow_forward,
                                      size: 20,
                                      color: AppColors.onPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Crisp hairline edge border for stacked-card polish
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: FoamRadius.allXl,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.16),
                              width: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: widget.onTap,
                          onHighlightChanged: (highlighted) {
                            if (_isPressed != highlighted) {
                              setState(() => _isPressed = highlighted);
                            }
                          },
                        ),
                      ),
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
}
