/// An accepted worker on my job (`job_crew`).
class CrewMember {
  const CrewMember({
    required this.applicationId,
    required this.workerId,
    required this.name,
    required this.workStatus,
    this.reviewed = false,
  });

  factory CrewMember.fromRow(Map<String, dynamic> row) => CrewMember(
    applicationId: row['application_id'] as String,
    workerId: row['worker_id'] as String,
    name: row['full_name'] as String? ?? '',
    workStatus: row['work_status'] as String,
    reviewed: row['reviewed'] as bool? ?? false,
  );

  final String applicationId;
  final String workerId;
  final String name;

  /// not_started, working, completed, no_show_claimed, released, refunded.
  final String workStatus;
  final bool reviewed;

  bool get canComplete => workStatus == 'working' || workStatus == 'completed';
  bool get canReview => workStatus == 'released' && !reviewed;
}

enum ReportTarget { job, user, message }

/// Mirrors the `reports.category` check (PRD 7.7).
enum ReportCategory {
  fraud('fraud'),
  moneyRequest('money_request'),
  harassment('harassment'),
  illegalWork('illegal_work'),
  childLabor('child_labor'),
  fakeIdentity('fake_identity'),
  wageMismatch('wage_mismatch'),
  wageNotReleased('wage_not_released'),
  greenMislabel('green_mislabel'),
  other('other');

  const ReportCategory(this.slug);
  final String slug;
}

class ReportDraft {
  const ReportDraft({
    required this.target,
    required this.targetId,
    required this.category,
    this.description = '',
    this.photoPaths = const [],
  });

  final ReportTarget target;
  final String targetId;
  final ReportCategory category;
  final String description;

  /// Local files, up to [maxPhotos].
  final List<String> photoPaths;

  static const maxPhotos = 5;
}

/// A no-show claim on one application (BR-11).
class NoShowClaim {
  const NoShowClaim({
    required this.id,
    required this.status,
    required this.deadline,
  });

  factory NoShowClaim.fromRow(Map<String, dynamic> row) => NoShowClaim(
    id: row['id'] as String,
    status: row['status'] as String,
    deadline: DateTime.parse(row['rebuttal_deadline'] as String).toLocal(),
  );

  final String id;

  /// open, rebutted, upheld, dismissed.
  final String status;
  final DateTime deadline;

  bool canRebut(DateTime now) => status == 'open' && now.isBefore(deadline);
}

/// A review (PRD 7.6): one I received, or one I wrote.
class ReviewItem {
  const ReviewItem({
    required this.rating,
    required this.reviewerName,
    required this.createdAt,
    this.comment,
    this.jobTitle = '',
    this.hiddenUntil,
  });

  /// [person] is the embedded profile to name: the reviewer for reviews I
  /// received, the reviewee for the ones I wrote.
  factory ReviewItem.fromRow(
    Map<String, dynamic> row, {
    String person = 'reviewer',
  }) {
    final visible = DateTime.tryParse(row['visible_at'] as String? ?? '');
    return ReviewItem(
      rating: (row['rating'] as num).toInt(),
      comment: row['comment'] as String?,
      reviewerName: (row[person] as Map?)?['full_name'] as String? ?? '',
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      jobTitle: (row['jobs'] as Map?)?['title'] as String? ?? '',
      hiddenUntil: visible != null && visible.isAfter(DateTime.now())
          ? visible.toLocal()
          : null,
    );
  }

  final int rating;
  final String? comment;

  /// The other person: who wrote it, or who it is about.
  final String reviewerName;
  final DateTime createdAt;
  final String jobTitle;

  /// Set while the other side has not reviewed back (shown to me only).
  final DateTime? hiddenUntil;
}
