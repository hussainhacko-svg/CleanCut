import 'dart:async';
import 'dart:math' as math;

import 'package:cleancut/core/storage/app_directories.dart';
import 'package:cleancut/engine/media_engine.dart';
import 'package:cleancut/features/projects/domain/commands/audio_commands.dart';
import 'package:cleancut/features/projects/domain/model/clip_color.dart';
import 'package:cleancut/features/projects/domain/model/media_ref.dart';
import 'package:cleancut/features/projects/domain/timeline/timeline_scale.dart';
import 'package:cleancut/features/projects/domain/timeline/timeline_selection.dart';
import 'package:cleancut/features/projects/presentation/playback/playback_controller.dart';
import 'package:cleancut/features/projects/presentation/project_providers.dart';
import 'package:cleancut/features/projects/presentation/project_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'editor_state.g.dart';

/// Horizontal zoom of a project's timeline.
@riverpod
class TimelineZoom extends _$TimelineZoom {
  @override
  TimelineScale build(String projectId) => TimelineScale.initial;

  /// Sets the zoom (clamped by [TimelineScale]).
  // A method so it can be passed around as a callback.
  // ignore: use_setters_to_change_properties
  void set(TimelineScale scale) => state = scale;
}

/// What is selected on a project's timeline. Drops the selection when its
/// item disappears (delete, undo).
@riverpod
class TimelineSelectionController extends _$TimelineSelectionController {
  @override
  TimelineSelection build(String projectId) {
    ref.listen(
      projectSessionProvider(projectId).select((s) => s.value?.history.present),
      (_, project) {
        if (project != null) state = state.validIn(project);
      },
    );
    return TimelineSelection.none;
  }

  /// Selects [selection]; selecting the current item again deselects it.
  void toggle(TimelineSelection selection) =>
      state = state == selection ? TimelineSelection.none : selection;

  /// Explicitly sets the selection to [selection].
  // A method so it matches toggle() / clear() and can be passed as a callback.
  // ignore: use_setters_to_change_properties
  void select(TimelineSelection selection) => state = selection;

  /// Clears the selection.
  void clear() => state = TimelineSelection.none;
}

/// Tool panels that open over the dock (phone) or in the properties panel
/// (tablet).
enum ToolPanelKind {
  /// Constant speed + keep pitch (kit "Speed").
  speed,

  /// Crop presets, rotation, mirror and flip (kit "Crop").
  crop,

  /// Fill mode, position/scale/rotation, opacity and border.
  transform,

  /// Canvas aspect ratio and background.
  ratio,

  /// Bundled LUT filter presets and intensity.
  filters,

  /// Color and tone adjustments.
  adjust,

  /// Whole-clip Gaussian blur.
  blur,

  /// Shape mask with feather, invert, and on-preview handles.
  mask,

  /// Transition between two adjacent main-track clips.
  transition,

  /// In / Out / Combo clip animation (Ken Burns, Phase 7B).
  animation,

  /// Text font, color, spacing and alignment (Phase 8A).
  textStyle,

  /// In / Out / Loop text animation (Phase 8C).
  textAnimation,

  /// Volume (0%–200% + keyframes), mute, fade in/out, and extract audio
  /// (Phase 9).
  volume,

  /// Voiceover recording with countdown and live mic meter (Phase 9).
  voiceover,
}

/// The tool panel open in a project's editor, if any. Selecting a transition
/// boundary opens [ToolPanelKind.transition]; a panel stays open when its
/// clip only changes lanes, the Voiceover panel stays open while a take is
/// counting down or recording, the Animation panel stays open
/// when the selection moves to another main or overlay clip (CapCut-style,
/// it follows the tapped clip), the Volume panel follows taps between
/// video/audio clips, and the Text style and Text animation panels follow taps
/// between text clips; other selection changes close any open panel.
@riverpod
class OpenToolPanel extends _$OpenToolPanel {
  @override
  ToolPanelKind? build(String projectId) {
    ref.listen(timelineSelectionControllerProvider(projectId), (prev, next) {
      if (next is TransitionSelection) {
        state = ToolPanelKind.transition;
      } else if (prev != next &&
          !_sameClip(prev, next) &&
          !(state == ToolPanelKind.voiceover && _voiceoverBusy()) &&
          !(state == ToolPanelKind.animation &&
              _isVisualClip(prev) &&
              _isVisualClip(next)) &&
          !(state == ToolPanelKind.volume &&
              _isAudioCapable(prev) &&
              _isAudioCapable(next)) &&
          !((state == ToolPanelKind.textStyle ||
                  state == ToolPanelKind.textAnimation) &&
              prev is TextClipSelection &&
              next is TextClipSelection)) {
        state = null;
      }
    });
    return null;
  }

