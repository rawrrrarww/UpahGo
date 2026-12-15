import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../logic/job_draft.dart';
import '../logic/job_listing.dart';
import '../logic/job_photo_providers.dart';
import '../logic/job_categories.dart';
import 'job_labels.dart';

/// Pill with the leaf icon and "Hijau".
class GreenBadge extends StatelessWidget {
  const GreenBadge({super.key, this.small = false});

  /// The compact size used under the wage on the job detail.
  final bool small;

  @override
  Widget build(BuildContext context) {
    if (small) {
      return _SmallTag(
        icon: Icons.eco,
        text: AppLocalizations.of(context).greenLabel,
        background: AppColors.successContainer,
        foreground: AppColors.onSuccessContainer,
      );
    }
    return Chip(
      // A label, not a control: no padded tap area.
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      backgroundColor: AppColors.successContainer,
      side: BorderSide.none,
      avatar: const Icon(Icons.eco, color: AppColors.onSuccessContainer),
      label: Text(
        AppLocalizations.of(context).greenLabel,
        style: AppTypography.label.copyWith(
          color: AppColors.onSuccessContainer,
        ),
      ),
    );
  }
}

String distanceText(AppLocalizations l10n, double? km) => km == null
    ? l10n.jobDistanceUnknown
    : l10n.jobDistanceKm(km.toStringAsFixed(1).replaceAll('.', ','));

/// Why this job is shown, in words (F-AI-04, transparent ranking).
/// [withExperience] false on the card, where the orange [MatchTag] says it.
/// No distance: the card already shows it beside the district.
String matchReason(
  AppLocalizations l10n,
  JobListing job, {
  bool withExperience = true,
}) => [
  if (job.matchedSkill != null) l10n.reasonSkill(job.matchedSkill!),
  if (withExperience && job.matchedExperience) l10n.reasonExperience,
].join(dotSep);

/// Where the work happens: "Online", or the district and distance, with
/// "Hybrid" added when the worker also works from home.
String jobPlace(AppLocalizations l10n, JobListing job) {
  if (job.workMode == WorkMode.online) return l10n.workModeOnline;
  final place =
      '${job.districtName}$dotSep${distanceText(l10n, job.distanceKm)}';
  return job.workMode == WorkMode.hybrid
      ? '$place$dotSep${l10n.workModeHybrid}'
      : place;
}

IconData jobPlaceIcon(JobListing job) => job.workMode == WorkMode.online
    ? Icons.laptop_outlined
    : Icons.place_outlined;

String jobDates(JobListing job) {
  final start = formatDate(job.startAt);
  final end = formatDate(job.endAt);
  return start == end ? start : '$start - $end';
}

class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: AppSizes.rowIcon, color: AppColors.inkMutedOnTint),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

/// The job photo at 16:9, or a light orange box with the category icon when
/// there is none or it fails to load. Decorative for TalkBack: the card text
/// says everything.
class JobPhoto extends ConsumerWidget {
  const JobPhoto({
    super.key,
    required this.path,
    required this.category,
    this.aspectRatio = 16 / 9,
  });

