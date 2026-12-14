import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/cleaning/controller/cleaning_customer_provider.dart';
import 'package:foam_mobile/feature/cleaning/views/03_request_form_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:provider/provider.dart';

class ProviderDetailScreen extends StatefulWidget {
  static const String id = '/cleaning/provider/detail';

  const ProviderDetailScreen({super.key});

  @override
  State<ProviderDetailScreen> createState() => _ProviderDetailScreenState();
}

class _ProviderDetailScreenState extends State<ProviderDetailScreen> {
  String? _providerId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is String && _providerId != args) {
      _providerId = args;
      Provider.of<CleaningCustomerProvider>(context, listen: false)
          .fetchProviderDetails(args);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CleaningCustomerProvider>(context);
    final sp = provider.selectedProvider;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(AppIcons.back, color: AppColors.onSurface, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Provider Profile',
          style: FoamText.titleLg(color: AppColors.onSurface),
        ),
        centerTitle: false,
      ),
      body: sp == null || provider.isLoading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile Header Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: FoamRadius.allXl,
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(FoamRadius.base),
                            child: sp.photoUrl != null && sp.photoUrl!.isNotEmpty
                                ? Image.network(
                                    sp.photoUrl!,
                                    width: 72,
                                    height: 72,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => _buildAvatar(sp.businessName),
                                  )
                                : _buildAvatar(sp.businessName),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        sp.businessName,
                                        style: FoamText.titleLg(color: AppColors.onSurface),
                                      ),
                                    ),
                                    Icon(AppIcons.verified, color: AppColors.primary, size: 18),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Text(
                                      sp.formattedRating,
                                      style: FoamText.bodyMd(color: AppColors.tertiary)
                                          .copyWith(fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        '•  ${sp.totalJobs} jobs completed',
                                        style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Coverage: up to ${sp.coverageRadiusKm.toInt()} km',
                                  style: FoamText.bodyMd(color: AppColors.primary)
                                      .copyWith(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Bio / About
                    if (sp.description != null && sp.description!.isNotEmpty) ...[
                      Text(
                        'About',
                        style: FoamText.titleLg(color: AppColors.onSurface),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        sp.description!,
                        style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Services / Offerings
                    Text(
                      'Services & Starting Rates',
                      style: FoamText.titleLg(color: AppColors.onSurface),
                    ),
                    const SizedBox(height: 12),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: sp.offerings.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, idx) {
                        final off = sp.offerings[idx];
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLowest,
                            borderRadius: FoamRadius.allLg,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      off.name,
                                      style: FoamText.titleMd(color: AppColors.onSurface),
                                    ),
                                  ),
                                  Text(
                                    off.formattedPrice,
                                    style: FoamText.titleMd(color: AppColors.primary),
                                  ),
                                ],
                              ),
                              if (off.description != null && off.description!.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  off.description!,
                                  style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                                ),
                              ],
                              if (off.estimatedHours != null) ...[
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(AppIcons.schedule, size: 14, color: AppColors.onSurfaceVariant),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Takes approx ${off.estimatedHours} hours',
                                      style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 24),

                    // Operating Hours
                    if (sp.operatingHours != null) ...[
                      Text(
                        'Working Hours',
                        style: FoamText.titleLg(color: AppColors.onSurface),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(FoamRadius.base),
                        ),
                        child: Text(
                          sp.operatingHours!['monFri'] != null
                              ? 'Mon – Fri: ${sp.operatingHours!['monFri']}\nSat: ${sp.operatingHours!['sat'] ?? '9am–4pm'}\nSun: ${sp.operatingHours!['sun'] ?? 'Closed'}'
                              : 'Monday – Saturday: 8:00 AM – 6:00 PM',
                          style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    const SizedBox(height: 60), // Space for bottom button
                  ],
                ),
              ),
            ),
      bottomNavigationBar: sp == null
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
              ),
              child: SizedBox(
                height: 52,
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(FoamRadius.md),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: AppColors.primaryGradient,
                      ),
                      borderRadius: BorderRadius.circular(FoamRadius.md),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(FoamRadius.md),
                      onTap: () {
                        Navigator.of(context).pushNamed(
                          RequestFormScreen.id,
                          arguments: sp,
                        );
                      },
                      child: Center(
                        child: Text(
                          'Request a Quote',
                          style: FoamText.titleLg(color: AppColors.onPrimary),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildAvatar(String name) {
    return Container(
      width: 72,
      height: 72,
      color: AppColors.primaryTint,
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : 'C',
          style: FoamText.headlineLg(color: AppColors.primary),
        ),
      ),
    );
  }
}
