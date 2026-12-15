import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../logic/job_categories.dart';
import '../logic/job_draft.dart';

String categoryLabel(AppLocalizations l10n, JobCategory category) =>
    switch (category) {
      JobCategory.householdCleaning => l10n.catHouseholdCleaning,
      JobCategory.cooking => l10n.catCooking,
      JobCategory.childcare => l10n.catChildcare,
      JobCategory.elderlyCare => l10n.catElderlyCare,
      JobCategory.laundry => l10n.catLaundry,
      JobCategory.shopAssistant => l10n.catShopAssistant,
      JobCategory.eventHelper => l10n.catEventHelper,
      JobCategory.movingLabor => l10n.catMovingLabor,
      JobCategory.constructionPainting => l10n.catConstructionPainting,
      JobCategory.wasteManagement => l10n.catWasteManagement,
      JobCategory.repairService => l10n.catRepairService,
      JobCategory.composting => l10n.catComposting,
      JobCategory.greening => l10n.catGreening,
      JobCategory.urbanFarming => l10n.catUrbanFarming,
      JobCategory.environmentCleanup => l10n.catEnvironmentCleanup,
      JobCategory.other => l10n.catOther,
    };

String fieldLabel(AppLocalizations l10n, JobField field) => switch (field) {
  JobField.title => l10n.fieldTitle,
  JobField.category => l10n.fieldCategory,
  JobField.workMode => l10n.fieldWorkMode,
  JobField.location => l10n.fieldLocation,
  JobField.workers => l10n.fieldWorkers,
  JobField.responsibilities => l10n.fieldResponsibilities,
  JobField.jobType => l10n.fieldJobType,
  JobField.dates => l10n.fieldDates,
  JobField.hours => l10n.fieldHours,
  JobField.wage => l10n.fieldWage,
};

String workModeLabel(AppLocalizations l10n, WorkMode mode) => switch (mode) {
  WorkMode.onsite => l10n.workModeOnsite,
  WorkMode.online => l10n.workModeOnline,
  WorkMode.hybrid => l10n.workModeHybrid,
};

/// Shown in place of a job photo, so cards keep the same height.
IconData categoryIcon(JobCategory? category) => switch (category) {
  JobCategory.householdCleaning => Icons.cleaning_services_outlined,
  JobCategory.cooking => Icons.soup_kitchen_outlined,
  JobCategory.childcare => Icons.child_care_outlined,
  JobCategory.elderlyCare => Icons.elderly_outlined,
  JobCategory.laundry => Icons.local_laundry_service_outlined,
  JobCategory.shopAssistant => Icons.storefront_outlined,
  JobCategory.eventHelper => Icons.celebration_outlined,
  JobCategory.movingLabor => Icons.local_shipping_outlined,
  JobCategory.constructionPainting => Icons.format_paint_outlined,
  JobCategory.wasteManagement => Icons.recycling_outlined,
  JobCategory.repairService => Icons.build_outlined,
  JobCategory.composting => Icons.compost_outlined,
  JobCategory.greening => Icons.park_outlined,
  JobCategory.urbanFarming => Icons.agriculture_outlined,
  JobCategory.environmentCleanup => Icons.water_drop_outlined,
  JobCategory.other || null => Icons.work_outline,
};
