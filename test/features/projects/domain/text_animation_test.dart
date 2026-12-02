import 'dart:convert';

import 'package:cleancut/features/projects/domain/model/clip_animation.dart';
import 'package:cleancut/features/projects/domain/model/text_animation.dart';
import 'package:cleancut/features/projects/domain/model/vec2.dart';
import 'package:flutter_test/flutter_test.dart';

const _s = 1000000;

Map<String, dynamic> _json(Map<String, dynamic> m) =>
    jsonDecode(jsonEncode(m)) as Map<String, dynamic>;

void main() {
  group('TextAnimation', () {
    test('In / Out and Loop are exclusive', () {
      const intro = TextTimedMotion(motion: TextMotion.fade);
      const loop = TextLoopMotion(motion: TextLoop.pulse);
      final withLoop = TextAnimation.none.withIntro(intro).withLoop(loop);
      expect(withLoop.intro, isNull);
      expect(withLoop.loop, loop);
      final back = withLoop.withOutro(intro);
      expect(back.loop, isNull);
      expect(back.outro, intro);
      expect(
        const TextAnimation(intro: intro, loop: loop).validate(),
        contains('loop with in/out'),
      );
    });

    test('In + Out longer than the clip shrink to fill it', () {
      const a = TextAnimation(
        intro: TextTimedMotion(motion: TextMotion.fade, durationUs: 3 * _s),
        outro: TextTimedMotion(motion: TextMotion.fade, durationUs: _s),
      );
      expect(a.playedDurations(2 * _s), (intro: 1500000, outro: 500000));
      expect(a.playedDurations(0), (intro: 0, outro: 0));
    });

    test('block In starts away from rest and lands at rest', () {
      const a = TextAnimation(
        intro: TextTimedMotion(motion: TextMotion.slideLeft),
      );
      final start = a.deltaAt(0, 3 * _s);
      expect(start.dx, AnimationLimits.slideDistance);
      expect(
        a.deltaAt(AnimationLimits.defaultDurationUs, 3 * _s),
        identityDelta,
      );
      expect(a.revealAt(0, 3 * _s), isNull);
    });

    test('bounce and pop start hidden and end exactly at rest', () {
      for (final m in [TextMotion.bounce, TextMotion.pop]) {
        final a = TextAnimation(
          intro: TextTimedMotion(motion: m),
          outro: TextTimedMotion(motion: m),
        );
        expect(a.deltaAt(0, 3 * _s).opacity, 0, reason: '$m in');
        final atRest = a.deltaAt(_s, 3 * _s);
        expect(atRest.dy, closeTo(0, 1e-9), reason: '$m');
        expect(atRest.scale, closeTo(1, 1e-9), reason: '$m');
        expect(a.deltaAt(3 * _s, 3 * _s).opacity, 0, reason: '$m out');
      }
      // Pop overshoots past full size on the way in.
      const pop = TextAnimation(intro: TextTimedMotion(motion: TextMotion.pop));
      final peak = [
        for (var t = 0; t <= 500000; t += 20000) pop.deltaAt(t, 3 * _s).scale,
      ].reduce((a, b) => a > b ? a : b);
      expect(peak, greaterThan(1.05));
    });

    test('typewriter In reveals graphemes linearly with hard steps', () {
      const a = TextAnimation(
        intro: TextTimedMotion(motion: TextMotion.typewriter, durationUs: _s),
      );
      expect(a.revealAt(0, 3 * _s), (
        unit: TextRevealUnit.grapheme,
        lo: 0.0,
        hi: 0.0,
        softness: 0.0,
      ));
      expect(a.revealAt(_s ~/ 2, 3 * _s)!.hi, closeTo(0.5, 1e-9));
      // Done: fully visible.
      expect(a.revealAt(_s, 3 * _s), isNull);
      expect(a.deltaAt(0, 3 * _s), identityDelta);
      expect(a.motionRanges(3 * _s), isEmpty);
      expect(a.revealRanges(3 * _s), [(0, _s)]);
      expect(
        a
            .withOutro(const TextTimedMotion(motion: TextMotion.fade))
            .activeRanges(3 * _s),
        [(0, _s), (2500000, 3 * _s)],
      );
    });

    test('Out reveals erase from the end', () {
      const a = TextAnimation(
        outro: TextTimedMotion(motion: TextMotion.letterFade, durationUs: _s),
      );
      final soft = TextMotion.letterFade.revealSoftness;
      // At the Out start the whole text still shows.
      expect(a.revealAt(2 * _s + 1, 3 * _s)!.hi, closeTo(1 + soft, 1e-5));
      final mid = a.revealAt(2 * _s + _s ~/ 2, 3 * _s)!;
      expect(mid.unit, TextRevealUnit.grapheme);
      expect(mid.hi, closeTo(0.5 * (1 + soft), 1e-9));
      expect(a.revealAt(3 * _s, 3 * _s)!.hi, 0);
      expect(a.revealAt(_s, 3 * _s), isNull);
    });

    test('word and wipe reveals use their units', () {
      const a = TextAnimation(
        intro: TextTimedMotion(motion: TextMotion.wordByWord),
        outro: TextTimedMotion(motion: TextMotion.wipe),
      );
      expect(a.revealAt(0, 3 * _s)!.unit, TextRevealUnit.word);
      expect(a.revealAt(3 * _s, 3 * _s)!.unit, TextRevealUnit.wipe);
      expect(TextMotion.wipe.revealSoftness, greaterThan(0));
    });

    test('reveal motions default to a longer duration', () {
      expect(
        TextMotion.typewriter.defaultDurationUs,
        greaterThan(TextMotion.fade.defaultDurationUs),
      );
    });

    test('loops start each cycle at rest and repeat with the period', () {
      for (final loop in TextLoop.values) {
        final a = TextAnimation(
          loop: TextLoopMotion(motion: loop, periodUs: 800000),
        );
        final d0 = a.deltaAt(0, 5 * _s);
        expect(d0.dx, closeTo(0, 1e-9), reason: '$loop');
        expect(d0.dy, closeTo(0, 1e-9), reason: '$loop');
        expect(d0.rotation, closeTo(0, 1e-9), reason: '$loop');
        expect(d0.scale, closeTo(1, 1e-9), reason: '$loop');
        expect(d0.opacity, closeTo(1, 1e-9), reason: '$loop');
        final a1 = a.deltaAt(300000, 5 * _s);
        final a2 = a.deltaAt(1100000, 5 * _s);
        expect(a2.scale, closeTo(a1.scale, 1e-9), reason: '$loop');
        expect(a2.opacity, closeTo(a1.opacity, 1e-9), reason: '$loop');
        expect(a2.rotation, closeTo(a1.rotation, 1e-9), reason: '$loop');
        expect(a.revealAt(300000, 5 * _s), isNull);
      }
      const loop = TextAnimation(loop: TextLoopMotion(motion: TextLoop.pulse));
      expect(loop.motionRanges(4 * _s), [(0, 4 * _s)]);
      expect(loop.revealRanges(4 * _s), isEmpty);
      expect(
        const TextAnimation(
          loop: TextLoopMotion(motion: TextLoop.swing, periodUs: 100),
        ).validate(),
        contains('loop period out of range'),
      );
    });

    test('applyTo layers motion on the base transform', () {
      const a = TextAnimation(intro: TextTimedMotion(motion: TextMotion.fade));
      const base = (
        position: Vec2(x: 0.2, y: -0.1),
        scale: 1.5,
        rotation: 10.0,
        opacity: 0.8,
      );
      final r = a.applyTo(base, 0, 3 * _s);
      expect(r.opacity, 0);
      expect(r.position, base.position);
      expect(TextAnimation.none.applyTo(base, 0, 3 * _s), base);
    });

    test('split keeps In left, Out right, Loop on both', () {
      const intro = TextTimedMotion(motion: TextMotion.typewriter);
      const outro = TextTimedMotion(motion: TextMotion.fade);
      const a = TextAnimation(intro: intro, outro: outro);
      expect(a.forLeftPart, const TextAnimation(intro: intro));
      expect(a.forRightPart, const TextAnimation(outro: outro));
      const loop = TextAnimation(loop: TextLoopMotion(motion: TextLoop.float));
      expect(loop.forLeftPart, loop);
      expect(loop.forRightPart, loop);
    });

    test('round-trips through JSON', () {
      const a = TextAnimation(
        intro: TextTimedMotion(motion: TextMotion.wipe, durationUs: 1200000),
        outro: TextTimedMotion(motion: TextMotion.pop),
      );
      expect(TextAnimation.fromJson(_json(a.toJson())), a);
      const l = TextAnimation(
        loop: TextLoopMotion(motion: TextLoop.heartbeat, periodUs: 2000000),
      );
      expect(TextAnimation.fromJson(_json(l.toJson())), l);
    });
  });
}
