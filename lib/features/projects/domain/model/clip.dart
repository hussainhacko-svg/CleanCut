import 'package:cleancut/features/projects/domain/model/animatable.dart';
import 'package:cleancut/features/projects/domain/model/clip_animation.dart';
import 'package:cleancut/features/projects/domain/model/clip_color.dart';
import 'package:cleancut/features/projects/domain/model/clip_effects.dart';
import 'package:cleancut/features/projects/domain/model/clip_style.dart';
import 'package:cleancut/features/projects/domain/model/clip_transform.dart';
import 'package:cleancut/features/projects/domain/model/media_ref.dart';
import 'package:cleancut/features/projects/domain/model/speed_curve.dart';
import 'package:cleancut/features/projects/domain/model/time.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'clip.freezed.dart';
part 'clip.g.dart';

/// Allowed playback speed range for clips ("Flow").
abstract final class SpeedLimits {
  /// Slowest speed.
  static const double min = 0.1;

  /// Fastest speed.
  static const double max = 10;

  /// Whether [speed] is allowed.
  static bool contains(double speed) => speed >= min && speed <= max;
}

/// Allowed linear audio gain range (0%–200%, CapCut-style boost) and fade cap.
abstract final class VolumeLimits {
  /// Silence (0%).
  static const double min = 0;

  /// Unity gain (100%).
  static const double defaultValue = 1;

  /// Maximum boost (200% ≈ +6 dB).
  static const double max = 2;

  /// Maximum selectable fade-in or fade-out length (5 s).
  static const int maxFadeUs = 5 * Micros.perSecond;

  /// Whether [volume] is finite and inside `[min, max]`.
  static bool contains(double volume) =>
      volume.isFinite && volume >= min && volume <= max;

  /// Clamps and scales [fadeInUs] and [fadeOutUs] proportionally so their sum
  /// never exceeds [durationUs].
  static (int fadeInUs, int fadeOutUs) effectiveFades(
    int fadeInUs,
    int fadeOutUs,
    int durationUs,
  ) {
    if (durationUs <= 0) return (0, 0);
    final rawIn = fadeInUs < 0 ? 0 : fadeInUs;
    final rawOut = fadeOutUs < 0 ? 0 : fadeOutUs;
    final total = rawIn + rawOut;
    if (total <= durationUs) return (rawIn, rawOut);
    final scale = durationUs / total;
    final effIn = (rawIn * scale).round().clamp(0, durationUs);
    final effOut = (durationUs - effIn).clamp(0, durationUs);
    return (effIn, effOut);
  }
}

/// Default length of a still image placed on the timeline.
const int defaultImageDurationUs = 3 * Micros.perSecond;

/// A visual (video or image) clip.
///
/// The clip plays `[sourceInUs, sourceOutUs)` of its [media] at [speed],
/// or along [speedCurve] when it has one (the curve then replaces [speed]).
/// For images the source range is just the display length.
@freezed
abstract class Clip with _$Clip {
  /// Creates a clip. Use [validate] to check its invariants.
  const factory({
    required String id,
    required MediaRef media,
    required int sourceInUs,
    required int sourceOutUs,
    @Default(1.0) double speed,
    SpeedCurve? speedCurve,
    @Default(true) bool keepPitch,
    @Default(ClipTransform()) ClipTransform transform,
    @Default(FitMode.fit) FitMode fitMode,
    @Default(CropRect.full) CropRect crop,
    @Default(ClipBorder()) ClipBorder border,
    ClipFilter? filter,
    @Default(ClipAdjustments.none) ClipAdjustments adjustments,
    @AnimatableDoubleConverter()
    @Default(Animatable<double>.constant(0))
    Animatable<double> blur,
    ClipMask? mask,
    @Default(ClipAnimation.none) ClipAnimation animation,
    @AnimatableDoubleConverter()
    @Default(Animatable<double>.constant(1))
    Animatable<double> volume,
    @Default(0) int fadeInUs,
    @Default(0) int fadeOutUs,
    @Default(false) bool muted,
  }) = _Clip;

  const new _();

