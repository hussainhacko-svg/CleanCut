import 'dart:math' as math;

import 'package:cleancut/features/projects/domain/model/clip_transform.dart';
import 'package:cleancut/features/projects/domain/model/easing.dart';
import 'package:cleancut/features/projects/domain/model/time.dart';
import 'package:cleancut/features/projects/domain/model/vec2.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'clip_animation.freezed.dart';
part 'clip_animation.g.dart';

/// Motion of an In (entrance) or Out (exit) animation.
///
/// Directions name the way the picture moves: `slideLeft` enters from the
/// right moving left, and leaves moving left. `zoomIn` makes the picture
/// grow (In: from half size; Out: to 1.5×), `zoomOut` makes it shrink
/// (In: from 1.5×; Out: to half size).
enum ClipMotion {
  /// Opacity ramp.
  fade,

  /// The picture grows.
  zoomIn,

  /// The picture shrinks.
  zoomOut,

  /// The picture moves left.
  slideLeft,

  /// The picture moves right.
  slideRight,

  /// The picture moves up.
  slideUp,

  /// The picture moves down.
  slideDown,

  /// Half a turn while fading.
  spin,
}

/// A whole-clip motion (Combo tab), including the Ken Burns presets.
enum ComboMotion {
  /// Slow steady zoom in (1 → [AnimationLimits.kenBurnsScale]).
  kenBurnsIn,

  /// Slow steady zoom out ([AnimationLimits.kenBurnsScale] → 1).
  kenBurnsOut,

  /// Enlarged picture drifting left.
  panLeft,

  /// Enlarged picture drifting right.
  panRight,

  /// Enlarged picture drifting up.
  panUp,

  /// Enlarged picture drifting down.
  panDown,

  /// Enlarged picture slowly rotating a few degrees.
  rotateDrift,
}

/// The tabs of the Animation panel.
enum AnimationPhase {
  /// Entrance at the clip start.
  intro,

  /// Exit at the clip end.
  outro,

  /// Whole-clip motion.
  combo,
}

/// Lengths and strengths of clip animations.
abstract final class AnimationLimits {
  /// Default In / Out length.
  static const int defaultDurationUs = 500 * Micros.perMillisecond;

  /// Shortest In / Out length.
  static const int minDurationUs = 100 * Micros.perMillisecond;

  /// Ken Burns end (or start) scale.
  static const double kenBurnsScale = 1.15;

  /// Scale held while panning, so the edges stay covered.
  static const double panScale = 1.2;

  /// Pan travel each side of the center, in canvas halves (inside the
  /// `panScale - 1` margin, so a canvas-filling picture never shows an edge).
  static const double panTravel = 0.15;

  /// Scale held while rotating, enough to hide the corners of a 16:9 frame.
  static const double driftScale = 1.12;

  /// Rotation drift each side of upright, in degrees.
  static const double driftDegrees = 3;

  /// How far a slide starts or ends off-center, in canvas halves (one full
  /// canvas, so a full-size picture is entirely off-screen).
  static const double slideDistance = 2;
}

/// A timed In or Out animation.
@freezed
abstract class TimedMotion with _$TimedMotion {
  /// Creates a timed motion; [durationUs] is timeline time.
  const factory({
    required ClipMotion motion,
    @Default(AnimationLimits.defaultDurationUs) int durationUs,
  }) = _TimedMotion;

  const new _();

  /// Parses a timed motion from JSON.
  factory fromJson(Map<String, dynamic> json) => _$TimedMotionFromJson(json);
}

/// A change an animation applies on top of a clip's transform: `dx`, `dy`
/// and `rotation` (degrees) are added; `scale` and `opacity` multiply.
typedef MotionDelta = ({
  double dx,
  double dy,
  double scale,
  double rotation,
  double opacity,
});

/// The delta that changes nothing.
const MotionDelta identityDelta = (
  dx: 0,
  dy: 0,
  scale: 1,
  rotation: 0,
  opacity: 1,
);

