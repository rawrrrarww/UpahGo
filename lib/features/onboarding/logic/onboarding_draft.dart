/// The profile being collected (F-AI-01). Nothing reaches the profile tables
/// until the user confirms the summary.
library;

import '../../../core/device/device_inputs.dart';

export '../../../core/device/device_inputs.dart' show GeoPoint;

/// Conversation turns, in order (docs/plans/…milestone-4….md section 2).
enum OnboardingStep {
  name,
  district,
  consent,
  experience,
  skills,
  about,
  education,
  certification,
  summary,
}

/// Education choices stored in `profiles.education_level`.
const educationLevels = ['sd', 'smp', 'sma_smk', 'd3', 's1', 'other'];

const maxSkills = 30;

class DraftSkill {
  const DraftSkill(this.name, {this.fromChatbot = false});
  final String name;
  final bool fromChatbot;

  Map<String, dynamic> toJson() => {
    'name': name,
    'source': fromChatbot ? 'chatbot' : 'manual',
  };

  static DraftSkill fromJson(Map<String, dynamic> json) => DraftSkill(
    json['name'] as String? ?? '',
    fromChatbot: json['source'] == 'chatbot',
  );
}

class DraftExperience {
  const DraftExperience({
    required this.title,
    this.description = '',
    this.durationMonths,
  });
  final String title;
  final String description;
  final int? durationMonths;

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'duration_months': durationMonths,
  };

  static DraftExperience fromJson(Map<String, dynamic> json) => DraftExperience(
    title: json['title'] as String? ?? '',
    description: json['description'] as String? ?? '',
    durationMonths: (json['duration_months'] as num?)?.toInt(),
  );
}

class OnboardingDraft {
  const OnboardingDraft({
    this.fullName = '',
    this.districtName = '',
    this.location,
    this.about = '',
    this.educationLevel,
    this.skills = const [],
    this.experiences = const [],
    this.certifications = const [],
  });

  final String fullName;
  final String districtName;
  final GeoPoint? location;
  final String about;
  final String? educationLevel;
  final List<DraftSkill> skills;
  final List<DraftExperience> experiences;
  final List<String> certifications;

  /// PRD F-AI-01 acceptance: name, domicile, and at least one skill.
  bool get isComplete =>
      fullName.trim().isNotEmpty &&
      districtName.trim().isNotEmpty &&
      skills.isNotEmpty;

  OnboardingDraft copyWith({
    String? fullName,
    String? districtName,
    GeoPoint? location,
    String? about,
    String? educationLevel,
    List<DraftSkill>? skills,
    List<DraftExperience>? experiences,
    List<String>? certifications,
  }) => OnboardingDraft(
    fullName: fullName ?? this.fullName,
    districtName: districtName ?? this.districtName,
    location: location ?? this.location,
    about: about ?? this.about,
    educationLevel: educationLevel ?? this.educationLevel,
    skills: skills ?? this.skills,
    experiences: experiences ?? this.experiences,
    certifications: certifications ?? this.certifications,
  );

  /// Adds skills without duplicates (case-insensitive).
  OnboardingDraft addSkills(Iterable<DraftSkill> added) {
    final result = [...skills];
    final seen = result.map((s) => s.name.toLowerCase()).toSet();
    for (final skill in added) {
      final name = skill.name.trim();
      if (name.isEmpty || result.length >= maxSkills) continue;
      if (seen.add(name.toLowerCase())) {
        result.add(DraftSkill(name, fromChatbot: skill.fromChatbot));
      }
    }
    return copyWith(skills: result);
  }

  Map<String, dynamic> toJson() => {
    'full_name': fullName,
    'district_name': districtName,
    'latitude': location?.latitude,
    'longitude': location?.longitude,
    'about': about,
    'education_level': educationLevel,
    'skills': [for (final s in skills) s.toJson()],
    'experiences': [for (final e in experiences) e.toJson()],
    'certifications': certifications,
  };

  static OnboardingDraft fromJson(Map<String, dynamic> json) {
    final latitude = (json['latitude'] as num?)?.toDouble();
    final longitude = (json['longitude'] as num?)?.toDouble();
    List<Map<String, dynamic>> objects(String key) =>
        ((json[key] as List?) ?? const []).cast<Map<String, dynamic>>();
    return OnboardingDraft(
      fullName: json['full_name'] as String? ?? '',
      districtName: json['district_name'] as String? ?? '',
      location: latitude == null || longitude == null
          ? null
          : GeoPoint(latitude, longitude),
      about: json['about'] as String? ?? '',
      educationLevel: json['education_level'] as String?,
      skills: objects('skills').map(DraftSkill.fromJson).toList(),
      experiences: objects('experiences')
          .map(DraftExperience.fromJson)
          .toList(),
      certifications: ((json['certifications'] as List?) ?? const [])
          .cast<String>(),
    );
  }
}
