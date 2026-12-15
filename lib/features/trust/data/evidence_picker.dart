import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Gallery photos as report evidence (PRD 7.7).
abstract class EvidencePicker {
  /// Local file paths; empty when the user backs out.
  Future<List<String>> pick(int limit);
}

class ImagePickerEvidencePicker implements EvidencePicker {
  final _picker = ImagePicker();

  @override
  Future<List<String>> pick(int limit) async {
    if (limit < 1) return const [];
    // JPEG re-encode keeps uploads under the 5 MB bucket limit.
    final files = limit == 1
        ? [
            ?await _picker.pickImage(
              source: ImageSource.gallery,
              maxWidth: 1600,
              maxHeight: 1600,
              imageQuality: 80,
            ),
          ]
        : await _picker.pickMultiImage(
            limit: limit,
            maxWidth: 1600,
            maxHeight: 1600,
            imageQuality: 80,
          );
    return [for (final f in files.take(limit)) f.path];
  }
}

final evidencePickerProvider = Provider<EvidencePicker>(
  (ref) => ImagePickerEvidencePicker(),
);
