import 'dart:typed_data';

import '../../../core/device/device_inputs.dart';
import 'job_categories.dart';

/// Required fields, in the order the app asks for them (F-AI-07).
enum JobField {
  title,
  category,
  workMode,
  location,
  workers,
  responsibilities,
  jobType,
  dates,
  hours,
  wage,
}

enum JobType { daily, contract }

/// Where the work happens. Online work has no workplace on the map.
enum WorkMode { onsite, online, hybrid }

class JobDraft {
  const JobDraft({
    this.title = '',
    this.category,
    this.description = '',
    this.district = '',
    this.address = '',
    this.point,
    this.workers,
    this.responsibilities = const [],
    this.qualifications = const [],
    this.jobType,
    this.startDate,
    this.endDate,
    this.startMinutes,
    this.endMinutes,
    this.wage,
    this.workMode,
    this.photoPaths = const [],
    this.newPhotos = const [],
  });

  final String title;
  final JobCategory? category;
  final String description;
  final String district;
  final String address;
  final GeoPoint? point;
  final int? workers;
  final List<String> responsibilities;
  final List<String> qualifications;
  final JobType? jobType;
  final DateTime? startDate;
  final DateTime? endDate;

  /// Minutes after midnight, local time.
  final int? startMinutes;
  final int? endMinutes;

  /// Whole Rupiah per worker (BR-02).
  final int? wage;

  final WorkMode? workMode;

  /// Optional listing photos already in storage (`<user_id>/<uuid>.jpg`).
  final List<String> photoPaths;

  /// Newly picked photos, uploaded when the job is saved.
  final List<Uint8List> newPhotos;

  /// At most this many photos per job (stored plus new).
  static const maxPhotos = 5;

  int get photoCount => photoPaths.length + newPhotos.length;

  DateTime? get startAt => _at(startDate, startMinutes);
  DateTime? get endAt => _at(endDate, endMinutes);

  static DateTime? _at(DateTime? date, int? minutes) =>
      date == null || minutes == null
      ? null
      : DateTime(date.year, date.month, date.day, minutes ~/ 60, minutes % 60);

  /// Total = wage per worker x workers (BR-02).
  int? get total => wage == null || workers == null ? null : wage! * workers!;

  bool isMissing(JobField field, DateTime now) => switch (field) {
    JobField.title => title.trim().length < 3,
    JobField.category => category == null,
    JobField.workMode => workMode == null,
    // Online work needs only the district; there is no place to go.
    JobField.location =>
      district.trim().isEmpty ||
          (workMode != WorkMode.online &&
              (address.trim().isEmpty || point == null)),
    JobField.workers => workers == null || workers! < 1 || workers! > 100,
    JobField.responsibilities => responsibilities.isEmpty,
    JobField.jobType => jobType == null,
    JobField.dates =>
      startDate == null || endDate == null || endDate!.isBefore(startDate!),
    JobField.hours =>
      startAt == null ||
          endAt == null ||
          !endAt!.isAfter(startAt!) ||
          !startAt!.isAfter(now),
    JobField.wage => wage == null || wage! <= 0,
  };

  List<JobField> missing(DateTime now) => [
    for (final field in JobField.values)
      if (isMissing(field, now)) field,
  ];

  JobDraft copyWith({
    String? title,
    JobCategory? category,
    String? description,
    String? district,
    String? address,
    GeoPoint? point,
    int? workers,
    List<String>? responsibilities,
    List<String>? qualifications,
    JobType? jobType,
    DateTime? startDate,
    DateTime? endDate,
    int? startMinutes,
    int? endMinutes,
    int? wage,
    WorkMode? workMode,
    List<String>? photoPaths,
    List<Uint8List>? newPhotos,
    bool clearWorkers = false,
    bool clearWage = false,
  }) => JobDraft(
    title: title ?? this.title,
    category: category ?? this.category,
    description: description ?? this.description,
    district: district ?? this.district,
    address: address ?? this.address,
    point: point ?? this.point,
    workers: clearWorkers ? null : workers ?? this.workers,
    responsibilities: responsibilities ?? this.responsibilities,
    qualifications: qualifications ?? this.qualifications,
    jobType: jobType ?? this.jobType,
    startDate: startDate ?? this.startDate,
    endDate: endDate ?? this.endDate,
    startMinutes: startMinutes ?? this.startMinutes,
    endMinutes: endMinutes ?? this.endMinutes,
    wage: clearWage ? null : wage ?? this.wage,
    workMode: workMode ?? this.workMode,
    photoPaths: photoPaths ?? this.photoPaths,
    newPhotos: newPhotos ?? this.newPhotos,
  );

  /// Builds a draft from the job-extract reply. A suggested green category is
  /// not applied: the employer decides (PRD 7.9, BR-15).
  static JobDraft fromExtraction(Map<String, dynamic> json) {
    final category = JobCategory.fromSlug(json['category'] as String?);
    final start = DateTime.tryParse(json['start_date'] as String? ?? '');
    return JobDraft(
      title: json['title'] as String? ?? '',
      category: category?.isGreen == true ? null : category,
      description: json['description'] as String? ?? '',
      district: json['district'] as String? ?? '',
      address: json['address'] as String? ?? '',
      workers: (json['workers_needed'] as num?)?.toInt(),
      responsibilities: ((json['responsibilities'] as List?) ?? const [])
          .cast<String>(),
      qualifications: ((json['qualifications'] as List?) ?? const [])
          .cast<String>(),
      jobType: JobType.values.asNameMap()[json['job_type']],
      startDate: start,
      // A one-day job states only its date.
      endDate: DateTime.tryParse(json['end_date'] as String? ?? '') ?? start,
      startMinutes: _minutes(json['start_time'] as String?),
      endMinutes: _minutes(json['end_time'] as String?),
      wage: (json['wage_per_worker'] as num?)?.toInt(),
      workMode: WorkMode.values.asNameMap()[json['work_mode']],
    );
  }

  static int? _minutes(String? value) {
    final parts = value?.split(':');
    if (parts == null || parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    return hour == null || minute == null ? null : hour * 60 + minute;
  }
}
