import 'dart:math' as math;

import 'package:cleancut/features/projects/domain/model/clip_animation.dart';
import 'package:cleancut/features/projects/domain/model/clip_transform.dart';
import 'package:cleancut/features/projects/domain/model/easing.dart';
import 'package:cleancut/features/projects/domain/model/time.dart';
import 'package:cleancut/features/projects/domain/model/vec2.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'text_animation.freezed.dart';
part 'text_animation.g.dart';

/// An In or Out motion of a text clip (Phase 8C, CapCut-style).
///
/// Block motions move the whole text; reveal motions ([isReveal]) uncover
/// it piece by piece in reading order. Lines with Arabic script reveal as a
/// smooth wipe in reading direction, so joined letters never split.
enum TextMotion {
  /// Opacity ramp.
  fade,

  /// The text grows (In: from half size; Out: to 1.5×).
  zoomIn,

  /// The text shrinks (In: from 1.5×; Out: to half size).
  zoomOut,

  /// The text moves left.
  slideLeft,

  /// The text moves right.
  slideRight,

  /// The text moves up.
  slideUp,

  /// The text moves down.
  slideDown,

  /// Half a turn while fading.
  spin,

  /// Drops in from above and bounces to rest (Out: the reverse).
  bounce,

  /// Pops up from nothing with a slight overshoot (Out: the reverse).
  pop,

  /// One character at a time, hard steps (Out: erases from the end).
  typewriter,

  /// Characters fade in one after another (Out: fade out from the end).
  letterFade,

  /// One word at a time (Out: removes words from the end).
  wordByWord,

  /// A soft-edged wipe across the block in reading direction (Out: wipes
  /// back from the end).
  wipe;

  /// Whether this motion reveals pieces of the text rather than moving it.
  bool get isReveal => revealUnit != null;

  /// What a reveal motion uncovers one step at a time; null for block
  /// motions.
  TextRevealUnit? get revealUnit => switch (this) {
    typewriter || letterFade => TextRevealUnit.grapheme,
    wordByWord => TextRevealUnit.word,
    wipe => TextRevealUnit.wipe,
    _ => null,
  };

  /// Width of the fade at the moving edge of a reveal, in order units.
  double get revealSoftness => switch (this) {
    letterFade => 0.3,
    wipe => 0.15,
    _ => 0,
  };

  /// Length a newly picked motion starts with: reveals need longer to read.
  int get defaultDurationUs => isReveal
      ? TextAnimationLimits.defaultRevealUs
      : AnimationLimits.defaultDurationUs;
}

/// A whole-clip looping motion of a text clip (Phase 8C).
enum TextLoop {
  /// Gently grows and shrinks.
  pulse,

  /// Rocks around its center.
  swing,

  /// Bobs up and down.
  float,

  /// Quick small jitter.
  shake,

  /// Dims and brightens.
  flicker,

  /// Two quick beats, then a rest.
  heartbeat,
}

/// What a text reveal uncovers one step at a time (mirrors the engine's
/// `SpecRevealUnit`).
enum TextRevealUnit {
  /// One grapheme cluster (user-perceived character) at a time.
  grapheme,

  /// One word at a time.
  word,

  /// A smooth wipe across the whole block.
  wipe,
}

/// A reveal window: units whose reading order (in `[0, 1)`) lies in
/// `[lo, hi)` are visible, with a linear `softness`-wide fade at the edges.
typedef TextReveal = ({
  TextRevealUnit unit,
  double lo,
  double hi,
  double softness,
});

/// The tabs of the text Animation panel.
enum TextAnimationPhase {
  /// Entrance at the clip start.
  intro,

  /// Exit at the clip end.
  outro,

  /// Whole-clip loop.
  loop,
}

/// Lengths and strengths of text animations.
abstract final class TextAnimationLimits {
  /// Default In / Out length of a reveal motion.
  static const int defaultRevealUs = Micros.perSecond;

  /// Default loop cycle length.
  static const int defaultLoopPeriodUs = Micros.perSecond;

  /// Fastest loop cycle.
  static const int minLoopPeriodUs = 300 * Micros.perMillisecond;

  /// Slowest loop cycle.
  static const int maxLoopPeriodUs = 3 * Micros.perSecond;

  /// How high a bounce starts above rest, in canvas halves.
  static const double bounceHeight = 0.6;

  /// Pulse scale swing each side of 1.
  static const double pulseAmount = 0.08;

  /// Swing rotation each side of upright, in degrees.
  static const double swingDegrees = 8;

  /// Float travel each side of rest, in canvas halves.
  static const double floatTravel = 0.03;

  /// Shake travel each side of rest, in canvas halves.
  static const double shakeTravel = 0.015;

