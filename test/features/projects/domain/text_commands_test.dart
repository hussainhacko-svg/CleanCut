import 'package:cleancut/features/projects/domain/commands/text_commands.dart';
import 'package:cleancut/features/projects/domain/history/edit_command.dart';
import 'package:cleancut/features/projects/domain/history/history.dart';
import 'package:cleancut/features/projects/domain/model/animatable.dart';
import 'package:cleancut/features/projects/domain/model/clip_transform.dart';
import 'package:cleancut/features/projects/domain/model/keyframe.dart';
import 'package:cleancut/features/projects/domain/model/project.dart';
import 'package:cleancut/features/projects/domain/model/text_animation.dart';
import 'package:cleancut/features/projects/domain/model/text_clip.dart';
import 'package:cleancut/features/projects/domain/model/text_font.dart';
import 'package:cleancut/features/projects/domain/model/tracks.dart';
import 'package:cleancut/features/projects/domain/model/vec2.dart';
import 'package:cleancut/features/projects/domain/timeline/snapping.dart';
import 'package:cleancut/features/projects/domain/timeline/text_lookup.dart';
import 'package:cleancut/features/projects/domain/timeline/timeline_selection.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

void main() {
  group('TextFont catalog', () {
    test('contains unique Latin and Arabic fonts with valid metadata', () {
      final ids = TextFont.all.map((f) => f.id).toSet();
      expect(ids.length, TextFont.all.length);
      expect(
        TextFont.inCategory(FontCategory.latin).length,
        greaterThanOrEqualTo(10),
      );
      expect(
        TextFont.inCategory(FontCategory.arabic).length,
        greaterThanOrEqualTo(10),
      );
      for (final f in TextFont.all) {
        expect(f.displayName, isNotEmpty);
        expect(f.flutterFamily, isNotEmpty);
        expect(f.regularAsset, startsWith('assets/fonts/'));
        expect(f.regularAsset, endsWith('.ttf'));
      }
      expect(TextFont.byId('cairo').supportsArabic, isTrue);
      expect(TextFont.byId('unknown_font').id, TextFont.defaultId);
    });

    test('detects Arabic script in pure and mixed text', () {
      expect(TextFont.containsArabic('مرحبا بالعالم'), isTrue);
      expect(TextFont.containsArabic('Hello مرحبا 2026'), isTrue);
      expect(TextFont.containsArabic('Hello World 123'), isFalse);
      expect(TextFont.containsArabic(''), isFalse);
    });
  });

  group('TextClip validation & Project integration', () {
    test(
      'rejects invalid duration, font size, letter spacing, line height',
      () {
        const badStyle = TextStyleSpec(
          fontId: '',
          fontSize: 0.9,
          letterSpacing: 2,
          lineHeight: 0.1,
        );
        expect(badStyle.validate().length, 4);

        const shortClip = TextClip(
          id: 't0',
          text: 'Hi',
          durationUs: minTextDurationUs - 1,
          style: badStyle,
        );
        expect(shortClip.validate().length, 5);
      },
    );

    test('Project duration, clipCount, snapTargets, and validation include '
        'textTracks', () {
      const clipA = TextClip(id: 't1', text: 'First', durationUs: 3000000);
      const clipB = TextClip(id: 't2', text: 'Second', durationUs: 2000000);
      final p = project(mainSeconds: [2]).copyWith(
        textTracks: const [
          TextTrack(
            id: 'tt0',
            items: [
              PlacedTextClip(startUs: 1000000, clip: clipA),
              PlacedTextClip(startUs: 5000000, clip: clipB),
            ],
          ),
        ],
      );
      expect(p.validate(), isEmpty);
      expect(p.durationUs, 7000000);
      expect(p.clipCount, 3);
      expect(snapTargets(p), containsAll([1000000, 4000000, 5000000, 7000000]));

      // Overlapping items on same text track fail validation.
      final overlapping = p.copyWith(
        textTracks: const [
          TextTrack(
            id: 'tt0',
            items: [
              PlacedTextClip(startUs: 0, clip: clipA),
              PlacedTextClip(startUs: 2000000, clip: clipB),
            ],
          ),
        ],
      );
      expect(overlapping.validate(), isNotEmpty);
    });
  });

  group('Text commands', () {
    IdGenerator seq(String prefix) {
      var n = 0;
      return () => '$prefix${n++}';
    }

    test(
      'AddTextCommand reuses free lane and stacks overlapping on new top lane',
      () {
        final ids = seq('t');
        final trackIds = seq('tt');
        var p = project(mainSeconds: [6]);

        p = AddTextCommand(
          text: 'Hello',
          atUs: 0,
          newId: ids,
          newTrackId: trackIds,
        ).apply(p);
        expect(p.textTracks.length, 1);
        expect(p.textTracks[0].items.single.clip.text, 'Hello');

        // Non-overlapping at 3 s reuses the existing lane.
        p = AddTextCommand(
          text: 'مرحبا',
          atUs: 3000000,
          newId: ids,
          newTrackId: trackIds,
        ).apply(p);
        expect(p.textTracks.length, 1);
        expect(p.textTracks[0].items.length, 2);

        // Overlapping at 1 s creates a new frontmost lane at index 0.
        p = AddTextCommand(
          text: 'Top',
          atUs: 1000000,
          newId: ids,
          newTrackId: trackIds,
        ).apply(p);
        expect(p.textTracks.length, 2);
        expect(p.textTracks[0].items.single.clip.text, 'Top');
        expect(p.validate(), isEmpty);
      },
    );

    test(
      'SetTextContentCommand and SetTextStyleCommand coalesce and undo cleanly',
      () {
        var history = History.initial(project(mainSeconds: [4]));
        history = history
            .apply(
              AddTextCommand(
                text: 'A',
                atUs: 0,
                newId: () => 't0',
                newTrackId: () => 'tt0',
              ),
            )
            .seal();

        // Coalesced typing becomes a single undo step.
        history = history
            .apply(const SetTextContentCommand('t0', 'AB'))
            .apply(const SetTextContentCommand('t0', 'ABC'));
        expect(locateTextClip(history.present, 't0')!.clip.text, 'ABC');
        history = history.undo();
        expect(locateTextClip(history.present, 't0')!.clip.text, 'A');

        // Non-coalesced style presets each get their own undo step.
        history = history
            .apply(
              const SetTextStyleCommand(
                't0',
                TextStyleSpec(fontId: 'cairo', bold: true),
                coalesce: false,
              ),
            )
            .apply(
              const SetTextStyleCommand(
                't0',
                TextStyleSpec(fontId: 'amiri', italic: true),
                coalesce: false,
              ),
            );
        expect(
          locateTextClip(history.present, 't0')!.clip.style.fontId,
          'amiri',
        );
        history = history.undo();
        expect(
          locateTextClip(history.present, 't0')!.clip.style.fontId,
          'cairo',
        );
      },
    );

    test('SetTextTransformValuesCommand and ToggleTextKeyframeCommand animate '
        'text', () {
      var p = AddTextCommand(
        text: 'Move',
        atUs: 0,
        newId: () => 't0',
        newTrackId: () => 'tt0',
      ).apply(project(mainSeconds: [5]));

      p = const ToggleTextKeyframeCommand(
        't0',
        TransformProperty.position,
        atUs: 0,
      ).apply(p);
      p = const SetTextTransformValuesCommand(
        't0',
        atUs: 2000000,
        position: Vec2(x: 0.5, y: -0.25),
      ).apply(p);

      final clip = locateTextClip(p, 't0')!.clip;
      expect(
        clip.transform.isAnimatedProperty(TransformProperty.position),
        isTrue,
      );
      expect(clip.keyframeTimesUs(), [0, 2000000]);
      final mid = clip.transform.at(1000000);
      expect(mid.position.x, closeTo(0.25, 1e-6));
      expect(mid.position.y, closeTo(-0.125, 1e-6));
    });

    test(
      'TrimTextCommand shifts keyframes on left trim and clamps at siblings',
      () {
        var p = AddTextCommand(
          text: 'One',
          atUs: 0,
          durationUs: 1000000,
          newId: () => 't0',
          newTrackId: () => 'tt0',
        ).apply(project(mainSeconds: [6]));
        p = AddTextCommand(
          text: 'Two',
          atUs: 2000000,
          newId: () => 't1',
          newTrackId: () => 'tt1',
          transform: ClipTransform(
            opacity: Animatable.keyframed([
              Keyframe(timeUs: 1000000, value: 0.5),
              Keyframe(timeUs: 2000000, value: 1),
            ]),
          ),
        ).apply(p);

        // Left-trim t1 earlier by 2 s clamps against t0's end at 1 s.
        final leftClamp = clampTextTrimStart(
          p.textTracks[0],
          1,
          deltaTimelineUs: -2000000,
        );
        expect(leftClamp.startUs, 1000000);
        expect(leftClamp.durationUs, 4000000);

        // Trim t1 start forward from 2 s to 2.5 s -> keyframes shift by -0.5 s.
        p = const TrimTextCommand(
          't1',
          startUs: 2500000,
          durationUs: 2500000,
        ).apply(p);
        final trimmed = locateTextClip(p, 't1')!;
        expect(trimmed.startUs, 2500000);
        expect(trimmed.clip.keyframeTimesUs(), [500000, 1500000]);

        // Right-trim t0 past t1's start (2.5 s) clamps at 2.5 s.
        final rightClamp = clampTextTrimEnd(
          p.textTracks[0],
          0,
          desiredDurationUs: 5000000,
        );
        expect(rightClamp, 2500000);
      },
    );

    test(
      'MoveTextCommand moves across lanes, prunes empty lanes, and selection '
      'follows',
      () {
        var p = AddTextCommand(
          text: 'A',
          atUs: 0,
          newId: () => 't0',
          newTrackId: () => 'tt0',
        ).apply(project(mainSeconds: [6]));
        p = AddTextCommand(
          text: 'B',
          atUs: 0,
          newId: () => 't1',
          newTrackId: () => 'tt1',
        ).apply(p);

        // t1 is on track 0 (tt1), t0 is on track 1 (tt0).
        const selBefore = TextClipSelection(trackId: 'tt1', clipId: 't1');
        // Move t1 onto track 1 at 3 s -> tt1 becomes empty and is pruned.
        p = const MoveTextCommand(
          't1',
          startUs: 3000000,
          trackIndex: 1,
        ).apply(p);
        expect(p.textTracks.length, 1);
        expect(p.textTracks[0].id, 'tt0');
        expect(
          selBefore.validIn(p),
          const TextClipSelection(trackId: 'tt0', clipId: 't1'),
        );

        // Rejects overlapping move.
        expect(
          () => const MoveTextCommand(
            't1',
            startUs: 500000,
            trackIndex: 0,
          ).apply(p),
          throwsA(isA<InvalidEditException>()),
        );
      },
    );

    test('SplitTextCommand partitions keyframes and enforces min duration', () {
      var p = AddTextCommand(
        text: 'Split me',
        atUs: 1000000,
        durationUs: 4000000,
        newId: () => 't0',
        newTrackId: () => 'tt0',
        transform: ClipTransform(
          opacity: Animatable.keyframed([
            Keyframe(timeUs: 0, value: 0),
            Keyframe(timeUs: 4000000, value: 1),
          ]),
        ),
      ).apply(project(mainSeconds: [6]));

      expect(canSplitTextAt(p, 't0', 1000000), isFalse);
      expect(canSplitTextAt(p, 't0', 1050000), isFalse);
      expect(canSplitTextAt(p, 't0', 3000000), isTrue);

      p = SplitTextCommand('t0', timeUs: 3000000, newId: () => 't1').apply(p);
      final left = locateTextClip(p, 't0')!;
      final right = locateTextClip(p, 't1')!;
      expect(left.startUs, 1000000);
      expect(left.clip.durationUs, 2000000);
      expect(right.startUs, 3000000);
      expect(right.clip.durationUs, 2000000);
      expect(left.clip.transform.at(2000000).opacity, closeTo(0.5, 1e-6));
      expect(right.clip.transform.at(0).opacity, closeTo(0.5, 1e-6));
      expect(right.clip.transform.at(2000000).opacity, closeTo(1.0, 1e-6));
    });

    test(
      'DuplicateTextCommand and DeleteTextCommand work and prune empty tracks',
      () {
        var p = AddTextCommand(
          text: 'Copy me',
          atUs: 0,
          durationUs: 2000000,
          newId: () => 't0',
          newTrackId: () => 'tt0',
        ).apply(project(mainSeconds: [6]));

        p = DuplicateTextCommand('t0', newId: () => 't1').apply(p);
        expect(p.textTracks.single.items.length, 2);
        expect(locateTextClip(p, 't1')!.startUs, 2000000);

        p = const DeleteTextCommand('t0').apply(p);
        expect(p.textTracks.single.items.length, 1);

        p = const DeleteTextCommand('t1').apply(p);
        expect(p.textTracks, isEmpty);
      },
    );

    group('SetTextAnimationCommand', () {
      Project base() => AddTextCommand(
        text: 'Hi',
        atUs: 0,
        durationUs: 2000000,
        newId: () => 't0',
        newTrackId: () => 'tt0',
      ).apply(project(mainSeconds: [6]));

      test('sets, clamps durations and loop period, and undoes', () {
        final p0 = base();
        final history = History.initial(p0).apply(
          const SetTextAnimationCommand(
            't0',
            TextAnimation(
              intro: TextTimedMotion(
                motion: TextMotion.typewriter,
                durationUs: 9000000,
              ),
              outro: TextTimedMotion(motion: TextMotion.fade, durationUs: 1),
            ),
          ),
        );
        final a = locateTextClip(history.present, 't0')!.clip.animation;
        expect(a.intro!.durationUs, 2000000);
        expect(a.outro!.durationUs, 100000);
        expect(history.undo().present, p0);

        final looped = const SetTextAnimationCommand(
          't0',
          TextAnimation(
            loop: TextLoopMotion(motion: TextLoop.pulse, periodUs: 1),
          ),
        ).apply(p0);
        expect(
          locateTextClip(looped, 't0')!.clip.animation.loop!.periodUs,
          TextAnimationLimits.minLoopPeriodUs,
        );
      });

      test('drops In / Out when a Loop is set', () {
        final p = const SetTextAnimationCommand(
          't0',
          TextAnimation(
            intro: TextTimedMotion(motion: TextMotion.fade),
            loop: TextLoopMotion(motion: TextLoop.swing),
          ),
        ).apply(base());
        final a = locateTextClip(p, 't0')!.clip.animation;
        expect(a.intro, isNull);
        expect(a.loop!.motion, TextLoop.swing);
      });

      test('rejects an unknown clip', () {
        expect(
          () => const SetTextAnimationCommand(
            'nope',
            TextAnimation.none,
          ).apply(base()),
          throwsA(isA<InvalidEditException>()),
        );
      });

      test('coalesces only drags', () {
        expect(
          const SetTextAnimationCommand('t0', TextAnimation.none).coalesceKey,
          isNull,
        );
        expect(
          const SetTextAnimationCommand(
            't0',
            TextAnimation.none,
            coalesce: true,
          ).coalesceKey,
          isNotNull,
        );
      });

      test('split keeps In left and Out right; duplicate copies it', () {
        const intro = TextTimedMotion(motion: TextMotion.typewriter);
        const outro = TextTimedMotion(motion: TextMotion.wipe);
        var p = const SetTextAnimationCommand(
          't0',
          TextAnimation(intro: intro, outro: outro),
        ).apply(base());
        p = DuplicateTextCommand('t0', newId: () => 'copy').apply(p);
        expect(
          locateTextClip(p, 'copy')!.clip.animation,
          const TextAnimation(intro: intro, outro: outro),
        );
        p = SplitTextCommand('t0', timeUs: 1000000, newId: () => 't1').apply(p);
        expect(
          locateTextClip(p, 't0')!.clip.animation,
          const TextAnimation(intro: intro),
        );
        expect(
          locateTextClip(p, 't1')!.clip.animation,
          const TextAnimation(outro: outro),
        );
      });
    });
  });
}
