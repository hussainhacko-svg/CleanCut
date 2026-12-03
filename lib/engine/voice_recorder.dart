import 'dart:async';

import 'package:cleancut/engine/voice_recorder_api.g.dart';

export 'package:cleancut/engine/voice_recorder_api.g.dart' show RecordedAudio;

/// Native microphone voiceover recorder (Phase 9).
abstract interface class VoiceRecorder {
  /// Normalized input amplitude in `0.0..1.0` (~20 Hz while recording).
  Stream<double> get amplitudes;

  /// Recorder errors; when one arrives recording has stopped.
  Stream<String> get errors;

  /// Whether the app currently holds `RECORD_AUDIO` permission.
  Future<bool> hasMicPermission();

  /// Requests `RECORD_AUDIO` permission if needed; returns whether granted.
  Future<bool> requestMicPermission();

  /// Starts recording mono AAC `.m4a` audio to [outputPath].
  Future<void> startRecording(String outputPath);

  /// Stops recording and returns the recorded file path and duration, or `null`
  /// if no recording was active or it was too short.
  Future<RecordedAudio?> stopRecording();

  /// Stops any active recording and deletes its partial file.
  Future<void> cancelRecording();
}

/// [VoiceRecorder] backed by Kotlin over Pigeon.
final class PlatformVoiceRecorder
    implements VoiceRecorder, VoiceRecorderFlutterApi {
  /// Creates the recorder and starts listening for native callbacks. Pass [api]
  /// to stub the platform in tests.
  new({VoiceRecorderHostApi? api}) : _api = api ?? VoiceRecorderHostApi() {
    VoiceRecorderFlutterApi.setUp(this);
  }

  final VoiceRecorderHostApi _api;
  final _amplitudes = StreamController<double>.broadcast(sync: true);
  final _errors = StreamController<String>.broadcast(sync: true);

  @override
  Stream<double> get amplitudes => _amplitudes.stream;

  @override
  Stream<String> get errors => _errors.stream;

  @override
  void onAmplitude(double level) => _amplitudes.add(level);

  @override
  void onError(String message) => _errors.add(message);

  @override
  Future<bool> hasMicPermission() => _api.hasMicPermission();

  @override
  Future<bool> requestMicPermission() => _api.requestMicPermission();

  @override
  Future<void> startRecording(String outputPath) =>
      _api.startRecording(outputPath);

  @override
  Future<RecordedAudio?> stopRecording() => _api.stopRecording();

  @override
  Future<void> cancelRecording() => _api.cancelRecording();

  /// Stops receiving native callbacks.
  void dispose() {
    VoiceRecorderFlutterApi.setUp(null);
    unawaited(_amplitudes.close());
    unawaited(_errors.close());
  }
}
