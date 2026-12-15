import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/uuid.dart';

/// Optional listing photo for a job, in the public `job-photos` bucket.
abstract class JobPhotoStorage {
  /// A gallery photo, resized; null when the user backs out.
  Future<Uint8List?> pick();

  /// Stores the photo under my folder and returns its path.
  Future<String> upload(Uint8List bytes);

  /// Public URL for a stored path.
  String publicUrl(String path);
}

class SupabaseJobPhotoStorage implements JobPhotoStorage {
  SupabaseJobPhotoStorage(this._client, [ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final SupabaseClient _client;
  final ImagePicker _picker;

  static const bucket = 'job-photos';

  // Keeps uploads well under the 3 MB bucket limit.
  static const _maxWidth = 1280.0;
  static const _quality = 75;

  @override
  Future<Uint8List?> pick() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: _maxWidth,
      imageQuality: _quality,
    );
    return file?.readAsBytes();
  }

  @override
  Future<String> upload(Uint8List bytes) async {
    final path = '${_client.auth.currentUser!.id}/${uuidV4()}.jpg';
    await _client.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    return path;
  }

  @override
  String publicUrl(String path) =>
      _client.storage.from(bucket).getPublicUrl(path);
}
