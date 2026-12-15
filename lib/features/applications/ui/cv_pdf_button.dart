import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../l10n/app_localizations.dart';
import '../../onboarding/ui/onboarding_texts.dart';
import '../logic/cv_builder.dart';
import '../logic/cv_pdf.dart';
import 'portfolio_experience_tile.dart';

/// The ATS section headings and labels, from the ARB files.
CvPdfTexts cvPdfTexts(AppLocalizations l10n, Cv cv) => CvPdfTexts(
  heading: l10n.cvTitle,
  about: l10n.cvAtsAbout,
  skills: l10n.cvAtsSkills,
  experiences: l10n.cvAtsExperience,
  education: l10n.cvAtsEducation,
  certifications: l10n.cvAtsCertifications,
  verified: l10n.portfolioVerified,
  months: l10n.obMonths,
  footer: l10n.portfolioPdfFooter,
  educationLevel: cv.educationLevel == null
      ? null
      : educationLabel(l10n, cv.educationLevel!),
);

/// Makes the PDF and hands it to Android's share sheet, where "Simpan" saves
/// it to the phone (F-AI-03).
Future<void> shareCvPdf(BuildContext context, Cv cv) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final pdf = await buildCvPdf(cv, cvPdfTexts(l10n, cv));
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(pdf, mimeType: 'application/pdf', name: 'cv.pdf'),
        ],
        fileNameOverrides: const ['cv-upahgo.pdf'],
      ),
    );
  } on Object {
    messenger.showSnackBar(SnackBar(content: Text(l10n.portfolioPdfFailed)));
  }
}

/// Opens the CV as a page inside the app, with the PDF one tap away.
Future<void> openCvView(BuildContext context, Cv cv) =>
    Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => CvViewScreen(cv: cv)));

/// Turns the CV into a PDF to save or share (F-AI-03).
class CvPdfButton extends StatefulWidget {
  const CvPdfButton({super.key, required this.cv});

  /// Read at tap time, so edits made since the last build are included.
  final Cv Function() cv;

  @override
  State<CvPdfButton> createState() => _CvPdfButtonState();
}

class _CvPdfButtonState extends State<CvPdfButton> {
  bool _making = false;

  Future<void> _share() async {
    setState(() => _making = true);
    await shareCvPdf(context, widget.cv());
    if (mounted) setState(() => _making = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      tooltip: l10n.cvPdfButton,
      onPressed: _making ? null : _share,
      icon: _making
          ? const SizedBox.square(
              dimension: AppSizes.rowIcon,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.file_download_outlined),
    );
  }
}

/// "Lihat CV" and "Unduh" side by side, for an applicant card or a profile.
class CvActions extends StatelessWidget {
  const CvActions({super.key, required this.cv});

  final Cv Function() cv;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => openCvView(context, cv()),
            icon: const Icon(Icons.description_outlined),
            label: Text(l10n.cvViewButton),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => shareCvPdf(context, cv()),
            icon: const Icon(Icons.file_download_outlined),
            label: Text(l10n.cvDownload),
          ),
        ),
      ],
    );
  }
}

/// The CV as a page: the same ATS layout as the PDF (one column, capital
/// section headings, plain rules), so what is read here is what is sent.
class CvViewScreen extends StatelessWidget {
  const CvViewScreen({super.key, required this.cv});

  final Cv cv;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texts = cvPdfTexts(l10n, cv);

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

    Widget bullet(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('•  '),
          Expanded(child: Text(text, style: AppTypography.bodyLarge)),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.surface,
      // One download only: the button at the bottom.
      appBar: AppBar(title: Text(cv.name.isEmpty ? l10n.cvTitle : cv.name)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // A sheet of paper on the grey page, like the PDF.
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
                  Text(cv.name.toUpperCase(), style: AppTypography.title),
                  if (cv.district.isNotEmpty)
                    Text(
                      cv.district,
                      style: AppTypography.body.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  if (cv.summary.isNotEmpty) ...[
                    section(texts.about),
                    Text(cv.summary, style: AppTypography.bodyLarge),
                  ],
                  if (cv.experiences.isNotEmpty) ...[
                    section(texts.experiences),
                    for (final e in cv.experiences) ...[
                      Text(e.title, style: AppTypography.titleSmall),
                      if (e.verified || (e.months ?? 0) > 0)
                        Text(
                          [
                            if ((e.months ?? 0) > 0) texts.months(e.months!),
                            if (e.verified) texts.verified,
                          ].join(' | '),
                          style: AppTypography.body.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                      if (e.description.isNotEmpty) bullet(e.description),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                  if (cv.skills.isNotEmpty) ...[
                    section(texts.skills),
                    for (final skill in cv.skills) bullet(skill),
                  ],
                  if (texts.educationLevel != null) ...[
                    section(texts.education),
                    Text(texts.educationLevel!, style: AppTypography.bodyLarge),
                  ],
                  if (cv.certifications.isNotEmpty) ...[
                    section(texts.certifications),
                    for (final c in cv.certifications) bullet(c),
                  ],
                ],
              ),
            ),
          ),
          // Portfolio photos are for people, not for the PDF's ATS layout.
          if (cv.experiences.any((e) => e.photoPaths.isNotEmpty)) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.cvPortfolioTitle, style: AppTypography.title),
            for (final e in cv.experiences.where(
              (e) => e.photoPaths.isNotEmpty,
            ))
              ExperiencePortfolioTile(experience: e),
          ],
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
            onPressed: () => shareCvPdf(context, cv),
            icon: const Icon(Icons.file_download_outlined),
            label: Text(l10n.cvDownload),
          ),
        ),
      ),
    );
  }
}
