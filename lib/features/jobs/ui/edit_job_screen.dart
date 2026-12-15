import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/async_views.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../applications/logic/applications_providers.dart';
import '../data/job_edit_repository.dart';
import '../data/job_post_repository.dart';
import '../logic/job_draft.dart';
import '../logic/job_edit_providers.dart';
import '../logic/job_feed_providers.dart';
import '../logic/post_job_controller.dart';
import 'job_form_sections.dart';
import 'job_labels.dart';

/// "Ubah lowongan" (PRD 7.2, BR-03): the same fields as the posting preview,
/// filled with the job as it is now.
class EditJobScreen extends ConsumerStatefulWidget {
  const EditJobScreen({super.key, required this.jobId});

  final String jobId;

  @override
  ConsumerState<EditJobScreen> createState() => _EditJobScreenState();
}

class _EditJobScreenState extends ConsumerState<EditJobScreen> {
  bool _seeded = false;
  bool _busy = false;
  String? _notice;
  PublishOutcome? _outcome;

  // JobFieldInput reads the draft when it is built, so the form shows only
  // after the controller holds the loaded job.
  void _seed(JobDraft draft) {
    if (_seeded) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(postJobControllerProvider.notifier).edit(draft);
      setState(() => _seeded = true);
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final outcome = await ref
          .read(jobEditRepositoryProvider)
          .save(widget.jobId, ref.read(postJobControllerProvider).draft);
      if (!mounted) return;
      ref.invalidate(jobDetailProvider(widget.jobId));
      ref.invalidate(jobFeedProvider);
      ref.invalidate(myJobsProvider);
      setState(() {
        _busy = false;
        if (outcome == PublishOutcome.rejected) {
          _notice = l10n.postRejected;
        } else {
          _outcome = outcome;
        }
      });
    } on EditException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _notice = switch (e.failure) {
          EditFailure.notEditable => l10n.editNotEditable,
          EditFailure.workersBelowAccepted => l10n.editWorkersBelowAccepted,
          EditFailure.startPast => l10n.postStartPast,
          EditFailure.photoFailed => l10n.jobPhotoFailed,
          EditFailure.failed => l10n.postFailed,
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final job = ref.watch(jobForEditProvider(widget.jobId));
    final draft = ref.watch(postJobControllerProvider).draft;
    final missing = draft.missing(ref.read(clockProvider)());

    if (_outcome != null) {
      final held = _outcome == PublishOutcome.held;
      return Scaffold(
        appBar: AppBar(title: Text(l10n.editTitle)),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.gutter,
                  ),
                  children: [
                    const SizedBox(height: AppSpacing.xxl),
                    Center(
                      child: HeroIconBadge(
                        icon: held
                            ? Icons.hourglass_top
                            : Icons.check_circle_outline,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      held ? l10n.postHeldTitle : l10n.editDoneTitle,
                      textAlign: TextAlign.center,
                      style: textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      held ? l10n.postHeldBody : l10n.editDoneBody,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
              BottomActionArea(
                children: [
                  FilledButton(
                    onPressed: () => context.pop(),
                    child: Text(l10n.postBackHome),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: Text(l10n.editTitle)),
      body: AsyncBody<JobDraft?>(
        value: job,
        onRetry: () => ref.invalidate(jobForEditProvider(widget.jobId)),
        builder: (loaded) {
          if (loaded == null) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.gutter),
              child: InlineMessage.warning(text: l10n.editNotEditable),
            );
          }
          _seed(loaded);
          if (!_seeded) {
            return const QuietLoader();
          }
          return SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.gutter,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: AppSpacing.sm),
                        InlineMessage.info(text: l10n.editWageHint),
                        const JobFormSections(),
                        if (_notice != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          InlineMessage.error(text: _notice!),
                        ],
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ),
                  ),
                ),
                BottomActionArea(
                  children: [
                    if (missing.isNotEmpty) ...[
                      InlineMessage.info(
                        text: l10n.postIncomplete(
                          missing.map((f) => fieldLabel(l10n, f)).join(', '),
                        ),
                      ),
                    ],
                    BusyFilledButton(
                      label: l10n.editSave,
                      busyLabel: l10n.commonLoading,
                      busy: _busy,
                      onPressed: missing.isEmpty ? _save : null,
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
