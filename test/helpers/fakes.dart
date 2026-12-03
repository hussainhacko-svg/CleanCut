import 'dart:async';
import 'dart:io';

import 'package:cleancut/app/app.dart';
import 'package:cleancut/app/l10n/gen/app_localizations.dart';
import 'package:cleancut/app/theme/app_theme.dart';
import 'package:cleancut/core/storage/app_directories.dart';
import 'package:cleancut/engine/media_engine.dart';
import 'package:cleancut/engine/voice_recorder.dart';
import 'package:cleancut/features/media_import/domain/media_picker.dart';
import 'package:cleancut/features/projects/domain/model/media_ref.dart';
import 'package:cleancut/features/projects/domain/model/project.dart';
import 'package:cleancut/features/projects/domain/model/text_style_preset.dart';
import 'package:cleancut/features/projects/domain/project_repository.dart';
import 'package:cleancut/features/projects/domain/text_preset_repository.dart';
import 'package:cleancut/features/projects/presentation/playback/playback_controller.dart';
import 'package:cleancut/features/projects/presentation/project_providers.dart';
import 'package:cleancut/features/projects/presentation/text_preset_providers.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../features/projects/domain/fixtures.dart';

/// In-memory [ProjectRepository] (real file IO stalls under fake async).
class InMemoryProjectRepository implements ProjectRepository {
  new([Iterable<Project> initial = const []])
    : projects = {for (final p in initial) p.id: p};

  final Map<String, Project> projects;
  DateTime now = testTime;
  int saveCount = 0;

  @override
  Future<List<Project>> loadAll() async =>
      projects.values.toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  @override
  Future<Project> load(String id) async =>
      projects[id] ?? (throw ProjectNotFoundException(id));

  @override
  Future<Project> save(
    Project project, {
    bool keepUpdatedAt = false,
    bool onlyIfExists = false,
  }) async {
    saveCount++;
    if (onlyIfExists && !projects.containsKey(project.id)) {
      throw ProjectNotFoundException(project.id);
    }
    final stored = keepUpdatedAt ? project : project.copyWith(updatedAt: now);
    projects[project.id] = stored;
    return stored;
  }

  @override
  Future<void> delete(String id) async => projects.remove(id);
}

/// Returns [next] once per call; empty list means "cancelled".
class FakeMediaPicker implements MediaPicker {
  List<MediaRef> next = const [];
  MediaRef? nextImage;
  List<MediaRef> nextAudio = const [];
  MediaRef? nextVideo;
  int calls = 0;

  @override
  Future<List<MediaRef>> pickVisualMedia({bool allowMultiple = true}) async {
    calls++;
    return next;
  }

  @override
  Future<MediaRef?> pickImage() async {
    return nextImage;
  }

  @override
  Future<List<MediaRef>> pickAudio({bool allowMultiple = true}) async {
    calls++;
    return nextAudio;
  }

  @override
  Future<MediaRef?> pickVideo() async {
    calls++;
    return nextVideo;
  }
}

/// Records engine calls and lets tests push native events.
class FakeMediaEngine implements MediaEngine {
  final calls = <String>[];
  final specs = <CompositionSpec>[];
  final seeks = <int>[];
  final thumbnailBatches = <List<int>>[];
  int nextTextureId = 7;

  /// Paths returned by [thumbnails]; null means "no frame".
  String? thumbnailPath;

  /// When true, [thumbnails] throws (e.g. the media's permission was revoked).
  bool failThumbnails = false;

  /// When true, the next [setComposition] throws once and resets this flag.
  bool failNextSet = false;

  final _states = StreamController<PlayerStateEvent>.broadcast(sync: true);
  final _positions = StreamController<PositionUpdate>.broadcast(sync: true);
  final _errors = StreamController<EngineError>.broadcast(sync: true);

  /// Gate for [createPreview]; complete it to hand out the texture.
  Completer<void>? createGate;

  /// Gate for [setComposition]; while set, loads wait for it.
  Completer<void>? setGate;

  /// Gate for [seekTo]; while set, seeks wait for it.
  Completer<void>? seekGate;

  /// Events default to the current preview; pass [textureId] to fake
  /// another one.
  void emitState({
    int? textureId,
    PlaybackStatus status = PlaybackStatus.ready,
    bool isPlaying = false,
    int durationUs = 12000000,
    int positionUs = 0,
  }) => _states.add(
    PlayerStateEvent(
      textureId: textureId ?? nextTextureId,
      status: status,
      isPlaying: isPlaying,
      durationUs: durationUs,
      positionUs: positionUs,
    ),
  );

  void emitPosition(int us, {int? textureId}) =>
      _positions.add((textureId: textureId ?? nextTextureId, positionUs: us));

  void emitError({int? textureId}) =>
      _errors.add(EngineError(textureId ?? nextTextureId, 'ERROR', 'boom'));

  @override
  Stream<PlayerStateEvent> get states => _states.stream;

  @override
  Stream<PositionUpdate> get positions => _positions.stream;

  @override
  Stream<EngineError> get errors => _errors.stream;

  @override
  Future<int> createPreview() async {
    calls.add('create');
    await createGate?.future;
    return nextTextureId;
  }

  @override
  Future<void> setComposition(CompositionSpec spec) async {
    calls.add('set');
    await setGate?.future;
    if (failNextSet) {
      failNextSet = false;
      throw StateError('engine failed');
    }
    specs.add(spec);
  }