  /// A voiceover take keeps its panel (and Stop button) on screen.
  bool _voiceoverBusy() =>
      ref.read(voiceoverControllerProvider(projectId)).isBusy;

  /// The same clip on another lane (a lane move, its undo, or a speed change
  /// that bumped it): the panel keeps editing it.
  static bool _sameClip(TimelineSelection? a, TimelineSelection? b) => switch ((
    a,
    b,
  )) {
    (OverlaySelection(clipId: final x), OverlaySelection(clipId: final y)) ||
    (TextClipSelection(clipId: final x), TextClipSelection(clipId: final y)) ||
    (
      AudioSelection(clipId: final x),
      AudioSelection(clipId: final y),
    ) => x == y,
    _ => false,
  };

  static bool _isVisualClip(TimelineSelection? s) =>
      s is MainClipSelection || s is OverlaySelection;

  static bool _isAudioCapable(TimelineSelection? s) =>
      s is MainClipSelection || s is OverlaySelection || s is AudioSelection;

  /// Opens [panel].
  // A method to match close(); a setter would read oddly here.
  // ignore: use_setters_to_change_properties
  void open(ToolPanelKind panel) => state = panel;

  /// Closes the open panel.
  void close() => state = null;
}

/// Id of the text clip currently being edited inline on the preview, or null.
/// Automatically clears when the selection moves off that text clip.
@riverpod
class TextEditingClipId extends _$TextEditingClipId {
  @override
  String? build(String projectId) {
    ref.listen(timelineSelectionControllerProvider(projectId), (_, next) {
      if (state == null) return;
      if (next is! TextClipSelection || next.clipId != state) {
        state = null;
      }
    });
    return null;
  }

  /// Opens inline editing for text clip [clipId].
  // A method to match stop(); a setter would read oddly here.
  // ignore: use_setters_to_change_properties
  void start(String clipId) => state = clipId;

  /// Closes inline editing.
  void stop() => state = null;
}

/// Whether a project's preview is open full screen. The editor's own
/// preview tweaks (e.g. the uncropped clip under the crop handles) pause
/// while it is, so full screen always shows the real result.
@riverpod
class PreviewFullscreen extends _$PreviewFullscreen {
  @override
  bool build(String projectId) => false;

  /// Marks the full screen preview as open or closed.
  // A method to match OpenToolPanel; a setter would read oddly here.
  // ignore: use_setters_to_change_properties
  void set({required bool open}) => state = open;
}

/// Audio peaks of [uri] for an audio lane (null when it has no audio).
@riverpod
Future<WaveformData?> clipWaveform(Ref ref, String uri) =>
    ref.watch(mediaEngineProvider).waveform(uri);

/// Cached LUT-graded preview JPEG paths for every bundled [FilterPreset] on a
/// frame of [uri] at [timeUs].
@riverpod
Future<Map<String, String?>> clipFilterPreviews(
  Ref ref,
  String uri,
  int timeUs,
  int heightPx,
) => ref
    .watch(mediaEngineProvider)
    .filterPreviews(
      uri,
      timeUs,
      heightPx: heightPx,
      filterIds: [for (final p in FilterPreset.all) p.id],
    );

/// Phase of a voiceover recording session (Phase 9).
enum VoiceoverPhase {
  /// Ready to record.
  idle,

  /// 3-2-1 countdown before recording begins.
  countdown,

  /// Actively capturing microphone input.
  recording,
}

/// Live UI state of voiceover recording for a project, shared between
/// `VoiceoverPanel` and the timeline's live growing recording pill.
@immutable
final class VoiceoverState {
  /// Creates a state snapshot.
  const new({
    this.phase = VoiceoverPhase.idle,
    this.countdownRemaining = 0,
    this.startUs = 0,
    this.elapsedUs = 0,
    this.amplitude = 0,
    this.permissionDenied = false,
    this.error,
  });

  /// Current phase.
  final VoiceoverPhase phase;

  /// Seconds remaining in the 3-2-1 countdown (`3`, `2`, `1`).
  final int countdownRemaining;

  /// Timeline timestamp where the active recording started.
  final int startUs;

  /// Elapsed recording duration in microseconds.
  final int elapsedUs;

  /// Latest normalized microphone amplitude in `0.0..1.0`.
  final double amplitude;

  /// True when the user denied microphone permission.
  final bool permissionDenied;

  /// Last recorder error message, if any.
  final String? error;

  /// Whether a countdown or recording is currently running.
  bool get isBusy => phase != VoiceoverPhase.idle;

