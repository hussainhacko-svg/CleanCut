import 'dart:math' as math;

import 'package:cleancut/engine/media_engine.dart';
import 'package:cleancut/features/projects/domain/model/animatable.dart';
import 'package:cleancut/features/projects/domain/model/canvas_background.dart';
import 'package:cleancut/features/projects/domain/model/clip.dart';
import 'package:cleancut/features/projects/domain/model/clip_animation.dart';
import 'package:cleancut/features/projects/domain/model/clip_effects.dart';
import 'package:cleancut/features/projects/domain/model/clip_style.dart';
import 'package:cleancut/features/projects/domain/model/clip_transform.dart';
import 'package:cleancut/features/projects/domain/model/clip_transition.dart';
import 'package:cleancut/features/projects/domain/model/keyframe.dart';
import 'package:cleancut/features/projects/domain/model/media_ref.dart';
import 'package:cleancut/features/projects/domain/model/project.dart';
import 'package:cleancut/features/projects/domain/model/speed_curve.dart';
import 'package:cleancut/features/projects/domain/model/text_animation.dart';
import 'package:cleancut/features/projects/domain/model/text_clip.dart';
import 'package:cleancut/features/projects/domain/model/text_font.dart';
import 'package:cleancut/features/projects/domain/model/time.dart';
import 'package:cleancut/features/projects/domain/model/vec2.dart';

/// Short side of the preview surface in pixels. Export renders at the
/// canvas resolution instead; preview stays light for smooth scrubbing.
const int previewShortSidePx = 720;

/// Maps a project's main track to the engine's [CompositionSpec].
///
/// Covers trims, constant speed and speed curves (Flow), stills, the
/// canvas size and background, and each clip's fit, crop, transform
/// (keyframes sampled at the canvas frame rate) and border.
///
/// When [uncroppedClipId] is set (while the Crop panel is open), that clip
/// renders uncropped and fitted (preserving its flip and rotation) so the
/// on-preview crop handles sit over the whole source frame.
CompositionSpec compositionSpecOf(
  Project project, {
  int shortSidePx = previewShortSidePx,
  String? uncroppedClipId,
}) {
  final size = project.canvas.aspect.pixelSize(shortSidePx);
  final fps = project.canvas.fps;
  ClipStyleSpec styleOf(Clip clip) {
    if (uncroppedClipId == null || clip.id != uncroppedClipId) {
      return clipStyleSpecOf(clip, fps: fps);
    }
    return clipStyleSpecOf(
      clip.copyWith(
        fitMode: FitMode.fit,
        crop: CropRect.full,
        border: const ClipBorder(),
        mask: null,
        transform: clip.transform.copyWith(
          position: const Animatable.constant(Vec2.zero),
          scale: const Animatable.constant(1),
          opacity: const Animatable.constant(1),
        ),
      ),
      fps: fps,
    );
  }

  TransitionSpec? transitionOutOf(int index) {
    final t = project.mainTrack.transitionAfter(index);
    if (t == null) return null;
    final overlapUs = project.mainTrack.overlapAfter(index);
    if (overlapUs <= 0) return null;
    return TransitionSpec(
      type: specTransitionTypeOf(t.type),
      durationUs: overlapUs,
    );
  }

  ClipSpec clipSpecOf(
    Clip clip, {
    TransitionSpec? transitionOut,
    bool forceMuted = false,
  }) {
    if (clip.media.kind == MediaKind.image) {
      // A still has no source timeline: it simply shows for its length
      // on the timeline, which already includes its speed.
      return ClipSpec(
        uri: clip.media.uri,
        kind: SpecMediaKind.image,
        sourceDurationUs: clip.durationUs,
        sourceInUs: 0,
        sourceOutUs: clip.durationUs,
        speed: 1,
        keepPitch: true,
        speedSteps: const [],
        style: styleOf(clip),
        transitionOut: transitionOut,
        muted: clip.muted,
      );
    }
    final muted = forceMuted || clip.muted;
    return ClipSpec(
      uri: clip.media.uri,
      kind: SpecMediaKind.video,
      sourceDurationUs: clip.media.durationUs ?? clip.sourceOutUs,
      sourceInUs: clip.sourceInUs,
      sourceOutUs: clip.sourceOutUs,
      speed: clip.speed,
      keepPitch: clip.keepPitch,
      speedSteps: [
        for (final step
            in clip.speedCurve?.steps(clip.sourceDurationUs) ??
                const <SpeedStep>[])
          SpeedStepSpec(startUs: step.startUs, speed: step.speed),
      ],
      style: styleOf(clip),
      transitionOut: transitionOut,
      muted: muted,
      audioEnvelope: audioEnvelopeSpecOf(
        clip.volume,
        fadeInUs: clip.fadeInUs,
        fadeOutUs: clip.fadeOutUs,
        durationUs: clip.durationUs,
        fps: fps,
      ),
    );
  }

  return CompositionSpec(
    clips: [
      for (final (i, clip) in project.mainTrack.clips.indexed)
        clipSpecOf(
          clip,
          transitionOut: transitionOutOf(i),
          forceMuted: project.mainTrack.muted,
        ),
    ],
    canvasWidth: size.width,
    canvasHeight: size.height,
    frameRate: fps,
    background: backgroundSpecOf(project.canvas.background),
    overlayTracks: [
      for (final track in project.overlayTracks)
        if (track.items.isNotEmpty)
          OverlayTrackSpec(
            clips: [
              for (final item in track.items)
                PlacedClipSpec(
                  startUs: item.startUs,
                  clip: clipSpecOf(item.clip),
                ),
            ],
          ),
    ],
    textTracks: [
      for (final track in project.textTracks)
        if (track.items.isNotEmpty)
          TextTrackSpec(
            clips: [
              for (final item in track.items)
                textClipSpecOf(item.clip, startUs: item.startUs, fps: fps),
            ],
          ),
    ],
    audioTracks: [
      for (final track in project.audioTracks)
        if (track.items.isNotEmpty)
          AudioTrackSpec(
            clips: [
              for (final item in track.items)
                AudioClipSpec(
                  startUs: item.startUs,
                  uri: item.clip.media.uri,
                  sourceDurationUs:
                      item.clip.media.durationUs ?? item.clip.sourceOutUs,
                  sourceInUs: item.clip.sourceInUs,
                  sourceOutUs: item.clip.sourceOutUs,
                  speed: item.clip.speed,
                  keepPitch: item.clip.keepPitch,
                  muted: item.clip.muted,
                  envelope: audioEnvelopeSpecOf(
                    item.clip.volume,
                    fadeInUs: item.clip.fadeInUs,
                    fadeOutUs: item.clip.fadeOutUs,
                    durationUs: item.clip.durationUs,
                    fps: fps,
                  ),
                ),
            ],
          ),
    ],
  );
}

