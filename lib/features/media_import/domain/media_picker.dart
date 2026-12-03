import 'package:cleancut/features/projects/domain/model/media_ref.dart';

/// Lets the user choose media from the device.
abstract interface class MediaPicker {
  /// Opens the picker for videos and images.
  ///
  /// Returns the chosen media in selection order, or an empty list when
  /// the user cancels. Read access to each URI is persisted.
  Future<List<MediaRef>> pickVisualMedia({bool allowMultiple = true});

  /// Opens the picker for a single image (e.g. a canvas background).
  ///
  /// Returns the chosen image with persisted read access, or `null` when the
  /// user cancels.
  Future<MediaRef?> pickImage();

  /// Opens the system document picker for audio files.
  ///
  /// Returns the chosen audio files in selection order, or an empty list when
  /// the user cancels. Read access to each URI is persisted.
  Future<List<MediaRef>> pickAudio({bool allowMultiple = true});

  /// Opens the picker for a single video (e.g. to extract its audio).
  ///
  /// Returns the chosen video with persisted read access, or `null` when the
  /// user cancels.
  Future<MediaRef?> pickVideo();
}
