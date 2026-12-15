import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../logic/verification_providers.dart';
import 'verification_messages.dart';

/// Step 2/3: the OCR result as an editable form (editable
/// preview; every AI/OCR step has a plain form fallback).
class KtpReviewScreen extends ConsumerStatefulWidget {
  const KtpReviewScreen({super.key});

  @override
  ConsumerState<KtpReviewScreen> createState() => _KtpReviewScreenState();
}

class _KtpReviewScreenState extends ConsumerState<KtpReviewScreen> {
  late final TextEditingController _nik;
  late final TextEditingController _name;
  DateTime? _birthDate;
  bool _showErrors = false;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(verificationDraftProvider);
    _nik = TextEditingController(text: draft.nik);
    _name = TextEditingController(text: draft.fullName);
    _birthDate = draft.birthDate;
  }

  @override
  void dispose() {
    _nik.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 25),
      firstDate: DateTime(1900),
      lastDate: now,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (picked != null) {
      setState(
        () => _birthDate = DateTime.utc(picked.year, picked.month, picked.day),
      );
    }
  }

  void _continue() {
    final nikError = validateNik(_nik.text.trim());
    final nameError = validateFullName(_name.text);
    final dateError = validateBirthDate(_birthDate, DateTime.now());
    if (nikError != null || nameError != null || dateError != null) {
      setState(() => _showErrors = true);
      return;
    }
    ref
        .read(verificationDraftProvider.notifier)
        .confirmFields(
          nik: _nik.text.trim(),
          fullName: _name.text.trim().toUpperCase(),
          birthDate: _birthDate!,
        );
    context.push(AppRoutes.verifySelfie);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final draft = ref.watch(verificationDraftProvider);

    final nikError = _showErrors ? validateNik(_nik.text.trim()) : null;
    final nameError = _showErrors ? validateFullName(_name.text) : null;
    final dateError = _showErrors
        ? validateBirthDate(_birthDate, DateTime.now())
        : null;

    return Scaffold(
      appBar: AppBar(
        title: StepProgressBar(
          step: 2,
          total: verificationSteps,
          semanticLabel: l10n.verifyStepLabel(2, verificationSteps),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
        children: [
          Text(l10n.reviewTitle, style: textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.reviewHint, style: textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.md),
          if (!draft.ocr.isComplete) ...[
            InlineMessage.warning(text: l10n.ktpReadPartial),
            const SizedBox(height: AppSpacing.md),
          ],
          if (draft.ktpImagePath != null)
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Image.file(
                    File(draft.ktpImagePath!),
                    height: AppSizes.ktpThumbHeight,
                    fit: BoxFit.cover,
                    semanticLabel: l10n.reviewKtpPhotoLabel,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                TextButton.icon(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.reviewRetake),
                ),
              ],
            ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _nik,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(16),
            ],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l10n.reviewNikLabel,
              errorText: nikError?.message(l10n),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.characters,
            autofillHints: const [AutofillHints.name],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l10n.reviewNameLabel,
              errorText: nameError?.message(l10n),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          InkWell(
            onTap: _pickBirthDate,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: l10n.reviewBirthDateLabel,
                errorText: dateError?.message(l10n),
                suffixIcon: const Icon(Icons.calendar_today_outlined),
              ),
              child: Text(
                _birthDate == null
                    ? l10n.reviewBirthDatePick
                    : DateFormat('d MMMM y', 'id').format(_birthDate!),
                style: textTheme.bodyLarge,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: BottomActionArea(
          children: [
            FilledButton(
              onPressed: _continue,
              child: Text(l10n.commonContinue),
            ),
          ],
        ),
      ),
    );
  }
}
