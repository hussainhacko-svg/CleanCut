import 'package:cleancut/features/projects/domain/model/text_clip.dart';
import 'package:cleancut/features/projects/domain/model/text_effects.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'text_style_preset.freezed.dart';
part 'text_style_preset.g.dart';

/// The "look" part of a [TextStyleSpec] that a style preset carries: fill,
/// strokes, shadows, background box, and optionally the font (Phase 8B).
///
/// Layout properties (size, alignment, letter spacing, line height) are not
/// part of a look, so applying a preset never reflows the text.
@freezed
abstract class TextLook with _$TextLook {
  /// Creates a look. A null [fontId] keeps the target's font, which lets
  /// built-in presets work for Latin and Arabic text alike.
  const factory({
    String? fontId,
    @Default(TextStyleLimits.defaultColorArgb) int colorArgb,
    @Default(false) bool bold,
    @Default(false) bool italic,
    @Default(false) bool underline,
    TextGradient? gradient,
    @Default(<TextStroke>[]) List<TextStroke> strokes,
    @Default(<TextShadow>[]) List<TextShadow> shadows,
    TextBackground? background,
  }) = _TextLook;

  const new _();

  /// Captures the full look of [style], including its font.
  ///
  /// When [TextStyleSpec.gradient] is set, the unused solid [colorArgb] is
  /// normalized so visually identical gradient looks deduplicate cleanly.
  factory of(TextStyleSpec style) => TextLook(
    fontId: style.fontId,
    colorArgb: style.gradient != null
        ? TextStyleLimits.defaultColorArgb
        : style.colorArgb,
    bold: style.bold,
    italic: style.italic,
    underline: style.underline,
    gradient: style.gradient,
    strokes: style.strokes,
    shadows: style.shadows,
    background: style.background,
  );

  /// Parses a look from JSON.
  factory fromJson(Map<String, dynamic> json) => _$TextLookFromJson(json);

  /// Canonical form of this look: ignores the unused [colorArgb] while a
  /// [gradient] is active.
  TextLook get canonical => gradient == null
      ? this
      : copyWith(colorArgb: TextStyleLimits.defaultColorArgb);

  /// [style] with this look applied; layout properties stay as they are.
  TextStyleSpec applyTo(TextStyleSpec style) => style.copyWith(
    fontId: fontId ?? style.fontId,
    colorArgb: gradient != null ? gradient!.startArgb : colorArgb,
    bold: bold,
    italic: italic,
    underline: underline,
    gradient: gradient,
    strokes: strokes,
    shadows: shadows,
    background: background,
  );

  /// Whether applying this look to [style] produces the same visual look.
  bool matches(TextStyleSpec style) {
    final applied = applyTo(style);
    if (gradient != null && style.gradient != null) {
      return applied.copyWith(colorArgb: style.colorArgb) == style;
    }
    return applied == style;
  }

  /// Broken invariants, empty when valid.
  List<String> validate() => [
    if (fontId != null && fontId!.isEmpty) 'look.fontId: empty',
    if (strokes.length > TextEffectLimits.maxStrokes) 'look.strokes: too many',
    if (shadows.length > TextEffectLimits.maxShadows) 'look.shadows: too many',
    ...?gradient?.validate(),
    for (final s in strokes) ...s.validate(),
    for (final s in shadows) ...s.validate(),
    ...?background?.validate(),
  ];
}

/// A named-by-id text style preset: built in, or saved by the user into the
/// app-wide preset list (Phase 8B).
@freezed
abstract class TextStylePreset with _$TextStylePreset {
  /// Creates a preset.
  const factory({required String id, required TextLook look}) =
      _TextStylePreset;

  const new _();

  /// Parses a preset from JSON.
  factory fromJson(Map<String, dynamic> json) =>
      _$TextStylePresetFromJson(json);

  /// Whether this preset ships with the app (cannot be deleted).
  bool get isBuiltIn => id.startsWith(builtInIdPrefix);

  /// Id prefix reserved for [builtInTextPresets].
  static const builtInIdPrefix = 'builtin.';

  /// Most user-saved presets kept; saving more drops the oldest.
  static const int maxSaved = 40;
}

/// Bundled CapCut-style presets. None sets a font, so they suit any script.
const List<TextStylePreset> builtInTextPresets = [
  TextStylePreset(id: 'builtin.plain', look: TextLook()),
  TextStylePreset(
    id: 'builtin.outline',
    look: TextLook(strokes: [TextStroke(width: 0.1)]),
  ),
  TextStylePreset(
    id: 'builtin.subtitle',
    look: TextLook(
      colorArgb: 0xFFFFE14D,
      bold: true,
      strokes: [TextStroke(width: 0.12)],
    ),
  ),
  TextStylePreset(
    id: 'builtin.shadow',
    look: TextLook(
      shadows: [TextShadow(distance: 0.05, blur: 0.04, colorArgb: 0xB3000000)],
    ),
  ),
  TextStylePreset(
    id: 'builtin.neon',
    look: TextLook(
      strokes: [TextStroke(colorArgb: 0xFF3DF2FF, width: 0.05)],
      shadows: [
        TextShadow(colorArgb: 0xFF3DF2FF, distance: 0, blur: 0.35),
        TextShadow(colorArgb: 0xCC3DF2FF, distance: 0, blur: 0.12),
      ],
    ),
  ),
  TextStylePreset(
    id: 'builtin.pop',
    look: TextLook(
      bold: true,
      strokes: [TextStroke(colorArgb: 0xFFFF3D7F, width: 0.1), TextStroke()],
    ),
  ),
  TextStylePreset(
    id: 'builtin.retro',
    look: TextLook(
      colorArgb: 0xFFFFE14D,
      bold: true,
      strokes: [TextStroke(colorArgb: 0xFFE63946)],
      shadows: [TextShadow(colorArgb: 0xFF1D1D1D, distance: 0.14, blur: 0)],
    ),
  ),
  TextStylePreset(
    id: 'builtin.sunset',
    look: TextLook(
      bold: true,
      gradient: TextGradient(startArgb: 0xFFFFD452, endArgb: 0xFFFF4D6D),
      strokes: [TextStroke(colorArgb: 0xFF2A0F1E, width: 0.05)],
    ),
  ),
  TextStylePreset(
    id: 'builtin.ocean',
    look: TextLook(
      bold: true,
      gradient: TextGradient(
        startArgb: 0xFF6EE7F9,
        endArgb: 0xFF4F46E5,
        angleDegrees: 0,
      ),
      shadows: [TextShadow(distance: 0.04, blur: 0.1)],
    ),
  ),
  TextStylePreset(
    id: 'builtin.boxDark',
    look: TextLook(background: TextBackground()),
  ),
  TextStylePreset(
    id: 'builtin.boxLight',
    look: TextLook(
      colorArgb: 0xFF111111,
      background: TextBackground(colorArgb: 0xFFFFFFFF),
    ),
  ),
  TextStylePreset(
    id: 'builtin.boxPastel',
    look: TextLook(
      colorArgb: 0xFF2B2B2B,
      background: TextBackground(
        colorArgb: 0xFFFFD6E8,
        cornerRadius: 0.6,
        padding: 0.35,
      ),
    ),
  ),
];
