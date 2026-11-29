// Phase 8A: text clips, Arabic typing, inline editing, TextStylePanel, and
// timeline/editor text tools.
import 'package:cleancut/features/projects/domain/commands/text_commands.dart';
import 'package:cleancut/features/projects/domain/model/project.dart';
import 'package:cleancut/features/projects/domain/model/text_clip.dart';
import 'package:cleancut/features/projects/domain/model/time.dart';
import 'package:cleancut/features/projects/presentation/editor/overlays/text_edit_overlay.dart';
import 'package:cleancut/features/projects/presentation/editor/overlays/transform_gizmo.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/text_style_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/timeline/timeline_view.dart';
import 'package:cleancut/features/projects/presentation/project_screen.dart';
import 'package:cleancut/features/projects/presentation/project_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../domain/fixtures.dart';

const int s = Micros.perSecond;

void main() {
  late TestEnv env;

  Future<void> pumpEditor(WidgetTester tester, {Project? initial}) async {
    env = TestEnv(
      projects: [
        initial ?? project(mainSeconds: [6]),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: env.overrides,
        child: localizedApp(const ProjectScreen(projectId: 'p1')),
      ),
    );
    await tester.pumpAndSettle();
    env.engine.emitState(
      durationUs: (initial ?? project(mainSeconds: [6])).durationUs,
    );
    await tester.pump();
  }

  Project present(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(ProjectScreen)))
          .read(projectSessionProvider('p1'))
          .requireValue
          .history
          .present;

  testWidgets('TextEditOverlay switches to RTL when typing Arabic text', (
    tester,
  ) async {
    var edited = 'Hello';
    var doneCalls = 0;
    await tester.pumpWidget(
      localizedApp(
        Scaffold(
          body: TextEditOverlay(
            initialText: edited,
            style: const TextStyleSpec(),
            onChanged: (v) => edited = v,
            onDone: () => doneCalls++,
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.enterText(
      find.byKey(TextEditOverlay.fieldKey),
      'مرحبا بالعالم',
    );
    await tester.pump();

    expect(edited, 'مرحبا بالعالم');
    final field = tester.widget<TextField>(
      find.byKey(TextEditOverlay.fieldKey),
    );
    expect(field.textDirection, TextDirection.rtl);

    await tester.tap(find.byKey(TextEditOverlay.doneKey));
    await tester.pump();
    expect(doneCalls, 1);
  });

  testWidgets(
    'TextStylePanel supports Arabic/Latin font filter, color, toggles, and tab reset',
    (tester) async {
      var style = const TextStyleSpec();
      var opacity = 1.0;
      var closed = false;
      var kfToggled = 0;

      await tester.pumpWidget(
        localizedApp(
          Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => TextStylePanel(
                style: style,
                opacity: opacity,
                opacityAnimated: false,
                opacityKeyframeActive: false,
                containsArabic: false,
                onStyleChanged: (next) => setState(() => style = next),
                onStyleSet: (next) => setState(() => style = next),
                onStyleDragEnd: () {},
                onOpacityDrag: (v) => setState(() => opacity = v),
                onOpacitySet: (v) => setState(() => opacity = v),
                onOpacityDragEnd: () {},
                onToggleOpacityKeyframe: () => kfToggled++,
                onClose: () => closed = true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Switch filter to Arabic and pick Cairo font.
      await tester.tap(find.text('Arabic'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey(('textFont', 'cairo'))));
      await tester.pump();
      expect(style.fontId, 'cairo');

      // Reset on Font tab restores default font.
      await tester.tap(find.text('Reset'));
      await tester.pump();
      expect(style.fontId, 'manrope');

      // Color tab: toggle opacity keyframe.
      await tester.tap(find.text('Color'));
      await tester.pump();
      await tester.tap(find.byTooltip('Add Opacity keyframe'));
      await tester.pump();
      expect(kfToggled, 1);

      // Spacing tab: toggle Bold, Italic, Underline, and Right alignment.
      await tester.tap(find.text('Spacing'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('textBoldToggle')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('textItalicToggle')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('textUnderlineToggle')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey(('textAlign', 'right'))));
      await tester.pump();
      expect(style.bold, isTrue);
      expect(style.italic, isTrue);
      expect(style.underline, isTrue);
      expect(style.alignment, TextAlignment.right);

      // Close panel.
      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      expect(closed, isTrue);
    },
  );

  testWidgets(
    'Text dock adds text, edits Arabic inline, styles, splits, duplicates, '
    'and deletes',
    (tester) async {
      await pumpEditor(tester);
      env.engine.emitPosition(1 * s);
      await tester.pump();

      // Tap Text dock tool -> adds text clip at 1s and opens inline editor.
      await tester.tap(find.byTooltip('Text'));
      await tester.pumpAndSettle();
      expect(present(tester).textTracks, hasLength(1));
      expect(find.byType(TextEditOverlay), findsOneWidget);
      expect(find.byType(LanePill), findsOneWidget);

      // Type Arabic text and tap Done.
      await tester.enterText(
        find.byKey(TextEditOverlay.fieldKey),
        'أهلا وسهلا',
      );
      await tester.pump();
      await tester.tap(find.byKey(TextEditOverlay.doneKey));
      await tester.pumpAndSettle();

      expect(find.byType(TextEditOverlay), findsNothing);
      expect(find.byType(TransformGizmo), findsOneWidget);
      expect(
        present(tester).textTracks.single.items.single.clip.text,
        'أهلا وسهلا',
      );

      // Engine received the text clip spec.
      final lastSpec = env.engine.specs.last;
      expect(lastSpec.textTracks, hasLength(1));
      expect(lastSpec.textTracks.single.clips.single.text, 'أهلا وسهلا');

      // Open Style panel and switch to Cairo (Arabic filter auto-selected).
      await tester.tap(find.byTooltip('Style'));
      await tester.pumpAndSettle();
      expect(find.byType(TextStylePanel), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey(('textFont', 'cairo'))));
      await tester.pump();
      expect(
        present(tester).textTracks.single.items.single.clip.style.fontId,
        'cairo',
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      // Split at 2.5s (1.5s into [1s..4s]).
      env.engine.emitPosition(2500000);
      await tester.pump();
      await tester.tap(find.byTooltip('Split'));
      await tester.pump();
      expect(present(tester).textTracks.single.items, hasLength(2));

      // Duplicate first half.
      await tester.tap(find.byTooltip('Duplicate'));
      await tester.pump();
      final totalTexts = present(tester).textTracks
          .fold<int>(0, (sum, t) => sum + t.items.length);
      expect(totalTexts, 3);

      // Delete the newly selected duplicate and undo.
      await tester.tap(find.byTooltip('Delete'));
      await tester.pump();
      expect(
        present(tester).textTracks
            .fold<int>(0, (sum, t) => sum + t.items.length),
        2,
      );
      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      expect(
        present(tester).textTracks
            .fold<int>(0, (sum, t) => sum + t.items.length),
        3,
      );
    },
  );

  testWidgets(
    'Style presets reach the engine, undo, and save app-wide (Phase 8B)',
    (tester) async {
      final initial = AddTextCommand(
        text: 'Title',
        atUs: 0,
        newId: () => 't0',
        newTrackId: () => 'tt0',
      ).apply(project(mainSeconds: [6]));
      await pumpEditor(tester, initial: initial);

      await tester.tap(find.byType(LanePill));
      await tester.pump();
      await tester.tap(find.byTooltip('Style'));
      await tester.pumpAndSettle();
      final presetsTab = find.text('Presets');
      await tester.ensureVisible(presetsTab);
      await tester.tap(presetsTab);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey(('textPreset', 'builtin.subtitle'))),
      );
      await tester.pump();
      final style = present(tester).textTracks.single.items.single.clip.style;
      expect(style.strokes, hasLength(1));
      expect(style.colorArgb, 0xFFFFE14D);
      final mapped = env.engine.specs.last.textTracks.single.clips.single;
      expect(mapped.strokes.single.width, closeTo(0.12, 1e-9));
      expect(mapped.colorArgb, 0xFFFFE14D);

      await tester.tap(find.byKey(const ValueKey('textPresetSave')));
      await tester.pumpAndSettle();
      expect(env.textPresets.presets, hasLength(1));
      expect(env.textPresets.presets.single.look.strokes, style.strokes);

      // Undo restores the plain style; the saved preset stays app-wide.
      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      expect(
        present(tester).textTracks.single.items.single.clip.style.strokes,
        isEmpty,
      );
      expect(env.textPresets.presets, hasLength(1));
      expect(
        find.byKey(ValueKey(('textPreset', env.textPresets.presets.single.id))),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Selecting an existing text clip shows Edit/Style dock and opens Edit',
    (tester) async {
      final initial = AddTextCommand(
        text: 'Title',
        atUs: 0,
        newId: () => 't0',
        newTrackId: () => 'tt0',
      ).apply(project(mainSeconds: [6]));
      await pumpEditor(tester, initial: initial);

      await tester.tap(find.byType(LanePill));
      await tester.pump();

      expect(find.byTooltip('Edit'), findsOneWidget);
      expect(find.byTooltip('Style'), findsOneWidget);

      await tester.tap(find.byTooltip('Edit'));
      await tester.pumpAndSettle();
      expect(find.byType(TextEditOverlay), findsOneWidget);
    },
  );
}