  /// A clip covering all of [media]; images get [imageDurationUs].
  ///
  /// Throws an [ArgumentError] for audio media or a non-positive length.
  factory fromMedia({
    required String id,
    required MediaRef media,
    int imageDurationUs = defaultImageDurationUs,
  }) {
    if (media.kind == MediaKind.audio) {
      throw ArgumentError.value(media.kind, 'media', 'audio is not visual');
    }
    final length = media.durationUs ?? imageDurationUs;
    if (length <= 0) {
      throw ArgumentError.value(length, 'duration', 'must be > 0');
    }
    return Clip(id: id, media: media, sourceInUs: 0, sourceOutUs: length);
  }

  /// Parses a clip from JSON.
  factory fromJson(Map<String, dynamic> json) => _$ClipFromJson(json);

  /// Length of the used source range.
  int get sourceDurationUs => sourceOutUs - sourceInUs;

  /// Length on the timeline, after [speed] or [speedCurve].
  int get durationUs => timelineLengthOf(sourceDurationUs);

  /// Timeline length this clip would have using [sourceUs] of source (a
  /// curve stretches with the clip).
  int timelineLengthOf(int sourceUs) => switch (speedCurve) {
    null => Micros.scaledBySpeed(sourceUs, speed),
    final curve => curve.timelineDurationUs(sourceUs),
  };

  /// Source played per timeline µs on average; equals [speed] without a
  /// curve.
  double get averageSpeed => switch (speedCurve) {
    null => speed,
    final curve => 1 / curve.timePerSource,
  };

  /// Source offset (from [sourceInUs]) shown [timelineOffsetUs] into the
  /// clip on the timeline.
  int sourceOffsetAt(int timelineOffsetUs) => switch (speedCurve) {
    null => (timelineOffsetUs * speed).round(),
    _ when durationUs <= 0 => 0,
    final curve =>
      (sourceDurationUs * curve.progressAt(timelineOffsetUs / durationUs))
          .round(),
  };

  /// Timeline offset (into the clip) at which [sourceOffsetUs] (from
  /// [sourceInUs]) plays.
  int timelineOffsetOf(int sourceOffsetUs) => switch (speedCurve) {
    null => Micros.scaledBySpeed(sourceOffsetUs, speed),
    _ when sourceDurationUs <= 0 => 0,
    final curve =>
      (durationUs * curve.timelineFractionAt(sourceOffsetUs / sourceDurationUs))
          .round(),
  };

  /// Effective fade-in length in microseconds, scaled down proportionally if
  /// `fadeInUs + fadeOutUs > durationUs`.
  int get effectiveFadeInUs =>
      VolumeLimits.effectiveFades(fadeInUs, fadeOutUs, durationUs).$1;

  /// Effective fade-out length in microseconds, scaled down proportionally if
  /// `fadeInUs + fadeOutUs > durationUs`.
  int get effectiveFadeOutUs =>
      VolumeLimits.effectiveFades(fadeInUs, fadeOutUs, durationUs).$2;

  /// Sorted, distinct times of every keyframe on this clip (transform, blur,
  /// mask, and volume), for timeline markers.
  List<int> get keyframeTimes => {
    ...transform.keyframeTimes,
    ...blur.keyframeTimes,
    ...?mask?.keyframeTimes,
    ...volume.keyframeTimes,
  }.toList()..sort();

  /// Broken invariants, empty when the clip is valid.
  List<String> validate() => [
    if (sourceInUs < 0) 'sourceInUs < 0',
    if (sourceOutUs <= sourceInUs) 'zero or negative length',
    if (media.durationUs case final d? when sourceOutUs > d)
      'sourceOutUs beyond media duration',
    if (!SpeedLimits.contains(speed)) 'speed out of range',
    if (speedCurve case final c?) ...[
      for (final problem in c.validate()) 'speedCurve: $problem',
    ],
    for (final problem in crop.validate()) 'crop: $problem',
    for (final problem in border.validate()) 'border: $problem',
    if (filter case final f?) ...[
      for (final problem in f.validate()) 'filter: $problem',
    ],
    for (final problem in adjustments.validate()) 'adjustments: $problem',
    if (blur.allValues.any(
      (b) => !(b.isFinite && b >= BlurLimits.min && b <= BlurLimits.max),
    ))
      'blur out of range',
    if (mask case final m?) ...[
      for (final problem in m.validate()) 'mask: $problem',
    ],
    for (final problem in transform.validate()) 'transform: $problem',
    for (final problem in animation.validate()) 'animation: $problem',
    if (volume.allValues.any((v) => !VolumeLimits.contains(v)))
      'volume out of range',
    if (fadeInUs < 0 || fadeOutUs < 0) 'negative fade',
    if (media.kind == MediaKind.audio) 'audio media in a visual clip',
  ];
}