/// Samples per second for an eased volume segment.
const _easedVolumeSamplesPerSecond = 20;

/// Samples a clip's [volume] curve and effective fades into an
/// [AudioEnvelopeSpec] (Phase 9).
AudioEnvelopeSpec audioEnvelopeSpecOf(
  Animatable<double> volume, {
  required int fadeInUs,
  required int fadeOutUs,
  required int durationUs,
  required int fps,
}) {
  final (effIn, effOut) = VolumeLimits.effectiveFades(
    fadeInUs,
    fadeOutUs,
    durationUs,
  );
  final List<VolumeSampleSpec> samples;
  switch (volume) {
    case ConstantAnimatable<double>(:final value):
      samples = [VolumeSampleSpec(timeUs: 0, gain: value)];
    case KeyframedAnimatable<double>(:final keyframes):
      final times = <int>{
        for (final k in keyframes) k.timeUs,
        if (durationUs > 0) durationUs,
      };
      // The engine interpolates linearly between samples, so a linear
      // segment needs only its keyframes; an eased one is sampled at most
      // [_easedVolumeSamplesPerSecond] times a second (never finer than a
      // frame), which keeps long clips from sending thousands of samples.
      final frameUs = fps > 0 ? (Micros.perSecond / fps).round() : 1;
      final stepUs = math.max(
        math.max(1, frameUs),
        Micros.perSecond ~/ _easedVolumeSamplesPerSecond,
      );
      for (var i = 0; i < keyframes.length - 1; i++) {
        final from = keyframes[i];
        if (from.easing.isLinear) continue;
        final to = keyframes[i + 1];
        final end = durationUs > 0
            ? math.min(to.timeUs, durationUs)
            : to.timeUs;
        for (var t = from.timeUs + stepUs; t < end; t += stepUs) {
          times.add(t);
        }
      }
      final sorted = times.where((t) => t >= 0).toList()..sort();
      samples = [
        for (final t in sorted)
          VolumeSampleSpec(timeUs: t, gain: volume.valueAt(t, lerpDouble)),
      ];
  }
  return AudioEnvelopeSpec(
    volumeSamples: samples,
    fadeInUs: effIn,
    fadeOutUs: effOut,
  );
}

