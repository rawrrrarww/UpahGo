import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/async_views.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../jobs/logic/job_feed_providers.dart';
import '../../jobs/logic/job_listing.dart';
import '../../live/data/live_session_repository.dart';
import '../../live/ui/live_entry.dart';
import '../../onboarding/ui/onboarding_texts.dart';
import '../data/ai_cv_repository.dart';
import '../logic/applications_providers.dart';
import '../logic/cv_builder.dart';
import 'action_messages.dart';
import 'cv_pdf_button.dart';
import 'portfolio_experience_tile.dart';

/// CV preview for this job, editable, then send (F-AI-03, PRD 7.3).
class ApplyScreen extends ConsumerStatefulWidget {
  const ApplyScreen({super.key, required this.jobId});

  final String jobId;

  @override
  ConsumerState<ApplyScreen> createState() => _ApplyScreenState();
}

class _ApplyScreenState extends ConsumerState<ApplyScreen> {
  final _summary = TextEditingController();
  Cv? _cv;
  JobListing? _job;
  CvSource? _source;
  Object? _loadError;
  bool _busy = false;
  bool _aiBusy = false;
  bool _aiUsed = false;

  /// The wage this worker agreed in chat for this job, if any (per-worker
  /// deal); otherwise the posted wage applies.
  int? _ownWage;

  /// Shown under the form after "Kirim lamaran" finds something missing.
  String? _problem;

