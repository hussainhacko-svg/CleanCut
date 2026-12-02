import 'package:cleancut/features/projects/domain/model/clip_transform.dart';
import 'package:cleancut/features/projects/domain/model/text_animation.dart';
import 'package:cleancut/features/projects/domain/model/text_effects.dart';
import 'package:cleancut/features/projects/domain/model/text_font.dart';
import 'package:cleancut/features/projects/domain/model/time.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'text_clip.freezed.dart';
part 'text_clip.g.dart';

/// Shortest allowed text clip duration (0.1 s, matching `minClipDurationUs`).
const int minTextDurationUs = Micros.perSecond ~/ 10;

/// Default timeline length of a newly added text clip (3 s).
const int defaultTextDurationUs = 3 * Micros.perSecond;

/// Horizontal paragraph alignment of a text clip on the video canvas.
enum TextAlignment {
  /// Left-aligned within the text box.
  left,

  /// Centered within the text box.
  center,

  /// Right-aligned within the text box.
  right,
}

/// Bounds and defaults for [TextStyleSpec].
abstract final class TextStyleLimits {
  /// Smallest text size as a fraction of the canvas short side.
  static const double minFontSize = 0.02;

  /// Largest text size as a fraction of the canvas short side.
  static const double maxFontSize = 0.35;

  /// Default text size as a fraction of the canvas short side (~58 px at 720p).
  static const double defaultFontSize = 0.08;

  /// Tightest letter spacing in ems.
  static const double minLetterSpacing = -0.1;

  /// Widest letter spacing in ems.
  static const double maxLetterSpacing = 0.5;

  /// Smallest line-height multiplier.
  static const double minLineHeight = 0.8;

  /// Largest line-height multiplier.
  static const double maxLineHeight = 2.5;

  /// Default line-height multiplier.
  static const double defaultLineHeight = 1.2;

  /// Default solid text color (opaque white).
  static const int defaultColorArgb = 0xFFFFFFFF;

  /// Clamps [value] into the allowed font size range.
  static double clampFontSize(double value) =>
      value.isFinite ? value.clamp(minFontSize, maxFontSize) : defaultFontSize;

  /// Clamps [value] into the allowed letter-spacing range.
  static double clampLetterSpacing(double value) =>
      value.isFinite ? value.clamp(minLetterSpacing, maxLetterSpacing) : 0;

  /// Clamps [value] into the allowed line-height range.
  static double clampLineHeight(double value) => value.isFinite
      ? value.clamp(minLineHeight, maxLineHeight)
      : defaultLineHeight;
}

/// Visual styling of a [TextClip]: Phase 8A core properties plus the 8B
/// gradient fill, stacked strokes and shadows, and background box.
///
/// Style values are constant over the whole clip (no keyframes).
@freezed
abstract class TextStyleSpec with _$TextStyleSpec {
  /// Creates a text style.
  const factory({
    /// Bundled font id from [TextFont.all].
    @Default(TextFont.defaultId) String fontId,

    /// Font size as a fraction of the canvas short side (`0.02..0.35`).
    @Default(TextStyleLimits.defaultFontSize) double fontSize,

    /// Text fill color (`0xAARRGGBB`).
    @Default(TextStyleLimits.defaultColorArgb) int colorArgb,

    /// Bold weight toggle.
    @Default(false) bool bold,

    /// Italic slant toggle.
    @Default(false) bool italic,

    /// Underline decoration toggle.
    @Default(false) bool underline,

    /// Horizontal alignment of lines within the text box.
    @Default(TextAlignment.center) TextAlignment alignment,

    /// Extra tracking in em units (`-0.1..0.5`; 0 = font default).
    @Default(0.0) double letterSpacing,

    /// Line-height multiplier (`0.8..2.5`).
    @Default(TextStyleLimits.defaultLineHeight) double lineHeight,

    /// Gradient fill replacing [colorArgb] while set.
    TextGradient? gradient,

    /// Outline rings, innermost first (at most
    /// [TextEffectLimits.maxStrokes]).
    @Default(<TextStroke>[]) List<TextStroke> strokes,

    /// Drop shadows, drawn in list order (at most
    /// [TextEffectLimits.maxShadows]).
    @Default(<TextShadow>[]) List<TextShadow> shadows,

    /// Box behind the text block, or none.
    TextBackground? background,
  }) = _TextStyleSpec;

  const new _();

  /// Parses a text style from JSON.
  factory fromJson(Map<String, dynamic> json) => _$TextStyleSpecFromJson(json);

  /// Broken invariants, empty when valid.
  List<String> validate() {
    final problems = <String>[];
    if (fontId.isEmpty) problems.add('style.fontId: empty');
    if (!fontSize.isFinite ||
        fontSize < TextStyleLimits.minFontSize ||
        fontSize > TextStyleLimits.maxFontSize) {
      problems.add('style.fontSize: out of range ($fontSize)');
    }
    if (!letterSpacing.isFinite ||
        letterSpacing < TextStyleLimits.minLetterSpacing ||
        letterSpacing > TextStyleLimits.maxLetterSpacing) {
      problems.add('style.letterSpacing: out of range ($letterSpacing)');
    }
    if (!lineHeight.isFinite ||
        lineHeight < TextStyleLimits.minLineHeight ||
        lineHeight > TextStyleLimits.maxLineHeight) {
      problems.add('style.lineHeight: out of range ($lineHeight)');
    }
    if (strokes.length > TextEffectLimits.maxStrokes) {
      problems.add('style.strokes: too many (${strokes.length})');
    }
    if (shadows.length > TextEffectLimits.maxShadows) {
      problems.add('style.shadows: too many (${shadows.length})');
    }
    problems.addAll([
      ...?gradient?.validate().map((p) => 'style.$p'),
      for (final s in strokes) ...s.validate().map((p) => 'style.$p'),
      for (final s in shadows) ...s.validate().map((p) => 'style.$p'),
      ...?background?.validate().map((p) => 'style.$p'),
    ]);
    return problems;
  }
}

/// A text layer placed on a `TextTrack` (Phase 8A).
@freezed
abstract class TextClip with _$TextClip {
  /// Creates a text clip.
  const factory({
    required String id,
    required String text,
    required int durationUs,
    @Default(TextStyleSpec()) TextStyleSpec style,
    @Default(ClipTransform()) ClipTransform transform,

    /// In / Out / Loop animation (Phase 8C).
    @Default(TextAnimation.none) TextAnimation animation,
  }) = _TextClip;

  const new _();

  /// Parses a text clip from JSON.
  factory fromJson(Map<String, dynamic> json) => _$TextClipFromJson(json);

  /// Sorted, distinct clip-relative timestamps of every transform keyframe
  /// inside `[0, durationUs]`.
  List<int> keyframeTimesUs() => [
    for (final t in transform.keyframeTimes)
      if (t >= 0 && t <= durationUs) t,
  ];

  /// Broken invariants, empty when valid.
  List<String> validate() {
    final problems = <String>[];
    if (durationUs < minTextDurationUs) {
      problems.add('durationUs: $durationUs < $minTextDurationUs');
    }
    problems
      ..addAll(style.validate())
      ..addAll(transform.validate().map((p) => 'transform: $p'))
      ..addAll(animation.validate().map((p) => 'animation: $p'));
    return problems;
  }
}