/// Maps a placed domain [TextClip] to its Pigeon [TextClipSpec].
TextClipSpec textClipSpecOf(
  TextClip clip, {
  required int startUs,
  required int fps,
}) {
  final style = clip.style;
  final font = TextFont.byId(style.fontId);
  return TextClipSpec(
    startUs: startUs,
    durationUs: clip.durationUs,
    text: clip.text,
    fontId: font.id,
    fontAsset: font.regularAsset,
    boldFontAsset: font.boldAsset,
    isVariableFont: font.isVariable,
    fontSize: style.fontSize,
    colorArgb: style.colorArgb,
    bold: style.bold,
    italic: style.italic,
    underline: style.underline,
    alignment: switch (style.alignment) {
      TextAlignment.left => SpecTextAlignment.left,
      TextAlignment.center => SpecTextAlignment.center,
      TextAlignment.right => SpecTextAlignment.right,
    },
    letterSpacing: style.letterSpacing,
    lineHeight: style.lineHeight,
    gradientStartArgb: style.gradient?.startArgb,
    gradientEndArgb: style.gradient?.endArgb,
    gradientAngleDegrees: style.gradient?.angleDegrees ?? 0,
    strokes: [
      for (final s in style.strokes)
        TextStrokeSpec(colorArgb: s.colorArgb, width: s.width),
    ],
    shadows: [
      for (final s in style.shadows)
        TextShadowSpec(
          colorArgb: s.colorArgb,
          distance: s.distance,
          angleDegrees: s.angleDegrees,
          blur: s.blur,
        ),
    ],
    boxColorArgb: style.background?.colorArgb,
    boxPadding: style.background?.padding ?? 0,
    boxCornerRadius: style.background?.cornerRadius ?? 0,
    transform: [
      for (final t in transformSampleTimes(
        clip.transform,
        clip.durationUs,
        fps,
        extraRanges: clip.animation.motionRanges(clip.durationUs),
      ))
        _sample(
          t,
          clip.animation.applyTo(clip.transform.at(t), t, clip.durationUs),
          0,
        ),
    ],
    reveal: textRevealSamples(clip.animation, clip.durationUs, fps),
  );
}

/// Maps a domain [TransitionType] to its Pigeon [SpecTransitionType].
SpecTransitionType specTransitionTypeOf(TransitionType type) => switch (type) {
  TransitionType.dissolve => SpecTransitionType.dissolve,
  TransitionType.fadeBlack => SpecTransitionType.fadeBlack,
  TransitionType.fadeWhite => SpecTransitionType.fadeWhite,
  TransitionType.circle => SpecTransitionType.circle,
  TransitionType.slideLeft => SpecTransitionType.slideLeft,
  TransitionType.slideRight => SpecTransitionType.slideRight,
  TransitionType.slideUp => SpecTransitionType.slideUp,
  TransitionType.slideDown => SpecTransitionType.slideDown,
  TransitionType.wipeLeft => SpecTransitionType.wipeLeft,
  TransitionType.wipeRight => SpecTransitionType.wipeRight,
  TransitionType.wipeUp => SpecTransitionType.wipeUp,
  TransitionType.wipeDown => SpecTransitionType.wipeDown,
  TransitionType.zoomIn => SpecTransitionType.zoomIn,
  TransitionType.zoomOut => SpecTransitionType.zoomOut,
};

/// The engine's view of [clip]'s look. Keyframed transforms are sampled
/// once per frame at [fps] plus at every keyframe and the clip's end, so
/// the engine's linear interpolation follows the eased curves closely. The
/// clip's animation is applied on top of each sample.
ClipStyleSpec clipStyleSpecOf(Clip clip, {required int fps}) {
  final transform = clip.transform;
  final crop = clip.crop;
  final filter = clip.filter;
  final adj = clip.adjustments;
  final mask = clip.mask;
  return ClipStyleSpec(
    fitMode: switch (clip.fitMode) {
      FitMode.fit => SpecFitMode.fit,
      FitMode.fill => SpecFitMode.fill,
      FitMode.stretch => SpecFitMode.stretch,
    },
    cropLeft: crop.left,
    cropTop: crop.top,
    cropRight: crop.right,
    cropBottom: crop.bottom,
    flipX: transform.flipX,
    flipY: transform.flipY,
    transform: [
      for (final t in transformSampleTimes(
        transform,
        clip.durationUs,
        fps,
        blur: clip.blur,
        animation: clip.animation,
      ))
        _sample(
          t,
          clip.animation.applyTo(transform.at(t), t, clip.durationUs),
          clip.blur.valueAt(t, lerpDouble),
        ),
    ],
    borderWidth: clip.border.width,
    borderArgb: clip.border.argb,
    borderRadius: clip.border.radius,
    filterId: filter?.id,
    filterIntensity: filter?.intensity ?? 0,
    adjustments: ColorAdjustmentsSpec(
      exposure: adj.exposure,
      brightness: adj.brightness,
      contrast: adj.contrast,
      saturation: adj.saturation,
      warmth: adj.warmth,
      tint: adj.tint,
      highlights: adj.highlights,
      shadows: adj.shadows,
      sharpen: adj.sharpen,
      vignette: adj.vignette,
    ),
    mask: mask == null ? null : maskSpecOf(mask, clip.durationUs, fps),
  );
}