  @override
  Future<void> play() async => calls.add('play');

  @override
  Future<void> pause() async => calls.add('pause');

  bool previewMuted = false;

  @override
  Future<void> seekTo(int positionUs) async {
    calls.add('seek');
    seeks.add(positionUs);
    await seekGate?.future;
  }

  @override
  Future<void> setPreviewMuted({required bool muted}) async {
    previewMuted = muted;
    calls.add('mute:$muted');
  }

  @override
  Future<void> disposePreview(int textureId) async =>
      calls.add('dispose:$textureId');

  @override
  Future<List<String?>> thumbnails(
    String uri,
    List<int> timesUs, {
    required int heightPx,
  }) async {
    thumbnailBatches.add(List<int>.of(timesUs));
    if (failThumbnails) throw StateError('thumbnails failed');
    return [for (final _ in timesUs) thumbnailPath];
  }

  /// Returned by [waveform].
  WaveformData? waveformData;

  /// Returned by [filterPreviews] (when non-null, maps each requested id to
  /// this path unless overridden in [filterPreviewPaths]).
  Map<String, String?> filterPreviewPaths = const {};

  /// Recorded calls to [filterPreviews].
  final filterPreviewCalls = <(String, int, int, List<String>)>[];

  @override
  Future<WaveformData?> waveform(String uri, {int peaksPerSecond = 50}) async =>
      waveformData;

  @override
  Future<Map<String, String?>> filterPreviews(
    String uri,
    int timeUs, {
    required int heightPx,
    required List<String> filterIds,
  }) async {
    filterPreviewCalls.add((uri, timeUs, heightPx, List<String>.of(filterIds)));
    return {for (final id in filterIds) id: filterPreviewPaths[id]};
  }
}

/// In-memory [VoiceRecorder] for widget and unit tests.
class FakeVoiceRecorder implements VoiceRecorder {
  bool granted = true;
  bool grantOnRequest = true;
  bool isRecording = false;
  String? lastOutputPath;
  int nextDurationUs = 2500000;
  final calls = <String>[];

  final _amplitudes = StreamController<double>.broadcast(sync: true);
  final _errors = StreamController<String>.broadcast(sync: true);

  void emitAmplitude(double level) => _amplitudes.add(level);

  void emitError(String message) => _errors.add(message);

  @override
  Stream<double> get amplitudes => _amplitudes.stream;

  @override
  Stream<String> get errors => _errors.stream;

  @override
  Future<bool> hasMicPermission() async {
    calls.add('hasPermission');
    return granted;
  }

  @override
  Future<bool> requestMicPermission() async {
    calls.add('requestPermission');
    if (grantOnRequest) granted = true;
    return granted;
  }

  @override
  Future<void> startRecording(String outputPath) async {
    calls.add('start:$outputPath');
    lastOutputPath = outputPath;
    isRecording = true;
  }

  @override
  Future<RecordedAudio?> stopRecording() async {
    calls.add('stop');
    if (!isRecording || lastOutputPath == null) return null;
    isRecording = false;
    return RecordedAudio(path: lastOutputPath!, durationUs: nextDurationUs);
  }

  @override
  Future<void> cancelRecording() async {
    calls.add('cancel');
    isRecording = false;
  }
}

/// In-memory [TextPresetRepository]; [saves] counts `saveAll` calls.
class InMemoryTextPresetRepository implements TextPresetRepository {
  /// Creates a store holding [presets].
  new([List<TextStylePreset> presets = const []]) : presets = [...presets];

  /// Stored presets.
  List<TextStylePreset> presets;

  /// Number of `saveAll` calls.
  int saves = 0;

  @override
  Future<List<TextStylePreset>> loadAll() async => [...presets];

  @override
  Future<void> saveAll(List<TextStylePreset> presets) async {
    saves++;
    this.presets = [...presets];
  }
}

/// Test doubles wired into a [ProviderScope].
class TestEnv {
  new({Iterable<Project> projects = const []})
    : repo = InMemoryProjectRepository(projects);

  final InMemoryProjectRepository repo;
  final textPresets = InMemoryTextPresetRepository();
  final picker = FakeMediaPicker();
  final engine = FakeMediaEngine();
  final voiceRecorder = FakeVoiceRecorder();
  final String Function() ids = sequentialIds('new');

  List<Override> get overrides => [
    projectRepositoryProvider.overrideWith((ref) async => repo),
    textPresetRepositoryProvider.overrideWith((ref) async => textPresets),
    mediaPickerProvider.overrideWithValue(picker),
    mediaEngineProvider.overrideWithValue(engine),
    voiceRecorderProvider.overrideWithValue(voiceRecorder),
    appDocumentsDirectoryProvider.overrideWith(
      (ref) async => Directory.systemTemp,
    ),
    idGeneratorProvider.overrideWithValue(ids),
    clockProvider.overrideWithValue(() => testTime),
  ];

  /// Pumps the whole app and lets the project list load.
  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const CleanCutApp()),
    );
    await tester.pumpAndSettle();
  }
}

/// A [MaterialApp] with the app's localizations and dark theme, for
/// widget tests of single components.
Widget localizedApp(Widget home) => MaterialApp(
  theme: AppTheme.dark(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);
