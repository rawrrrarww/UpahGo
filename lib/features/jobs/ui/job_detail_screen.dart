import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/async_views.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../../applications/ui/job_actions.dart';
import '../../trust/ui/trust_widgets.dart';
import '../logic/job_edit_providers.dart';
import '../logic/job_feed_providers.dart';
import '../logic/job_listing.dart';
import 'job_labels.dart';
import 'job_widgets.dart';
import 'wage_widgets.dart';
import '../../applications/logic/applications_providers.dart';
import '../../trust/logic/trust_models.dart';
import 'poster_card.dart';

/// Job detail.
class JobDetailScreen extends ConsumerWidget {
  const JobDetailScreen({super.key, required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final job = ref.watch(jobDetailProvider(jobId));

    final loaded = job.value;

    return Scaffold(
      // The loaded job draws its own back button over the photo.
      appBar: loaded == null ? AppBar() : null,
      bottomNavigationBar: loaded == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SlotBanner(left: loaded.slotsLeft, total: loaded.workersNeeded),
                JobActions(job: loaded),
              ],
            ),
      body: AsyncBody<JobListing?>(
        value: job,
        onRetry: () => ref.invalidate(jobDetailProvider(jobId)),
        builder: (job) => job == null
            ? EmptyState(icon: Icons.work_off_outlined, text: l10n.jobGone)
            : _Detail(job: job),
      ),
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail({required this.job});

  final JobListing job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mine =
        job.posterId == ref.watch(applicationsRepositoryProvider).userId;
    final matched = job.matchedExperience || job.matchedSkill != null;

    final type = job.jobType == 'daily'
        ? l10n.jobTypeDaily
        : l10n.jobTypeContract;
    final category = job.category;
    final address = ref.watch(exactAddressProvider(job.id)).value;
    final topBar = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(
        children: [
          ListView(
            padding: EdgeInsets.zero,
            children: [
              // Full width, up under the status bar, like a hotel page.
              JobPhotoGallery(
                paths: job.photoPaths,
                category: job.category,
                aspectRatio: 4 / 3,
              ),
              // A white sheet with round top corners over the photo's edge.
              Transform.translate(
                offset: const Offset(0, -AppSpacing.lg),
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppRadius.header),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md + AppSpacing.xxs,
                    AppSpacing.lg,
                    AppSpacing.md + AppSpacing.xxs,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        job.title,
                        style: AppTypography.headline.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.jobWage(formatRupiah(job.wagePerWorker)),
                        style: AppTypography.title.copyWith(
                          color: AppColors.orangeText,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      // Fit with my experience (F-AI-04) and the green label.
                      if ((!mine && matched) || job.isGreen) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            if (!mine && matched)
                              MatchTag(
                                small: true,
                                text:
                                    job.matchedSkill != null &&
                                        !job.matchedExperience
                                    ? l10n.reasonSkill(job.matchedSkill!)
                                    : l10n.matchExperienceTag,
                              ),
                            if (job.isGreen) const GreenBadge(small: true),
                          ],
                        ),
                      ],
                      WageLevelLabel(
                        categorySlug: job.category?.slug,
                        district: job.districtName,
                        wagePerWorker: job.wagePerWorker,
                        startAt: job.startAt,
                        endAt: job.endAt,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      // The five facts (and the rest) as icon rows in one card.
                      SoftCard(
                        child: Column(
                          spacing: AppSpacing.sm,
                          children: [
                            _Fact(jobPlaceIcon(job), jobPlace(l10n, job)),
                            // Exact address: poster and accepted workers only
                            // (PRD Bab 10).
                            if (address != null)
                              _Fact(Icons.home_work_rounded, address),
                            _Fact(Icons.event_rounded, jobDates(job)),
                            _Fact(Icons.schedule_rounded, job.workingHours),
                            _Fact(
                              Icons.work_rounded,
                              [
                                type,
                                workModeLabel(l10n, job.workMode),
                                if (category != null)
                                  categoryLabel(l10n, category),
                              ].join(dotSep),
                            ),
                            _Fact(
                              Icons.groups_rounded,
                              l10n.jobSlots(job.slotsLeft, job.workersNeeded),
                            ),
                          ],
                        ),
                      ),
                      if (job.description.isNotEmpty) ...[
                        SectionTitle(
                          title: l10n.jobDetailsTitle,
                          padding: const EdgeInsets.only(
                            top: AppSpacing.lg,
                            bottom: AppSpacing.xs,
                          ),
                        ),
                        Text(job.description, style: AppTypography.bodyLarge),
                      ],
                      if (job.responsibilities.isNotEmpty)
                        _Checklist(l10n.jobTasks, job.responsibilities),
                      if (job.qualifications.isNotEmpty)
                        _Checklist(l10n.jobRequirements, job.qualifications),
                      const SizedBox(height: AppSpacing.lg),
                      PosterCard(
                        userId: job.posterId,
                        fallbackName: job.posterName,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            top: topBar + AppSpacing.xs,
            left: AppSpacing.md,
            right: AppSpacing.md,
            child: Row(
              children: [
                PhotoOverlayButton(
                  icon: Icons.arrow_back,
                  tooltip: l10n.commonBack,
                  onPressed: () => context.canPop()
                      ? context.pop()
                      : context.go(AppRoutes.home),
                ),
                const Spacer(),
                PhotoOverlayButton(
                  icon: Icons.share_outlined,
                  tooltip: l10n.jobShare,
                  onPressed: () => SharePlus.instance.share(
                    ShareParams(
                      text: l10n.jobShareText(
                        job.title,
                        l10n.jobWage(formatRupiah(job.wagePerWorker)),
                        jobPlace(l10n, job),
                        jobDates(job),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                _MoreMenu(job: job),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _MoreAction { report, help, notInterested }

/// Three dots next to Bagikan: report, help, and "Tidak tertarik".
class _MoreMenu extends ConsumerWidget {
  const _MoreMenu({required this.job});

  final JobListing job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mine =
        job.posterId == ref.watch(applicationsRepositoryProvider).userId;
    Future<void> act(_MoreAction action) async {
      switch (action) {
        case _MoreAction.report:
          await showReportSheet(
            context,
            target: ReportTarget.job,
            targetId: job.id,
          );
        case _MoreAction.help:
          await showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (context) => SafeArea(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.gutter,
                    0,
                    AppSpacing.gutter,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.helpTitle,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      DetailFactRow(
                        icon: Icons.money_off_outlined,
                        text: l10n.helpNoFee,
                      ),
                      DetailFactRow(
                        icon: Icons.chat_bubble_outline,
                        text: l10n.helpChat,
                      ),
                      DetailFactRow(
                        icon: Icons.lock_outline,
                        text: l10n.helpWage,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        case _MoreAction.notInterested:
          await ref.read(jobFeedRepositoryProvider).dismiss(job.id);
          ref.invalidate(jobFeedProvider);
          if (context.mounted) context.pop();
      }
    }

    return PopupMenuButton<_MoreAction>(
      tooltip: l10n.jobMore,
      onSelected: act,
      itemBuilder: (_) => [
        if (!mine)
          PopupMenuItem(
            value: _MoreAction.report,
            child: Text(l10n.reportThisJob),
          ),
        PopupMenuItem(value: _MoreAction.help, child: Text(l10n.helpNeed)),
        if (!mine)
          PopupMenuItem(
            value: _MoreAction.notInterested,
            child: Text(l10n.jobNotInterested),
          ),
      ],
      child: const PhotoOverlayButton.decor(icon: Icons.more_vert),
    );
  }
}

/// One fact of the job: an icon bubble and the words.
class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconBubble(icon: icon, size: AppSizes.menuIcon),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Text(
          text,
          style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    ],
  );
}

/// Tasks or requirements as a list with orange ticks.
class _Checklist extends StatelessWidget {
  const _Checklist(this.title, this.lines);

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionTitle(
        title: title,
        padding: const EdgeInsets.only(
          top: AppSpacing.lg,
          bottom: AppSpacing.xs,
        ),
      ),
      for (final line in lines)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.check_circle_rounded,
                  size: AppSizes.factIcon,
                  color: AppColors.brandOrange,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text(line, style: AppTypography.bodyLarge)),
            ],
          ),
        ),
    ],
  );
}
