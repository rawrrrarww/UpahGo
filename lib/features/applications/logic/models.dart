import '../../jobs/logic/job_categories.dart';

import 'cv_builder.dart';

class MyApplication {
  const MyApplication({
    required this.id,
    required this.jobId,
    required this.jobTitle,
    required this.status,
    required this.workStatus,
    required this.agreedWage,
    this.jobWage,
    this.needsWageReconfirm = false,
    this.photoPath,
    this.category,
    this.jobStatus = 'open',
    this.startAt,
    this.createdAt,
  });
  final String id;
  final String jobId;
  final String jobTitle;

  /// jobs.status, so the card follows what the employer did (paid,
  /// finished, cancelled), not only my application.
  final String jobStatus;
  final DateTime? startAt;
  final DateTime? createdAt;

  /// The job's first photo and category, for the list thumbnail.
  final String? photoPath;
  final JobCategory? category;

  /// submitted, accepted, rejected, withdrawn (docs/glossary.md).
  final String status;
  final String workStatus;
  final int agreedWage;
  final int? jobWage;
  final bool needsWageReconfirm;

  /// Where this application stands for the worker, all sides combined.
  WorkStage get stage {
    if (status == 'rejected') return WorkStage.rejected;
    if (status == 'withdrawn') return WorkStage.withdrawn;
    if (jobStatus == 'cancelled' || jobStatus == 'expired') {
      return WorkStage.cancelled;
    }
    if (status == 'submitted') return WorkStage.waiting;
    return switch (workStatus) {
      'released' => WorkStage.paidOut,
      'refunded' => WorkStage.refunded,
      'no_show_claimed' => WorkStage.claimed,
      'working' || 'completed' => WorkStage.working,
      _ => WorkStage.accepted,
    };
  }
}

/// A worker's application, from sent to paid out (Kerjaku, PRD 7.3-7.6).
enum WorkStage {
  waiting,
  accepted,
  working,
  claimed,
  paidOut,
  refunded,
  rejected,
  withdrawn,
  cancelled,
}

/// Kerjaku filter groups for Lamaranku.
enum ApplicationFilter { all, inProcess, running, done, closed }

bool applicationMatches(MyApplication a, ApplicationFilter filter) =>
    switch (filter) {
      ApplicationFilter.all => true,
      ApplicationFilter.inProcess =>
        a.stage == WorkStage.waiting || a.stage == WorkStage.accepted,
      ApplicationFilter.running =>
        a.stage == WorkStage.working || a.stage == WorkStage.claimed,
      ApplicationFilter.done =>
        a.stage == WorkStage.paidOut || a.stage == WorkStage.refunded,
      ApplicationFilter.closed =>
        a.stage == WorkStage.rejected ||
            a.stage == WorkStage.withdrawn ||
            a.stage == WorkStage.cancelled,
    };

/// Kerjaku filter groups for Lowonganku.
enum PostedFilter { all, open, awaitingPayment, running, done, closed }

bool postedMatches(MyJob j, PostedFilter filter) => switch (filter) {
  PostedFilter.all => true,
  PostedFilter.open => j.status == 'open' || j.status == 'draft',
  PostedFilter.awaitingPayment => j.status == 'awaiting_payment',
  PostedFilter.running => j.status == 'in_progress',
  PostedFilter.done => j.status == 'completed',
  PostedFilter.closed => j.status == 'cancelled' || j.status == 'expired',
};

class MyJob {
  const MyJob({
    required this.id,
    required this.title,
    required this.status,
    required this.moderationStatus,
    required this.wagePerWorker,
    required this.workersNeeded,
    this.photoPath,
    this.category,
    this.newApplicants = 0,
  });
  final String id;
  final String title;

  /// First photo and category, for the list thumbnail.
  final String? photoPath;
  final JobCategory? category;
  final String status;
  final String moderationStatus;
  final int wagePerWorker;
  final int workersNeeded;

  /// Applications still waiting for my answer: the dot in Kerjaku.
  final int newApplicants;

  /// Someone applied and I can still choose: only while the job is open.
  bool get hasNewApplicants => status == 'open' && newApplicants > 0;
}

class Applicant {
  const Applicant({
    required this.applicationId,
    required this.workerId,
    required this.name,
    required this.status,
    required this.agreedWage,
    required this.cv,
    required this.score,
    this.needsWageReconfirm = false,
    this.matchedSkills = const [],
    this.experienceMonths = 0,
    this.distanceKm,
    this.rating,
    this.jobsCompleted = 0,
  });
  final String applicationId;
  final String workerId;
  final String name;
  final String status;
  final int agreedWage;
  final Cv cv;
  final int score;
  final bool needsWageReconfirm;
  final List<String> matchedSkills;
  final int experienceMonths;
  final double? distanceKm;
  final double? rating;
  final int jobsCompleted;
}

/// Manual orders offered next to the recommended one (F-AI-05).
enum ApplicantOrder { recommended, nearest, rating }

List<Applicant> sortApplicants(List<Applicant> list, ApplicantOrder order) {
  final copy = [...list];
  switch (order) {
    case ApplicantOrder.recommended:
      copy.sort((a, b) => b.score.compareTo(a.score));
    case ApplicantOrder.nearest:
      copy.sort(
        (a, b) => (a.distanceKm ?? double.infinity).compareTo(
          b.distanceKm ?? double.infinity,
        ),
      );
    case ApplicantOrder.rating:
      copy.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
  }
  return copy;
}

class ChatThread {
  const ChatThread({
    required this.id,
    required this.jobId,
    required this.jobTitle,
    required this.otherName,
    required this.isEmployer,
    this.otherId = '',
    this.otherAvatarUrl,
    this.otherLastActive,
    this.otherRating,
    this.lastMessageAt,
    this.createdAt,
    this.jobStatus = 'open',
    this.unread = false,
    this.lastKind,
    this.lastBody,
    this.lastWage,
    this.lastFromMe = false,
  });
  final String id;
  final String jobId;
  final String jobTitle;

  /// The newest message, for the preview line in the chat list.
  final String? lastKind;
  final String? lastBody;
  final int? lastWage;
  final bool lastFromMe;

  /// jobs.status; wage offers are only possible while it is 'open'.
  final String jobStatus;

  /// The other person wrote something I have not opened yet.
  final bool unread;
  final String otherName;
  final bool isEmployer;
  final String otherId;
  final String? otherAvatarUrl;
  final DateTime? otherLastActive;

  /// The other person's average rating; null before their first review.
  final double? otherRating;

  /// The newest message, or null for a chat nobody has written in yet.
  final DateTime? lastMessageAt;
  final DateTime? createdAt;

  /// Last time the two talked; the chat list sorts on this, newest first.
  DateTime? get lastInteraction => lastMessageAt ?? createdAt;

  /// Wage talk ends once the slots are filled and the wage is paid.
  bool get canNegotiate => jobStatus == 'open';
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.kind,
    this.body = '',
    this.offeredWage,
    this.offerStatus,
    this.voicePath,
    this.createdAt,
    this.readAt,
  });
  final String id;
  final String senderId;
  final DateTime? createdAt;

  /// When the other person opened the chat after this arrived; null = unread.
  final DateTime? readAt;
  final String kind;
  final String body;
  final int? offeredWage;
  final String? offerStatus;

  /// Audio in the private chat-voice bucket, for kind 'voice'.
  final String? voicePath;
}
