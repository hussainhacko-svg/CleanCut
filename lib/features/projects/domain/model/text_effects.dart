import 'package:freezed_annotation/freezed_annotation.dart';

part 'text_effects.freezed.dart';
part 'text_effects.g.dart';

/// Bounds and defaults of the Phase 8B advanced text styles.
///
/// Sizes ([TextStroke.width], [TextShadow.distance], [TextShadow.blur],
/// [TextBackground.padding], [TextBackground.cornerRadius]) are fractions of
/// the text's font size, so a style looks the same at every text size and
/// canvas resolution.
abstract final class TextEffectLimits {
  /// Most strokes stacked on one text.
  static const int maxStrokes = 4;

  /// Most shadows stacked on one text.
  static const int maxShadows = 4;

  /// Thinnest stroke.
  static const double minStrokeWidth = 0.01;

  /// Thickest stroke.
  static const double maxStrokeWidth = 0.3;

  /// Default stroke width.
  static const double defaultStrokeWidth = 0.08;

  /// Default stroke color (opaque black).
  static const int defaultStrokeArgb = 0xFF000000;

  /// Farthest shadow offset.
  static const double maxShadowDistance = 0.5;

  /// Default shadow offset.
  static const double defaultShadowDistance = 0.06;

  /// Softest shadow.
  static const double maxShadowBlur = 0.5;

  /// Default shadow softness.
  static const double defaultShadowBlur = 0.08;

  /// Default shadow direction in degrees (0 = right, 90 = down).
  static const double defaultShadowAngle = 45;

  /// Default shadow color (60% black).
  static const int defaultShadowArgb = 0x99000000;

  /// Widest background padding.
  static const double maxBoxPadding = 1;

  /// Default background padding.
  static const double defaultBoxPadding = 0.25;

  /// Roundest background corners.
  static const double maxBoxRadius = 1;

  /// Default background corner radius.
  static const double defaultBoxRadius = 0.2;

  /// Default background color (80% black).
  static const int defaultBoxArgb = 0xCC000000;

  /// Default gradient start color (opaque white).
  static const int defaultGradientStartArgb = 0xFFFFFFFF;

  /// Default gradient end color.
  static const int defaultGradientEndArgb = 0xFFFFC34D;

  /// Default gradient angle in degrees (90 = top to bottom).
  static const double defaultGradientAngle = 90;
}

/// Two-color linear gradient fill of a text (Phase 8B).
@freezed
abstract class TextGradient with _$TextGradient {
  /// Creates a gradient running from [startArgb] to [endArgb] along
  /// [angleDegrees] (0 = left to right, 90 = top to bottom).
  const factory({
    @Default(TextEffectLimits.defaultGradientStartArgb) int startArgb,
    @Default(TextEffectLimits.defaultGradientEndArgb) int endArgb,
    @Default(TextEffectLimits.defaultGradientAngle) double angleDegrees,
  }) = _TextGradient;

  const new _();

  /// Parses a gradient from JSON.
  factory fromJson(Map<String, dynamic> json) => _$TextGradientFromJson(json);

  /// Broken invariants, empty when valid.
  List<String> validate() => [
    if (!angleDegrees.isFinite || angleDegrees < 0 || angleDegrees >= 360)
      'gradient.angleDegrees: out of range ($angleDegrees)',
  ];
}

/// One outline ring around a text's glyphs (Phase 8B).
///
/// Strokes stack outward: the first stroke hugs the glyphs and each later
/// one wraps the previous.
@freezed
abstract class TextStroke with _$TextStroke {
  /// Creates a stroke.
  const factory({
    @Default(TextEffectLimits.defaultStrokeArgb) int colorArgb,

    /// Ring thickness as a fraction of the font size.
    @Default(TextEffectLimits.defaultStrokeWidth) double width,
  }) = _TextStroke;

  const new _();

  /// Parses a stroke from JSON.
  factory fromJson(Map<String, dynamic> json) => _$TextStrokeFromJson(json);

  /// Broken invariants, empty when valid.
  List<String> validate() => [
    if (!width.isFinite ||
        width < TextEffectLimits.minStrokeWidth ||
        width > TextEffectLimits.maxStrokeWidth)
      'stroke.width: out of range ($width)',
  ];
}

/// A (possibly blurred) drop shadow of a text's stroked silhouette
/// (Phase 8B).
@freezed
abstract class TextShadow with _$TextShadow {
  /// Creates a shadow.
  const factory({
    @Default(TextEffectLimits.defaultShadowArgb) int colorArgb,

    /// Offset length as a fraction of the font size.
    @Default(TextEffectLimits.defaultShadowDistance) double distance,

    /// Offset direction in degrees (0 = right, 90 = down).
    @Default(TextEffectLimits.defaultShadowAngle) double angleDegrees,

    /// Blur radius as a fraction of the font size (0 = hard edge).
    @Default(TextEffectLimits.defaultShadowBlur) double blur,
  }) = _TextShadow;

  const new _();

  /// Parses a shadow from JSON.
  factory fromJson(Map<String, dynamic> json) => _$TextShadowFromJson(json);

  /// Broken invariants, empty when valid.
  List<String> validate() => [
    if (!distance.isFinite ||
        distance < 0 ||
        distance > TextEffectLimits.maxShadowDistance)
      'shadow.distance: out of range ($distance)',
    if (!angleDegrees.isFinite || angleDegrees < 0 || angleDegrees >= 360)
      'shadow.angleDegrees: out of range ($angleDegrees)',
    if (!blur.isFinite || blur < 0 || blur > TextEffectLimits.maxShadowBlur)
      'shadow.blur: out of range ($blur)',
  ];
}

/// A rounded box drawn behind a whole text block (Phase 8B).
@freezed
abstract class TextBackground with _$TextBackground {
  /// Creates a background box.
  const factory({
    /// Box color; its alpha is the box opacity.
    @Default(TextEffectLimits.defaultBoxArgb) int colorArgb,

    /// Space between the text and the box edge, as a fraction of the font
    /// size.
    @Default(TextEffectLimits.defaultBoxPadding) double padding,

    /// Corner radius as a fraction of the font size.
    @Default(TextEffectLimits.defaultBoxRadius) double cornerRadius,
  }) = _TextBackground;

  const new _();

  /// Parses a background box from JSON.
  factory fromJson(Map<String, dynamic> json) => _$TextBackgroundFromJson(json);

  /// Broken invariants, empty when valid.
  List<String> validate() => [
    if (!padding.isFinite ||
        padding < 0 ||
        padding > TextEffectLimits.maxBoxPadding)
      'background.padding: out of range ($padding)',
    if (!cornerRadius.isFinite ||
        cornerRadius < 0 ||
        cornerRadius > TextEffectLimits.maxBoxRadius)
      'background.cornerRadius: out of range ($cornerRadius)',
  ];
}
