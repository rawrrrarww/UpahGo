import 'job_categories.dart';
import 'job_draft.dart';

/// One row of `job_feed`.
class JobListing {
  const JobListing({
    required this.id,
    required this.posterId,
    required this.title,
    required this.districtName,
    required this.startAt,
    required this.endAt,
    required this.workingHours,
    required this.wagePerWorker,
    required this.workersNeeded,
    required this.slotsLeft,
    this.posterName = '',
    this.posterRating,
    this.category,
    this.isGreen = false,
    this.description = '',
    this.responsibilities = const [],
    this.qualifications = const [],
    this.jobType = 'daily',
    this.distanceKm,
    this.status = 'open',
    this.matchedSkill,
    this.matchedExperience = false,
    this.workMode = WorkMode.onsite,
    this.photoPaths = const [],
  });

  final String id;
  final String posterId;
  final String posterName;
  final double? posterRating;
  final String title;
  final JobCategory? category;
  final bool isGreen;
  final String description;
  final List<String> responsibilities;
  final List<String> qualifications;
  final String jobType;
  final String districtName;

  /// Rounded, or null when there is no home point.
  final double? distanceKm;
  final DateTime startAt;
  final DateTime endAt;
  final String workingHours;
  final int wagePerWorker;
  final int workersNeeded;
  final int slotsLeft;
  final String status;
  final String? matchedSkill;
  final bool matchedExperience;
  final WorkMode workMode;

  /// Paths in the public job-photos bucket; the card shows the first.
  final List<String> photoPaths;

  static JobListing fromRow(Map<String, dynamic> row) {
    List<String> list(String key) =>
        ((row[key] as List?) ?? const []).cast<String>();
    return JobListing(
      id: row['id'] as String,
      posterId: row['poster_id'] as String,
      posterName: row['poster_name'] as String? ?? '',
      posterRating: (row['poster_rating'] as num?)?.toDouble(),
      title: row['title'] as String,
      category: JobCategory.fromSlug(row['category_slug'] as String?),
      isGreen: row['is_green'] as bool? ?? false,
      description: row['description'] as String? ?? '',
      responsibilities: list('responsibilities'),
      qualifications: list('qualifications'),
      jobType: row['job_type'] as String? ?? 'daily',
      districtName: row['district_name'] as String? ?? '',
      distanceKm: (row['distance_km'] as num?)?.toDouble(),
      startAt: DateTime.parse(row['start_at'] as String).toLocal(),
      endAt: DateTime.parse(row['end_at'] as String).toLocal(),
      workingHours: row['working_hours'] as String? ?? '',
      wagePerWorker: (row['wage_per_worker'] as num).toInt(),
      workersNeeded: (row['workers_needed'] as num).toInt(),
      slotsLeft: (row['slots_left'] as num).toInt(),
      status: row['status'] as String? ?? 'open',
      matchedSkill: row['matched_skill'] as String?,
      matchedExperience: row['matched_experience'] as bool? ?? false,
      workMode:
          WorkMode.values.asNameMap()[row['work_mode']] ?? WorkMode.onsite,
      photoPaths: list('photo_paths'),
    );
  }
}

class JobFilter {
  const JobFilter({
    this.query = '',
    this.greenOnly = false,
    this.jobType,
    this.anyDistance = false,
    this.category,
  });

  final String query;

  /// One category from the Beranda shortcut row, or null for all.
  final JobCategory? category;
  final bool greenOnly;

  /// 'daily', 'contract', or null for both.
  final String? jobType;

  /// The Jarak filter is off: show jobs beyond the saved radius too.
  final bool anyDistance;

  JobFilter copyWith({
    String? query,
    bool? greenOnly,
    String? jobType,
    bool clearJobType = false,
    bool? anyDistance,
    JobCategory? category,
    bool clearCategory = false,
  }) => JobFilter(
    query: query ?? this.query,
    greenOnly: greenOnly ?? this.greenOnly,
    jobType: clearJobType ? null : jobType ?? this.jobType,
    anyDistance: anyDistance ?? this.anyDistance,
    category: clearCategory ? null : category ?? this.category,
  );

  @override
  bool operator ==(Object other) =>
      other is JobFilter &&
      other.query == query &&
      other.greenOnly == greenOnly &&
      other.jobType == jobType &&
      other.anyDistance == anyDistance &&
      other.category == category;

  @override
  int get hashCode =>
      Object.hash(query, greenOnly, jobType, anyDistance, category);
}
