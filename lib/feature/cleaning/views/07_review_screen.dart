import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/main_screen.dart';
import 'package:foam_mobile/feature/cleaning/controller/cleaning_customer_provider.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class CleaningReviewScreen extends StatefulWidget {
  static const String id = '/cleaning/job/review';

  const CleaningReviewScreen({super.key});

  @override
  State<CleaningReviewScreen> createState() => _CleaningReviewScreenState();
}

class _CleaningReviewScreenState extends State<CleaningReviewScreen> {
  String? _jobId;
  double _rating = 5.0;
  final _commentController = TextEditingController();
  final Set<String> _tags = {};

  static const _quickTags = ['On time', 'Spotless', 'Friendly', 'Great value'];

  String get _ratingLabel {
    switch (_rating.round()) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Great';
      default:
        return 'Excellent';
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is String) {
      _jobId = args;
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _submitReview() async {
    if (_jobId == null) return;
    final provider = Provider.of<CleaningCustomerProvider>(context, listen: false);

    final parts = <String>[
      if (_tags.isNotEmpty) _tags.join(' · '),
      if (_commentController.text.trim().isNotEmpty) _commentController.text.trim(),
    ];

    final ok = await provider.submitReview(
      jobId: _jobId!,
      rating: _rating,
      comment: parts.isNotEmpty ? parts.join('\n') : null,
    );

    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Thank you! Your review was submitted.'),
          backgroundColor: AppColors.primary,
        ),
      );
      Navigator.of(context).pushNamedAndRemoveUntil(
        MainScreen.id,
        (route) => false,
      );
    }
  }

  void _skip() {
    Navigator.of(context).pushNamedAndRemoveUntil(
      MainScreen.id,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CleaningCustomerProvider>(context);
    final job = provider.currentJob;

    final providerName = job?.provider?.businessName ?? 'Your cleaning provider';
    final serviceLine = [
      if (job?.serviceTitle != null) job!.serviceTitle!,
      if (job?.completedAt != null)
        'Completed ${DateFormat('d MMM, h:mm a').format(job!.completedAt!.toLocal())}',
    ].join(' • ');

    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLow,
      body: Stack(
        children: [
          // Peeking provider detail behind the sheet
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _circleButton(
                      icon: AppIcons.back,
                      onTap: _skip,
                      filled: true,
                    ),
                    _circleButton(
                      icon: AppIcons.close,
                      onTap: _skip,
                      filled: true,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.primaryTint,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _initials(providerName),
                        style: FoamText.titleLg(color: AppColors.primary),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            providerName,
                            style: FoamText.titleLg(color: AppColors.onSurface),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (serviceLine.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              serviceLine,
                              style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Scrim
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                color: AppColors.onBackground.withValues(alpha: 0.35),
              ),
            ),
          ),

          // Bottom sheet
          Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              heightFactor: 0.72,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(FoamRadius.sheet)),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.outlineVariant,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                        child: Column(
                          children: [
                            Text(
                              'How was your cleaning?',
                              style: FoamText.headlineMd(color: AppColors.onSurface),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Your review helps other customers choose with confidence.',
                              style: FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),

                            // Star rating
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(5, (index) {
                                final starIndex = index + 1;
                                final selected = starIndex <= _rating;
                                return InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => setState(() => _rating = starIndex.toDouble()),
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Icon(
                                      selected ? AppIcons.star : AppIcons.starOutline,
                                      size: 36,
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.outlineVariant,
                                    ),
                                  ),
                                );
                              }),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _ratingLabel,
                              style: FoamText.labelLg(color: AppColors.primary),
                            ),
                            const SizedBox(height: 24),

                            // Quick tags
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: _quickTags.map((tag) {
                                final selected = _tags.contains(tag);
                                return GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      selected ? _tags.remove(tag) : _tags.add(tag);
                                    });
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 150),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppColors.primaryTint
                                          : AppColors.surfaceContainerLow,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      tag,
                                      style: FoamText.labelMd(
                                        color: selected
                                            ? AppColors.primary
                                            : AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 24),

                            // Comment
                            TextField(
                              controller: _commentController,
                              maxLines: 3,
                              style: FoamText.bodyMd(color: AppColors.onSurface),
                              decoration: InputDecoration(
                                hintText: 'Share a few words about your experience…',
                                hintStyle:
                                    FoamText.bodyMd(color: AppColors.onSurfaceVariant),
                                border: OutlineInputBorder(
                                  borderRadius: FoamRadius.allLg,
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: FoamRadius.allLg,
                                  borderSide:
                                      BorderSide(color: AppColors.primary, width: 1.5),
                                ),
                                filled: true,
                                fillColor: AppColors.surfaceContainerLow,
                                contentPadding: const EdgeInsets.all(16),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Actions
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: ElevatedButton(
                                onPressed: provider.isLoading ? null : _submitReview,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: AppColors.onPrimary,
                                  disabledBackgroundColor:
                                      AppColors.primary.withValues(alpha: 0.5),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: FoamRadius.allMd,
                                  ),
                                ),
                                child: provider.isLoading
                                    ? SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          color: AppColors.onPrimary,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        'Submit Review',
                                        style: FoamText.labelLg(color: AppColors.onPrimary),
                                      ),
                              ),
                            ),
                            TextButton(
                              onPressed: _skip,
                              child: Text(
                                'Skip for now',
                                style: FoamText.labelLg(color: AppColors.onSurfaceVariant),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleButton({
    required IconData icon,
    required VoidCallback onTap,
    bool filled = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: filled ? AppColors.surfaceContainerLowest : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 20, color: AppColors.onSurface),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
