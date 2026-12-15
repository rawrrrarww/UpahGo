import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/utils/formats.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/async_views.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../applications/ui/action_messages.dart';
import '../../applications/ui/chat_screens.dart';
import '../../live/data/live_session_repository.dart';
import '../../live/ui/live_entry.dart';
import '../../onboarding/ui/onboarding_texts.dart';
import '../../profile/logic/profile_providers.dart';
import '../../trust/data/evidence_picker.dart';
import '../../verification/logic/verification_providers.dart';
import '../../verification/logic/verification_status.dart';
import '../data/face_check.dart';
import '../data/portfolio_repository.dart';
import '../logic/portfolio_pdf.dart';

/// Portofolio (PRD F-AI-02): projects with photos, pick which go in, make a
/// PDF to download or share (for example on WhatsApp).
class PortfolioScreen extends ConsumerStatefulWidget {
  const PortfolioScreen({super.key});

  @override
  ConsumerState<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends ConsumerState<PortfolioScreen> {
  final _picked = <String>{};
  bool _making = false;

  Future<void> _edit([Project? project]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProjectFormScreen(project: project)),
    );
    if (saved == true) ref.invalidate(projectsProvider);
  }

  List<Project> _chosen(List<Project> all) =>
      all.where((p) => _picked.contains(p.id)).toList();

  /// The portfolio as a page in the app, with the PDF one tap away.
  Future<void> _view(List<Project> all) => Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => PortfolioPreviewScreen(
        projects: _chosen(all),
        onDownload: () => _makePdf(all),
      ),
    ),
  );

  /// "Lihat" or "Unduh PDF" for the picked projects, in one sheet.
  Future<void> _choose(List<Project> all) async {
    final l10n = AppLocalizations.of(context);
    final download = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.visibility_outlined),
              title: Text(l10n.portfolioView),
              subtitle: Text(l10n.portfolioViewHint),
              onTap: () => Navigator.pop(context, false),
            ),
            ListTile(
              leading: const Icon(Icons.file_download_outlined),
              title: Text(l10n.cvDownload),
              subtitle: Text(l10n.portfolioDownloadHint),
              onTap: () => Navigator.pop(context, true),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
        ),
      ),
    );
    if (download == null || !mounted) return;
    download ? await _makePdf(all) : await _view(all);
  }

  Future<void> _makePdf(List<Project> all) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final chosen = _chosen(all);
    setState(() => _making = true);
    try {
      final repository = ref.read(portfolioRepositoryProvider);
      final profile = ref.read(profileRepositoryProvider);
      final me = await profile.myData();
      final stats = await profile.myStats();
      final avatar = await profile.myAvatar();
      final verified =
          await ref.read(myVerificationStatusProvider.future) ==
          VerificationStatus.verified;
      final photos = <String, Uint8List>{};
      for (final p in chosen) {
        for (final path in p.photoPaths.take(4)) {
          final bytes = await repository.photo(path);
          if (bytes != null) photos[path] = bytes;
        }
      }
      final monthYear = DateFormat('MMMM y', 'id');
      final rating = stats.ratingAvg;
      final pdf = await buildPortfolioPdf(
        owner: PortfolioOwner(
          name: me.name,
          district: me.district ?? '',
          photo: avatar,
          facts: [
            if (verified) l10n.profileStatusVerified,
            if (rating != null && stats.ratingCount > 0)
              l10n.portfolioPdfRating(
                RatedAvatar.text(rating),
                stats.ratingCount,
              ),
            if (stats.jobsCompleted > 0)
              l10n.portfolioPdfDone(stats.jobsCompleted),
          ],
          about: me.about ?? '',
          educationLevel: me.educationLevel == null
              ? null
              : educationLabel(l10n, me.educationLevel!),
          skills: me.skills,
          certifications: me.certifications,
        ),
        projects: chosen,
        photos: photos,
        texts: PortfolioPdfTexts(
          heading: l10n.portfolioTitle,
          verified: l10n.portfolioVerified,
          months: l10n.obMonths,
          footer: l10n.portfolioPdfFooter,
          about: l10n.portfolioPdfAbout,
          skills: l10n.obSummarySkills,
          education: l10n.obSummaryEducation,
          certifications: l10n.obSummaryCertifications,
          experiences: l10n.portfolioPdfExperiences,
          present: l10n.portfolioPresent,
          monthYear: monthYear.format,
        ),
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              pdf,
              mimeType: 'application/pdf',
              name: 'portofolio-upahgo.pdf',
            ),
          ],
          fileNameOverrides: const ['portofolio-upahgo.pdf'],
        ),
      );
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.portfolioPdfFailed)));
    } finally {
      if (mounted) setState(() => _making = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final projects = ref.watch(projectsProvider);
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: Text(l10n.portfolioTitle)),
      body: AsyncBody<List<Project>>(
        value: projects,
        onRetry: () => ref.invalidate(projectsProvider),
        builder: (all) => Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  if (all.isEmpty)
                    EmptyState(
                      icon: Icons.photo_library_outlined,
                      text: l10n.portfolioEmpty,
                    ),
                  for (final p in all)
                    _ProjectCard(
                      project: p,
                      picked: _picked.contains(p.id),
                      onPick: (on) => setState(
                        () => on ? _picked.add(p.id!) : _picked.remove(p.id),
                      ),
                      onEdit: () => _edit(p),
                    ),
                  // Under the last project, so it never sits on the buttons.
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: _edit,
                    icon: const Icon(Icons.add),
                    label: Text(l10n.portfolioAdd),
                  ),
                ],
              ),
            ),
            // One button; it asks what to do with the picked projects.
            BottomActionArea(
              children: [
                BusyFilledButton(
                  label: l10n.portfolioUse(_picked.length),
                  busyLabel: l10n.portfolioMaking,
                  busy: _making,
                  onPressed: _picked.isEmpty ? null : () => _choose(all),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One project: first photo, title, when, the verified mark and the photo
/// count; the tick puts it in the PDF, the pencil edits it.
class _ProjectCard extends ConsumerWidget {
  const _ProjectCard({
    required this.project,
    required this.picked,
    required this.onPick,
    required this.onEdit,
  });

  final Project project;
  final bool picked;
  final void Function(bool on) onPick;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = project;
    final period = periodText(
      p.startedOn,
      p.endedOn,
      monthYear: DateFormat('MMM y', 'id').format,
      present: l10n.portfolioPresent,
    );
    return Card(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(
          color: picked ? AppColors.burntOrange : AppColors.border,
          width: picked ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onPick(!picked),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: SizedBox.square(
                  dimension: AppSizes.listThumb,
                  child: p.photoPaths.isEmpty
                      ? const _PhotoPlaceholder()
                      : _ProjectPhoto(path: p.photoPaths.first),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleSmall,
                    ),
                    Text(
                      [
                        if (period.isNotEmpty) period,
                        l10n.portfolioPhotos(p.photoPaths.length),
                      ].join(dotSep),
                      style: AppTypography.body.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                    if (p.verified) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      StatusPill(
                        text: l10n.portfolioVerified,
                        icon: Icons.verified_outlined,
                        tone: StatusTone.success,
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                children: [
                  Checkbox(
                    value: picked,
                    semanticLabel: l10n.portfolioPick(p.title),
                    onChanged: (on) => onPick(on == true),
                  ),
                  IconButton(
                    tooltip: l10n.profileEdit,
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: onEdit,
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

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.paleOrange,
    child: Icon(Icons.photo_outlined, color: AppColors.orangeText),
  );
}

class _ProjectPhoto extends ConsumerWidget {
  const _ProjectPhoto({required this.path});

  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(portfolioPhotoProvider(path))) {
        AsyncData(:final value?) => Image.memory(
          value,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
        _ => const _PhotoPlaceholder(),
      };
}

/// The chosen projects as a page: the same order and words as the PDF,
/// with the photos, and "Unduh PDF" at the bottom.
class PortfolioPreviewScreen extends ConsumerWidget {
  const PortfolioPreviewScreen({
    super.key,
    required this.projects,
    required this.onDownload,
  });

  final List<Project> projects;
  final Future<void> Function() onDownload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final me = ref.watch(myDataProvider).value;
    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title.toUpperCase(),
            style: AppTypography.label.copyWith(letterSpacing: 1),
          ),
          const SizedBox(height: AppSpacing.xxs),
          const Divider(height: 1, color: AppColors.ink),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: Text(l10n.portfolioTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: AppColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.gutter),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (me != null) ...[
                    Text(me.name.toUpperCase(), style: AppTypography.title),
                    if ((me.district ?? '').isNotEmpty)
                      Text(
                        me.district!,
                        style: AppTypography.body.copyWith(
                          color: AppColors.inkMuted,
                        ),
                      ),
                    if ((me.about ?? '').isNotEmpty) ...[
                      section(l10n.portfolioPdfAbout),
                      Text(me.about!, style: AppTypography.bodyLarge),
                    ],
                    if (me.skills.isNotEmpty) ...[
                      section(l10n.obSummarySkills),
                      Text(
                        me.skills.join(', '),
                        style: AppTypography.bodyLarge,
                      ),
                    ],
                  ],
                  section(l10n.portfolioPdfExperiences),
                  for (final p in projects) ...[
                    Text(p.title, style: AppTypography.titleSmall),
                    Text(
                      [
                        periodText(
                          p.startedOn,
                          p.endedOn,
                          monthYear: DateFormat('MMMM y', 'id').format,
                          present: l10n.portfolioPresent,
                        ),
                        if (p.verified) l10n.portfolioVerified,
                      ].where((t) => t.isNotEmpty).join(' | '),
                      style: AppTypography.body.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                    if (p.description.isNotEmpty)
                      Text(p.description, style: AppTypography.bodyLarge),
                    if (p.photoPaths.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: AppSpacing.xxs,
                        crossAxisSpacing: AppSpacing.xxs,
                        children: [
                          for (final path in p.photoPaths)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              child: _ProjectPhoto(path: path),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.gutter,
            AppSpacing.xs,
            AppSpacing.gutter,
            AppSpacing.sm,
          ),
          child: FilledButton.icon(
            onPressed: onDownload,
            icon: const Icon(Icons.file_download_outlined),
            label: Text(l10n.cvDownload),
          ),
        ),
      ),
    );
  }
}

/// Add or edit one project: tell the story (voice or typing) and let AI fill
/// the fields, or fill them by hand. Everything stays editable (PRD 6.1).
class ProjectFormScreen extends ConsumerStatefulWidget {
  const ProjectFormScreen({super.key, this.project});

  final Project? project;

  @override
  ConsumerState<ProjectFormScreen> createState() => _ProjectFormScreenState();
}

class _ProjectFormScreenState extends ConsumerState<ProjectFormScreen> {
  final _story = TextEditingController();
  late final _title = TextEditingController(text: widget.project?.title);
  late final _description = TextEditingController(
    text: widget.project?.description,
  );
  late final _months = TextEditingController(
    text: widget.project?.months?.toString(),
  );
  late DateTime? _start = widget.project?.startedOn;
  late DateTime? _end = widget.project?.endedOn;
  final _newPhotos = <String>[];
  bool _aiBusy = false;
  bool _aiUsed = false;
  bool _saving = false;
  bool _checkingFaces = false;

  @override
  void dispose() {
    _story.dispose();
    _title.dispose();
    _description.dispose();
    _months.dispose();
    super.dispose();
  }

  int get _photoCount =>
      (widget.project?.photoPaths.length ?? 0) + _newPhotos.length;

  void _showDraft(ProjectDraft draft) {
    final l10n = AppLocalizations.of(context);
    final description = [
      if (draft.role.isNotEmpty) l10n.portfolioRole(draft.role),
      draft.description,
    ].where((t) => t.isNotEmpty).join(' ');
    if (draft.title.isEmpty &&
        description.isEmpty &&
        draft.months == null &&
        draft.startedOn == null) {
      // Nothing understood: keep what the user already typed.
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.postAiNothing)));
      return;
    }
    setState(() {
      if (draft.title.isNotEmpty) _title.text = draft.title;
      if (description.isNotEmpty) _description.text = description;
      if (draft.months != null) _months.text = '${draft.months}';
      if (draft.startedOn != null) {
        _start = draft.startedOn;
        _end = draft.endedOn;
      }
      _aiUsed = true;
    });
  }

  /// "Ngobrol dengan AI": the profile AI consent first, then the voice
  /// consent, then the voice chat. Its transcript fills the same fields.
  Future<void> _talk() async {
    final repository = ref.read(portfolioRepositoryProvider);
    final agreed = await ensureProfileAiConsent(
      context,
      hasConsent: repository.hasAiConsent,
      giveConsent: repository.giveAiConsent,
    );
    if (!agreed || !mounted) return;
    final transcript = await startLiveTalk(context, ref, LiveFeature.portfolio);
    if (transcript == null || !mounted) return;
    await _extractLive(transcript);
  }

  /// Sends a voice transcript to extraction. On failure the transcript is
  /// kept for "Coba lagi", so the user need not talk (and spend quota) again.
  Future<void> _extractLive(String transcript) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(portfolioRepositoryProvider);
    setState(() => _aiBusy = true);
    try {
      final draft = await repository.extractTranscript(transcript);
      if (mounted) _showDraft(draft);
    } on PortfolioAiException catch (e) {
      final limit = e.failure == PortfolioAiFailure.dailyLimit;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            limit ? l10n.obDailyLimit : l10n.portfolioAiUnavailable,
          ),
          action: limit
              ? null
              : SnackBarAction(
                  label: l10n.commonRetry,
                  onPressed: () {
                    if (mounted && !_aiBusy) _extractLive(transcript);
                  },
                ),
        ),
      );
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  Future<void> _fillWithAi({bool askedConsent = false}) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(portfolioRepositoryProvider);
    if (_story.text.trim().isEmpty) return;
    setState(() => _aiBusy = true);
    try {
      final draft = await repository.extract(_story.text.trim());
      if (!mounted) return;
      _showDraft(draft);
    } on PortfolioAiException catch (e) {
      if (!mounted) return;
      if (e.failure == PortfolioAiFailure.consentRequired && !askedConsent) {
        if (await askProfileAiConsent(context)) {
          try {
            await repository.giveAiConsent();
          } on Object {
            messenger.showSnackBar(SnackBar(content: Text(l10n.postFailed)));
            return;
          }
          if (mounted) await _fillWithAi(askedConsent: true);
        }
        return;
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e.failure == PortfolioAiFailure.dailyLimit
                ? l10n.obDailyLimit
                : l10n.portfolioAiUnavailable,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  /// PRD F-AI-02: warn about faces and personal data before the photos go in.
  Future<bool> _warnBeforeAdd() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.portfolioPhotoWarnTitle),
        content: Text(l10n.portfolioPhotoWarnBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.trustCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.commonContinue),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<bool> _warnAboutFaces(int count) async {
    final l10n = AppLocalizations.of(context);
    final keep = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.portfolioFaceWarnTitle),
        content: Text(l10n.portfolioFaceWarnBody(count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.portfolioFaceRemove),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.portfolioFaceKeep),
          ),
        ],
      ),
    );
    return keep == true;
  }

  Future<void> _addPhotos() async {
    final picked = await ref
        .read(evidencePickerProvider)
        .pick(Project.maxPhotos - _photoCount);
    if (picked.isEmpty || !mounted) return;

    // The check runs on the phone (ML Kit); no photo is uploaded for it.
    setState(() => _checkingFaces = true);
    List<String>? withFaces;
    try {
      withFaces = await photosWithFaces(ref.read(faceCheckProvider), picked);
    } on Object {
      // Detector missing or file unreadable: use the written warning instead.
      withFaces = null;
    }
    if (!mounted) return;
    setState(() => _checkingFaces = false);

    final bool keep;
    if (withFaces == null) {
      keep = await _warnBeforeAdd();
    } else if (withFaces.isNotEmpty) {
      keep = await _warnAboutFaces(withFaces.length);
    } else {
      keep = true;
    }
    if (keep && mounted) setState(() => _newPhotos.addAll(picked));
  }

  bool get _datesWrong =>
      _start != null && _end != null && _end!.isBefore(_start!);

  /// Picks a month; the day is ignored (stored as the 1st).
  Future<void> _pickMonth({required bool start}) async {
    final now = DateTime.now();
    final current = start ? _start : _end;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? (start ? null : _start) ?? now,
      firstDate: DateTime(1950),
      lastDate: now,
      initialDatePickerMode: DatePickerMode.year,
      helpText: AppLocalizations.of(context).portfolioPickMonth,
    );
    if (picked == null || !mounted) return;
    setState(() {
      final month = DateTime(picked.year, picked.month);
      if (start) {
        _start = month;
      } else {
        _end = month;
      }
      // Fill the length from the dates when it was left empty.
      if (_start != null &&
          _end != null &&
          !_datesWrong &&
          _months.text.trim().isEmpty) {
        _months.text = '${monthsBetween(_start!, _end!)}';
      }
    });
  }

  Widget _monthField({required bool start}) {
    final l10n = AppLocalizations.of(context);
    final value = start ? _start : _end;
    final verified = widget.project?.verified ?? false;
    return InkWell(
      onTap: verified ? null : () => _pickMonth(start: start),
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: start ? l10n.portfolioFieldStart : l10n.portfolioFieldEnd,
          enabled: !verified,
          suffixIcon: value == null || verified
              ? const Icon(Icons.calendar_month_outlined)
              : IconButton(
                  tooltip: l10n.portfolioClearDate,
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                    if (start) {
                      _start = null;
                    } else {
                      _end = null;
                    }
                  }),
                ),
        ),
        child: Text(
          value == null
              ? (start ? l10n.portfolioPickMonth : l10n.portfolioPresent)
              : DateFormat('MMMM y', 'id').format(value),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final p = widget.project;
    final ok = await runAction(
      context,
      () => ref
          .read(portfolioRepositoryProvider)
          .save(
            Project(
              id: p?.id,
              title: _title.text,
              description: _description.text,
              months:
                  int.tryParse(_months.text) ??
                  (_start != null && _end != null
                      ? monthsBetween(_start!, _end!)
                      : null),
              startedOn: _start,
              endedOn: _start == null ? null : _end,
              photoPaths: p?.photoPaths ?? const [],
              verified: p?.verified ?? false,
            ),
            _newPhotos,
          ),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await runAction(
      context,
      () => ref.read(portfolioRepositoryProvider).delete(widget.project!),
    );
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final verified = widget.project?.verified ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.project == null ? l10n.portfolioAdd : l10n.profileEdit,
        ),
        actions: [
          if (widget.project != null && !verified)
            IconButton(
              tooltip: l10n.portfolioDelete,
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.gutter),
        children: [
          if (verified)
            InlineMessage.info(text: l10n.portfolioVerifiedNote)
          else ...[
            Text(l10n.portfolioStory),
            const SizedBox(height: AppSpacing.xs),
            TextField(
              controller: _story,
              minLines: 2,
              maxLines: 5,
              maxLength: 1000,
              decoration: InputDecoration(
                labelText: l10n.obAnswerLabel,
                counterText: '',
                suffixIcon: LiveMicIconButton(
                  onPressed: _aiBusy ? null : _talk,
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _aiBusy ? null : _fillWithAi,
                icon: const Icon(Icons.auto_awesome_outlined),
                label: Text(
                  _aiBusy ? l10n.cvAiWorking : l10n.portfolioAiButton,
                ),
              ),
            ),
            if (_aiUsed) InlineMessage.info(text: l10n.cvAiLabel),
            const Divider(height: AppSpacing.xl),
          ],
          TextField(
            controller: _title,
            enabled: !verified,
            maxLength: 120,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l10n.portfolioFieldTitle,
              counterText: '',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _description,
            enabled: !verified,
            minLines: 2,
            maxLines: 6,
            maxLength: 2000,
            decoration: InputDecoration(
              labelText: l10n.fieldDescription,
              counterText: '',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _months,
            enabled: !verified,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.portfolioFieldMonths),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(child: _monthField(start: true)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: _monthField(start: false)),
            ],
          ),
          if (_datesWrong)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: InlineMessage.error(text: l10n.portfolioDatesWrong),
            ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.portfolioPhotos(_photoCount)),
          const SizedBox(height: AppSpacing.xxs),
          InlineMessage.warning(text: l10n.portfolioPhotoWarnBody),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final path in _newPhotos)
                InputChip(
                  avatar: CircleAvatar(backgroundImage: FileImage(File(path))),
                  label: Text(l10n.reportPhoto),
                  onDeleted: () => setState(() => _newPhotos.remove(path)),
                ),
            ],
          ),
          if (_photoCount < Project.maxPhotos)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _checkingFaces ? null : _addPhotos,
                icon: _checkingFaces
                    ? const SizedBox(
                        width: AppSizes.rowIcon,
                        height: AppSizes.rowIcon,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_photo_alternate_outlined),
                label: Text(
                  _checkingFaces
                      ? l10n.portfolioFaceChecking
                      : l10n.portfolioAddPhotos,
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
      bottomNavigationBar: BottomActionArea(
        children: [
          BusyFilledButton(
            label: l10n.portfolioSave,
            busyLabel: l10n.commonLoading,
            busy: _saving,
            onPressed: _title.text.trim().isEmpty || _datesWrong ? null : _save,
          ),
        ],
      ),
    );
  }
}
