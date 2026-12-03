// Pigeon definition for native Android voiceover recording (Phase 9).
// Regenerate: fvm dart run pigeon --input pigeons/voice_recorder.dart
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/engine/voice_recorder_api.g.dart',
    dartPackageName: 'cleancut',
    kotlinOut: 'android/app/src/main/kotlin/com/hussainhacko/cleancut/voice/VoiceRecorderApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.hussainhacko.cleancut.voice'),
  ),
)
/// Metadata of a finished voiceover recording file.
class RecordedAudio {
  RecordedAudio({required this.path, required this.durationUs});

  /// Absolute file path of the recorded `.m4a` audio file.
  final String path;

  /// Recorded duration in microseconds.
  final int durationUs;
}

@HostApi()
abstract class VoiceRecorderHostApi {
  /// Whether the app currently holds `RECORD_AUDIO` permission.
  @async
  bool hasMicPermission();

  /// Prompts the user for `RECORD_AUDIO` permission if needed.
  ///
  /// Returns true when granted.
  @async
  bool requestMicPermission();

  /// Starts recording mono AAC audio to [outputPath].
  @async
  void startRecording(String outputPath);

  /// Stops the active recording and returns its file path and duration, or null
  /// if no recording was active or too short to keep.
  @async
  RecordedAudio? stopRecording();

  /// Stops the active recording (if any) and deletes its output file.
  @async
  void cancelRecording();
}

@FlutterApi()
abstract class VoiceRecorderFlutterApi {
  /// Normalized microphone input amplitude in `0.0..1.0` (~20 Hz while
  /// recording).
  void onAmplitude(double level);

  /// Native recorder error; recording has stopped.
  void onError(String message);
}
