import 'package:cleancut/engine/media_engine.dart';
import 'package:cleancut/features/projects/data/composition_mapper.dart';
import 'package:cleancut/features/projects/domain/model/animatable.dart';
import 'package:cleancut/features/projects/domain/model/canvas_background.dart';
import 'package:cleancut/features/projects/domain/model/clip.dart';
import 'package:cleancut/features/projects/domain/model/clip_style.dart';
import 'package:cleancut/features/projects/domain/model/clip_transform.dart';
import 'package:cleancut/features/projects/domain/model/clip_transition.dart';
import 'package:cleancut/features/projects/domain/model/easing.dart';
import 'package:cleancut/features/projects/domain/model/keyframe.dart';
import 'package:cleancut/features/projects/domain/model/project.dart';
import 'package:cleancut/features/projects/domain/model/project_canvas.dart';
import 'package:cleancut/features/projects/domain/model/speed_curve.dart';
import 'package:cleancut/features/projects/domain/model/text_animation.dart';
import 'package:cleancut/features/projects/domain/model/text_clip.dart';
import 'package:cleancut/features/projects/domain/model/text_effects.dart';
import 'package:cleancut/features/projects/domain/model/tracks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../domain/fixtures.dart';

void main() {
  test('maps main-track clips with their trims in order', () {
    final p = project(mainSeconds: [5, 3]);
    final trimmed = p.copyWith(
      mainTrack: MainTrack(
        clips: [
          p.mainTrack.clips[0].copyWith(sourceInUs: 1000000),
          p.mainTrack.clips[1],
        ],
      ),
    );
    final spec = compositionSpecOf(trimmed);
    expect(spec.clips, hasLength(2));
    final first = spec.clips.first;
    expect(first.kind, SpecMediaKind.video);
    expect(first.sourceInUs, 1000000);
    expect(first.sourceOutUs, 5000000);
    expect(first.sourceDurationUs, trimmed.mainTrack.clips[0].media.durationUs);
  });

  test('stills use their trim end as source length', () {
    final still = Clip.fromMedia(id: 'i', media: image());
    final spec = compositionSpecOf(
      project().copyWith(mainTrack: MainTrack(clips: [still])),
    );
    final clip = spec.clips.single;
    expect(clip.kind, SpecMediaKind.image);
    expect(clip.sourceDurationUs, still.sourceOutUs);
    expect(clip.sourceInUs, 0);
  });

  test('preview size follows the canvas aspect at 720p', () {
    final p = project().copyWith(
      canvas: const ProjectCanvas(aspect: CanvasAspect.portrait9x16, fps: 24),
    );
    final spec = compositionSpecOf(p);
    expect((spec.canvasWidth, spec.canvasHeight), (720, 1280));
    expect(spec.frameRate, 24);
  });

  test('videos carry their speed and keep-pitch setting', () {
    final p = project(mainSeconds: [4]);
    final fast = p.copyWith(
      mainTrack: MainTrack(
        clips: [p.mainTrack.clips.single.copyWith(speed: 2, keepPitch: false)],
      ),
    );
    final clip = compositionSpecOf(fast).clips.single;
    expect(clip.speed, 2);
    expect(clip.keepPitch, isFalse);
    expect((clip.sourceInUs, clip.sourceOutUs), (0, 4000000));
  });

  test('a sped-up still shows for its timeline length at speed 1', () {
    final still = Clip.fromMedia(
      id: 'i',
      media: image(),
    ).copyWith(sourceInUs: 1000000, sourceOutUs: 5000000, speed: 2);
    final clip = compositionSpecOf(
      project().copyWith(mainTrack: MainTrack(clips: [still])),
    ).clips.single;
    expect(clip.speed, 1);
    expect((clip.sourceInUs, clip.sourceOutUs), (0, 2000000));
    expect(clip.sourceDurationUs, 2000000);
  });

  test('a curved video sends its steps; constant speed sends none', () {
    final p = project(mainSeconds: [4, 2]);
    final curved = p.copyWith(
      mainTrack: MainTrack(
        clips: [
          p.mainTrack.clips[0].copyWith(
            sourceInUs: 1000000,
            speedCurve: SpeedCurvePreset.hero.curve,
          ),
          p.mainTrack.clips[1],
        ],
      ),
    );
    final [a, b] = compositionSpecOf(curved).clips;
    expect(a.speedSteps, hasLength(SpeedCurve.stepCount));
    // Steps are measured from the trim start, over the trimmed 3 s.
    expect(a.speedSteps.first.startUs, 0);
    expect(a.speedSteps.last.startUs, lessThan(3000000));
    expect(
      a.speedSteps.map((s) => s.speed),
      SpeedCurvePreset.hero.curve.stepSpeeds,
    );
    expect(b.speedSteps, isEmpty);
  });

  test('a curved still shows for its timeline length, without steps', () {
    final still = Clip.fromMedia(
      id: 'i',
      media: image(),
    ).copyWith(speedCurve: SpeedCurvePreset.bullet.curve);
    final clip = compositionSpecOf(
      project().copyWith(mainTrack: MainTrack(clips: [still])),
    ).clips.single;
    expect(clip.speedSteps, isEmpty);
    expect(clip.sourceOutUs, still.durationUs);
  });

  test('an empty project maps to no clips', () {
    expect(compositionSpecOf(project()).clips, isEmpty);
  });

  group('looks (Phase 5)', () {
    Project withFirst(Clip Function(Clip) update) {
      final p = project(mainSeconds: [2]);
      return p.copyWith(
        mainTrack: MainTrack(clips: [update(p.mainTrack.clips.single)]),
      );
    }

    test('a default clip maps to no crop, no border and one identity '
        'sample', () {
      final style = compositionSpecOf(project(mainSeconds: [2]))
          .clips
          .single
          .style;
      expect(style.fitMode, SpecFitMode.fit);
      expect(
        [style.cropLeft, style.cropTop, style.cropRight, style.cropBottom],
        [0, 0, 1, 1],
      );
      expect(style.borderWidth, 0);
      expect(style.borderRadius, 0);
      final sample = style.transform.single;
      expect(sample.timeUs, 0);
      expect(
        [sample.x, sample.y, sample.scale, sample.rotation, sample.opacity],
        [0, 0, 1, 0, 1],
      );
    });

    test('fit, crop, flips and border are passed through', () {
      final p = withFirst(
        (c) => c.copyWith(
          fitMode: FitMode.stretch,
          crop: const CropRect(left: 0.1, top: 0.2, right: 0.7, bottom: 0.9),
          border: const ClipBorder(width: 0.02, argb: 0xFF00FF00, radius: 0.3),
          transform: const ClipTransform(flipX: true),
        ),
      );
      final style = compositionSpecOf(p).clips.single.style;
      expect(style.fitMode, SpecFitMode.stretch);
      expect(
        [style.cropLeft, style.cropTop, style.cropRight, style.cropBottom],
        [0.1, 0.2, 0.7, 0.9],
      );
      expect(style.flipX, isTrue);
      expect(style.flipY, isFalse);
      expect(style.borderWidth, 0.02);
      expect(style.borderArgb, 0xFF00FF00);
      expect(style.borderRadius, 0.3);
    });

    test('keyframes sample per frame on eased spans, not flat/linear ones', () {
      final p = withFirst(
        (c) => c.copyWith(
          transform: ClipTransform(
            scale: Animatable.keyframed([
              Keyframe(timeUs: 0, value: 1, easing: Easing.easeInOut),
              Keyframe(timeUs: 1010000, value: 3),
            ]),
          ),
        ),
      );
      final samples = compositionSpecOf(p).clips.single.style.transform;
      final times = [for (final s in samples) s.timeUs];
      expect(times.first, 0);
      expect(times, contains(1010000));
      expect(times.last, 2000000);
      expect(times, orderedEquals([...times]..sort()));
      // 31 frame times across the eased span [0, 1.01 s), the keyframe, and
      // the clip end (no redundant frames on the flat tail).
      expect(times.length, 33);
      final atKeyframe = samples.firstWhere((s) => s.timeUs == 1010000);
      expect(atKeyframe.scale, 3);
      // Eased, not linear: a quarter of the way in is below a quarter.
      final quarter = samples.firstWhere((s) => s.timeUs >= 250000);
      expect(quarter.scale, lessThan(1 + 2 * quarter.timeUs / 1010000));
    });

    test('linear keyframes emit only endpoints and keyframe times', () {
      final t = ClipTransform(
        scale: Animatable.keyframed([
          Keyframe(timeUs: 1000000, value: 1),
          Keyframe(timeUs: 5000000, value: 2),
        ]),
      );
      expect(transformSampleTimes(t, 600000000, 60), [
        0,
        1000000,
        5000000,
        600000000,
      ]);
    });

    test('huge fps is clamped instead of looping forever', () {
      final t = ClipTransform(
        scale: Animatable.keyframed([
          Keyframe(timeUs: 0, value: 1, easing: Easing.easeInOut),
          Keyframe(timeUs: 100000, value: 2),
        ]),
      );
      final times = transformSampleTimes(t, 100000, 10000000);
      expect(times.first, 0);
      expect(times.last, 100000);
      // 240 fps cap => ~25 samples for 0.1 s.
      expect(times.length, lessThan(30));
    });

    test('sample times ignore keyframes past the clip end', () {
      final t = ClipTransform(
        opacity: Animatable.keyframed([Keyframe(timeUs: 9000000, value: 1)]),
      );
      expect(transformSampleTimes(t, 100000, 30).last, 100000);
      expect(transformSampleTimes(const ClipTransform(), 100000, 30), [0]);
    });

    test('every background kind maps', () {
      BackgroundSpec map(CanvasBackground b) => compositionSpecOf(
        project().copyWith(canvas: ProjectCanvas(background: b)),
      ).background;

      final color = map(const CanvasBackground.color(argb: 0xFF123456));
      expect(color.kind, SpecBackgroundKind.color);
      expect(color.argb, 0xFF123456);

      final gradient = map(
        const CanvasBackground.gradient(
          startArgb: 1,
          endArgb: 2,
          angleDegrees: 45,
        ),
      );
      expect(gradient.kind, SpecBackgroundKind.gradient);
      expect([gradient.argb, gradient.endArgb], [1, 2]);
      expect(gradient.angleDegrees, 45);

      final blur = map(const CanvasBackground.blur(amount: 0.75));
      expect(blur.kind, SpecBackgroundKind.blur);
      expect(blur.blur, 0.75);

      final image = map(
        const CanvasBackground.image(uri: 'content://bg', blur: 0.5),
      );
      expect(image.kind, SpecBackgroundKind.image);
      expect(image.imageUri, 'content://bg');
      expect(image.blur, 0.5);
    });

    test('uncroppedClipId renders that clip full-frame fitted, keeping flip '
        'and rotation', () {
      final p = withFirst(
        (c) => c.copyWith(
          fitMode: FitMode.fill,
          crop: const CropRect(left: 0.2, top: 0.2, right: 0.8, bottom: 0.8),
          border: const ClipBorder(width: 0.02, radius: 0.3),
          transform: const ClipTransform(
            flipX: true,
            rotation: Animatable<double>.constant(45),
            scale: Animatable<double>.constant(2),
            opacity: Animatable<double>.constant(0.5),
          ),
        ),
      );
      final clipId = p.mainTrack.clips.single.id;
      final style = compositionSpecOf(
        p,
        uncroppedClipId: clipId,
      ).clips.single.style;
      expect(style.fitMode, SpecFitMode.fit);
      expect(
        [style.cropLeft, style.cropTop, style.cropRight, style.cropBottom],
        [0, 0, 1, 1],
      );
      expect(style.borderWidth, 0);
      expect(style.borderRadius, 0);
      expect(style.flipX, isTrue);
      expect(style.transform.single.rotation, 45);
      expect(style.transform.single.scale, 1);
      expect(style.transform.single.opacity, 1);
    });
  });

  group('transitions (Phase 6C)', () {
    test('maps every TransitionType and caps effective overlap duration', () {
      for (final type in TransitionType.values) {
        final base = project(mainSeconds: [1, 4]);
        final p = base.copyWith(
          mainTrack: base.mainTrack.copyWith(
            transitions: {
              'm0': ClipTransition(type: type, durationUs: 1200000),
            },
          ),
        );
        final spec = compositionSpecOf(p);
        final tr = spec.clips.first.transitionOut;
        expect(tr, isNotNull);
        expect(tr!.type, specTransitionTypeOf(type));
        // Capped at half of the shorter 1 s clip = 0.5 s.
        expect(tr.durationUs, 500000);
        // Last clip never carries an outgoing transition.
        expect(spec.clips.last.transitionOut, isNull);
      }
    });

    test('hard cuts map to null transitionOut', () {
      final spec = compositionSpecOf(project(mainSeconds: [2, 2]));
      expect(spec.clips[0].transitionOut, isNull);
      expect(spec.clips[1].transitionOut, isNull);
    });
  });

  group('overlays (Phase 7A)', () {
    test('maps overlayTracks in order with muted flag and uncroppedClipId', () {
      final overlay =
          Clip.fromMedia(
            id: 'ov0',
            media: video(seconds: 4, uri: 'content://ov/1'),
          ).copyWith(
            muted: true,
            crop: const CropRect(left: 0.2, top: 0.2, right: 0.8, bottom: 0.8),
            transform: const ClipTransform(
              scale: Animatable<double>.constant(0.5),
              opacity: Animatable<double>.constant(0.7),
            ),
          );
      final p = project(mainSeconds: [6]).copyWith(
        overlayTracks: [
          LayerTrack(
            id: 't0',
            items: [PlacedClip(startUs: 1500000, clip: overlay)],
          ),
        ],
      );

      final spec = compositionSpecOf(p);
      expect(spec.overlayTracks, hasLength(1));
      final placed = spec.overlayTracks.single.clips.single;
      expect(placed.startUs, 1500000);
      expect(placed.clip.muted, isTrue);
      expect(placed.clip.style.transform.single.scale, 0.5);
      expect(placed.clip.style.transform.single.opacity, 0.7);

      // uncroppedClipId also applies to overlay clips while Crop is open.
      final uncropped = compositionSpecOf(
        p,
        uncroppedClipId: 'ov0',
      ).overlayTracks.single.clips.single.clip.style;
      expect(
        [
          uncropped.cropLeft,
          uncropped.cropTop,
          uncropped.cropRight,
          uncropped.cropBottom,
        ],
        [0, 0, 1, 1],
      );
      expect(uncropped.transform.single.scale, 1);
      expect(uncropped.transform.single.opacity, 1);
    });
  });

  group('text tracks (Phase 8A)', () {
    test(
      'maps text tracks with resolved font assets and keyframed transform',
      () {
        final base = project(mainSeconds: [6]);
        final p = base.copyWith(
          textTracks: [
            TextTrack(
              id: 'tt0',
              items: [
                PlacedTextClip(
                  startUs: 1000000,
                  clip: TextClip(
                    id: 't0',
                    text: 'مرحبا',
                    durationUs: 3000000,
                    style: const TextStyleSpec(
                      fontId: 'tajawal',
                      fontSize: 0.1,
                      colorArgb: 0xFFFFD166,
                      bold: true,
                      alignment: TextAlignment.right,
                    ),
                    transform: ClipTransform(
                      opacity: Animatable.keyframed([
                        Keyframe(timeUs: 0, value: 0),
                        Keyframe(timeUs: 3000000, value: 1),
                      ]),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );

        final spec = compositionSpecOf(p);
        expect(spec.textTracks, hasLength(1));
        final mapped = spec.textTracks.single.clips.single;
        expect(mapped.startUs, 1000000);
        expect(mapped.durationUs, 3000000);
        expect(mapped.text, 'مرحبا');
        expect(mapped.fontId, 'tajawal');
        expect(mapped.fontAsset, 'assets/fonts/tajawal_regular.ttf');
        expect(mapped.boldFontAsset, 'assets/fonts/tajawal_bold.ttf');
        expect(mapped.isVariableFont, isFalse);
        expect(mapped.alignment, SpecTextAlignment.right);
        expect(mapped.transform.first.opacity, 0);
        expect(mapped.transform.last.opacity, 1);
        expect(mapped.gradientStartArgb, isNull);
        expect(mapped.strokes, isEmpty);
        expect(mapped.shadows, isEmpty);
        expect(mapped.boxColorArgb, isNull);
      },
    );

    test('maps 8B gradient, strokes, shadows and background box', () {
      const clip = TextClip(
        id: 't0',
        text: 'Hi',
        durationUs: 1000000,
        style: TextStyleSpec(
          gradient: TextGradient(
            startArgb: 0xFF111111,
            endArgb: 0xFF222222,
            angleDegrees: 45,
          ),
          strokes: [
            TextStroke(width: 0.1),
            TextStroke(colorArgb: 0xFFFFFFFF, width: 0.05),
          ],
          shadows: [
            TextShadow(
              colorArgb: 0x80000000,
              distance: 0.2,
              angleDegrees: 90,
              blur: 0.3,
            ),
          ],
          background: TextBackground(
            colorArgb: 0xCC123456,
            padding: 0.4,
            cornerRadius: 0.5,
          ),
        ),
      );
      final mapped = textClipSpecOf(clip, startUs: 0, fps: 30);
      expect(mapped.gradientStartArgb, 0xFF111111);
      expect(mapped.gradientEndArgb, 0xFF222222);
      expect(mapped.gradientAngleDegrees, 45);
      expect(
        [for (final s in mapped.strokes) (s.colorArgb, s.width)],
        [(0xFF000000, 0.1), (0xFFFFFFFF, 0.05)],
      );
      final shadow = mapped.shadows.single;
      expect(
        (shadow.colorArgb, shadow.distance, shadow.angleDegrees, shadow.blur),
        (0x80000000, 0.2, 90.0, 0.3),
      );
      expect(mapped.boxColorArgb, 0xCC123456);
      expect(mapped.boxPadding, 0.4);
      expect(mapped.boxCornerRadius, 0.5);
    });

    test('maps text block motion into transform samples (Phase 8C)', () {
      const clip = TextClip(
        id: 't0',
        text: 'Hi',
        durationUs: 2000000,
        animation: TextAnimation(
          intro: TextTimedMotion(motion: TextMotion.fade),
        ),
      );
      final mapped = textClipSpecOf(clip, startUs: 0, fps: 30);
      expect(mapped.transform.first.opacity, 0);
      expect(mapped.transform.length, greaterThan(10));
      final rest = mapped.transform.firstWhere((t) => t.timeUs == 500000);
      expect(rest.opacity, 1);
      expect(mapped.reveal, isEmpty);
    });

    test('maps text reveals to per-frame windows in their ranges only', () {
      const clip = TextClip(
        id: 't0',
        text: 'Hi',
        durationUs: 3000000,
        animation: TextAnimation(
          intro: TextTimedMotion(
            motion: TextMotion.typewriter,
            durationUs: 1000000,
          ),
          outro: TextTimedMotion(motion: TextMotion.wordByWord),
        ),
      );
      final mapped = textClipSpecOf(clip, startUs: 0, fps: 30);
      // No per-frame transform samples for reveals.
      expect(mapped.transform, hasLength(1));
      final r = mapped.reveal;
      expect(
        r.every((x) => x.timeUs <= 1000000 || x.timeUs >= 2500000),
        isTrue,
      );
      expect(r.first.timeUs, 0);
      expect(r.first.unit, SpecRevealUnit.grapheme);
      expect(r.first.hi, 0);
      // Range ends are fully open, so the engine never holds a partial
      // reveal between the In and the Out.
      final inEnd = r.firstWhere((x) => x.timeUs == 1000000);
      expect(inEnd.hi, 1);
      final outStart = r.firstWhere((x) => x.timeUs == 2500000);
      expect(outStart.unit, SpecRevealUnit.word);
      expect(outStart.hi, 1);
      expect(r.last.timeUs, 3000000);
      expect(r.last.hi, 0);
      final mid = r.firstWhere((x) => (x.timeUs - 500000).abs() < 34000);
      expect(mid.hi, closeTo(0.5, 0.04));
    });

    test('maps a text loop to whole-clip transform samples', () {
      const clip = TextClip(
        id: 't0',
        text: 'Hi',
        durationUs: 2000000,
        animation: TextAnimation(loop: TextLoopMotion(motion: TextLoop.pulse)),
      );
      final mapped = textClipSpecOf(clip, startUs: 0, fps: 30);
      expect(mapped.transform.length, greaterThan(55));
      expect(mapped.reveal, isEmpty);
      final peak = mapped.transform
          .map((t) => t.scale)
          .reduce((a, b) => a > b ? a : b);
      expect(peak, closeTo(1.08, 0.005));
    });

    test('a reveal In ending past mid-clip still ends fully open', () {
      const clip = TextClip(
        id: 't0',
        text: 'Hi',
        durationUs: 600000,
        animation: TextAnimation(
          intro: TextTimedMotion(
            motion: TextMotion.typewriter,
            durationUs: 400000,
          ),
        ),
      );
      final r = textClipSpecOf(clip, startUs: 0, fps: 30).reveal;
      expect(r.last.timeUs, 400000);
      expect(r.last.hi, greaterThanOrEqualTo(1));
    });

    test('a reveal Out starting before mid-clip starts fully open', () {
      const clip = TextClip(
        id: 't0',
        text: 'Hi',
        durationUs: 600000,
        animation: TextAnimation(
          outro: TextTimedMotion(
            motion: TextMotion.typewriter,
            durationUs: 400000,
          ),
        ),
      );
      final r = textClipSpecOf(clip, startUs: 0, fps: 30).reveal;
      expect(r.first.timeUs, 200000);
      expect(r.first.hi, greaterThanOrEqualTo(1));
    });

    test('where a reveal In meets a block Out the reveal ends open', () {
      const clip = TextClip(
        id: 't0',
        text: 'Hi',
        durationUs: 600000,
        animation: TextAnimation(
          intro: TextTimedMotion(
            motion: TextMotion.wordByWord,
            durationUs: 400000,
          ),
          outro: TextTimedMotion(motion: TextMotion.fade, durationUs: 200000),
        ),
      );
      final r = textClipSpecOf(clip, startUs: 0, fps: 30).reveal;
      expect(r.last.timeUs, 400000);
      expect(r.last.hi, greaterThanOrEqualTo(1));
    });

    test('meeting In and Out with different reveal units emit an Out start '
        'sample even when Out is shorter than one frame', () {
      // 0.1 s clip with 4:1 In/Out -> playedDurations = (80 ms, 20 ms), where
      // Out (20 ms) is shorter than one 30 fps frame (33.3 ms).
      const clip = TextClip(
        id: 't0',
        text: 'Hi',
        durationUs: 100000,
        animation: TextAnimation(
          intro: TextTimedMotion(
            motion: TextMotion.typewriter,
            durationUs: 400000,
          ),
          outro: TextTimedMotion(motion: TextMotion.wipe, durationUs: 100000),
        ),
      );
      final r = textClipSpecOf(clip, startUs: 0, fps: 30).reveal;
      final inEnd = r.firstWhere((x) => x.timeUs == 80000);
      expect(inEnd.unit, SpecRevealUnit.grapheme);
      expect(inEnd.hi, 1);
      final outStart = r.firstWhere((x) => x.timeUs == 80001);
      expect(outStart.unit, SpecRevealUnit.wipe);
      expect(outStart.hi, closeTo(1 + TextMotion.wipe.revealSoftness, 1e-3));
      expect(r.last.timeUs, 100000);
      expect(r.last.unit, SpecRevealUnit.wipe);
      expect(r.last.hi, 0);
    });
  });
}
