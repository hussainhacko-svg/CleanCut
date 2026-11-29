import 'package:cleancut/features/projects/domain/commands/project_commands.dart';
import 'package:cleancut/features/projects/domain/commands/text_commands.dart';
import 'package:cleancut/features/projects/domain/history/edit_command.dart';
import 'package:cleancut/features/projects/domain/model/text_clip.dart';
import 'package:cleancut/features/projects/domain/model/text_effects.dart';
import 'package:cleancut/features/projects/domain/model/text_style_preset.dart';
import 'package:cleancut/features/projects/domain/text_preset_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('8B text effects validation', () {
    test('defaults are valid', () {
      expect(const TextStyleSpec().validate(), isEmpty);
      expect(
        const TextStyleSpec(
          gradient: TextGradient(),
          strokes: [TextStroke()],
          shadows: [TextShadow()],
          background: TextBackground(),
        ).validate(),
        isEmpty,
      );
    });

    test('rejects out-of-range and non-finite values', () {
      const bad = TextStyleSpec(
        gradient: TextGradient(angleDegrees: 360),
        strokes: [
          TextStroke(width: 0),
          TextStroke(width: double.nan),
        ],
        shadows: [TextShadow(distance: -1, angleDegrees: -5, blur: 9)],
        background: TextBackground(padding: 2, cornerRadius: -1),
      );
      final problems = bad.validate();
      expect(problems, hasLength(8));
      expect(problems, everyElement(startsWith('style.')));
    });

    test('caps stacked strokes and shadows', () {
      final style = TextStyleSpec(
        strokes: List.filled(
          TextEffectLimits.maxStrokes + 1,
          const TextStroke(),
        ),
        shadows: List.filled(
          TextEffectLimits.maxShadows + 1,
          const TextShadow(),
        ),
      );
      expect(style.validate(), [
        'style.strokes: too many (5)',
        'style.shadows: too many (5)',
      ]);
      expect(
        TextStyleSpec(
          strokes: List.filled(TextEffectLimits.maxStrokes, const TextStroke()),
        ).validate(),
        isEmpty,
      );
    });

    test('a bad style makes its text clip invalid', () {
      const clip = TextClip(
        id: 't',
        text: 'x',
        durationUs: 1000000,
        style: TextStyleSpec(strokes: [TextStroke(width: 1)]),
      );
      expect(clip.validate(), isNotEmpty);
    });

    test('SetTextStyleCommand rejects invalid styles', () {
      final project = AddTextCommand(
        text: 'Hello',
        atUs: 0,
        newId: () => 't0',
        newTrackId: () => 'tt0',
      ).apply(newProject(id: 'p0', name: 'P', now: DateTime.utc(2026)));
      expect(
        () => const SetTextStyleCommand(
          't0',
          TextStyleSpec(strokes: [TextStroke(width: double.nan)]),
        ).apply(project),
        throwsA(isA<InvalidEditException>()),
      );
      expect(
        () => const SetTextStyleCommand(
          't0',
          TextStyleSpec(gradient: TextGradient(angleDegrees: 360)),
        ).apply(project),
        throwsA(isA<InvalidEditException>()),
      );
    });
  });

  group('TextLook', () {
    const styled = TextStyleSpec(
      fontId: 'cairo',
      fontSize: 0.2,
      colorArgb: 0xFF00FF00,
      bold: true,
      alignment: TextAlignment.right,
      letterSpacing: 0.1,
      lineHeight: 1.6,
      gradient: TextGradient(),
      strokes: [TextStroke()],
      shadows: [TextShadow()],
      background: TextBackground(),
    );

    test('of + applyTo carries the look and keeps the layout', () {
      final look = TextLook.of(styled);
      final applied = look.applyTo(const TextStyleSpec());
      expect(applied.fontId, 'cairo');
      expect(applied.bold, isTrue);
      expect(applied.strokes, styled.strokes);
      expect(applied.gradient, styled.gradient);
      expect(applied.background, styled.background);
      expect(applied.fontSize, TextStyleLimits.defaultFontSize);
      expect(applied.alignment, TextAlignment.center);
      expect(applied.letterSpacing, 0);
      expect(applied.lineHeight, TextStyleLimits.defaultLineHeight);
      expect(look.matches(styled), isTrue);
      expect(look.matches(const TextStyleSpec()), isFalse);
    });

    test('a look without a font keeps the target font', () {
      const look = TextLook(strokes: [TextStroke()]);
      final applied = look.applyTo(styled);
      expect(applied.fontId, 'cairo');
      expect(applied.gradient, isNull);
      expect(applied.shadows, isEmpty);
      expect(applied.background, isNull);
      expect(applied.fontSize, 0.2);
    });

    test('the plain preset clears every effect', () {
      final plain = builtInTextPresets.first.look.applyTo(styled);
      expect(plain.gradient, isNull);
      expect(plain.strokes, isEmpty);
      expect(plain.shadows, isEmpty);
      expect(plain.background, isNull);
      expect(plain.colorArgb, TextStyleLimits.defaultColorArgb);
      expect(plain.bold, isFalse);
    });

    test('round-trips through JSON', () {
      final look = TextLook.of(styled);
      expect(TextLook.fromJson(look.toJson()), look);
      const preset = TextStylePreset(id: 'p', look: TextLook());
      expect(TextStylePreset.fromJson(preset.toJson()), preset);
    });

    test(
      'gradient looks ignore hidden solid colorArgb for match and dedupe',
      () {
        const grad = TextGradient(startArgb: 0xFFFFD452, endArgb: 0xFFFF4D6D);
        const fromRed = TextStyleSpec(
          fontId: 'cairo',
          colorArgb: 0xFFFF0000,
          bold: true,
          gradient: grad,
          strokes: [TextStroke(colorArgb: 0xFF2A0F1E, width: 0.05)],
        );
        const fromWhite = TextStyleSpec(
          fontId: 'cairo',
          bold: true,
          gradient: grad,
          strokes: [TextStroke(colorArgb: 0xFF2A0F1E, width: 0.05)],
        );
        expect(TextLook.of(fromRed), TextLook.of(fromWhite));
        final sunset = builtInTextPresets.firstWhere(
          (p) => p.id == 'builtin.sunset',
        );
        expect(sunset.look.matches(fromRed), isTrue);
        expect(sunset.look.matches(fromWhite), isTrue);

        final saved = withSavedLook(
          const [
            TextStylePreset(
              id: '1',
              look: TextLook(colorArgb: 0xFFFF0000, gradient: grad),
            ),
          ],
          const TextLook(gradient: grad),
          id: '2',
        );
        expect(saved, hasLength(1));
        expect(saved.single.id, '1');
      },
    );
  });

  group('built-in presets', () {
    test('are valid, unique, font-free and marked built in', () {
      final ids = {for (final p in builtInTextPresets) p.id};
      expect(ids, hasLength(builtInTextPresets.length));
      for (final p in builtInTextPresets) {
        expect(p.look.validate(), isEmpty, reason: p.id);
        expect(p.look.fontId, isNull, reason: p.id);
        expect(p.isBuiltIn, isTrue, reason: p.id);
        expect(p.look.applyTo(const TextStyleSpec()).validate(), isEmpty);
      }
    });
  });

  group('withSavedLook', () {
    const a = TextLook(colorArgb: 0xFF000001);
    const b = TextLook(colorArgb: 0xFF000002);

    test('prepends a new look', () {
      final list = withSavedLook(
        [const TextStylePreset(id: '1', look: a)],
        b,
        id: '2',
      );
      expect([for (final p in list) p.id], ['2', '1']);
      expect(list.first.isBuiltIn, isFalse);
    });

    test('moves an existing look to the front instead of duplicating', () {
      final list = withSavedLook(
        const [
          TextStylePreset(id: '1', look: a),
          TextStylePreset(id: '2', look: b),
        ],
        b,
        id: '3',
      );
      expect([for (final p in list) p.id], ['2', '1']);
    });

    test('drops the oldest past the cap', () {
      final full = [
        for (var i = 0; i < TextStylePreset.maxSaved; i++)
          TextStylePreset(
            id: '$i',
            look: TextLook(colorArgb: i),
          ),
      ];
      final list = withSavedLook(full, b, id: 'new');
      expect(list, hasLength(TextStylePreset.maxSaved));
      expect(list.first.id, 'new');
      expect(list.last.id, '${TextStylePreset.maxSaved - 2}');
    });

    test('ignores invalid looks', () {
      const list = [TextStylePreset(id: '1', look: a)];
      final next = withSavedLook(
        list,
        const TextLook(strokes: [TextStroke(width: 9)]),
        id: '2',
      );
      expect(identical(next, list), isTrue);
    });
  });
}