  /// Lowest opacity of a flicker.
  static const double flickerLow = 0.35;

  /// Heartbeat peak scale above 1.
  static const double heartbeatAmount = 0.12;

  /// Clamps a loop period into the allowed range.
  static int clampLoopPeriod(int periodUs) =>
      periodUs.clamp(minLoopPeriodUs, maxLoopPeriodUs);
}

/// A timed In or Out text motion.
@freezed
abstract class TextTimedMotion with _$TextTimedMotion {
  /// Creates a timed motion; [durationUs] is timeline time.
  const factory({
    required TextMotion motion,
    @Default(AnimationLimits.defaultDurationUs) int durationUs,
  }) = _TextTimedMotion;

  const new _();

  /// Parses a timed motion from JSON.
  factory fromJson(Map<String, dynamic> json) =>
      _$TextTimedMotionFromJson(json);
}

/// A looping text motion repeating every [periodUs].
@freezed
abstract class TextLoopMotion with _$TextLoopMotion {
  /// Creates a loop.
  const factory({
    required TextLoop motion,
    @Default(TextAnimationLimits.defaultLoopPeriodUs) int periodUs,
  }) = _TextLoopMotion;

  const new _();

  /// Parses a loop from JSON.
  factory fromJson(Map<String, dynamic> json) => _$TextLoopMotionFromJson(json);
}

/// A text clip's CapCut-style animation (Phase 8C): an In ([intro]) and Out
/// ([outro]) motion, or a whole-clip [loop] (never both). Block motions are
/// layered on the clip's transform and keyframes; reveal motions produce a
/// [TextReveal] window. Both adapt to the clip's length, so trims and
/// splits never break them.
@freezed
abstract class TextAnimation with _$TextAnimation {
  /// Creates an animation. Prefer [withIntro] / [withOutro] / [withLoop],
  /// which keep In/Out and Loop exclusive.
  const factory({
    TextTimedMotion? intro,
    TextTimedMotion? outro,
    TextLoopMotion? loop,
  }) = _TextAnimation;

  const new _();

  /// Parses an animation from JSON.
  factory fromJson(Map<String, dynamic> json) => _$TextAnimationFromJson(json);

  /// No animation.
  static const none = TextAnimation();

  /// Whether nothing is set.
  bool get isNone => intro == null && outro == null && loop == null;

  /// Sets (or with null clears) the In motion; clears any Loop.
  TextAnimation withIntro(TextTimedMotion? motion) =>
      TextAnimation(intro: motion, outro: loop == null ? outro : null);

  /// Sets (or with null clears) the Out motion; clears any Loop.
  TextAnimation withOutro(TextTimedMotion? motion) =>
      TextAnimation(intro: loop == null ? intro : null, outro: motion);

  /// Sets (or with null clears) the Loop; clears In and Out.
  TextAnimation withLoop(TextLoopMotion? motion) => TextAnimation(loop: motion);

  /// In and Out lengths as played in a clip of [clipDurationUs]: when
  /// together they are longer than the clip, both shrink in proportion so
  /// they exactly fill it. Zero for an unset (or Loop-hidden) phase.
  ({int intro, int outro}) playedDurations(int clipDurationUs) {
    if (loop != null || clipDurationUs <= 0) return (intro: 0, outro: 0);
    final i = math.max(0, intro?.durationUs ?? 0);
    final o = math.max(0, outro?.durationUs ?? 0);
    if (i + o <= clipDurationUs) return (intro: i, outro: o);
    final scaledIntro = (i * clipDurationUs / (i + o)).round();
    return (intro: scaledIntro, outro: clipDurationUs - scaledIntro);
  }

  /// Clip-relative `[start, end]` ranges in which block motion changes, for
  /// per-frame transform sampling. Empty when nothing moves.
  List<(int, int)> motionRanges(int clipDurationUs) {
    if (clipDurationUs <= 0) return const [];
    if (loop != null) return [(0, clipDurationUs)];
    final d = playedDurations(clipDurationUs);
    return [
      if (d.intro > 0 && !intro!.motion.isReveal) (0, d.intro),
      if (d.outro > 0 && !outro!.motion.isReveal)
        (clipDurationUs - d.outro, clipDurationUs),
    ];
  }

  /// Clip-relative `[start, end]` ranges in which a reveal runs, for
  /// per-frame reveal sampling. Empty when nothing is revealed.
  List<(int, int)> revealRanges(int clipDurationUs) {
    if (clipDurationUs <= 0 || loop != null) return const [];
    final d = playedDurations(clipDurationUs);
    return [
      if (d.intro > 0 && intro!.motion.isReveal) (0, d.intro),
      if (d.outro > 0 && outro!.motion.isReveal)
        (clipDurationUs - d.outro, clipDurationUs),
    ];
  }

