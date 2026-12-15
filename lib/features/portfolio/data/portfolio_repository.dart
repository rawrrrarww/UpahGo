import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/ai_consent.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/logic/auth_providers.dart';
import '../../../core/utils/uuid.dart';
import '../../applications/data/applications_repository.dart';

/// One portfolio project = one row of `experiences` (PRD F-AI-02). Work
/// finished on UpahGo is added by the database with [verified] set.
class Project {
  const Project({
    this.id,
    required this.title,
    this.description = '',
    this.months,
    this.startedOn,
    this.endedOn,
    this.photoPaths = const [],
    this.verified = false,
  });

  factory Project.fromRow(Map<String, dynamic> row) => Project(
    id: row['id'] as String,
    title: row['title'] as String,
    description: row['description'] as String? ?? '',
    months: (row['duration_months'] as num?)?.toInt(),
    startedOn: DateTime.tryParse(row['started_on'] as String? ?? ''),
    endedOn: DateTime.tryParse(row['ended_on'] as String? ?? ''),
    photoPaths: ((row['photo_paths'] as List?) ?? const []).cast<String>(),
    verified: row['verified_by_upahgo'] as bool? ?? false,
  );

  final String? id;
  final String title;
  final String description;
  final int? months;

  /// First day of the month the work started and ended; null when unknown.
  /// A start without an end means the work is still going on.
  final DateTime? startedOn;
  final DateTime? endedOn;
  final List<String> photoPaths;
  final bool verified;

  /// PRD F-AI-02: at most 10 photos per project.
  static const maxPhotos = 10;
}

/// What the AI read from a story (portfolio-extract).
class ProjectDraft {
  const ProjectDraft({
    this.title = '',
    this.description = '',
    this.role = '',
    this.months,
    this.startedOn,
    this.endedOn,
  });

  final String title;
  final String description;
  final String role;
  final int? months;
  final DateTime? startedOn;
  final DateTime? endedOn;
}

/// "2023-01" -> 1 Jan 2023; null for anything else.
DateTime? parseMonth(String? value) {
  final match = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(value ?? '');
  if (match == null) return null;
  final month = int.parse(match[2]!);
  if (month < 1 || month > 12) return null;
  return DateTime(int.parse(match[1]!), month);
}

/// Whole months from [start] to [end], both counted: Jan to Feb is 2.
int monthsBetween(DateTime start, DateTime end) =>
    (end.year - start.year) * 12 + end.month - start.month + 1;

String _dateOnly(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

enum PortfolioAiFailure { consentRequired, dailyLimit, unavailable }

class PortfolioAiException implements Exception {
  const PortfolioAiException(this.failure);
  final PortfolioAiFailure failure;

  @override
  String toString() => 'PortfolioAiException($failure)';
}

abstract class PortfolioRepository {
  Future<List<Project>> projects();

  /// Uploads [newPhotos] (local files) and saves the project.
  Future<void> save(Project project, List<String> newPhotos);
  Future<void> delete(Project project);
  Future<ProjectDraft> extract(String story);

  /// The same, from a Gemini Live voice transcript.
  Future<ProjectDraft> extractTranscript(String transcript);
  Future<bool> hasAiConsent();
  Future<void> giveAiConsent();
  Future<Uint8List?> photo(String path);
}

class SupabasePortfolioRepository implements PortfolioRepository {
  SupabasePortfolioRepository(this._client);

  final SupabaseClient _client;

  String get _userId => _client.auth.currentUser!.id;

  @override
  Future<List<Project>> projects() async {
    final rows = await _client
        .from('experiences')
        .select(
          'id, title, description, duration_months, started_on, ended_on, '
          'photo_paths, verified_by_upahgo',
        )
        .eq('user_id', _userId)
        .order('created_at', ascending: false);
    return rows.map(Project.fromRow).toList();
  }

  @override
  Future<void> save(Project project, List<String> newPhotos) async {
    try {
      final paths = [...project.photoPaths];
      for (final local in newPhotos.take(Project.maxPhotos - paths.length)) {
        final path = '$_userId/${uuidV4()}.jpg';
        await _client.storage
            .from('portfolio')
            .uploadBinary(
              path,
              await File(local).readAsBytes(),
              fileOptions: const FileOptions(contentType: 'image/jpeg'),
            );
        paths.add(path);
      }
      final row = {
        'title': project.title.trim(),
        'description': project.description.trim().isEmpty
            ? null
            : project.description.trim(),
        'duration_months': project.months,
        'started_on': project.startedOn == null
            ? null
            : _dateOnly(project.startedOn!),
        'ended_on': project.endedOn == null
            ? null
            : _dateOnly(project.endedOn!),
        'photo_paths': paths,
      };
      if (project.id == null) {
        await _client.from('experiences').insert({...row, 'user_id': _userId});
      } else {
        await _client.from('experiences').update(row).eq('id', project.id!);
      }
    } on PostgrestException catch (e) {
      throw ActionException(e.message);
    } on StorageException catch (e) {
      throw ActionException(e.message);
    }
  }

  @override
  Future<void> delete(Project project) async {
    try {
      if (project.photoPaths.isNotEmpty) {
        await _client.storage.from('portfolio').remove(project.photoPaths);
      }
      await _client.from('experiences').delete().eq('id', project.id!);
    } on PostgrestException catch (e) {
      throw ActionException(e.message);
    }
  }

  @override
  Future<ProjectDraft> extract(String story) => _extract({'answer': story});

  @override
  Future<ProjectDraft> extractTranscript(String transcript) =>
      _extract({'transcript': transcript});

  Future<ProjectDraft> _extract(Map<String, dynamic> body) async {
    try {
      final res = await _client.functions
          .invoke('portfolio-extract', body: body)
          .timeout(const Duration(seconds: 40));
      final data = res.data as Map<String, dynamic>;
      return ProjectDraft(
        title: data['title'] as String? ?? '',
        description: data['description'] as String? ?? '',
        role: data['role'] as String? ?? '',
        months: (data['duration_months'] as num?)?.toInt(),
        startedOn: parseMonth(data['start_month'] as String?),
        endedOn: parseMonth(data['end_month'] as String?),
      );
    } on FunctionException catch (e) {
      throw PortfolioAiException(switch (e.status) {
        403 => PortfolioAiFailure.consentRequired,
        429 => PortfolioAiFailure.dailyLimit,
        _ => PortfolioAiFailure.unavailable,
      });
    } on Object {
      throw const PortfolioAiException(PortfolioAiFailure.unavailable);
    }
  }

  @override
  Future<bool> hasAiConsent() => hasProfileAiConsent(_client);

  @override
  Future<void> giveAiConsent() => giveProfileAiConsent(_client);

  @override
  Future<Uint8List?> photo(String path) async {
    try {
      return await _client.storage.from('portfolio').download(path);
    } on StorageException {
      return null;
    }
  }
}

final portfolioRepositoryProvider = Provider<PortfolioRepository>((ref) {
  ref.watch(sessionUserIdProvider);
  return SupabasePortfolioRepository(ref.watch(supabaseClientProvider));
});

final projectsProvider = FutureProvider.autoDispose<List<Project>>(
  (ref) => ref.watch(portfolioRepositoryProvider).projects(),
);

final portfolioPhotoProvider = FutureProvider.autoDispose
    .family<Uint8List?, String>(
      (ref, path) => ref.watch(portfolioRepositoryProvider).photo(path),
    );