/// Times at which an animated [transform] (and optional [blur]) is sampled
/// within a clip of [durationUs]: `0`, every keyframe inside the clip,
/// [durationUs], plus per-frame samples at [fps] (clamped to `1..240`) across
/// any interval whose easing is non-linear. Constant and linear segments need
/// no extra samples because the engine interpolates linearly between samples.
/// An [animation] (or any [extraRanges], e.g. a text animation's) adds
/// per-frame samples across its active ranges.
List<int> transformSampleTimes(
  ClipTransform transform,
  int durationUs,
  int fps, {
  Animatable<double>? blur,
  ClipAnimation animation = ClipAnimation.none,
  List<(int, int)> extraRanges = const [],
}) {
  final times = _sampleTimes(
    [
      transform.position,
      transform.scale,
      transform.rotation,
      transform.opacity,
      ?blur,
    ],
    durationUs,
    fps,
  );
  final ranges = [...animation.activeRanges(durationUs), ...extraRanges];
  if (ranges.isEmpty) return times;
  final step = _frameStepUs(fps);
  final all = <int>{...times, 0, durationUs};
  for (final (start, end) in ranges) {
    for (var t = start; t < end; t += step) {
      all.add(t);
    }
    all.add(end);
  }
  return all.toList()..sort();
}

/// The engine's reveal windows for a text [animation] in a clip of
/// [durationUs]: one per frame at [fps] across each reveal range plus its
/// end. Empty when nothing is revealed (the engine then shows the whole
/// text); outside the ranges the engine holds the nearest (fully visible)
/// window.
List<TextRevealSampleSpec> textRevealSamples(
  TextAnimation animation,
  int durationUs,
  int fps,
) {
  final ranges = animation.revealRanges(durationUs);
  if (ranges.isEmpty) return const [];
  final step = _frameStepUs(fps);
  final times = <int>{};
  for (final (start, end) in ranges) {
    for (var t = start; t < end; t += step) {
      times.add(t);
    }
    times.add(end);
  }
  // When different reveal motions meet at `d.intro == outStart`, the shared
  // boundary sample takes In's (unit, softness). Add a sample 1 µs into Out
  // so the engine interpolates Out from its start instead of holding In's
  // open window across the first frame (or the whole Out on short clips).
  if (ranges.length == 2 && ranges[0].$2 == ranges[1].$1) {
    final intro = animation.intro!.motion;
    final outro = animation.outro!.motion;
    if (intro.revealUnit != outro.revealUnit ||
        intro.revealSoftness != outro.revealSoftness) {
      final outStartPlusOne = ranges[1].$1 + 1;
      if (outStartPlusOne < ranges[1].$2) times.add(outStartPlusOne);
    }
  }
  return [
    for (final t in times.toList()..sort())
      if (_revealWindow(animation, t, durationUs) case final r?)
        TextRevealSampleSpec(
          timeUs: t,
          unit: switch (r.unit) {
            TextRevealUnit.grapheme => SpecRevealUnit.grapheme,
            TextRevealUnit.word => SpecRevealUnit.word,
            TextRevealUnit.wipe => SpecRevealUnit.wipe,
          },
          lo: r.lo,
          hi: r.hi,
          softness: r.softness,
        ),
  ];
}

/// The reveal at [t]. Where [TextAnimation.revealAt] reports the text fully
/// visible — the end of the In range and the start of the Out range — the
/// sample takes that range's own motion, fully open, so the engine never
/// holds a partial window outside the ranges. Where In and Out meet, either
/// reveal works: both windows are fully open there.
TextReveal? _revealWindow(TextAnimation animation, int t, int durationUs) {
  if (animation.revealAt(t, durationUs) case final r?) return r;
  final d = animation.playedDurations(durationUs);
  final intro = animation.intro?.motion;
  final outro = animation.outro?.motion;
  final motion = switch (t) {
    _ when t == d.intro && (intro?.isReveal ?? false) => intro,
    _ when t == durationUs - d.outro && (outro?.isReveal ?? false) => outro,
    _ => null,
  };
  final unit = motion?.revealUnit;
  if (motion == null || unit == null) return null;
  final s = motion.revealSoftness;
  return (unit: unit, lo: 0, hi: 1 + s, softness: s);
}

