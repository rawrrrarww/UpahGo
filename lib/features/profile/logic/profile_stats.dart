/// Read-only track record from `profiles` (counters are kept by the database).
class ProfileStats {
  const ProfileStats({
    this.ratingAvg,
    this.ratingCount = 0,
    this.jobsCompleted = 0,
    this.greenJobsCompleted = 0,
    this.greenInterest = false,
    this.preferredJobTypes = const {'daily', 'contract'},
    this.isAdmin = false,
    this.avatarUrl,
    this.fullName = '',
    this.district,
  });

  factory ProfileStats.fromRow(Map<String, dynamic> row, {String? avatarUrl}) =>
      ProfileStats(
        ratingAvg: (row['rating_avg'] as num?)?.toDouble(),
        ratingCount: row['rating_count'] as int? ?? 0,
        jobsCompleted: row['jobs_completed'] as int? ?? 0,
        greenJobsCompleted: row['green_jobs_completed'] as int? ?? 0,
        greenInterest: row['green_interest'] as bool? ?? false,
        preferredJobTypes: {
          ...((row['preferred_job_types'] as List?) ??
                  const ['daily', 'contract'])
              .cast<String>(),
        },
        isAdmin: row['is_admin'] as bool? ?? false,
        avatarUrl: avatarUrl,
        fullName: row['full_name'] as String? ?? '',
        district: row['district_name'] as String?,
      );

  /// Shown under my photo on the Profil tab.
  final String fullName;

  /// Where I live (kecamatan), under my name; null until set.
  final String? district;

  final double? ratingAvg;
  final int ratingCount;
  final int jobsCompleted;
  final int greenJobsCompleted;
  final bool greenInterest;

  /// 'daily' and/or 'contract' (F-AI-04 preference). Never empty.
  final Set<String> preferredJobTypes;

  /// UpahGo staff (PRD Bab 4); the server checks again on every admin call.
  final bool isAdmin;

  /// My profile photo, if any.
  final String? avatarUrl;

  /// "Kontributor Hijau" badge after at least one finished green job (PRD 7.9).
  bool get isGreenContributor => greenJobsCompleted > 0;

  ProfileStats copyWith({
    bool? greenInterest,
    Set<String>? preferredJobTypes,
  }) => ProfileStats(
    ratingAvg: ratingAvg,
    ratingCount: ratingCount,
    jobsCompleted: jobsCompleted,
    greenJobsCompleted: greenJobsCompleted,
    greenInterest: greenInterest ?? this.greenInterest,
    preferredJobTypes: preferredJobTypes ?? this.preferredJobTypes,
    isAdmin: isAdmin,
    avatarUrl: avatarUrl,
    fullName: fullName,
    district: district,
  );
}

/// What UpahGo stores about me, for "Data saya" (UU PDP).
class MyData {
  const MyData({
    required this.name,
    this.district,
    this.about,
    this.educationLevel,
    this.skills = const [],
    this.experiences = const [],
    this.certifications = const [],
  });

  final String name;
  final String? district;
  final String? about;
  final String? educationLevel;
  final List<String> skills;
  final List<String> experiences;
  final List<String> certifications;
}

/// Why an account cannot be deleted yet.
enum DeletionBlocker { balanceNotEmpty, workInProgress }