  final String? path;
  final JobCategory? category;
  final double aspectRatio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placeholder = ColoredBox(
      key: const Key('jobPhotoPlaceholder'),
      color: AppColors.paleOrange,
      child: Center(
        child: Icon(
          categoryIcon(category),
          size: AppSizes.heroBadgeIcon,
          color: AppColors.orangeText,
        ),
      ),
    );
    final stored = path;
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: stored == null
          ? placeholder
          : Image.network(
              ref.watch(jobPhotoStorageProvider).publicUrl(stored),
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : placeholder,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

/// Every job photo, swiped sideways, with a counter when there is more
/// than one. The category box when there is none.
class JobPhotoGallery extends StatefulWidget {
  const JobPhotoGallery({
    super.key,
    required this.paths,
    required this.category,
    this.aspectRatio = 16 / 9,
  });

  final List<String> paths;
  final JobCategory? category;
  final double aspectRatio;

  @override
  State<JobPhotoGallery> createState() => _JobPhotoGalleryState();
}

class _JobPhotoGalleryState extends State<JobPhotoGallery> {
  final _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paths = widget.paths;
    if (paths.length < 2) {
      return JobPhoto(
        path: paths.firstOrNull,
        category: widget.category,
        aspectRatio: widget.aspectRatio,
      );
    }
    return AspectRatio(
      aspectRatio: widget.aspectRatio,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: paths.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => JobPhoto(
              path: paths[i],
              category: widget.category,
              aspectRatio: widget.aspectRatio,
            ),
          ),
          Positioned(
            right: AppSpacing.sm,
            bottom: AppSpacing.sm,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.ink.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.xxs,
                ),
                child: Text(
                  l10n.jobPhotoCount(_index + 1, paths.length),
                  style: AppTypography.label.copyWith(color: AppColors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Round, muted button over a photo (back, share, more): a
/// translucent gray circle so it stays readable without drawing the eye.
class PhotoOverlayButton extends StatelessWidget {
  const PhotoOverlayButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  /// Just the look, for a parent that handles the tap (a popup menu).
  const PhotoOverlayButton.decor({super.key, required this.icon})
    : tooltip = null,
      onPressed = null;

  final IconData icon;
  final String? tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    // 40 dp circle; the tap area stays 48 dp.
    final circle = Container(
      width: AppSizes.overlayButton,
      height: AppSizes.overlayButton,
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.35),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: AppSizes.factIcon, color: AppColors.white),
    );
    final target = SizedBox.square(
      dimension: AppSizes.minTouchTarget,
      child: Center(child: circle),
    );
    final tap = onPressed;
    if (tap == null) return target;
    return Tooltip(
      message: tooltip ?? '',
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkResponse(
          onTap: tap,
          radius: AppSizes.minTouchTarget / 2,
          child: ExcludeSemantics(child: target),
        ),
      ),
    );
  }
}

/// One fact on the job detail screen: a small muted icon, room to breathe,
/// then the text.
class DetailFactRow extends StatelessWidget {
  const DetailFactRow({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: AppSizes.factIcon, color: AppColors.inkMuted),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

/// Orange flag above the wage for a job that fits my experience or skills,
/// with the work-bag icon, so good matches stand out in the feed.
class MatchTag extends StatelessWidget {
  const MatchTag({super.key, required this.text, this.small = false});

  final String text;

  /// The compact size used under the wage on the job detail.
  final bool small;

  @override
  Widget build(BuildContext context) {
    if (small) {
      return _SmallTag(
        icon: Icons.work,
        text: text,
        background: AppColors.burntOrange,
        foreground: AppColors.white,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.burntOrange,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.work,
              size: AppSizes.factIcon,
              color: AppColors.white,
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                text,
                style: AppTypography.label.copyWith(color: AppColors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A job in a Kerjaku list: square photo on the left, title and facts on
/// the right, optional buttons underneath.
class JobListRow extends StatelessWidget {
  const JobListRow({
    super.key,
    required this.title,
    required this.photoPath,
    required this.category,
    required this.lines,
    this.onTap,
    this.actions,
  });

  final String title;
  final String? photoPath;
  final JobCategory? category;
  final List<String> lines;
  final VoidCallback? onTap;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final muted = AppTypography.body.copyWith(color: AppColors.inkMuted);
    return SoftCard(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      padding: const EdgeInsets.all(AppSpacing.sm),
      onTap: onTap,
      child: Builder(
        builder: (_) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: SizedBox.square(
                    dimension: AppSizes.listThumb,
                    child: JobPhoto(
                      path: photoPath,
                      category: category,
                      aspectRatio: 1,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      for (final line in lines)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xxs),
                          child: Text(line, style: muted),
                        ),
                    ],
                  ),
                ),
                if (onTap != null)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.softOrange,
                  ),
              ],
            ),
            if (actions != null) ...[
              const SizedBox(height: AppSpacing.sm),
              actions!,
            ],
          ],
        ),
      ),
    );
  }
}

