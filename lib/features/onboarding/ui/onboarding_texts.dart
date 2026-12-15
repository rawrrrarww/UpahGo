import '../../../l10n/app_localizations.dart';
import '../logic/onboarding_controller.dart';
import '../logic/onboarding_draft.dart';

OnboardingTexts onboardingTexts(AppLocalizations l10n) => OnboardingTexts(
  question: (step, draft) => questionFor(l10n, step, draft),
  skipped: l10n.obSkipped,
);

String questionFor(
  AppLocalizations l10n,
  OnboardingStep step,
  OnboardingDraft draft,
) => switch (step) {
  OnboardingStep.name =>
    draft.fullName.isEmpty ? l10n.obQNameEmpty : l10n.obQName,
  OnboardingStep.district => l10n.obQDistrict,
  OnboardingStep.consent => l10n.obQConsent,
  OnboardingStep.experience => l10n.obQExperience,
  OnboardingStep.skills => l10n.obQSkills,
  OnboardingStep.about => l10n.obQAbout,
  OnboardingStep.education => l10n.obQEducation,
  OnboardingStep.certification => l10n.obQCertification,
  OnboardingStep.summary => l10n.obSummaryTitle,
};

String educationLabel(AppLocalizations l10n, String level) => switch (level) {
  'sd' => l10n.eduSd,
  'smp' => l10n.eduSmp,
  'sma_smk' => l10n.eduSmaSmk,
  'd3' => l10n.eduD3,
  's1' => l10n.eduS1,
  _ => l10n.eduOther,
};

String noticeText(AppLocalizations l10n, OnboardingNotice notice) =>
    switch (notice) {
      OnboardingNotice.nothingUnderstood => l10n.obNotUnderstood,
      OnboardingNotice.aiUnavailable => l10n.obAiUnavailable,
      OnboardingNotice.dailyLimit => l10n.obDailyLimit,
      OnboardingNotice.skillRequired => l10n.obSkillRequired,
      OnboardingNotice.saveFailed => l10n.obSaveFailed,
    };
