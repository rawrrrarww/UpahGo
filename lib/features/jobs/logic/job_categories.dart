/// Mirrors `public.job_categories` (migration 20261130100200). Green ones are
/// the PRD 7.9 subcategories, minus Servis/Reparasi (migration
/// 20261213030000).
enum JobCategory {
  householdCleaning('household_cleaning'),
  cooking('cooking'),
  childcare('childcare'),
  elderlyCare('elderly_care'),
  laundry('laundry'),
  shopAssistant('shop_assistant'),
  eventHelper('event_helper'),
  movingLabor('moving_labor'),
  constructionPainting('construction_painting'),
  repairService('repair_service'),
  wasteManagement('waste_management', isGreen: true),
  composting('composting', isGreen: true),
  greening('greening', isGreen: true),
  urbanFarming('urban_farming', isGreen: true),
  environmentCleanup('environment_cleanup', isGreen: true),
  other('other');

  const JobCategory(this.slug, {this.isGreen = false});

  final String slug;
  final bool isGreen;

  static JobCategory? fromSlug(String? slug) {
    for (final category in values) {
      if (category.slug == slug) return category;
    }
    return null;
  }
}