/// The clip's CapCut-style animation: an In ([intro]) and Out ([outro])
/// animation, or a whole-clip [combo] (never both). It is layered on top of
/// the clip's transform and keyframes, and adapts to the clip's length, so
/// trims, speed changes and splits never break it.
@freezed
abstract class ClipAnimation with _$ClipAnimation {
  /// Creates an animation. Prefer [withIntro] / [withOutro] / [withCombo],
  /// which keep In/Out and Combo exclusive.
  const factory({TimedMotion? intro, TimedMotion? outro, ComboMotion? combo}) =
      _ClipAnimation;

  const new _();

  /// Parses an animation from JSON.
  factory fromJson(Map<String, dynamic> json) => _$ClipAnimationFromJson(json);

  /// No animation.
  static const none = ClipAnimation();

  /// Whether nothing is set.
  bool get isNone => intro == null && outro == null && combo == null;

  /// Sets (or with null clears) the In animation; clears any Combo.
  ClipAnimation withIntro(TimedMotion? motion) =>
      ClipAnimation(intro: motion, outro: combo == null ? outro : null);

  /// Sets (or with null clears) the Out animation; clears any Combo.
  ClipAnimation withOutro(TimedMotion? motion) =>
      ClipAnimation(intro: combo == null ? intro : null, outro: motion);

  /// Sets (or with null clears) the Combo; clears In and Out.
  ClipAnimation withCombo(ComboMotion? motion) => ClipAnimation(combo: motion);

  /// In and Out lengths as played in a clip of [clipDurationUs]: when
  /// together they are longer than the clip, both shrink in proportion so
  /// they exactly fill it. Zero for an unset (or Combo-hidden) phase.
  ({int intro, int outro}) playedDurations(int clipDurationUs) {
    if (combo != null || clipDurationUs <= 0) return (intro: 0, outro: 0);
    final i = math.max(0, intro?.durationUs ?? 0);
    final o = math.max(0, outro?.durationUs ?? 0);
    if (i + o <= clipDurationUs) return (intro: i, outro: o);
    final scaledIntro = (i * clipDurationUs / (i + o)).round();
    return (intro: scaledIntro, outro: clipDurationUs - scaledIntro);
  }

  /// Clip-relative `[start, end]` ranges in which the motion changes, for
  /// per-frame sampling. Empty when nothing moves.
  List<(int, int)> activeRanges(int clipDurationUs) {
    if (clipDurationUs <= 0) return const [];
    if (combo != null) return [(0, clipDurationUs)];
    final d = playedDurations(clipDurationUs);
    return [
      if (d.intro > 0) (0, d.intro),
      if (d.outro > 0) (clipDurationUs - d.outro, clipDurationUs),
    ];
  }

  /// The change applied at clip-relative [timeUs] of a clip of
  /// [clipDurationUs].
  MotionDelta deltaAt(int timeUs, int clipDurationUs) {
    if (clipDurationUs <= 0) return identityDelta;
    final t = timeUs.clamp(0, clipDurationUs);
    if (combo case final c?) return _comboDelta(c, t / clipDurationUs);
    final d = playedDurations(clipDurationUs);
    var delta = identityDelta;
    if (intro case final i? when d.intro > 0 && t < d.intro) {
      // Progress towards rest: 0 = fully "entering", 1 = at rest.
      final p = Easing.easeOut.transform(t / d.intro);
      delta = combineMotion(
        delta,
        clipMotionDelta(i.motion, 1 - p, entering: true),
      );
    }
    final outStart = clipDurationUs - d.outro;
    if (outro case final o? when d.outro > 0 && t > outStart) {
      final q = Easing.easeIn.transform((t - outStart) / d.outro);
      delta = combineMotion(
        delta,
        clipMotionDelta(o.motion, q, entering: false),
      );
    }
    return delta;
  }

  /// [base] with the animation at [timeUs] applied (see [MotionDelta]).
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

  /// The animation kept by the left part of a split: In and Combo.
  ClipAnimation get forLeftPart => ClipAnimation(intro: intro, combo: combo);

  /// The animation kept by the right part of a split: Out and Combo.
  ClipAnimation get forRightPart => ClipAnimation(outro: outro, combo: combo);

  /// Broken invariants, empty when valid.
  List<String> validate() => [
    if (combo != null && (intro != null || outro != null)) 'combo with in/out',
    if (intro case final i? when i.durationUs < AnimationLimits.minDurationUs)
      'intro too short',
    if (outro case final o? when o.durationUs < AnimationLimits.minDurationUs)
      'outro too short',
  ];
}