/// An audio clip on an audio track.
@freezed
abstract class AudioClip with _$AudioClip {
  /// Creates an audio clip. Use [validate] to check its invariants.
  const factory({
    required String id,
    required MediaRef media,
    required int sourceInUs,
    required int sourceOutUs,
    @Default(1.0) double speed,
    @Default(true) bool keepPitch,
    @AnimatableDoubleConverter()
    @Default(Animatable<double>.constant(1))
    Animatable<double> volume,
    @Default(0) int fadeInUs,
    @Default(0) int fadeOutUs,
    @Default(false) bool muted,
  }) = _AudioClip;

  const new _();

  /// Creates an audio clip covering all of [media] (audio or video).
  ///
  /// Throws an [ArgumentError] for images or a missing/non-positive duration.
  factory fromMedia({required String id, required MediaRef media}) {
    if (media.kind == MediaKind.image) {
      throw ArgumentError.value(media.kind, 'media', 'image has no audio');
    }
    final length = media.durationUs;
    if (length == null || length <= 0) {
      throw ArgumentError.value(length, 'duration', 'must be > 0');
    }
    return AudioClip(id: id, media: media, sourceInUs: 0, sourceOutUs: length);
  }

  /// Parses an audio clip from JSON.
  factory fromJson(Map<String, dynamic> json) => _$AudioClipFromJson(json);

  /// Length of the used source range.
  int get sourceDurationUs => sourceOutUs - sourceInUs;

  /// Length on the timeline, after [speed].
  int get durationUs => Micros.scaledBySpeed(sourceDurationUs, speed);

  /// Source offset (from [sourceInUs]) played [timelineOffsetUs] into the clip.
  int sourceOffsetAt(int timelineOffsetUs) =>
      (timelineOffsetUs * speed).round();

  /// Timeline offset (into the clip) at which [sourceOffsetUs] plays.
  int timelineOffsetOf(int sourceOffsetUs) =>
      Micros.scaledBySpeed(sourceOffsetUs, speed);

  /// Effective fade-in length in microseconds, scaled proportionally if
  /// `fadeInUs + fadeOutUs > durationUs`.
  int get effectiveFadeInUs =>
      VolumeLimits.effectiveFades(fadeInUs, fadeOutUs, durationUs).$1;

  /// Effective fade-out length in microseconds, scaled proportionally if
  /// `fadeInUs + fadeOutUs > durationUs`.
  int get effectiveFadeOutUs =>
      VolumeLimits.effectiveFades(fadeInUs, fadeOutUs, durationUs).$2;

  /// Sorted, distinct times of every volume keyframe on this audio clip.
  List<int> get keyframeTimes => [...volume.keyframeTimes]..sort();

  /// Broken invariants, empty when the clip is valid.
  List<String> validate() => [
    if (sourceInUs < 0) 'sourceInUs < 0',
    if (sourceOutUs <= sourceInUs) 'zero or negative length',
    if (media.durationUs case final d? when sourceOutUs > d)
      'sourceOutUs beyond media duration',
    if (media.kind == MediaKind.image) 'image media in an audio clip',
    if (!SpeedLimits.contains(speed)) 'speed out of range',
    if (volume.allValues.any((v) => !VolumeLimits.contains(v)))
      'volume out of range',
    if (fadeInUs < 0 || fadeOutUs < 0) 'negative fade',
  ];
}