/// A compact label: small icon and 12 sp text on a tinted pill.
class _SmallTag extends StatelessWidget {
  const _SmallTag({
    required this.icon,
    required this.text,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs / 2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: AppSizes.tagIcon, color: foreground),
            const SizedBox(width: AppSpacing.xxs),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.chatTime.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Job card, photo first (option A, one per row), clean like a profile list:
/// no icons, the facts in muted text. Wage, location, distance, date, and
/// hours are always visible; the wage comes
/// last in orange. No star rating here: it is on the detail screen.
class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.job,
    required this.onTap,
    this.footer,
  });

  final JobListing job;
  final VoidCallback onTap;

  /// Extra line under the facts, e.g. the match reason or a status.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final muted = AppTypography.body.copyWith(color: AppColors.inkMuted);
    final type = job.jobType == 'daily'
        ? l10n.jobTypeDaily
        : l10n.jobTypeContract;
    final matched = job.matchedExperience || job.matchedSkill != null;
    Widget line(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxs),
      child: Text(text, style: muted),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              JobPhoto(
                path: job.photoPaths.firstOrNull,
                category: job.category,
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      style: AppTypography.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    line(
                      job.posterName.isEmpty
                          ? type
                          : '${job.posterName}$dotSep$type',
                    ),
                    line(jobPlace(l10n, job)),
                    line('${jobDates(job)}$dotSep${job.workingHours}'),
                    line(l10n.jobSlots(job.slotsLeft, job.workersNeeded)),
                    ?footer,
                    // "Sesuai pengalaman" first, the green label beside it.
                    if (matched || job.isGreen) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (matched)
                            MatchTag(
                              text: job.matchedExperience
                                  ? l10n.matchExperienceTag
                                  : l10n.matchSkillTag,
                            ),
                          if (job.isGreen) const GreenBadge(),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.jobWage(formatRupiah(job.wagePerWorker)),
                      style: AppTypography.titleSmall.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.burntOrange,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Orange band right above Lamar and Chat (pattern: a shop's deal band):
/// a person in a white flower badge, then the free slots.
class SlotBanner extends StatelessWidget {
  const SlotBanner({super.key, required this.left, required this.total});

  final int left;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.orangeText, AppColors.burntOrange],
          ),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.gutter,
            vertical: AppSpacing.xxs,
          ),
          child: Row(
            children: [
              Container(
                width: AppSizes.slotBadge,
                height: AppSizes.slotBadge,
                decoration: const ShapeDecoration(
                  color: AppColors.white,
                  // Scalloped "flower" edge.
                  shape: StarBorder(
                    points: 10,
                    innerRadiusRatio: 0.82,
                    pointRounding: 0.5,
                    valleyRounding: 0.5,
                  ),
                ),
                child: const Icon(
                  Icons.person,
                  size: AppSizes.tagIcon,
                  color: AppColors.burntOrange,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  l10n.slotBanner(left, total),
                  style: AppTypography.label.copyWith(color: AppColors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A job on Beranda, one per row like a delivery or job app: the photo on
/// the left, then the title, the wage in orange, place and distance, date
/// and hours, so the five facts stay on the card. A recommended job says
/// why in a small tag (F-AI-04).
class JobRowCard extends StatelessWidget {
  const JobRowCard({super.key, required this.job, required this.onTap});

  final JobListing job;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final muted = AppTypography.body.copyWith(color: AppColors.inkMuted);
    final matched = job.matchedExperience || job.matchedSkill != null;
    Widget fact(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxs),
      child: Row(
        children: [
          Icon(icon, size: AppSizes.tagIcon, color: AppColors.inkMuted),
          const SizedBox(width: AppSpacing.xxs),
          Expanded(
            child: Text(
              text,
              style: muted,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    // A white card with a soft shadow, photo on the left.
    return SoftCard(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      padding: const EdgeInsets.all(AppSpacing.sm),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: SizedBox.square(
              dimension: AppSizes.jobRowPhoto,
              child: JobPhoto(
                path: job.photoPaths.firstOrNull,
                category: job.category,
                aspectRatio: 1,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  job.title,
                  style: AppTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text.rich(
                  TextSpan(
                    text: formatRupiah(job.wagePerWorker),
                    style: AppTypography.titleSmall.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.orangeText,
                    ),
                    children: [
                      TextSpan(
                        text: l10n.perWorkerShort,
                        style: AppTypography.chatTime.copyWith(
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                fact(jobPlaceIcon(job), jobPlace(l10n, job)),
                fact(
                  Icons.event_outlined,
                  '${formatDate(job.startAt)}$dotSep${job.workingHours}',
                ),
                if (matched || job.isGreen) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xxs,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      if (matched)
                        _SmallTag(
                          icon: Icons.thumb_up_alt_outlined,
                          text: job.matchedSkill != null
                              ? l10n.reasonSkill(job.matchedSkill!)
                              : l10n.reasonExperience,
                          background: AppColors.paleOrange,
                          foreground: AppColors.orangeText,
                        ),
                      if (job.isGreen) const GreenBadge(small: true),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