/// One frame at [fps] (clamped to `1..240`, 30 when unset), in µs.
int _frameStepUs(int fps) {
  final clampedFps = fps <= 0 ? 30 : fps.clamp(1, 240);
  return math.max(1, Micros.perSecond ~/ clampedFps);
}

/// Times at which an animated [mask] is sampled within a clip of [durationUs].
List<int> maskSampleTimes(ClipMask mask, int durationUs, int fps) =>
    _sampleTimes(
      [mask.center, mask.size, mask.rotation, mask.feather],
      durationUs,
      fps,
    );

/// The engine's view of a clip [mask].
MaskSpec maskSpecOf(ClipMask mask, int durationUs, int fps) => MaskSpec(
  shape: switch (mask.shape) {
    MaskShape.linear => SpecMaskShape.linear,
    MaskShape.mirror => SpecMaskShape.mirror,
    MaskShape.circle => SpecMaskShape.circle,
    MaskShape.rect => SpecMaskShape.rect,
    MaskShape.heart => SpecMaskShape.heart,
    MaskShape.star => SpecMaskShape.star,
  },
  invert: mask.invert,
  samples: [
    for (final t in maskSampleTimes(mask, durationUs, fps))
      _maskSample(t, mask.at(t)),
  ],
);

List<int> _sampleTimes(
  List<Animatable<Object?>> properties,
  int durationUs,
  int fps,
) {
  if (durationUs <= 0 || !properties.any((p) => p.isAnimated)) return const [0];
  final step = _frameStepUs(fps);
  final times = <int>{0, durationUs};
  for (final property in properties) {
    if (property is! KeyframedAnimatable<Object?>) continue;
    final keyframes = property.keyframes;
    for (final k in keyframes) {
      if (k.timeUs >= 0 && k.timeUs <= durationUs) times.add(k.timeUs);
    }
    for (var i = 0; i < keyframes.length - 1; i++) {
      final from = keyframes[i];
      if (from.easing.isLinear) continue;
      final start = math.max(0, from.timeUs);
      final end = math.min(durationUs, keyframes[i + 1].timeUs);
      if (start >= end) continue;
      for (var t = start; t < end; t += step) {
        times.add(t);
      }
    }
  }
  return times.toList()..sort();
}

TransformSampleSpec _sample(int timeUs, ResolvedTransform t, double blur) =>
    TransformSampleSpec(
      timeUs: timeUs,
      x: t.position.x,
      y: t.position.y,
      scale: t.scale,
      rotation: t.rotation,
      opacity: t.opacity,
      blur: blur,
    );

MaskSampleSpec _maskSample(int timeUs, ResolvedMask m) => MaskSampleSpec(
  timeUs: timeUs,
  centerX: m.center.x,
  centerY: m.center.y,
  sizeX: m.size.x,
  sizeY: m.size.y,
  rotation: m.rotation,
  feather: m.feather,
);

/// The engine's view of a canvas [background].
BackgroundSpec backgroundSpecOf(CanvasBackground background) =>
    switch (background) {
      ColorBackground(:final argb) => BackgroundSpec(
        kind: SpecBackgroundKind.color,
        argb: argb,
        endArgb: argb,
        angleDegrees: 0,
        blur: 0,
      ),
      GradientBackground(
        :final startArgb,
        :final endArgb,
        :final angleDegrees,
      ) =>
        BackgroundSpec(
          kind: SpecBackgroundKind.gradient,
          argb: startArgb,
          endArgb: endArgb,
          angleDegrees: angleDegrees,
          blur: 0,
        ),
      BlurBackground(:final amount) => BackgroundSpec(
        kind: SpecBackgroundKind.blur,
        argb: 0xFF000000,
        endArgb: 0xFF000000,
        angleDegrees: 0,
        blur: amount,
      ),
      ImageBackground(:final uri, :final blur) => BackgroundSpec(
        kind: SpecBackgroundKind.image,
        argb: 0xFF000000,
        endArgb: 0xFF000000,
        angleDegrees: 0,
        blur: blur,
        imageUri: uri,
      ),
    };
