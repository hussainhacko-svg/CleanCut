import 'dart:math' as math;

import 'package:cleancut/features/projects/domain/model/text_font.dart';
import 'package:cleancut/features/projects/domain/model/text_style_preset.dart';
import 'package:flutter/material.dart';

/// A small static sample ("Aa" / "أب") of a [TextLook] for preset tiles.
///
/// This is panel chrome only, like the font cards: the video preview and
/// export are always drawn by the native `TextRenderEffect`.
class TextLookPreview extends StatelessWidget {
  /// Creates a preview of [look]; a look without a font uses [fallbackFontId].
  const new({
    required this.look,
    required this.fallbackFontId,
    this.fontSize = 22,
    super.key,
  });

  /// The look to show.
  final TextLook look;

  /// Font used when [look] does not set one (built-in presets).
  final String fallbackFontId;

  /// Sample font size in logical pixels; effect sizes scale with it.
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final font = TextFont.byId(look.fontId ?? fallbackFontId);
    final sample = font.supportsArabic ? 'أب' : 'Aa';
    final em = fontSize;
    final base = TextStyle(
      fontFamily: font.flutterFamily,
      fontSize: em,
      height: 1.1,
      fontWeight: look.bold ? FontWeight.w700 : FontWeight.w500,
      fontVariations: font.isVariable
          ? [FontVariation.weight(look.bold ? 700 : 500)]
          : null,
      fontStyle: look.italic ? FontStyle.italic : FontStyle.normal,
      decoration: look.underline ? TextDecoration.underline : null,
    );
    // Data, not design tokens: every color below is a user/preset style color.
    final shadows = [
      for (final s in look.shadows)
        Shadow(
          color: Color(s.colorArgb),
          offset: Offset(
            s.distance * em * math.cos(s.angleDegrees * math.pi / 180),
            s.distance * em * math.sin(s.angleDegrees * math.pi / 180),
          ),
          blurRadius: s.blur * em,
        ),
    ];
    var extent = 0.0;
    final extents = [for (final s in look.strokes) extent += s.width];
    final gradientShadowLayer =
        look.strokes.isEmpty && look.gradient != null && shadows.isNotEmpty;
    final layers = <Widget>[
      if (gradientShadowLayer)
        // Paint drop shadows outside ShaderMask so the gradient never tints
        // the shadow's own color.
        Text(
          sample,
          maxLines: 1,
          style: base.copyWith(color: Colors.transparent, shadows: shadows),
        ),
      for (var i = look.strokes.length - 1; i >= 0; i--)
        Text(
          sample,
          maxLines: 1,
          style: base.copyWith(
            shadows: i == look.strokes.length - 1 ? shadows : null,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = extents[i] * em * 2
              ..strokeJoin = StrokeJoin.round
              ..color = Color(look.strokes[i].colorArgb),
          ),
        ),
      _fill(
        sample,
        base.copyWith(
          shadows: look.strokes.isEmpty && !gradientShadowLayer
              ? shadows
              : null,
        ),
      ),
    ];
    Widget content = Stack(alignment: Alignment.center, children: layers);
    final box = look.background;
    if (box != null) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          color: Color(box.colorArgb),
          borderRadius: BorderRadius.circular(box.cornerRadius * em),
        ),
        child: Padding(
          padding: EdgeInsets.all(box.padding * em * 0.6),
          child: content,
        ),
      );
    }
    return ExcludeSemantics(child: content);
  }

  Widget _fill(String sample, TextStyle style) {
    final gradient = look.gradient;
    if (gradient == null) {
      return Text(
        sample,
        maxLines: 1,
        style: style.copyWith(color: Color(look.colorArgb)),
      );
    }
    final rad = gradient.angleDegrees * math.pi / 180;
    final dir = Alignment(math.cos(rad), math.sin(rad));
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: LinearGradient(
        begin: -dir,
        end: dir,
        colors: [Color(gradient.startArgb), Color(gradient.endArgb)],
      ).createShader,
      child: Text(
        sample,
        maxLines: 1,
        // Opaque mask so BlendMode.srcIn preserves both gradient stops' alpha.
        style: style.copyWith(color: Colors.white),
      ),
    );
  }
}