/// [motion]'s delta at [amount] away from rest (0 = at rest, 1 = fully
/// off / faded / resized). [entering] picks the In or Out form. Shared with
/// text animations (Phase 8C).
MotionDelta clipMotionDelta(
  ClipMotion motion,
  double amount, {
  required bool entering,
}) {
  const s = AnimationLimits.slideDistance;
  // An In slide starts on the side opposite its direction of motion.
  final sign = entering ? -1.0 : 1.0;
  return switch (motion) {
    ClipMotion.fade => (
      dx: 0,
      dy: 0,
      scale: 1,
      rotation: 0,
      opacity: 1 - amount,
    ),
    // Grows: In from 0.5, Out to 1.5.
    ClipMotion.zoomIn => (
      dx: 0,
      dy: 0,
      scale: 1 + (entering ? -0.5 : 0.5) * amount,
      rotation: 0,
      opacity: 1,
    ),
    // Shrinks: In from 1.5, Out to 0.5.
    ClipMotion.zoomOut => (
      dx: 0,
      dy: 0,
      scale: 1 + (entering ? 0.5 : -0.5) * amount,
      rotation: 0,
      opacity: 1,
    ),
    ClipMotion.slideLeft => (
      dx: -s * amount * sign,
      dy: 0,
      scale: 1,
      rotation: 0,
      opacity: 1,
    ),
    ClipMotion.slideRight => (
      dx: s * amount * sign,
      dy: 0,
      scale: 1,
      rotation: 0,
      opacity: 1,
    ),
    // y grows downwards.
    ClipMotion.slideUp => (
      dx: 0,
      dy: -s * amount * sign,
      scale: 1,
      rotation: 0,
      opacity: 1,
    ),
    ClipMotion.slideDown => (
      dx: 0,
      dy: s * amount * sign,
      scale: 1,
      rotation: 0,
      opacity: 1,
    ),
    // Clockwise half turn: In from −180°, Out to +180°.
    ClipMotion.spin => (
      dx: 0,
      dy: 0,
      scale: 1,
      rotation: 180 * amount * sign,
      opacity: 1 - amount,
    ),
  };
}

/// [motion]'s delta at linear whole-clip progress [p] in `[0, 1]`.
MotionDelta _comboDelta(ComboMotion motion, double p) {
  const k = AnimationLimits.kenBurnsScale;
  const pan = AnimationLimits.panTravel;
  const ps = AnimationLimits.panScale;
  // From +travel to −travel along the direction of motion.
  final travel = pan * (1 - 2 * p);
  return switch (motion) {
    ComboMotion.kenBurnsIn => (
      dx: 0,
      dy: 0,
      scale: 1 + (k - 1) * p,
      rotation: 0,
      opacity: 1,
    ),
    ComboMotion.kenBurnsOut => (
      dx: 0,
      dy: 0,
      scale: k - (k - 1) * p,
      rotation: 0,
      opacity: 1,
    ),
    ComboMotion.panLeft => (
      dx: travel,
      dy: 0,
      scale: ps,
      rotation: 0,
      opacity: 1,
    ),
    ComboMotion.panRight => (
      dx: -travel,
      dy: 0,
      scale: ps,
      rotation: 0,
      opacity: 1,
    ),
    ComboMotion.panUp => (
      dx: 0,
      dy: travel,
      scale: ps,
      rotation: 0,
      opacity: 1,
    ),
    ComboMotion.panDown => (
      dx: 0,
      dy: -travel,
      scale: ps,
      rotation: 0,
      opacity: 1,
    ),
    ComboMotion.rotateDrift => (
      dx: 0,
      dy: 0,
      scale: AnimationLimits.driftScale,
      rotation: AnimationLimits.driftDegrees * (2 * p - 1),
      opacity: 1,
    ),
  };
}

/// [a] followed by [b]: offsets and rotations add, scales and opacities
/// multiply.
MotionDelta combineMotion(MotionDelta a, MotionDelta b) => (
  dx: a.dx + b.dx,
  dy: a.dy + b.dy,
  scale: a.scale * b.scale,
  rotation: a.rotation + b.rotation,
  opacity: a.opacity * b.opacity,
);
