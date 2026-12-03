import 'dart:typed_data';

import 'package:cleancut/app/l10n/gen/app_localizations.dart';
import 'package:cleancut/app/theme/app_theme.dart';
import 'package:cleancut/engine/media_engine.dart';
import 'package:cleancut/features/projects/data/composition_mapper.dart';
import 'package:cleancut/features/projects/domain/model/animatable.dart';
import 'package:cleancut/features/projects/domain/model/clip.dart';
import 'package:cleancut/features/projects/domain/model/easing.dart';
import 'package:cleancut/features/projects/domain/model/keyframe.dart';
import 'package:cleancut/features/projects/domain/model/tracks.dart';
import 'package:cleancut/features/projects/domain/timeline/timeline_selection.dart';
import 'package:cleancut/features/projects/presentation/editor/editor_state.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/voiceover_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/volume_panel.dart';
import 'package:cleancut/features/projects/presentation/project_screen.dart';
import 'package:flutter/material.dart' hide Animatable, Easing;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../domain/fixtures.dart';

Widget _harness(Widget child) => MaterialApp(
  theme: AppTheme.dark(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: Align(alignment: Alignment.bottomCenter, child: child),
  ),
);

void main() {
  group('VolumePanel widget tests', () {
    testWidgets('shows controls for video/audio, toggles mute and extract', (
      tester,
    ) async {
      bool? muted;
      var extracted = false;
      var reset = false;
      await tester.pumpWidget(
        _harness(
          VolumePanel(
            hasAudio: true,
            volume: 1.5,
            muted: false,
            fadeInUs: 500000,
            fadeOutUs: 0,
            clipDurationUs: 4000000,
            onVolumeDrag: (_) {},
            onVolumeDragEnd: () {},
            onVolumeSet: (_) {},
            onMutedChanged: (m) => muted = m,
            onFadeInDrag: (_) {},
            onFadeInDragEnd: () {},
            onFadeInSet: (_) {},
            onFadeOutDrag: (_) {},
            onFadeOutDragEnd: () {},
            onFadeOutSet: (_) {},
            onExtractAudio: () => extracted = true,
            onReset: () => reset = true,
            onClose: () {},
          ),
        ),
      );

      expect(find.text('150%'), findsOneWidget);
      expect(find.text('0.5 s'), findsOneWidget);

      await tester.tap(find.text('Mute'));
      await tester.pump();
      expect(muted, isTrue);

      await tester.tap(find.text('Extract audio'));
      await tester.pump();
      expect(extracted, isTrue);

      await tester.tap(find.text('Reset'));
      await tester.pump();
      expect(reset, isTrue);
    });

    testWidgets('shows image notice when hasAudio is false', (tester) async {
      await tester.pumpWidget(
        _harness(
          VolumePanel(
            hasAudio: false,
            volume: 1,
            muted: false,
            fadeInUs: 0,
            fadeOutUs: 0,
            clipDurationUs: 3000000,
            onVolumeDrag: (_) {},
            onVolumeDragEnd: () {},
            onVolumeSet: (_) {},
            onMutedChanged: (_) {},
            onFadeInDrag: (_) {},
            onFadeInDragEnd: () {},
            onFadeInSet: (_) {},
            onFadeOutDrag: (_) {},
            onFadeOutDragEnd: () {},
            onFadeOutSet: (_) {},
            onReset: null,
            onClose: () {},
          ),
        ),
      );
      expect(find.text('Images do not have an audio track.'), findsOneWidget);
    });
  });

  group('VoiceoverPanel widget tests', () {
    testWidgets('renders idle, permission denied, countdown, and recording', (
      tester,
    ) async {
      var recorded = false;
      var stopped = false;
      var cancelled = false;

      // Idle
      await tester.pumpWidget(
        _harness(
          VoiceoverPanel(
            state: const VoiceoverState(),
            onRecord: () => recorded = true,
            onStop: () => stopped = true,
            onCancel: () => cancelled = true,
            onClose: () {},
          ),
        ),
      );
      await tester.tap(find.byKey(VoiceoverPanel.recordButtonKey));
      await tester.pump();
      expect(recorded, isTrue);

      // Permission denied
      await tester.pumpWidget(
        _harness(
          VoiceoverPanel(
            state: const VoiceoverState(permissionDenied: true),
            onRecord: () {},
            onStop: () {},
            onCancel: () {},
            onClose: () {},
          ),
        ),
      );
      expect(find.text('Allow microphone'), findsOneWidget);

      // Countdown
      await tester.pumpWidget(
        _harness(
          VoiceoverPanel(
            state: const VoiceoverState(
              phase: VoiceoverPhase.countdown,
              countdownRemaining: 2,
            ),
            onRecord: () {},
            onStop: () {},
            onCancel: () => cancelled = true,
            onClose: () {},
          ),
        ),
      );
      expect(find.text('2'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      expect(cancelled, isTrue);

      // Recording
      await tester.pumpWidget(
        _harness(
          VoiceoverPanel(
            state: const VoiceoverState(
              phase: VoiceoverPhase.recording,
              elapsedUs: 1500000,
              amplitude: 0.6,
            ),
            onRecord: () {},
            onStop: () => stopped = true,
            onCancel: () {},
            onClose: () {},
          ),
        ),
      );
      expect(find.text('00:01'), findsOneWidget);
      await tester.tap(find.byKey(VoiceoverPanel.recordButtonKey));
      await tester.pump();
      expect(stopped, isTrue);
    });
  });

  group('Composition mapper audio envelope tests', () {
    test('volume keyframes on a long clip stay a small sample list', () {
      const hourUs = 3600 * 1000000;
      final linear = audioEnvelopeSpecOf(
        Animatable<double>.keyframed([
          Keyframe(timeUs: 0, value: 0.2),
          Keyframe(timeUs: hourUs, value: 1.8),
        ]),
        fadeInUs: 0,
        fadeOutUs: 0,
        durationUs: hourUs,
        fps: 30,
      );
      // The engine interpolates linearly: the keyframes are enough.
      expect(linear.volumeSamples.map((s) => s.timeUs), [0, hourUs]);

      final eased = Animatable<double>.keyframed([
        Keyframe(timeUs: 0, value: 0.2, easing: Easing.easeInOut),
        Keyframe(timeUs: hourUs, value: 1.8),
      ]);
      final spec = audioEnvelopeSpecOf(
        eased,
        fadeInUs: 0,
        fadeOutUs: 0,
        durationUs: hourUs,
        fps: 30,
      );
      expect(spec.volumeSamples.length, lessThanOrEqualTo(3600 * 20 + 2));
      final mid = spec.volumeSamples.firstWhere((s) => s.timeUs >= hourUs ~/ 2);
      expect(mid.gain, closeTo(eased.valueAt(mid.timeUs, lerpDouble), 1e-9));
    });

    test('maps mainTrack.muted, keyframed volume, fades, and audio tracks', () {
      final p = project(mainSeconds: [4]).copyWith(
        mainTrack: project(mainSeconds: [4]).mainTrack.copyWith(
          muted: true,
          clips: [
            project(mainSeconds: [4]).mainTrack.clips.single.copyWith(
              volume: Animatable<double>.keyframed([
                Keyframe(timeUs: 0, value: 0.5),
                Keyframe(timeUs: 2000000, value: 1.5),
              ]),
              fadeInUs: 500000,
              fadeOutUs: 500000,
            ),
          ],
        ),
        audioTracks: [
          AudioTrack(
            id: 'at0',
            items: [
              PlacedAudioClip(
                startUs: 1000000,
                clip: AudioClip.fromMedia(id: 'a0', media: audio(seconds: 3)),
              ),
            ],
          ),
        ],
      );

      final spec = compositionSpecOf(p);
      expect(spec.clips.single.muted, isTrue);
      expect(spec.clips.single.audioEnvelope?.fadeInUs, 500000);
      expect(
        spec.clips.single.audioEnvelope!.volumeSamples.length,
        greaterThan(2),
      );
      expect(spec.audioTracks, hasLength(1));
      expect(spec.audioTracks.single.clips.single.startUs, 1000000);
      expect(
        spec.audioTracks.single.clips.single.envelope.volumeSamples.single.gain,
        1.0,
      );
    });
  });

  group('Editor audio integration (Phase 9)', () {
    testWidgets(
      'Music import, mute original audio, extract audio, and voiceover flow',
      (tester) async {
        final p = project(mainSeconds: [4]);
        final env = TestEnv(projects: [p]);
        env.picker.nextAudio = [
          audio(seconds: 3, uri: 'content://song.mp3', displayName: 'Song'),
        ];
        env.engine.waveformData = WaveformData(
          peaks: Uint8List.fromList([60, 120, 200, 180, 90]),
          peaksPerSecond: 10,
          durationUs: 3000000,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: env.overrides,
            child: MaterialApp(
              theme: AppTheme.dark(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: ProjectScreen(projectId: p.id),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Toggle "Mute original audio" on the timeline.
        await tester.tap(find.byKey(const ValueKey('muteOriginalAudio')));
        await tester.pumpAndSettle();
        expect(env.engine.specs.last.clips.single.muted, isTrue);

        // 2. Tap Music -> Audio from device.
        await tester.tap(find.text('Music'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Audio from device'));
        await tester.pumpAndSettle();
        expect(find.text('Song'), findsOneWidget);
        expect(env.engine.specs.last.audioTracks, hasLength(1));

        // 3. Audio clip is auto-selected; open Volume panel and mute it.
        await tester.tap(find.text('Volume'));
        await tester.pumpAndSettle();
        expect(find.text('Fade in'), findsOneWidget);
        await tester.tap(find.text('Mute'));
        await tester.pumpAndSettle();
        expect(
          env.engine.specs.last.audioTracks.single.clips.single.muted,
          isTrue,
        );

        // Close Volume panel and deselect via Back.
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        // 4. Tap Voice -> Record -> 3-2-1 countdown -> Stop inserts Voiceover.
        await tester.tap(find.text('Voice'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(VoiceoverPanel.recordButtonKey));
        await tester.pump();
        expect(find.text('3'), findsOneWidget);
        // Advance through 3-2-1 countdown.
        await tester.pump(const Duration(seconds: 3));
        await tester.pump(const Duration(milliseconds: 150));
        env.engine.emitPosition(100000);
        await tester.pump(const Duration(milliseconds: 100));
        expect(env.engine.previewMuted, isTrue);
        expect(env.voiceRecorder.isRecording, isTrue);
        expect(find.byKey(const ValueKey('voiceoverLivePill')), findsOneWidget);

        // Stop recording -> restores preview mute and adds Voiceover clip.
        await tester.tap(find.byKey(VoiceoverPanel.recordButtonKey));
        await tester.pumpAndSettle();
        expect(env.engine.previewMuted, isFalse);
        expect(env.voiceRecorder.isRecording, isFalse);
        expect(
          env.engine.specs.last.audioTracks.length,
          greaterThanOrEqualTo(2),
        );
      },
    );

    testWidgets(
      'voiceover records once playback moves, keeps its panel, cancels clean',
      (tester) async {
        final base = project(mainSeconds: [4]);
        final p = base.copyWith(
          audioTracks: [
            AudioTrack(
              id: 'at0',
              items: [
                PlacedAudioClip(
                  startUs: 0,
                  clip: AudioClip.fromMedia(
                    id: 'a0',
                    media: audio(seconds: 3, displayName: 'Song'),
                  ),
                ),
              ],
            ),
          ],
        );
        final env = TestEnv(projects: [p]);
        await tester.pumpWidget(
          ProviderScope(
            overrides: env.overrides,
            child: MaterialApp(
              theme: AppTheme.dark(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: ProjectScreen(projectId: p.id),
            ),
          ),
        );
        await tester.pumpAndSettle();
        bool started() =>
            env.voiceRecorder.calls.any((c) => c.startsWith('start:'));

        // Take 1: after the countdown the preview plays muted, but the mic
        // waits for the playhead to move.
        await tester.tap(find.text('Voice'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(VoiceoverPanel.recordButtonKey));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        await tester.pump(const Duration(milliseconds: 100));
        expect(env.engine.previewMuted, isTrue);
        expect(started(), isFalse);

        // Selecting a clip mid-take keeps the Voiceover panel open.
        ProviderScope.containerOf(tester.element(find.byType(ProjectScreen)))
            .read(timelineSelectionControllerProvider(p.id).notifier)
            .select(const AudioSelection(trackId: 'at0', clipId: 'a0'));
        await tester.pump();
        expect(find.byType(VoiceoverPanel), findsOneWidget);

        // Back cancels before the recorder started: the preview is unmuted.
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(seconds: 3));
        expect(env.engine.previewMuted, isFalse);
        expect(started(), isFalse);

        // Take 2: recording starts when the playhead moves, at the playhead,
        // in a folder outside the project's own.
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Voice'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(VoiceoverPanel.recordButtonKey));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        await tester.pump(const Duration(milliseconds: 100));
        expect(started(), isFalse);
        env.engine.emitPosition(250000);
        await tester.pump(const Duration(milliseconds: 100));
        expect(env.voiceRecorder.isRecording, isTrue);
        final path = env.voiceRecorder.lastOutputPath!;
        expect(path, contains('/voiceovers/'));
        expect(path, isNot(contains('/projects/')));

        await tester.tap(find.byKey(VoiceoverPanel.recordButtonKey));
        await tester.pumpAndSettle();
        expect(env.engine.previewMuted, isFalse);
        final voice = env.engine.specs.last.audioTracks
            .expand((t) => t.clips)
            .singleWhere((c) => c.uri.contains('voiceovers'));
        expect(voice.startUs, 250000);
      },
    );
  });
}