  /// Every clip-relative `[start, end]` range in which something animates
  /// (block motion or reveal), sorted; one whole-clip range for a Loop.
  List<(int, int)> activeRanges(int clipDurationUs) =>
      [...motionRanges(clipDurationUs), ...revealRanges(clipDurationUs)]
        ..sort((a, b) => a.$1.compareTo(b.$1));

  /// The block motion change at clip-relative [timeUs] of a clip of
  /// [clipDurationUs]. Reveal motions contribute nothing here.
  MotionDelta deltaAt(int timeUs, int clipDurationUs) {
    if (clipDurationUs <= 0) return identityDelta;
    final t = timeUs.clamp(0, clipDurationUs);
    if (loop case final l?) return _loopDelta(l, t);
    final d = playedDurations(clipDurationUs);
    var delta = identityDelta;
    if (intro case final i? when d.intro > 0 && t < d.intro) {
      delta = combineMotion(delta, _inDelta(i.motion, t / d.intro));
    }
    final outStart = clipDurationUs - d.outro;
    if (outro case final o? when d.outro > 0 && t > outStart) {
      delta = combineMotion(
        delta,
        _outDelta(o.motion, (t - outStart) / d.outro),
      );
    }
    return delta;
  }

  /// The reveal window at clip-relative [timeUs], or null when the text is
  /// fully visible.
  TextReveal? revealAt(int timeUs, int clipDurationUs) {
    if (clipDurationUs <= 0 || loop != null) return null;
    final t = timeUs.clamp(0, clipDurationUs);
    final d = playedDurations(clipDurationUs);
    if (intro case final i? when i.motion.isReveal && d.intro > 0) {
      if (t < d.intro) return _window(i.motion, t / d.intro);
    }
    final outStart = clipDurationUs - d.outro;
    if (outro case final o? when o.motion.isReveal && d.outro > 0) {
      if (t > outStart) return _window(o.motion, 1 - (t - outStart) / d.outro);
    }
    return null;
  }

  /// [base] with the block motion at [timeUs] applied (see [MotionDelta]).
  /// Opacity is clamped into `[0, 1]`.
  ResolvedTransform applyTo(
    ResolvedTransform base,
    int timeUs,
    int clipDurationUs,
  ) {
    if (isNone) return base;
    final d = deltaAt(timeUs, clipDurationUs);
    return (
      position: Vec2(x: base.position.x + d.dx, y: base.position.y + d.dy),
      scale: base.scale * d.scale,
      rotation: base.rotation + d.rotation,
      opacity: (base.opacity * d.opacity).clamp(0.0, 1.0),
    );
  }

  /// The animation kept by the left part of a split: In and Loop.
  TextAnimation get forLeftPart => TextAnimation(intro: intro, loop: loop);

  /// The animation kept by the right part of a split: Out and Loop (the
  /// loop restarts its cycle at the split).
  TextAnimation get forRightPart => TextAnimation(outro: outro, loop: loop);

  /// Broken invariants, empty when valid.
  List<String> validate() => [
    if (loop != null && (intro != null || outro != null)) 'loop with in/out',
    if (intro case final i? when i.durationUs < AnimationLimits.minDurationUs)
      'intro too short',
    if (outro case final o? when o.durationUs < AnimationLimits.minDurationUs)
      'outro too short',
    if (loop case final l?
        when l.periodUs < TextAnimationLimits.minLoopPeriodUs ||
            l.periodUs > TextAnimationLimits.maxLoopPeriodUs)
      'loop period out of range',
  ];
}

/// The reveal window of [motion] with [shown] in `[0, 1]` of the text
/// uncovered (In runs it up, Out runs it down so the end goes first).
TextReveal _window(TextMotion motion, double shown) {
  final s = motion.revealSoftness;
  final p = motion == TextMotion.wipe
      ? Easing.easeInOut.transform(shown)
      : shown.clamp(0.0, 1.0);
  return (unit: motion.revealUnit!, lo: 0, hi: p * (1 + s), softness: s);
}

/// The In delta of a block [motion] at linear progress [p] (0 = start,
/// 1 = at rest).
MotionDelta _inDelta(TextMotion motion, double p) {
  final clip = _clipMotionOf(motion);
  if (clip != null) {
    return clipMotionDelta(
      clip,
      1 - Easing.easeOut.transform(p),
      entering: true,
    );
  }
  return switch (motion) {
    TextMotion.bounce => (
      dx: 0,
      dy: -TextAnimationLimits.bounceHeight * (1 - _bounceOut(p)),
      scale: 1,
      rotation: 0,
      opacity: math.min(1, p * 4),
    ),
    TextMotion.pop => (
      dx: 0,
      dy: 0,
      scale: math.max(0.01, _backOut(p)),
      rotation: 0,
      opacity: math.min(1, p * 3),
    ),
    _ => identityDelta,
  };
}

