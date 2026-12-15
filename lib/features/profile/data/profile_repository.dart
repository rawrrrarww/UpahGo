import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/offline/offline_store.dart';
import '../../../core/utils/uuid.dart';
import '../logic/profile_stats.dart';

/// Profile tab data: track record and the green-jobs interest (PRD 7.6, 7.9).
abstract class ProfileRepository {
  Future<ProfileStats> myStats();
  Future<void> setGreenInterest(bool value);
  Future<void> setPreferredJobTypes(Set<String> types);

  /// A gallery photo for my profile, resized; null when I back out.
  Future<Uint8List?> pickAvatar();

  /// Stores the photo in my folder and makes it my profile photo.
  Future<void> setAvatar(Uint8List bytes);

  /// My profile photo, for the portfolio PDF; null when I have none.
  Future<Uint8List?> myAvatar();

  /// Explicit consent to process KTP, selfie, and profile data (UU PDP).
  Future<void> recordDataConsent();
  Future<MyData> myData();

  /// Null when the account can be deleted now.
  Future<DeletionBlocker?> deletionBlocker();

  /// Anonymises the account through the delete-account Edge Function.
  Future<void> deleteAccount();
}

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client, [this._cache, ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final SupabaseClient _client;
  final ImagePicker _picker;

  static const _avatars = 'avatars';

  /// Last profile for offline reading (PRD Bab 10).
  final OfflineStore? _cache;

  Future<Map<String, dynamic>> _cached(
    String key,
    Future<Map<String, dynamic>> Function() load,
  ) async {
    try {
      final value = await load();
      await _cache?.write(key, value);
      return value;
    } catch (e) {
      final cached = isOfflineError(e) ? await _cache?.read(key) : null;
      if (cached is! Map) rethrow;
      return cached.cast<String, dynamic>();
    }
  }

  String get _userId => _client.auth.currentUser!.id;

  @override
  Future<ProfileStats> myStats() async {
    final row = await _cached(
      'profile_stats',
      () => _client
          .from('profiles')
          .select(
            'rating_avg, rating_count, jobs_completed, green_jobs_completed, '
            'green_interest, preferred_job_types, is_admin, avatar_path, '
            'full_name, district_name',
          )
          .eq('id', _userId)
          .single(),
    );
    final path = row['avatar_path'] as String?;
    return ProfileStats.fromRow(
      row,
      avatarUrl: path == null
          ? null
          : _client.storage.from(_avatars).getPublicUrl(path),
    );
  }

  @override
  Future<Uint8List?> pickAvatar() async {
    // Small and square-ish is enough for a round photo; stays under 2 MB.
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    return file?.readAsBytes();
  }

  @override
  Future<void> setAvatar(Uint8List bytes) async {
    final path = '$_userId/${uuidV4()}.jpg';
    await _client.storage
        .from(_avatars)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    await _client.rpc<void>('set_avatar', params: {'p_path': path});
  }

  @override
  Future<Uint8List?> myAvatar() async {
    try {
      final row = await _client
          .from('profiles')
          .select('avatar_path')
          .eq('id', _userId)
          .single();
      final path = row['avatar_path'] as String?;
      return path == null
          ? null
          : await _client.storage.from(_avatars).download(path);
    } on Object {
      // The PDF is still useful without the photo.
      return null;
    }
  }

  @override
  Future<void> setGreenInterest(bool value) async {
    await _client
        .from('profiles')
        .update({'green_interest': value})
        .eq('id', _userId);
  }

  @override
  Future<void> setPreferredJobTypes(Set<String> types) async {
    await _client
        .from('profiles')
        .update({'preferred_job_types': types.toList()})
        .eq('id', _userId);
  }

  @override
  Future<void> recordDataConsent() async {
    await _client
        .from('profiles')
        .update({'data_consent_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', _userId);
  }

  @override
  Future<MyData> myData() async {
    final profile = await _client
        .from('profiles')
        .select('full_name, district_name, about, education_level')
        .eq('id', _userId)
        .single();
    final skills = await _client
        .from('skills')
        .select('name')
        .eq('user_id', _userId);
    final experiences = await _client
        .from('experiences')
        .select('title')
        .eq('user_id', _userId);
    final certifications = await _client
        .from('certifications')
        .select('name')
        .eq('user_id', _userId);
    return MyData(
      name: profile['full_name'] as String? ?? '',
      district: profile['district_name'] as String?,
      about: profile['about'] as String?,
      educationLevel: profile['education_level'] as String?,
      skills: [for (final s in skills) s['name'] as String],
      experiences: [for (final e in experiences) e['title'] as String],
      certifications: [for (final c in certifications) c['name'] as String],
    );
  }

  @override
  Future<DeletionBlocker?> deletionBlocker() async {
    final code = await _client.rpc<String?>('account_deletion_blocker');
    return switch (code) {
      'balance_not_empty' => DeletionBlocker.balanceNotEmpty,
      'work_in_progress' => DeletionBlocker.workInProgress,
      _ => null,
    };
  }

  @override
  Future<void> deleteAccount() async {
    await _client.functions
        .invoke('delete-account')
        .timeout(const Duration(seconds: 30));
    await _client.auth.signOut();
  }
}