  /// Returns a copy with selected fields replaced.
  VoiceoverState copyWith({
    VoiceoverPhase? phase,
    int? countdownRemaining,
    int? startUs,
    int? elapsedUs,
    double? amplitude,
    bool? permissionDenied,
    String? error,
    bool clearError = false,
  }) => VoiceoverState(
    phase: phase ?? this.phase,
    countdownRemaining: countdownRemaining ?? this.countdownRemaining,
    startUs: startUs ?? this.startUs,
    elapsedUs: elapsedUs ?? this.elapsedUs,
    amplitude: amplitude ?? this.amplitude,
    permissionDenied: permissionDenied ?? this.permissionDenied,
    error: clearError ? null : error ?? this.error,
  );
}

/// Drives voiceover permission, 3-2-1 countdown, muted preview playback,
/// live mic amplitude metering, and undoable clip insertion (Phase 9).
@riverpod
class VoiceoverController extends _$VoiceoverController {
  Timer? _countdownTimer;
  Timer? _elapsedTimer;
  Stopwatch? _stopwatch;
  StreamSubscription<double>? _ampSub;
  StreamSubscription<String>? _errSub;
  int _sessionToken = 0;
  bool _recording = false;

  /// Whether this controller muted (and may be playing) the preview.
  bool _previewMuted = false;

  @override
  VoiceoverState build(String projectId) {
    final recorder = ref.watch(voiceRecorderProvider);
    _ampSub = recorder.amplitudes.listen((level) {
      if (ref.mounted && state.phase == VoiceoverPhase.recording) {
        state = state.copyWith(amplitude: level.clamp(0.0, 1.0));
      }
    });
    _errSub = recorder.errors.listen((msg) {
      if (!ref.mounted) return;
      _recording = false;
      _cleanupTimers();
      unawaited(_restorePreview());
      state = state.copyWith(
        phase: VoiceoverPhase.idle,
        countdownRemaining: 0,
        amplitude: 0,
        error: msg,
      );
    });
    ref.onDispose(() {
      _sessionToken++;
      _cleanupTimers();
      unawaited(_ampSub?.cancel());
      unawaited(_errSub?.cancel());
      if (_recording) {
        _recording = false;
        unawaited(recorder.cancelRecording());
      }
    });
    return const VoiceoverState();
  }

  /// Pauses and unmutes the preview if this controller muted it.
  Future<void> _restorePreview() async {
    if (!_previewMuted || !ref.mounted) return;
    _previewMuted = false;
    final playback = ref.read(playbackProvider(projectId).notifier);
    await playback.pause();
    await playback.setPreviewMuted(muted: false);
  }

  /// Completes once the playhead moves past [us], or after a timeout.
  Future<void> _playheadPast(int us) {
    final moved = Completer<void>();
    final sub = ref.listen(playbackPositionProvider(projectId), (_, pos) {
      if (pos > us && !moved.isCompleted) moved.complete();
    });
    return moved.future
        .timeout(const Duration(seconds: 2), onTimeout: () {})
        .whenComplete(sub.close);
  }