  static const _minSummary = 20;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _summary.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _loadError = null);
    try {
      final job = await ref.read(jobFeedRepositoryProvider).job(widget.jobId);
      final source = await ref.read(applicationsRepositoryProvider).cvSource();
      final ownWage = await ref
          .read(applicationsRepositoryProvider)
          .negotiatedWage(widget.jobId);
      final jobText = [
        job!.title,
        job.description,
        ...job.responsibilities,
        ...job.qualifications,
      ].join(' ');
      final cv = buildCv(
        source,
        jobText: jobText,
        summary: l10n.cvSummary(source.district, source.skills.join(', ')),
      );
      if (!mounted) return;
      _summary.text = cv.summary;
      setState(() {
        _job = job;
        _cv = cv;
        _source = source;
        _ownWage = ownWage;
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  /// F-AI-03: AI summary and order from the user's own data, shown as an
  /// editable preview. Without AI the plain CV stays as it is.
  Future<void> _improve({bool askedConsent = false}) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(aiCvRepositoryProvider);
    setState(() => _aiBusy = true);
    try {
      final ai = await repository.improve(_source!, _job!);
      if (!mounted) return;
      final cv = ai.applyTo(_cv!);
      _summary.text = cv.summary;
      setState(() {
        _cv = cv;
        _aiUsed = true;
      });
    } on AiCvException catch (e) {
      if (!mounted) return;
      if (e.failure == AiCvFailure.consentRequired && !askedConsent) {
        if (await askProfileAiConsent(context)) {
          try {
            await repository.giveConsent();
          } on Object {
            messenger.showSnackBar(SnackBar(content: Text(l10n.postFailed)));
            return;
          }
          if (mounted) await _improve(askedConsent: true);
        }
        return;
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e.failure == AiCvFailure.dailyLimit
                ? l10n.obDailyLimit
                : l10n.cvAiUnavailable,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  /// The summary field's mic: the profile AI consent first, then the voice
  /// consent, then the voice chat. The rewritten text replaces the summary
  /// and stays editable.
  Future<void> _talk() async {
    final repository = ref.read(aiCvRepositoryProvider);
    final agreed = await ensureProfileAiConsent(
      context,
      hasConsent: repository.hasConsent,
      giveConsent: repository.giveConsent,
    );
    if (!agreed || !mounted) return;
    final transcript = await startLiveTalk(context, ref, LiveFeature.summary);
    if (transcript == null || !mounted) return;
    await _rewriteLive(transcript);
  }

  /// Rewrites the summary from a voice transcript. On failure the transcript
  /// is kept for "Coba lagi", so the user need not talk (and spend quota)
  /// again.
  Future<void> _rewriteLive(String transcript) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(aiCvRepositoryProvider);
    setState(() => _aiBusy = true);
    try {
      final summary = await repository.rewriteSummary(transcript);
      if (!mounted) return;
      _summary.text = summary.length > 600
          ? summary.substring(0, 600)
          : summary;
      setState(() => _aiUsed = true);
    } on AiCvException catch (e) {
      final limit = e.failure == AiCvFailure.dailyLimit;
      messenger.showSnackBar(
        SnackBar(
          content: Text(limit ? l10n.obDailyLimit : l10n.cvAiUnavailable),
          action: limit
              ? null
              : SnackBarAction(
                  label: l10n.commonRetry,
                  onPressed: () {
                    if (mounted && !_aiBusy) _rewriteLive(transcript);
                  },
                ),
        ),
      );
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  int get _wage => _ownWage ?? _job!.wagePerWorker;

  /// Checks the CV, then asks once more before sending (no accidental tap).
  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final problem = _summary.text.trim().length < _minSummary
        ? l10n.applyNeedSummary(_minSummary)
        : _cv!.skills.isEmpty
        ? l10n.applyNeedSkill
        : null;
    setState(() => _problem = problem);
    if (problem != null) return;
    final sure = await confirmAction(
      context,
      title: l10n.applyConfirmTitle,
      body: l10n.applyConfirmBody(_job!.title, formatRupiah(_wage)),
      confirm: l10n.applySend,
      cancel: l10n.trustCancel,
    );
    if (!sure || !mounted) return;
    setState(() => _busy = true);
    final sent = await runAction(
      context,
      () => ref
          .read(applicationsRepositoryProvider)
          .apply(widget.jobId, _cv!.copyWith(summary: _summary.text.trim())),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (sent) {
      ref.invalidate(myApplicationForProvider(widget.jobId));
      ref.invalidate(myApplicationsProvider);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cv = _cv;
    final job = _job;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(l10n.cvTitle),
        actions: [
          if (cv != null)
            CvPdfButton(cv: () => _cv!.copyWith(summary: _summary.text.trim())),
        ],
      ),
      body: cv == null || job == null
          ? AsyncBody<void>(
              value: _loadError == null
                  ? const AsyncLoading()
                  : AsyncError(_loadError!, StackTrace.empty),
              onRetry: _load,
              builder: (_) => const SizedBox.shrink(),
            )
          // A clean profile page: who I am on top, then one white card per
          // part of the CV, each with a small icon and heading.
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              children: [
                _CvHeader(cv: cv, jobTitle: job.title),
                _CvSection(
                  icon: Icons.person_outline,
                  title: l10n.obSummaryAbout,
                  trailing: TextButton.icon(
                    style: TextButton.styleFrom(
                      textStyle: AppTypography.label,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: _aiBusy ? null : _improve,
                    icon: const Icon(
                      Icons.auto_awesome_outlined,
                      size: AppSizes.factIcon,
                    ),
                    label: Text(_aiBusy ? l10n.cvAiWorking : l10n.cvAiShort),
                  ),
                  children: [
                    TextField(
                      controller: _summary,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: 600,
                      decoration: InputDecoration(
                        hintText: l10n.cvSummaryHint,
                        counterText: '',
                        suffixIcon: LiveMicIconButton(
                          onPressed: _aiBusy ? null : _talk,
                        ),
                      ),
                    ),
                    // PRD Bab 13: AI text is labelled and must be checked.
                    if (_aiUsed) ...[
                      const SizedBox(height: AppSpacing.xs),
                      InlineMessage.info(text: l10n.cvAiLabel),
                    ],
                  ],
                ),
                _CvSection(
                  icon: Icons.handyman_outlined,
                  title: l10n.obSummarySkills,
                  count: cv.skills.length,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final skill in cv.skills)
                          InputChip(
                            label: Text(skill),
                            backgroundColor: AppColors.paleOrange,
                            side: BorderSide.none,
                            deleteButtonTooltipMessage: l10n.obRemove(skill),
                            onDeleted: () async {
                              final sure = await confirmAction(
                                context,
                                title: l10n.removeConfirmTitle(skill),
                                body: l10n.removeSkillBody,
                                confirm: l10n.removeConfirm,
                                cancel: l10n.trustCancel,
                                destructive: true,
                              );
                              if (!sure || !mounted) return;
                              setState(
                                () => _cv = _cv!.copyWith(
                                  skills: [..._cv!.skills]..remove(skill),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ],
                ),
                if (cv.experiences.isNotEmpty)
                  _CvSection(
                    icon: Icons.work_history_outlined,
                    title: l10n.obSummaryExperiences,
                    count: cv.experiences.length,
                    children: [
                      for (final experience in cv.experiences)
                        ExperiencePortfolioTile(
                          experience: experience,
                          onRemove: () async {
                            final sure = await confirmAction(
                              context,
                              title: l10n.removeConfirmTitle(experience.title),
                              body: l10n.removeExperienceBody,
                              confirm: l10n.removeConfirm,
                              cancel: l10n.trustCancel,
                              destructive: true,
                            );
                            if (!sure || !mounted) return;
                            setState(
                              () => _cv = _cv!.copyWith(
                                experiences: [..._cv!.experiences]
                                  ..remove(experience),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                if (cv.educationLevel != null || cv.certifications.isNotEmpty)
                  _CvSection(
                    icon: Icons.school_outlined,
                    title: l10n.cvEducationSection,
                    children: [
                      if (cv.educationLevel != null)
                        _CvFact(
                          label: l10n.obSummaryEducation,
                          value: educationLabel(l10n, cv.educationLevel!),
                        ),
                      if (cv.certifications.isNotEmpty)
                        _CvFact(
                          label: l10n.obSummaryCertifications,
                          value: cv.certifications.join(', '),
                        ),
                    ],
                  ),
              ],
            ),
      bottomNavigationBar: cv == null || job == null
          ? null
          : BottomActionArea(
              children: [
                if (_problem != null) InlineMessage.error(text: _problem!),
                // The wage the applicant agrees to by sending (PRD 7.3).
                InlineMessage.info(
                  text: _ownWage == null
                      ? l10n.applyAgreeWage(formatRupiah(job.wagePerWorker))
                      : l10n.applyAgreeOwnWage(formatRupiah(_ownWage!)),
                ),
                BusyFilledButton(
                  label: l10n.applySend,
                  busyLabel: l10n.commonLoading,
                  busy: _busy,
                  onPressed: _send,
                ),
              ],
            ),
    );
  }
}

/// Who sends this CV and for which job: initial, name, area, job.
class _CvHeader extends StatelessWidget {
  const _CvHeader({required this.cv, required this.jobTitle});

  final Cv cv;
  final String jobTitle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final initial = cv.name.trim().isEmpty ? '?' : cv.name.trim()[0];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: AppSizes.chatAvatar / 2 + AppSpacing.xxs,
                backgroundColor: AppColors.paleOrange,
                child: Text(
                  initial.toUpperCase(),
                  style: AppTypography.title.copyWith(
                    color: AppColors.orangeText,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cv.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title,
                    ),
                    if (cv.district.isNotEmpty)
                      Row(
                        children: [
                          const Icon(
                            Icons.place_outlined,
                            size: AppSizes.tagIcon,
                            color: AppColors.inkMuted,
                          ),
                          const SizedBox(width: AppSpacing.xxs),
                          Flexible(
                            child: Text(
                              cv.district,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.body.copyWith(
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: AppColors.paleOrange,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.work_outline,
                  size: AppSizes.factIcon,
                  color: AppColors.orangeText,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    l10n.cvForJob(jobTitle),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(
                      color: AppColors.orangeText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One part of the CV as a white card: icon, heading, optional count or
/// action on the right, then the content.
class _CvSection extends StatelessWidget {
  const _CvSection({
    required this.icon,
    required this.title,
    required this.children,
    this.count,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;
  final int? count;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: AppSpacing.sm),
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.sm,
      AppSpacing.md,
      AppSpacing.md,
    ),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          child: Row(
            children: [
              Icon(icon, size: AppSizes.factIcon, color: AppColors.orangeText),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text(title, style: AppTypography.titleSmall)),
              if (count != null)
                Text(
                  '$count',
                  style: AppTypography.label.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
              ?trailing,
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        ...children,
      ],
    ),
  );
}

/// "Pendidikan: SMA/SMK" as a label over its value.
class _CvFact extends StatelessWidget {
  const _CvFact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.body.copyWith(color: AppColors.inkMuted),
        ),
        Text(value, style: AppTypography.bodyLarge),
      ],
    ),
  );
}
