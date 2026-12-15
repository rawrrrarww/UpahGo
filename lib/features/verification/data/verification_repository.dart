import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../logic/ktp_parser.dart';
import '../logic/verification_status.dart';

enum VerificationFailure { nikAlreadyRegistered, invalidData, network, unknown }

class VerificationFailureException implements Exception {
  const VerificationFailureException(this.failure);
  final VerificationFailure failure;

  @override
  String toString() => 'VerificationFailureException($failure)';
}

class VerificationSubmission {
  const VerificationSubmission({
    required this.ktpImagePath,
    required this.selfieImagePath,
    required this.nik,
    required this.fullName,
    required this.birthDate,
    required this.editedByUser,
  });

  /// Local files on the phone.
  final String ktpImagePath;
  final String selfieImagePath;
  final String nik;
  final String fullName;
  final DateTime birthDate;

  /// True when the user changed what OCR read; the server sends these to
  /// manual review (Langkah 0, no. 13).
  final bool editedByUser;
}

/// KTP + selfie verification (PRD 7.1, BR-01).
abstract class VerificationRepository {
  Future<VerificationStatus> fetchMyStatus();
  Future<KtpFields> readKtp(String imagePath);
  Future<VerificationStatus> submit(VerificationSubmission submission);
}

class SupabaseVerificationRepository implements VerificationRepository {
  SupabaseVerificationRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<VerificationStatus> fetchMyStatus() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return VerificationStatus.unverified;
    final row = await _client
        .from('profiles')
        .select('verification_status')
        .eq('id', userId)
        .single();
    return VerificationStatus.fromDb(row['verification_status'] as String?);
  }

  @override
  Future<KtpFields> readKtp(String imagePath) async {
    // On-device OCR (Google ML Kit): the KTP image never leaves the phone
    // for this step.
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );
      return parseKtpText(result.text);
    } finally {
      await recognizer.close();
    }
  }

  @override
  Future<VerificationStatus> submit(VerificationSubmission submission) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const VerificationFailureException(VerificationFailure.unknown);
    }
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final ktpPath = '$userId/ktp-$stamp.jpg';
    final selfiePath = '$userId/selfie-$stamp.jpg';

    try {
      await _upload(ktpPath, submission.ktpImagePath);
      await _upload(selfiePath, submission.selfieImagePath);

      final response = await _client.functions.invoke(
        'verify-identity',
        body: {
          'nik': submission.nik,
          'full_name': submission.fullName,
          'birth_date': _isoDate(submission.birthDate),
          'ktp_image_path': ktpPath,
          'selfie_image_path': selfiePath,
          'edited_by_user': submission.editedByUser,
        },
      );
      final data = response.data as Map<String, dynamic>;
      return VerificationStatus.fromDb(data['status'] as String?);
    } on FunctionException catch (e) {
      throw VerificationFailureException(switch (e.status) {
        409 => VerificationFailure.nikAlreadyRegistered,
        422 => VerificationFailure.invalidData,
        _ => VerificationFailure.unknown,
      });
    } on StorageException {
      throw const VerificationFailureException(VerificationFailure.network);
    } on SocketException {
      throw const VerificationFailureException(VerificationFailure.network);
    }
  }

  Future<void> _upload(String storagePath, String localPath) async {
    final bytes = await File(localPath).readAsBytes();
    await _client.storage
        .from('ktp')
        .uploadBinary(
          storagePath,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
  }

  static String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

/// Opens the system camera. Kept behind an interface so screens can be
/// tested without a camera.
abstract class PhotoTaker {
  /// Rear camera, for the KTP card. Null when the user backs out.
  Future<String?> takeKtpPhoto();

  /// Front camera, for the selfie. Null when the user backs out.
  Future<String?> takeSelfie();
}

class ImagePickerPhotoTaker implements PhotoTaker {
  final _picker = ImagePicker();

  // JPEG re-encode keeps uploads well under the 5 MB bucket limit.
  static const _maxSide = 1600.0;
  static const _quality = 80;

  @override
  Future<String?> takeKtpPhoto() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.rear,
      maxWidth: _maxSide,
      maxHeight: _maxSide,
      imageQuality: _quality,
    );
    return file?.path;
  }

  @override
  Future<String?> takeSelfie() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: _maxSide,
      maxHeight: _maxSide,
      imageQuality: _quality,
    );
    return file?.path;
  }
}