  void _cleanupTimers() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _elapsedTimer?.cancel();
    _elapsedTimer = null;
    _stopwatch?.stop();
    _stopwatch = null;
  }

  /// Checks microphone permission without prompting; updates
  /// [VoiceoverState.permissionDenied].
  Future<bool> checkPermission() async {
    final granted = await ref.read(voiceRecorderProvider).hasMicPermission();
    if (ref.mounted && granted && state.permissionDenied) {
      state = state.copyWith(permissionDenied: false);
    }
    return granted;
  }

  /// Requests microphone permission (if needed) and begins the 3-2-1 countdown
  /// followed by recording at [startUs].
  Future<void> start({
    required int startUs,
    required String defaultName,
  }) async {
    if (state.isBusy) return;
    final token = ++_sessionToken;
    final recorder = ref.read(voiceRecorderProvider);
    final hasPerm = await recorder.hasMicPermission();
    final granted = hasPerm || await recorder.requestMicPermission();
    if (!ref.mounted || token != _sessionToken) return;
    if (!granted) {
      state = state.copyWith(permissionDenied: true, clearError: true);
      return;
    }

    // Pause playback during countdown and snap to the recording start point.
    final playback = ref.read(playbackProvider(projectId).notifier);
    await playback.pause();
    await playback.seekTo(startUs);
    if (!ref.mounted || token != _sessionToken) return;

    state = VoiceoverState(
      phase: VoiceoverPhase.countdown,
      countdownRemaining: 3,
      startUs: startUs,
    );

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!ref.mounted || token != _sessionToken) {
        timer.cancel();
        return;
      }
      final next = state.countdownRemaining - 1;
      if (next > 0) {
        state = state.copyWith(countdownRemaining: next);
      } else {
        timer.cancel();
        _countdownTimer = null;
        unawaited(_beginRecording(token, startUs, defaultName));
      }
    });
  }

  Future<void> _beginRecording(
    int token,
    int startUs,
    String defaultName,
  ) async {
    try {
      final docs = await ref.read(appDocumentsDirectoryProvider.future);
      if (!ref.mounted || token != _sessionToken) return;
      final fileId = ref.read(idGeneratorProvider)();
      // Not inside the project's folder: deleting a project (undoably) or
      // duplicating it must not delete or share its recordings.
      final path = joinPath(docs, ['voiceovers', '$fileId.m4a']);
      final playback = ref.read(playbackProvider(projectId).notifier);
      _previewMuted = true;
      await playback.setPreviewMuted(muted: true);

      final project = ref
          .read(projectSessionProvider(projectId))
          .value
          ?.history
          .present;
      final plays = project != null && startUs < project.durationUs;
      if (plays) {
        // Media3 takes a few hundred ms to start playing: record only once
        // the playhead moves, so the take lines up with the picture.
        final baseUs = math.max(
          startUs,
          ref.read(playbackPositionProvider(projectId)),
        );
        await playback.play();
        await _playheadPast(baseUs);
        if (!ref.mounted || token != _sessionToken) return;
      }

      await ref.read(voiceRecorderProvider).startRecording(path);
      _recording = true;
      if (!ref.mounted || token != _sessionToken) {
        _recording = false;
        await ref.read(voiceRecorderProvider).cancelRecording();
        await _restorePreview();
        return;
      }
      // The take starts where the playhead is once the mic is running.
      final clipStartUs = plays
          ? math.max(startUs, ref.read(playbackPositionProvider(projectId)))
          : startUs;

      _stopwatch = Stopwatch()..start();
      state = state.copyWith(
        phase: VoiceoverPhase.recording,
        countdownRemaining: 0,
        startUs: clipStartUs,
        elapsedUs: 0,
        amplitude: 0,
        clearError: true,
      );
      _elapsedTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
        if (!ref.mounted || token != _sessionToken) return;
        final elapsed = _stopwatch?.elapsedMicroseconds ?? 0;
        state = state.copyWith(elapsedUs: elapsed);
        // Keep the playhead moving even when recording past the existing end.
        final currentPos = ref.read(playbackPositionProvider(projectId));
        final desiredPos = clipStartUs + elapsed;
        if (desiredPos > currentPos) {
          ref
              .read(playbackPositionProvider(projectId).notifier)
              .set(desiredPos);
        }
      });
    } on Object catch (e) {
      // A cancel (new token) already restored the preview.
      if (!ref.mounted || token != _sessionToken) return;
      _recording = false;
      _cleanupTimers();
      await _restorePreview();
      if (!ref.mounted) return;
      state = state.copyWith(
        phase: VoiceoverPhase.idle,
        countdownRemaining: 0,
        amplitude: 0,
        error: e.toString(),
      );
    }
  }

  /// Stops an active recording, inserts the recorded `.m4a` onto the timeline
  /// as an undoable audio clip, and returns the new clip id (or `null` if the
  /// take was too short).
  Future<String?> stop({required String defaultName}) async {
    if (state.phase != VoiceoverPhase.recording) {
      await cancel();
      return null;
    }
    final startUs = state.startUs;
    _sessionToken++;
    _recording = false;
    _cleanupTimers();
    final playback = ref.read(playbackProvider(projectId).notifier);
    await playback.pause();
    final recorded = await ref.read(voiceRecorderProvider).stopRecording();
    await _restorePreview();
    if (!ref.mounted) return null;
    state = const VoiceoverState();
    if (recorded == null || recorded.durationUs <= 0) return null;

    final newId = ref.read(idGeneratorProvider);
    String? createdClipId;
    final refMedia = MediaRef(
      uri: Uri.file(recorded.path).toString(),
      kind: MediaKind.audio,
      durationUs: recorded.durationUs,
      displayName: defaultName,
    );
    ref
        .read(projectSessionProvider(projectId).notifier)
        .apply(
          AddAudioClipsCommand(
            [refMedia],
            atUs: startUs,
            newId: () {
              final id = newId();
              createdClipId ??= id;
              return id;
            },
          ),
        );
    return createdClipId;
  }

  /// Cancels an active countdown or recording and cleans up any partial file.
  Future<void> cancel() async {
    final wasRecording = _recording;
    _sessionToken++;
    _recording = false;
    _cleanupTimers();
    if (wasRecording) await ref.read(voiceRecorderProvider).cancelRecording();
    // Also after a cancel between muting and the recorder starting.
    await _restorePreview();
    if (ref.mounted) state = const VoiceoverState();
  }
}