/// The Out delta of a block [motion] at linear progress [q] (0 = at rest,
/// 1 = gone).
MotionDelta _outDelta(TextMotion motion, double q) {
  final clip = _clipMotionOf(motion);
  if (clip != null) {
    return clipMotionDelta(clip, Easing.easeIn.transform(q), entering: false);
  }
  // Bounce and pop leave by playing their entrance backwards.
  return _inDelta(motion, 1 - q);
}

/// The clip motion a text block motion shares, if any.
ClipMotion? _clipMotionOf(TextMotion motion) => switch (motion) {
  TextMotion.fade => ClipMotion.fade,
  TextMotion.zoomIn => ClipMotion.zoomIn,
  TextMotion.zoomOut => ClipMotion.zoomOut,
  TextMotion.slideLeft => ClipMotion.slideLeft,
  TextMotion.slideRight => ClipMotion.slideRight,
  TextMotion.slideUp => ClipMotion.slideUp,
  TextMotion.slideDown => ClipMotion.slideDown,
  TextMotion.spin => ClipMotion.spin,
  _ => null,
};

/// [loop]'s delta at clip-relative [timeUs]; every cycle starts at rest.
MotionDelta _loopDelta(TextLoopMotion loop, int timeUs) {
  final period = TextAnimationLimits.clampLoopPeriod(loop.periodUs);
  final phase = (timeUs % period) / period;
  final wave = math.sin(2 * math.pi * phase);
  return switch (loop.motion) {
    TextLoop.pulse => (
      dx: 0,
      dy: 0,
      scale: 1 + TextAnimationLimits.pulseAmount * wave,
      rotation: 0,
      opacity: 1,
    ),
    TextLoop.swing => (
      dx: 0,
      dy: 0,
      scale: 1,
      rotation: TextAnimationLimits.swingDegrees * wave,
      opacity: 1,
    ),
    // y grows downwards: rises first.
    TextLoop.float => (
      dx: 0,
      dy: -TextAnimationLimits.floatTravel * wave,
      scale: 1,
      rotation: 0,
      opacity: 1,
    ),
    TextLoop.shake => (
      // 3 and 2 cycles per period stay below the 12 Hz Nyquist limit of 24 fps
      // projects even at the fastest 0.3 s cycle.
      dx: TextAnimationLimits.shakeTravel * math.sin(2 * math.pi * 3 * phase),
      dy: 0,
      scale: 1,
      rotation: 2 * math.sin(2 * math.pi * 2 * phase),
      opacity: 1,
    ),
    TextLoop.flicker => (
      dx: 0,
      dy: 0,
      scale: 1,
      rotation: 0,
      opacity:
          1 -
          (1 - TextAnimationLimits.flickerLow) *
              (1 - math.cos(2 * math.pi * phase)) /
              2,
    ),
    TextLoop.heartbeat => (
      dx: 0,
      dy: 0,
      scale:
          1 +
          TextAnimationLimits.heartbeatAmount *
              (_beat(phase, 0) + 0.7 * _beat(phase, 0.22)),
      rotation: 0,
      opacity: 1,
    ),
  };
}

/// A single 0 → 1 → 0 bump lasting 0.18 of a cycle from [start].
double _beat(double phase, double start) {
  const width = 0.18;
  final x = (phase - start) / width;
  if (x <= 0 || x >= 1) return 0;
  return math.sin(math.pi * x);
}

/// Bounce easing ending at rest (Penner's `easeOutBounce`).
double _bounceOut(double t) {
  const n = 7.5625;
  const d = 2.75;
  final x = t.clamp(0.0, 1.0);
  if (x < 1 / d) return n * x * x;
  if (x < 2 / d) {
    final y = x - 1.5 / d;
    return n * y * y + 0.75;
  }
  if (x < 2.5 / d) {
    final y = x - 2.25 / d;
    return n * y * y + 0.9375;
  }
  final y = x - 2.625 / d;
  return n * y * y + 0.984375;
}

/// Overshooting ease-out from 0 to 1 (Penner's `easeOutBack`).
double _backOut(double t) {
  const c1 = 1.70158;
  const c3 = c1 + 1;
  final x = t.clamp(0.0, 1.0) - 1;
  return 1 + c3 * x * x * x + c1 * x * x;
}
