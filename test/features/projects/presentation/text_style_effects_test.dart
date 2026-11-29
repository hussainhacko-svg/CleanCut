// Phase 8B: TextStylePanel gradient fill, stacked strokes and shadows,
// background box, presets, and the app-wide saved presets provider.
import 'dart:async';

import 'package:cleancut/features/projects/domain/model/text_clip.dart';
import 'package:cleancut/features/projects/domain/model/text_effects.dart';
import 'package:cleancut/features/projects/domain/model/text_style_preset.dart';
import 'package:cleancut/features/projects/domain/text_preset_repository.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/text_effect_tabs.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/text_look_preview.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/text_style_panel.dart';
import 'package:cleancut/features/projects/presentation/project_providers.dart';
import 'package:cleancut/features/projects/presentation/text_preset_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';

/// Pumps a [TextStylePanel] bound to local state; returns accessors.
Future<_PanelHarness> _pumpPanel(
  WidgetTester tester, {
  TextStyleSpec style = const TextStyleSpec(),
  List<TextStylePreset> saved = const [],
}) async {
  final h = _PanelHarness(style, saved);
  await tester.pumpWidget(
    localizedApp(
      Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => TextStylePanel(
            style: h.style,
            opacity: 1,
            opacityAnimated: false,
            opacityKeyframeActive: false,
            containsArabic: false,
            onStyleChanged: (next) => setState(() {
              h.style = next;
              h.live++;
            }),
            onStyleSet: (next) => setState(() {
              h.style = next;
              h.sets++;
            }),
            onStyleDragEnd: () => h.dragEnds++,
            onOpacityDrag: (_) {},
            onOpacitySet: (_) {},
            onOpacityDragEnd: () {},
            onToggleOpacityKeyframe: () {},
            onClose: () {},
            savedPresets: h.saved,
            onSavePreset: (look) => setState(
              () => h.saved = [
                TextStylePreset(id: 's${h.saved.length}', look: look),
                ...h.saved,
              ],
            ),
            onDeletePreset: (id) => setState(
              () => h.saved = [
                for (final p in h.saved)
                  if (p.id != id) p,
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return h;
}

class _PanelHarness {
  new(this.style, this.saved);

  TextStyleSpec style;
  List<TextStylePreset> saved;
  int live = 0;
  int sets = 0;
  int dragEnds = 0;
}

Future<void> _openTab(WidgetTester tester, String label) async {
  final tab = find.text(label).first;
  await tester.ensureVisible(tab);
  await tester.pumpAndSettle();
  await tester.tap(tab);
  await tester.pumpAndSettle();
}

Future<void> _typeValue(WidgetTester tester, String shown, String typed) async {
  await tester.tap(find.text(shown).last);
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), typed);
  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Color tab switches to a gradient, edits stops and angle', (
    tester,
  ) async {
    final h = await _pumpPanel(
      tester,
      style: const TextStyleSpec(colorArgb: 0xFFFFD166),
    );
    await _openTab(tester, 'Color');

    await tester.tap(find.byKey(const ValueKey('textFillGradient')));
    await tester.pump();
    expect(h.style.gradient, isNotNull);
    // The current solid color becomes the gradient start.
    expect(h.style.gradient?.startArgb, 0xFFFFD166);

    // Edit the End stop with a swatch.
    await tester.tap(find.byKey(const ValueKey('textGradientEnd')));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Color 2'));
    await tester.pump();
    expect(h.style.gradient?.endArgb, 0xFF000000);
    expect(h.style.gradient?.startArgb, 0xFFFFD166);

    // Type an exact angle.
    await _typeValue(tester, '90°', '30');
    expect(h.style.gradient?.angleDegrees, 30);

    // Reset clears the gradient and restores the default color.
    await tester.tap(find.text('Reset'));
    await tester.pump();
    expect(h.style.gradient, isNull);
    expect(h.style.colorArgb, TextStyleLimits.defaultColorArgb);

    // Back to Solid keeps the gradient start as the solid color.
    await tester.tap(find.byKey(const ValueKey('textFillGradient')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('textFillSolid')));
    await tester.pump();
    expect(h.style.gradient, isNull);
    expect(h.style.colorArgb, TextStyleLimits.defaultColorArgb);
  });

  testWidgets('Stroke tab stacks, edits, removes and resets strokes', (
    tester,
  ) async {
    final h = await _pumpPanel(tester);
    await _openTab(tester, 'Stroke');

    await tester.tap(find.byKey(const ValueKey('textStrokeAddFirst')));
    await tester.pump();
    expect(h.style.strokes, [const TextStroke()]);

    // A second ring alternates to white, and becomes the selected layer.
    await tester.tap(find.byKey(const ValueKey('textStrokeAdd')));
    await tester.pump();
    expect(h.style.strokes, hasLength(2));
    expect(h.style.strokes[1].colorArgb, 0xFFFFFFFF);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Stroke 2')),
      isSemantics(isSelected: true),
    );

    // Typed width edits only the selected ring.
    await _typeValue(tester, '8', '20');
    expect(h.style.strokes[1].width, closeTo(0.2, 1e-9));
    expect(h.style.strokes[0].width, TextEffectLimits.defaultStrokeWidth);

    // Slider drag is live and sealed on release.
    await tester.drag(find.byType(Slider), const Offset(-30, 0));
    await tester.pump();
    expect(h.live, greaterThan(0));
    expect(h.dragEnds, 1);

    // The add button disables at the cap.
    await tester.tap(find.byKey(const ValueKey('textStrokeAdd')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('textStrokeAdd')));
    await tester.pump();
    expect(h.style.strokes, hasLength(TextEffectLimits.maxStrokes));
    final add = tester.widget<IconButton>(
      find.byKey(const ValueKey('textStrokeAdd')),
    );
    expect(add.onPressed, isNull);

    // Remove the selected (last) ring.
    await tester.tap(find.byKey(const ValueKey('textStrokeRemove')));
    await tester.pump();
    expect(h.style.strokes, hasLength(3));

    await tester.tap(find.text('Reset'));
    await tester.pump();
    expect(h.style.strokes, isEmpty);
    expect(find.byKey(const ValueKey('textStrokeAddFirst')), findsOneWidget);
  });

  testWidgets('Shadow tab adds a shadow and edits opacity, angle and blur', (
    tester,
  ) async {
    final h = await _pumpPanel(tester);
    await _openTab(tester, 'Shadow');

    await tester.tap(find.byKey(const ValueKey('textShadowAddFirst')));
    await tester.pump();
    expect(h.style.shadows, [const TextShadow()]);

    // Picking a swatch keeps the shadow's opacity.
    await tester.tap(find.bySemanticsLabel('Color 1'));
    await tester.pump();
    expect(h.style.shadows.single.colorArgb, 0x99FFFFFF);

    await _typeValue(tester, '60%', '25');
    expect(h.style.shadows.single.colorArgb >>> 24, 64);
    expect(h.style.shadows.single.colorArgb & 0xFFFFFF, 0xFFFFFF);

    await _typeValue(tester, '45°', '270');
    expect(h.style.shadows.single.angleDegrees, 270);

    // Distance and Blur both show 6 / 8 by default; type blur 0.
    await _typeValue(tester, '8', '0');
    expect(h.style.shadows.single.blur, 0);

    await tester.tap(find.byKey(const ValueKey('textShadowRemove')));
    await tester.pump();
    expect(h.style.shadows, isEmpty);
  });

  testWidgets('Box tab adds, styles and removes the background box', (
    tester,
  ) async {
    final h = await _pumpPanel(tester);
    await _openTab(tester, 'Box');

    await tester.tap(find.byKey(const ValueKey('textBoxAdd')));
    await tester.pump();
    expect(h.style.background, const TextBackground());

    await _typeValue(tester, '25', '50');
    expect(h.style.background?.padding, closeTo(0.5, 1e-9));

    await _typeValue(tester, '80%', '100');
    expect(h.style.background?.colorArgb, 0xFF000000);

    await tester.tap(find.byKey(const ValueKey('textBoxRemove')));
    await tester.pump();
    expect(h.style.background, isNull);
  });

  testWidgets('Presets tab applies, saves and deletes looks', (tester) async {
    final h = await _pumpPanel(
      tester,
      style: const TextStyleSpec(fontId: 'cairo', fontSize: 0.2),
    );
    await _openTab(tester, 'Presets');
    expect(find.byType(TextLookPreview), findsWidgets);

    // Apply the outline preset: font and size are kept.
    await tester.tap(
      find.byKey(const ValueKey(('textPreset', 'builtin.outline'))),
    );
    await tester.pump();
    expect(h.style.strokes, [const TextStroke(width: 0.1)]);
    expect(h.style.fontId, 'cairo');
    expect(h.style.fontSize, 0.2);
    expect(h.sets, 1);

    // Save the current look; the save tile then disables.
    await tester.tap(find.byKey(const ValueKey('textPresetSave')));
    await tester.pumpAndSettle();
    expect(h.saved, hasLength(1));
    expect(h.saved.single.look.fontId, 'cairo');
    expect(find.text('Style saved to presets'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Save style')),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
    );

    // Apply plain, then the saved one again.
    await tester.tap(
      find.byKey(const ValueKey(('textPreset', 'builtin.plain'))),
    );
    await tester.pump();
    expect(h.style.strokes, isEmpty);
    await tester.tap(find.byKey(const ValueKey(('textPreset', 's0'))));
    await tester.pump();
    expect(h.style.strokes, hasLength(1));

    // Long-press a saved preset to delete it.
    await tester.longPress(find.byKey(const ValueKey(('textPreset', 's0'))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('textPresetDelete')));
    await tester.pumpAndSettle();
    expect(h.saved, isEmpty);
  });

  test('SavedTextPresets saves to the front, dedupes and deletes', () async {
    final repo = InMemoryTextPresetRepository();
    var n = 0;
    final container = ProviderContainer(
      overrides: [
        textPresetRepositoryProvider.overrideWith((ref) async => repo),
        idGeneratorProvider.overrideWithValue(() => 'id${n++}'),
      ],
    );
    addTearDown(container.dispose);
    final notifier = container.read(savedTextPresetsProvider.notifier);
    expect(await container.read(savedTextPresetsProvider.future), isEmpty);

    const a = TextLook(colorArgb: 0xFF000001);
    const b = TextLook(colorArgb: 0xFF000002);
    await notifier.save(a);
    await notifier.save(b);
    await notifier.save(a);
    final ids = [for (final p in repo.presets) p.id];
    expect(ids, ['id0', 'id1']);
    expect(container.read(savedTextPresetsProvider).value, repo.presets);

    await notifier.delete('id1');
    expect([for (final p in repo.presets) p.id], ['id0']);
    final saves = repo.saves;
    await notifier.delete('missing');
    expect(repo.saves, saves);
    // Invalid looks are not saved.
    await notifier.save(const TextLook(strokes: [TextStroke(width: 9)]));
    expect(repo.saves, saves);
  });

  testWidgets(
    'TextLookPreview paints gradient drop shadows outside ShaderMask',
    (tester) async {
      final ocean = builtInTextPresets.firstWhere(
        (p) => p.id == 'builtin.ocean',
      );
      await tester.pumpWidget(
        localizedApp(
          Scaffold(
            body: TextLookPreview(look: ocean.look, fallbackFontId: 'manrope'),
          ),
        ),
      );
      final mask = tester.widget<ShaderMask>(find.byType(ShaderMask));
      final maskedText = mask.child! as Text;
      expect(maskedText.style?.shadows, isNull);
      expect(maskedText.style?.color, Colors.white);

      final texts = tester.widgetList<Text>(find.byType(Text)).toList();
      expect(texts, hasLength(2));
      expect(texts.first.style?.shadows, hasLength(1));
      expect(texts.first.style?.color, Colors.transparent);
    },
  );

  testWidgets('Preset tiles scale down only and reject NaN dialog inputs', (
    tester,
  ) async {
    final h = await _pumpPanel(
      tester,
      style: const TextStyleSpec(strokes: [TextStroke()]),
    );
    await _openTab(tester, 'Presets');
    final presetBoxes = tester.widgetList<FittedBox>(
      find.descendant(
        of: find.byType(TextPresetsTab),
        matching: find.byType(FittedBox),
      ),
    );
    expect(presetBoxes, isNotEmpty);
    for (final box in presetBoxes) {
      expect(box.fit, BoxFit.scaleDown);
    }

    // Typing NaN in a numeric value dialog keeps Save disabled.
    await _openTab(tester, 'Stroke');
    await tester.tap(find.text('8').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'NaN');
    await tester.pump();
    final saveButton = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(saveButton.onPressed, isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(h.style.strokes.single.width, TextEffectLimits.defaultStrokeWidth);
  });

  testWidgets('Color tab resets active gradient stop to Start after Solid', (
    tester,
  ) async {
    final h = await _pumpPanel(tester);
    await _openTab(tester, 'Color');
    await tester.tap(find.byKey(const ValueKey('textFillGradient')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('textGradientEnd')));
    await tester.pump();

    // Switch back to Solid and re-enable Gradient: Start should be active.
    await tester.tap(find.byKey(const ValueKey('textFillSolid')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('textFillGradient')));
    await tester.pump();
    expect(
      tester.getSemantics(find.byKey(const ValueKey('textGradientStart'))),
      isSemantics(isSelected: true),
    );
    expect(h.style.gradient, isNotNull);
  });

  testWidgets('Tall tabs keep panel header and tabs pinned while scrolling', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedApp(
        Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: TextStylePanel(
                style: const TextStyleSpec(shadows: [TextShadow()]),
                opacity: 1,
                opacityAnimated: false,
                opacityKeyframeActive: false,
                containsArabic: false,
                onStyleChanged: (_) {},
                onStyleSet: (_) {},
                onStyleDragEnd: () {},
                onOpacityDrag: (_) {},
                onOpacitySet: (_) {},
                onOpacityDragEnd: () {},
                onToggleOpacityKeyframe: () {},
                onClose: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await _openTab(tester, 'Shadow');
    final titleBefore = tester.getTopLeft(find.text('Text style'));
    final tabBefore = tester.getTopLeft(find.text('Shadow'));
    final blurBefore = tester.getTopLeft(
      find.byKey(const ValueKey('textShadowBlur')),
    );

    // Scroll the Shadow tab body to reveal the bottom Blur slider.
    await tester.drag(
      find.byKey(const ValueKey('textShadowOpacity')),
      const Offset(0, -180),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Text style')), titleBefore);
    expect(tester.getTopLeft(find.text('Shadow')), tabBefore);
    final blurAfter = tester.getTopLeft(
      find.byKey(const ValueKey('textShadowBlur')),
    );
    expect(blurAfter.dy, lessThan(blurBefore.dy));
  });

  test(
    'SavedTextPresets serializes overlapping saves and rolls back on error',
    () async {
      final loadCompleter = Completer<List<TextStylePreset>>();
      var failSave = false;
      final stored = <TextStylePreset>[];
      final repo = _ScriptedTextPresetRepository(
        onLoad: () => loadCompleter.future,
        onSave: (presets) async {
          if (failSave) throw Exception('disk full');
          stored
            ..clear()
            ..addAll(presets);
        },
      );
      var n = 0;
      final container = ProviderContainer(
        overrides: [
          textPresetRepositoryProvider.overrideWith((ref) async => repo),
          idGeneratorProvider.overrideWithValue(() => 'id${n++}'),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(savedTextPresetsProvider.notifier);

      // Fire two overlapping saves before initial load completes.
      final f1 = notifier.save(const TextLook(colorArgb: 0xFF000001));
      final f2 = notifier.save(const TextLook(colorArgb: 0xFF000002));
      loadCompleter.complete(const []);
      await Future.wait([f1, f2]);
      expect([for (final p in stored) p.id], ['id1', 'id0']);

      // A failed write restores the previous in-memory list.
      failSave = true;
      await expectLater(notifier.delete('id1'), throwsA(isA<Exception>()));
      expect(
        [for (final p in container.read(savedTextPresetsProvider).value!) p.id],
        ['id1', 'id0'],
      );
    },
  );
}

class _ScriptedTextPresetRepository implements TextPresetRepository {
  const new({required this.onLoad, required this.onSave});

  final Future<List<TextStylePreset>> Function() onLoad;
  final Future<void> Function(List<TextStylePreset>) onSave;

  @override
  Future<List<TextStylePreset>> loadAll() => onLoad();

  @override
  Future<void> saveAll(List<TextStylePreset> presets) => onSave(presets);
}
