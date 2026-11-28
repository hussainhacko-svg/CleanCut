import 'dart:convert';

import 'package:cleancut/features/projects/data/composition_mapper.dart';
import 'package:cleancut/features/projects/data/project_codec.dart';
import 'package:cleancut/features/projects/domain/commands/clip_commands.dart';
import 'package:cleancut/features/projects/domain/commands/style_commands.dart';
import 'package:cleancut/features/projects/domain/model/clip.dart';
import 'package:cleancut/features/projects/domain/model/clip_animation.dart';
import 'package:cleancut/features/projects/domain/model/clip_transform.dart';
import 'package:cleancut/features/projects/domain/model/project.dart';
import 'package:cleancut/features/projects/domain/model/tracks.dart';
import 'package:cleancut/features/projects/domain/model/vec2.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

const int _s = 1000000;

const ResolvedTransform _rest = (
  position: Vec2.zero,
  scale: 1,
  rotation: 0,
  opacity: 1,
);

void main() {
  group('ClipAnimation phases', () {
    test('Combo clears In and Out, and In/Out clear Combo', () {
      const a = ClipAnimation(
        intro: TimedMotion(motion: ClipMotion.fade),
        outro: TimedMotion(motion: ClipMotion.zoomIn),
      );
      final combo = a.withCombo(ComboMotion.kenBurnsIn);
      expect(combo, const ClipAnimation(combo: ComboMotion.kenBurnsIn));
      final back = combo.withIntro(
        const TimedMotion(motion: ClipMotion.slideLeft),
      );
      expect(back.combo, isNull);
      expect(back.intro?.motion, ClipMotion.slideLeft);
      expect(back.outro, isNull);
      // Setting Out keeps an existing In.
      expect(back.withOutro(null).intro, back.intro);
      expect(a.withIntro(null).outro, a.outro);
    });

    test('none is a no-op at every time', () {
      expect(ClipAnimation.none.isNone, isTrue);
      expect(ClipAnimation.none.applyTo(_rest, 123, 3 * _s), _rest);
      expect(ClipAnimation.none.activeRanges(3 * _s), isEmpty);
    });

    test('In/Out longer than the clip shrink in proportion', () {
      const a = ClipAnimation(
        intro: TimedMotion(motion: ClipMotion.fade, durationUs: 3 * _s),
        outro: TimedMotion(motion: ClipMotion.fade, durationUs: 1 * _s),
      );
      expect(a.playedDurations(2 * _s), (intro: 1500000, outro: 500000));
      expect(a.playedDurations(10 * _s), (intro: 3 * _s, outro: 1 * _s));
      // Zero-length clip: nothing plays.
      expect(a.playedDurations(0), (intro: 0, outro: 0));
      expect(a.deltaAt(0, 0), identityDelta);
      expect(a.activeRanges(0), isEmpty);
    });

    test('active ranges cover the In and Out windows, or the whole clip', () {
      const a = ClipAnimation(
        intro: TimedMotion(motion: ClipMotion.fade),
        outro: TimedMotion(motion: ClipMotion.fade, durationUs: _s),
      );
      expect(a.activeRanges(4 * _s), [(0, 500000), (3 * _s, 4 * _s)]);
      expect(
        const ClipAnimation(combo: ComboMotion.panLeft).activeRanges(4 * _s),
        [(0, 4 * _s)],
      );
    });
  });

  group('In / Out motions', () {
    const d = 4 * _s;

    test('fade In starts transparent and ends opaque; Out the reverse', () {
      const a = ClipAnimation(
        intro: TimedMotion(motion: ClipMotion.fade),
        outro: TimedMotion(motion: ClipMotion.fade),
      );
      expect(a.applyTo(_rest, 0, d).opacity, 0);
      expect(a.applyTo(_rest, 500000, d).opacity, 1);
      expect(a.applyTo(_rest, 2 * _s, d), _rest);
      expect(a.applyTo(_rest, d, d).opacity, closeTo(0, 1e-9));
      final mid = a.applyTo(_rest, 250000, d).opacity;
      expect(mid, inExclusiveRange(0, 1));
    });

    test('slides move in their named direction', () {
      const left = ClipAnimation(
        intro: TimedMotion(motion: ClipMotion.slideLeft),
        outro: TimedMotion(motion: ClipMotion.slideLeft),
      );
      // Enters from the right, leaves to the left.
      expect(left.applyTo(_rest, 0, d).position.x, 2);
      expect(left.applyTo(_rest, d, d).position.x, closeTo(-2, 1e-9));
      const up = ClipAnimation(intro: TimedMotion(motion: ClipMotion.slideUp));
      // y grows downwards: an upward slide enters from below.
      expect(up.applyTo(_rest, 0, d).position.y, 2);
      const down = ClipAnimation(
        outro: TimedMotion(motion: ClipMotion.slideDown),
      );
      expect(down.applyTo(_rest, d, d).position.y, closeTo(2, 1e-9));
    });

    test('zooms grow or shrink the picture', () {
      const zoomIn = ClipAnimation(
        intro: TimedMotion(motion: ClipMotion.zoomIn),
        outro: TimedMotion(motion: ClipMotion.zoomIn),
      );
      expect(zoomIn.applyTo(_rest, 0, d).scale, 0.5);
      expect(zoomIn.applyTo(_rest, d, d).scale, closeTo(1.5, 1e-9));
      const zoomOut = ClipAnimation(
        intro: TimedMotion(motion: ClipMotion.zoomOut),
        outro: TimedMotion(motion: ClipMotion.zoomOut),
      );
      expect(zoomOut.applyTo(_rest, 0, d).scale, 1.5);
      expect(zoomOut.applyTo(_rest, d, d).scale, closeTo(0.5, 1e-9));
    });

    test('spin turns clockwise into and out of rest', () {
      const a = ClipAnimation(
        intro: TimedMotion(motion: ClipMotion.spin),
        outro: TimedMotion(motion: ClipMotion.spin),
      );
      expect(a.applyTo(_rest, 0, d).rotation, -180);
      expect(a.applyTo(_rest, d, d).rotation, closeTo(180, 1e-9));
    });

    test('layers on top of the clip transform', () {
      const base = (
        position: Vec2(x: 0.5, y: -0.25),
        scale: 0.5,
        rotation: 10.0,
        opacity: 0.8,
      );
      const a = ClipAnimation(intro: TimedMotion(motion: ClipMotion.zoomIn));
      final r = a.applyTo(base, 0, d);
      expect(r.position, base.position);
      expect(r.scale, 0.25);
      expect(r.rotation, 10);
      expect(r.opacity, 0.8);
    });
  });

  group('Combo (Ken Burns)', () {
    const d = 3 * _s;

    test('Ken Burns zooms steadily over the whole clip', () {
      const zin = ClipAnimation(combo: ComboMotion.kenBurnsIn);
      expect(zin.applyTo(_rest, 0, d).scale, 1);
      expect(zin.applyTo(_rest, d ~/ 2, d).scale, closeTo(1.075, 1e-9));
      expect(zin.applyTo(_rest, d, d).scale, closeTo(1.15, 1e-9));
      const zout = ClipAnimation(combo: ComboMotion.kenBurnsOut);
      expect(zout.applyTo(_rest, 0, d).scale, closeTo(1.15, 1e-9));
      expect(zout.applyTo(_rest, d, d).scale, closeTo(1, 1e-9));
    });

    test('pans stay inside the enlarged picture margin', () {
      for (final m in [
        ComboMotion.panLeft,
        ComboMotion.panRight,
        ComboMotion.panUp,
        ComboMotion.panDown,
      ]) {
        final a = ClipAnimation(combo: m);
        for (final t in [0, d ~/ 3, d]) {
          final r = a.applyTo(_rest, t, d);
          expect(r.scale, AnimationLimits.panScale);
          expect(
            r.position.x.abs(),
            lessThanOrEqualTo(AnimationLimits.panScale - 1),
          );
          expect(
            r.position.y.abs(),
            lessThanOrEqualTo(AnimationLimits.panScale - 1),
          );
        }
      }
      const left = ClipAnimation(combo: ComboMotion.panLeft);
      expect(
        left.applyTo(_rest, d, d).position.x,
        lessThan(left.applyTo(_rest, 0, d).position.x),
      );
      const up = ClipAnimation(combo: ComboMotion.panUp);
      expect(
        up.applyTo(_rest, d, d).position.y,
        lessThan(up.applyTo(_rest, 0, d).position.y),
      );
    });

    test('rotate drift swings a few degrees', () {
      const a = ClipAnimation(combo: ComboMotion.rotateDrift);
      expect(a.applyTo(_rest, 0, d).rotation, -3);
      expect(a.applyTo(_rest, d, d).rotation, 3);
      expect(a.applyTo(_rest, d, d).scale, AnimationLimits.driftScale);
    });
  });

  group('commands', () {
    Project withClip() => project(mainSeconds: [4]);

    test('SetClipAnimationCommand sets, clamps and clears', () {
      final p = withClip();
      final set = const SetClipAnimationCommand(
        'm0',
        ClipAnimation(
          intro: TimedMotion(motion: ClipMotion.fade, durationUs: 10),
          outro: TimedMotion(motion: ClipMotion.fade, durationUs: 99 * _s),
        ),
      ).apply(p);
      final a = set.mainTrack.clips.single.animation;
      expect(a.intro?.durationUs, AnimationLimits.minDurationUs);
      expect(a.outro?.durationUs, 4 * _s);
      expect(set.validate(), isEmpty);

      final cleared = const SetClipAnimationCommand(
        'm0',
        ClipAnimation.none,
      ).apply(set);
      expect(cleared.mainTrack.clips.single.animation.isNone, isTrue);
    });

    test('a Combo wins over In/Out passed with it', () {
      final p = const SetClipAnimationCommand(
        'm0',
        ClipAnimation(
          intro: TimedMotion(motion: ClipMotion.fade),
          combo: ComboMotion.panLeft,
        ),
      ).apply(withClip());
      expect(
        p.mainTrack.clips.single.animation,
        const ClipAnimation(combo: ComboMotion.panLeft),
      );
    });

    test('coalesces only when asked', () {
      expect(
        const SetClipAnimationCommand('m0', ClipAnimation.none).coalesceKey,
        isNull,
      );
      expect(
        const SetClipAnimationCommand(
          'm0',
          ClipAnimation.none,
          coalesce: true,
        ).coalesceKey,
        isNotNull,
      );
    });

    test('works on overlay clips', () {
      final base = withClip();
      final overlay = Clip.fromMedia(id: 'o1', media: image());
      final p = base.copyWith(
        overlayTracks: [
          LayerTrack(
            id: 't1',
            items: [PlacedClip(startUs: 0, clip: overlay)],
          ),
        ],
      );
      final out = const SetClipAnimationCommand(
        'o1',
        ClipAnimation(combo: ComboMotion.kenBurnsIn),
      ).apply(p);
      expect(
        out.overlayTracks.single.items.single.clip.animation.combo,
        ComboMotion.kenBurnsIn,
      );
    });

    test('split keeps In on the left part and Out on the right', () {
      final p = const SetClipAnimationCommand(
        'm0',
        ClipAnimation(
          intro: TimedMotion(motion: ClipMotion.fade),
          outro: TimedMotion(motion: ClipMotion.zoomIn),
        ),
      ).apply(withClip());
      final split = SplitClipCommand(
        'm0',
        timeUs: 2 * _s,
        newId: sequentialIds(),
      ).apply(p);
      final [left, right] = split.mainTrack.clips;
      expect(left.animation.intro?.motion, ClipMotion.fade);
      expect(left.animation.outro, isNull);
      expect(right.animation.intro, isNull);
      expect(right.animation.outro?.motion, ClipMotion.zoomIn);
    });

    test('split runs a Combo on both parts', () {
      final p = const SetClipAnimationCommand(
        'm0',
        ClipAnimation(combo: ComboMotion.kenBurnsOut),
      ).apply(withClip());
      final split = SplitClipCommand(
        'm0',
        timeUs: 1 * _s,
        newId: sequentialIds(),
      ).apply(p);
      expect(split.mainTrack.clips.map((c) => c.animation.combo), [
        ComboMotion.kenBurnsOut,
        ComboMotion.kenBurnsOut,
      ]);
    });

    test('a trim shorter than In + Out still plays both, shrunk', () {
      final p = const SetClipAnimationCommand(
        'm0',
        ClipAnimation(
          intro: TimedMotion(motion: ClipMotion.fade, durationUs: 2 * _s),
          outro: TimedMotion(motion: ClipMotion.fade, durationUs: 2 * _s),
        ),
      ).apply(withClip());
      final trimmed = const TrimClipCommand(
        'm0',
        sourceInUs: 0,
        sourceOutUs: 1 * _s,
      ).apply(p);
      final clip = trimmed.mainTrack.clips.single;
      expect(trimmed.validate(), isEmpty);
      expect(clip.animation.playedDurations(clip.durationUs), (
        intro: 500000,
        outro: 500000,
      ));
    });

    test('speed change keeps In/Out lengths in timeline time', () {
      final p = const SetClipAnimationCommand(
        'm0',
        ClipAnimation(intro: TimedMotion(motion: ClipMotion.fade)),
      ).apply(withClip());
      final fast = const SetClipSpeedCommand('m0', speed: 2).apply(p);
      final clip = fast.mainTrack.clips.single;
      expect(clip.durationUs, 2 * _s);
      expect(clip.animation.intro?.durationUs, 500000);
    });

    test('duplicate copies the animation', () {
      final p = const SetClipAnimationCommand(
        'm0',
        ClipAnimation(combo: ComboMotion.panUp),
      ).apply(withClip());
      final dup = DuplicateClipCommand('m0', newId: sequentialIds()).apply(p);
      expect(dup.mainTrack.clips.map((c) => c.animation.combo), [
        ComboMotion.panUp,
        ComboMotion.panUp,
      ]);
    });
  });

  group('validation', () {
    test('rejects Combo together with In/Out and too-short phases', () {
      expect(
        const ClipAnimation(
          intro: TimedMotion(motion: ClipMotion.fade),
          combo: ComboMotion.panLeft,
        ).validate(),
        contains('combo with in/out'),
      );
      expect(
        const ClipAnimation(
          outro: TimedMotion(motion: ClipMotion.fade, durationUs: 5),
        ).validate(),
        contains('outro too short'),
      );
    });
  });

  group('serialization', () {
    const codec = ProjectCodec();

    test('round-trips every phase', () {
      final base = project(mainSeconds: [3, 3]);
      final [a, b] = base.mainTrack.clips;
      final p = base.copyWith(
        mainTrack: base.mainTrack.copyWith(
          clips: [
            a.copyWith(
              animation: const ClipAnimation(
                intro: TimedMotion(motion: ClipMotion.spin, durationUs: 700000),
                outro: TimedMotion(motion: ClipMotion.slideDown),
              ),
            ),
            b.copyWith(
              animation: const ClipAnimation(combo: ComboMotion.rotateDrift),
            ),
          ],
        ),
      );
      expect(codec.decode(codec.encode(p)), p);
    });

    test('migrates v6 projects to v7 without an animation', () {
      final json = project(mainSeconds: [2]).toJson()..['schemaVersion'] = 6;
      final clips =
          (json['mainTrack'] as Map<String, dynamic>)['clips'] as List<dynamic>;
      for (final c in clips.cast<Map<String, dynamic>>()) {
        c.remove('animation');
      }
      final decoded = codec.decode(jsonEncode(json));
      expect(decoded.schemaVersion, Project.currentSchemaVersion);
      expect(decoded.mainTrack.clips.single.animation, ClipAnimation.none);
    });
  });

  group('composition mapping', () {
    test('samples every frame across In/Out windows only', () {
      final clip = project(mainSeconds: [4]).mainTrack.clips.single.copyWith(
        animation: const ClipAnimation(
          intro: TimedMotion(motion: ClipMotion.fade),
        ),
      );
      final times = transformSampleTimes(
        clip.transform,
        clip.durationUs,
        30,
        animation: clip.animation,
      );
      expect(times.first, 0);
      expect(times.last, clip.durationUs);
      expect(times, contains(500000));
      // ~15 frames in the 0.5 s In window, nothing between it and the end.
      expect(times.where((t) => t > 500000 && t < clip.durationUs), isEmpty);
      expect(times.where((t) => t < 500000).length, greaterThanOrEqualTo(15));
    });

    test('applies the animation to the engine samples', () {
      final clip = project(mainSeconds: [3]).mainTrack.clips.single.copyWith(
        animation: const ClipAnimation(combo: ComboMotion.kenBurnsIn),
      );
      final spec = clipStyleSpecOf(clip, fps: 30);
      expect(spec.transform.first.scale, 1);
      expect(spec.transform.last.scale, closeTo(1.15, 1e-9));
      expect(spec.transform.length, greaterThan(80));
    });

    test('an unanimated clip still gets a single sample', () {
      final clip = project(mainSeconds: [3]).mainTrack.clips.single;
      expect(clipStyleSpecOf(clip, fps: 30).transform, hasLength(1));
    });
  });
}
