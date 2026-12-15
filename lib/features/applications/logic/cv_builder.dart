/// Builds the one-page CV for a job from the user's own data (F-AI-03).
///
/// Nothing is generated or invented: every line comes from the profile, only
/// ordered by relevance to the job, so each point is traceable.
library;

class CvExperience {
  const CvExperience(
    this.title, [
    this.months,
    this.description = '',
    this.photoPaths = const [],
    this.verified = false,
  ]);
  final String title;
  final int? months;
  final String description;
  final List<String> photoPaths;
  final bool verified;

  Map<String, dynamic> toJson() => {
    'title': title,
    'duration_months': months,
    if (description.isNotEmpty) 'description': description,
    if (photoPaths.isNotEmpty) 'photo_paths': photoPaths,
    if (verified) 'verified_by_upahgo': true,
  };

  static CvExperience fromJson(Map<String, dynamic> json) => CvExperience(
    json['title'] as String? ?? '',
    (json['duration_months'] as num?)?.toInt(),
    json['description'] as String? ?? '',
    ((json['photo_paths'] as List?) ?? const []).cast<String>(),
    json['verified_by_upahgo'] as bool? ?? false,
  );
}

class CvSource {
  const CvSource({
    this.name = '',
    this.district = '',
    this.about = '',
    this.educationLevel,
    this.skills = const [],
    this.experiences = const [],
    this.certifications = const [],
  });
  final String name;
  final String district;
  final String about;
  final String? educationLevel;
  final List<String> skills;
  final List<CvExperience> experiences;
  final List<String> certifications;
}

class Cv {
  const Cv({
    required this.name,
    required this.district,
    required this.summary,
    this.educationLevel,
    this.skills = const [],
    this.experiences = const [],
    this.certifications = const [],
  });
  final String name;
  final String district;
  final String summary;
  final String? educationLevel;
  final List<String> skills;
  final List<CvExperience> experiences;
  final List<String> certifications;

  Cv copyWith({
    String? summary,
    List<String>? skills,
    List<CvExperience>? experiences,
  }) => Cv(
    name: name,
    district: district,
    summary: summary ?? this.summary,
    educationLevel: educationLevel,
    skills: skills ?? this.skills,
    experiences: experiences ?? this.experiences,
    certifications: certifications,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'district': district,
    'summary': summary,
    'education_level': educationLevel,
    'skills': skills,
    'experiences': [for (final e in experiences) e.toJson()],
    'certifications': certifications,
  };

  static Cv fromJson(Map<String, dynamic> json) => Cv(
    name: json['name'] as String? ?? '',
    district: json['district'] as String? ?? '',
    summary: json['summary'] as String? ?? '',
    educationLevel: json['education_level'] as String?,
    skills: ((json['skills'] as List?) ?? const []).cast<String>(),
    experiences: ((json['experiences'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(CvExperience.fromJson)
        .toList(),
    certifications: ((json['certifications'] as List?) ?? const [])
        .cast<String>(),
  );
}

List<String> _words(String text) => text
    .toLowerCase()
    .split(RegExp(r'[^a-z]+'))
    .where((w) => w.length >= 3)
    .toList();

/// Same rule as `private.shares_word`, so the CV and the ranking agree.
bool sharesWord(String needle, String haystack) {
  final hay = haystack.toLowerCase();
  final roots = _words(haystack).where((w) => w.length >= 4);
  final shortRoots = _words(haystack).where((w) => w.length == 3);
  return _words(needle).any(
    (w) =>
        hay.contains(w) || roots.any(w.contains) || shortRoots.any(w.endsWith),
  );
}

/// Relevant entries first, original order kept otherwise.
List<T> _relevantFirst<T>(List<T> items, bool Function(T) relevant) => [
  ...items.where(relevant),
  ...items.where((i) => !relevant(i)),
];

/// [summary] is the user's own "about" text, or one built by the caller from
/// the same data.
Cv buildCv(
  CvSource source, {
  required String jobText,
  required String summary,
}) {
  return Cv(
    name: source.name,
    district: source.district,
    summary: source.about.trim().isEmpty ? summary : source.about.trim(),
    educationLevel: source.educationLevel,
    skills: _relevantFirst(
      source.skills,
      (s) => sharesWord(s, jobText),
    ).take(10).toList(),
    experiences: _relevantFirst(
      source.experiences,
      (e) => sharesWord(e.title, jobText),
    ).take(5).toList(),
    certifications: source.certifications.take(5).toList(),
  );
}
