import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/async_views.dart';
import '../../../core/widgets/brand_loader.dart';
import '../../../core/widgets/dropdown_pill.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../../core/widgets/voice_button.dart';
import '../../../l10n/app_localizations.dart';
import '../../notifications/ui/notifications_screen.dart';
import '../../jobs/logic/job_categories.dart';
import '../../jobs/logic/job_feed_providers.dart';
import '../../jobs/logic/job_listing.dart';
import '../../jobs/logic/job_photo_providers.dart';
import '../../jobs/ui/job_labels.dart';
import '../../jobs/ui/job_widgets.dart';
import '../../applications/logic/applications_providers.dart';
import '../../profile/logic/profile_providers.dart';
import '../../wallet/logic/wallet_providers.dart';

/// "Untukmu": matched jobs, search, and filters (F-AI-04, PRD 7.9).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _radiusChoices = [3, 5, 10, 25, 50];

  /// "Semua jarak" in the Jarak menu.
  static const _anyDistance = 0;

  /// Kategori menu keys: every category, green jobs only, or one slug.
  static const _allCategories = '';
  static const _greenOnly = 'green';

  /// Jenis menu key for both job types.
  static const _allTypes = '';

  /// The Kategori menu stays short: besides Hijau, the two most common
  /// kinds of informal work, and Lainnya. The search finds the rest.
  static const _shortCategories = [
    JobCategory.householdCleaning,
    JobCategory.cooking,
    JobCategory.other,
  ];

  /// A radius is saved to the profile; "Semua jarak" lasts for this session.
  Future<void> _setRadius(WidgetRef ref, int km) async {
    final notifier = ref.read(jobFilterProvider.notifier);
    final filter = ref.read(jobFilterProvider);
    if (km == _anyDistance) {
      notifier.set(filter.copyWith(anyDistance: true));
      return;
    }
    await ref.read(jobFeedRepositoryProvider).setMaxDistanceKm(km);
    ref.invalidate(maxDistanceProvider);
    notifier.set(filter.copyWith(anyDistance: false));
    ref.invalidate(jobFeedProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final filter = ref.watch(jobFilterProvider);
    final feed = ref.watch(jobFeedProvider);
    final radius = ref.watch(maxDistanceProvider).value;
    void setFilter(JobFilter filter) =>
        ref.read(jobFilterProvider.notifier).set(filter);
    final categoryKey = filter.greenOnly
        ? _greenOnly
        : filter.category?.slug ?? _allCategories;

    return _FeedLoadingGate(
      child: Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push(AppRoutes.postJob),
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.postFab),
        ),
        body: RefreshIndicator(
          onRefresh: () => ref.refresh(jobFeedProvider.future),
          child: ListView(
            padding: const EdgeInsets.only(
              // Room for the floating button under the last card.
              bottom: AppSizes.navBarHeight + AppSpacing.xl,
            ),
            children: [
              // Orange header (greeting, bell, search) with the balance card
              // overlapping its bottom edge.
              Stack(
                children: [
                  Column(
                    children: [
                      GradientHeader(
                        title: '',
                        leading: const _Greeting(),
                        actions: const [NotificationBell()],
                        bottom: _SearchField(
                          onSearch: (v) => setFilter(filter.copyWith(query: v)),
                        ),
                        overlap: AppSizes.walletCard / 2,
                      ),
                      const SizedBox(height: AppSizes.walletCard / 2),
                    ],
                  ),
                  const Positioned(
                    left: AppSpacing.md,
                    right: AppSpacing.md,
                    bottom: 0,
                    height: AppSizes.walletCard,
                    child: _SummaryStrip(),
                  ),
                ],
              ),
              SectionTitle(
                title: l10n.homeJobsTitle,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.xs,
                  children: [
                    DropdownPill<String>(
                      dense: true,
                      label: switch (filter.jobType) {
                        'daily' => l10n.jobTypeDaily,
                        'contract' => l10n.jobTypeContract,
                        _ => l10n.filterJobType,
                      },
                      active: filter.jobType != null,
                      value: filter.jobType ?? _allTypes,
                      choices: [
                        DropdownChoice(_allTypes, l10n.filterAllJobTypes),
                        DropdownChoice('daily', l10n.jobTypeDaily),
                        DropdownChoice('contract', l10n.jobTypeContract),
                      ],
                      onSelected: (type) => setFilter(
                        type == _allTypes
                            ? filter.copyWith(clearJobType: true)
                            : filter.copyWith(jobType: type),
                      ),
                    ),
                    if (radius != null)
                      DropdownPill<int>(
                        dense: true,
                        label: filter.anyDistance
                            ? l10n.radiusFilter
                            : l10n.radiusShort(radius),
                        active: !filter.anyDistance,
                        value: filter.anyDistance ? _anyDistance : radius,
                        choices: [
                          DropdownChoice(_anyDistance, l10n.radiusAny),
                          for (final km in _radiusChoices)
                            DropdownChoice(km, l10n.radiusKm(km)),
                        ],
                        onSelected: (km) => _setRadius(ref, km),
                      ),
                  ],
                ),
              ),
              // Kategori as pills: all, Hijau, two common kinds, Lainnya.
              PillTabs<String>(
                selected: categoryKey,
                tabs: [
                  PillTab(
                    _allCategories,
                    l10n.filterAll,
                    icon: Icons.apps_rounded,
                  ),
                  PillTab(_greenOnly, l10n.greenLabel, icon: Icons.eco_rounded),
                  for (final category in _shortCategories)
                    PillTab(
                      category.slug,
                      categoryLabel(l10n, category),
                      icon: categoryIcon(category),
                    ),
                ],
                onSelected: (key) => setFilter(switch (key) {
                  _allCategories => filter.copyWith(
                    clearCategory: true,
                    greenOnly: false,
                  ),
                  _greenOnly => filter.copyWith(
                    clearCategory: true,
                    greenOnly: true,
                  ),
                  _ => filter.copyWith(
                    category: JobCategory.fromSlug(key),
                    greenOnly: false,
                  ),
                }),
              ),
              const SizedBox(height: AppSpacing.xs),
              // The first load sits under the full-screen loading gate;
              // later ones (a filter change) are quick, so only the quiet
              // spinner. Pull-to-refresh keeps the list.
              if (feed.isLoading && !feed.isRefreshing)
                const QuietLoader()
              else
                AsyncBody(
                  value: feed,
                  onRetry: () => ref.invalidate(jobFeedProvider),
                  builder: (feedJobs) {
                    // F-AI-04: jobs that fit my skills or history lead the
                    // one list, each tagged with why. Each job shows once.
                    bool fits(JobListing j) =>
                        j.matchedSkill != null || j.matchedExperience;
                    final jobs = {
                      for (final j in feedJobs.where(fits)) j.id: j,
                      for (final j in feedJobs) j.id: j,
                    }.values.toList();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (jobs.isEmpty)
                          EmptyState(
                            icon: Icons.search_off_rounded,
                            text: l10n.homeEmpty,
                          ),
                        for (final job in jobs)
                          JobRowCard(
                            job: job,
                            onTap: () => context.push(AppRoutes.job(job.id)),
                          ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Halo, Siti" in white over the orange header, one line under it.
class _Greeting extends ConsumerWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final name = ref.watch(myProfileStatsProvider).value?.fullName.trim() ?? '';
    final first = name.isEmpty ? '' : name.split(' ').first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.homeGreetingSub,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.body.copyWith(
            color: AppColors.white.withValues(alpha: 0.9),
          ),
        ),
        Text(
          first.isEmpty ? l10n.homeHello : l10n.homeHelloName(first),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.headline.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

/// The balance as a white e-wallet card over the header's edge: the amount
/// on the left, finished jobs and my postings on the right.
class _SummaryStrip extends ConsumerWidget {
  const _SummaryStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final balance = ref.watch(walletBalanceProvider).value;
    final done = ref.watch(myProfileStatsProvider).value?.jobsCompleted;
    final posted = ref.watch(myJobsProvider).value?.length;

    Widget stat(
      IconData icon,
      String value,
      String label,
      VoidCallback onTap,
    ) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Semantics(
        button: true,
        label: '$label: $value',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.xxs,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconBubble(icon: icon, size: AppSizes.iconBubble - 8),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                '$value $label',
                style: AppTypography.chatTime.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return SoftCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => context.push(AppRoutes.wallet),
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Row(
                children: [
                  const IconBubble(icon: Icons.account_balance_wallet_rounded),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          l10n.homeBalance,
                          style: AppTypography.chatTime.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                        Text(
                          balance == null ? '-' : formatRupiah(balance),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleSmall.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          stat(
            Icons.task_alt_rounded,
            done == null ? '-' : '$done',
            l10n.profileStatDone,
            () => context.go('${AppRoutes.work}?tab=applied'),
          ),
          stat(
            Icons.campaign_rounded,
            posted == null ? '-' : '$posted',
            l10n.homePostedShort,
            () => context.go('${AppRoutes.work}?tab=posted'),
          ),
        ],
      ),
    );
  }
}

/// Search by typing or by voice (PRD Bab 10: every core feature by voice):
/// a white rounded field on the orange header.
class _SearchField extends StatefulWidget {
  const _SearchField({required this.onSearch});

  final ValueChanged<String> onSearch;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      height: AppSizes.minTouchTarget + 4,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.button),
      ),
      padding: const EdgeInsets.only(left: AppSpacing.sm),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: AppColors.brandOrange),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: TextField(
              controller: _text,
              textInputAction: TextInputAction.search,
              onSubmitted: widget.onSearch,
              style: AppTypography.bodyLarge.copyWith(color: AppColors.ink),
              cursorColor: AppColors.brandOrange,
              decoration: InputDecoration(
                hintText: l10n.homeSearchHint,
                hintStyle: AppTypography.bodyLarge.copyWith(
                  color: AppColors.inkMuted,
                ),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          VoiceButton(
            controller: _text,
            compact: true,
            color: AppColors.brandOrange,
          ),
        ],
      ),
    );
  }
}

/// Covers the whole screen, bottom bar included, with the brand loader until
/// the feed has loaded and every card's first photo is ready, so the home
/// screen appears complete instead of filling in card by card.
class _FeedLoadingGate extends ConsumerStatefulWidget {
  const _FeedLoadingGate({required this.child});

  final Widget child;

  /// Slow or broken photos never hold the screen longer than this.
  static const maxWait = Duration(seconds: 8);

  @override
  ConsumerState<_FeedLoadingGate> createState() => _FeedLoadingGateState();
}

class _FeedLoadingGateState extends ConsumerState<_FeedLoadingGate> {
  final _portal = OverlayPortalController();

  /// Set once the first feed's photos are in; after that the gate never
  /// covers the screen again.
  bool _photosReady = false;
  bool _precaching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _portal.show();
    });
  }

  Future<void> _precache(List<JobListing> jobs) async {
    _precaching = true;
    final storage = ref.read(jobPhotoStorageProvider);
    final urls = [
      for (final job in jobs)
        if (job.photoPaths.isNotEmpty) storage.publicUrl(job.photoPaths.first),
    ];
    try {
      await Future.wait([
        for (final url in urls)
          precacheImage(NetworkImage(url), context, onError: (_, _) {}),
      ]).timeout(_FeedLoadingGate.maxWait);
    } on TimeoutException {
      // Show what we have; the rest fills in on its own.
    }
    if (mounted) setState(() => _photosReady = true);
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(jobFeedProvider);
    // Only the first load gets the full-screen loader; filter changes and
    // pull-to-refresh are short and use the list's own quiet indicators.
    final loading = feed.isLoading && !feed.isRefreshing;
    final jobs = loading ? null : feed.value;
    if (feed.hasError && !loading) _photosReady = true;
    if (jobs != null && !_photosReady && !_precaching) {
      _precaching = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _precache(jobs);
      });
    }
    final waiting = !_photosReady;
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (_) => Positioned.fill(
        child: IgnorePointer(
          ignoring: !waiting,
          child: AnimatedSwitcher(
            duration: BrandLoader.fade,
            child: waiting
                ? const ColoredBox(
                    key: ValueKey('loading'),
                    color: AppColors.white,
                    child: BrandLoader(blur: false, intro: true),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
      child: widget.child,
    );
  }
}
