import 'package:cleancut/features/projects/domain/model/clip.dart';
import 'package:cleancut/features/projects/domain/model/clip_animation.dart';
import 'package:cleancut/features/projects/domain/timeline/timeline_selection.dart';
import 'package:cleancut/features/projects/presentation/editor/editor_state.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/animation_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/speed_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/timeline/timeline_view.dart';
import 'package:cleancut/features/projects/presentation/project_screen.dart';
import 'package:cleancut/features/projects/presentation/project_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../domain/fixtures.dart';

void main() {
  group('AnimationPanel', () {
    testWidgets('picks In/Out presets, edits durations, Combo clears In/Out, '
        'and resets', (tester) async {
      var current = ClipAnimation.none;
      final previews = <AnimationPhase>[];
      var dragged = 0;
      var ended = 0;
      var closed = 0;

      await tester.pumpWidget(
        localizedApp(
          Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => AnimationPanel(
                animation: current,
                clipDurationUs: 3000000,
                onSet: (a) => setState(() => current = a),
                onDrag: (a) {
                  dragged++;
                  setState(() => current = a);
                },
                onDragEnd: () => ended++,
                onPreview: previews.add,
                onClose: () => closed++,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Animation'), findsOneWidget);
      expect(find.text('In'), findsOneWidget);
      expect(find.text('Out'), findsOneWidget);
      expect(find.text('Combo'), findsOneWidget);
      expect(find.text('Duration'), findsNothing);

      // In: Fade with the 0.5 s default, previewed.
      await tester.tap(find.text('Fade'));
      await tester.pump();
      expect(current.intro, const TimedMotion(motion: ClipMotion.fade));
      expect(previews, [AnimationPhase.intro]);
      expect(find.text('0.5s'), findsOneWidget);

      // Type 1.2 s.
      await tester.tap(find.text('0.5s'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '1.2');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(current.intro?.durationUs, 1200000);

      // Drag the slider (coalesced, sealed on release).
      await tester.drag(find.byType(Slider), const Offset(-40, 0));
      await tester.pump();
      expect(dragged, greaterThan(0));
      expect(ended, 1);

      // Out: Slide left keeps In.
      await tester.tap(find.text('Out'));
      await tester.pump();
      await tester.tap(find.text('Slide left'));
      await tester.pump();
      expect(current.outro?.motion, ClipMotion.slideLeft);
      expect(current.intro?.motion, ClipMotion.fade);

      // The Out slider stops where In ends.
      await tester.tap(find.text('0.5s'));
      await tester.pumpAndSettle();
      final inSec = (current.intro!.durationUs / 1e6).toStringAsFixed(1);
      final maxSec = (3 - double.parse(inSec)).toStringAsFixed(1);
      expect(find.text('0.1 to $maxSec'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Combo replaces In and Out and has no slider.
      await tester.tap(find.text('Combo'));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Ken Burns in'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Ken Burns in'));
      await tester.pump();
      expect(current, const ClipAnimation(combo: ComboMotion.kenBurnsIn));
      expect(previews.last, AnimationPhase.combo);
      expect(find.text('Plays over the whole clip.'), findsOneWidget);
      expect(find.byType(Slider), findsNothing);

      // None in Combo clears it without previewing.
      final previewCount = previews.length;
      await tester.scrollUntilVisible(
        find.text('None'),
        -100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('None'));
      await tester.pump();
      expect(current.isNone, isTrue);
      expect(previews.length, previewCount);

      // Reset is disabled with nothing set; enabled after a preset.
      await tester.tap(find.text('In'));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Spin'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Spin'));
      await tester.pump();
      await tester.tap(find.text('Reset'));
      await tester.pump();
      expect(current, ClipAnimation.none);

      await tester.tap(find.byTooltip('Close'));
      expect(closed, 1);
    });

    testWidgets('opens on the Combo tab when the clip has one', (tester) async {
      await tester.pumpWidget(
        localizedApp(
          Scaffold(
            body: AnimationPanel(
              animation: const ClipAnimation(combo: ComboMotion.panUp),
              clipDurationUs: 3000000,
              onSet: (_) {},
              onDrag: (_) {},
              onDragEnd: () {},
              onClose: () {},
            ),
          ),
        ),
      );
      expect(find.text('Plays over the whole clip.'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Pan up')),
        isSemantics(isSelected: true),
      );
    });
    testWidgets('keeps one height across presets and tabs', (tester) async {
      var current = ClipAnimation.none;
      await tester.pumpWidget(
        localizedApp(
          Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: StatefulBuilder(
                builder: (context, setState) => AnimationPanel(
                  animation: current,
                  clipDurationUs: 3000000,
                  onSet: (a) => setState(() => current = a),
                  onDrag: (_) {},
                  onDragEnd: () {},
                  onClose: () {},
                ),
              ),
            ),
          ),
        ),
      );
      double height() => tester.getSize(find.byType(AnimationPanel)).height;

      final none = height();
      await tester.tap(find.text('Fade'));
      await tester.pump();
      expect(find.byType(Slider), findsOneWidget);
      expect(height(), none);

      // Out has no preset yet: nothing under the tiles, same height.
      await tester.tap(find.text('Out'));
      await tester.pump();
      expect(find.byType(Slider), findsNothing);
      expect(height(), none);

      await tester.tap(find.text('Combo'));
      await tester.pump();
      expect(find.text('Plays over the whole clip.'), findsOneWidget);
      expect(height(), none);
    });
  });

  group('Editor integration (Phase 7B)', () {
    testWidgets('Animation dock tool sets a Ken Burns combo, previews the '
        'clip once, maps it to the engine and undoes', (tester) async {
      final env = TestEnv(
        projects: [
          project(mainSeconds: [3, 2]),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: env.overrides,
          child: localizedApp(const ProjectScreen(projectId: 'p1')),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(ProjectScreen)),
      );
      Clip clipAt(int i) => container
          .read(projectSessionProvider('p1'))
          .requireValue
          .history
          .present
          .mainTrack
          .clips[i];

      // Select the second clip -> scroll dock to Animation.
      await tester.tap(find.byType(MainClipView).last);
      await tester.pump();
      await tester.scrollUntilVisible(
        find.byTooltip('Animation'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byTooltip('Animation'));
      await tester.pumpAndSettle();
      expect(find.byType(AnimationPanel), findsOneWidget);

      env.engine.calls.clear();
      env.engine.seeks.clear();
      await tester.tap(find.text('Combo'));
      await tester.pump();
      await tester.tap(find.text('Ken Burns in'));
      await tester.pumpAndSettle();
      expect(clipAt(1).animation.combo, ComboMotion.kenBurnsIn);
      final samples = env.engine.specs.last.clips[1].style.transform;
      expect(samples.first.scale, 1);
      expect(samples.last.scale, closeTo(1.15, 1e-9));

      // The preview plays the second clip (3 s..5 s) and stops at its end.
      expect(env.engine.seeks.last, 3000000);
      expect(env.engine.calls, contains('play'));
      expect(env.engine.calls, isNot(contains('pause')));
      env.engine.emitPosition(4000000);
      expect(env.engine.calls, isNot(contains('pause')));
      env.engine.emitPosition(5000000);
      expect(env.engine.calls.last, 'pause');

      // Undo removes it in one step.
      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      expect(clipAt(1).animation.isNone, isTrue);
    });
    testWidgets('stays open and follows a tap on another clip; other panels '
        'still close', (tester) async {
      final base = project(mainSeconds: [3, 2]);
      final clips = base.mainTrack.clips;
      final env = TestEnv(
        projects: [
          base.copyWith.mainTrack(
            clips: [
              clips[0],
              clips[1].copyWith(
                animation: const ClipAnimation(combo: ComboMotion.panUp),
              ),
            ],
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: env.overrides,
          child: localizedApp(const ProjectScreen(projectId: 'p1')),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> openTool(String name) async {
        await tester.scrollUntilVisible(
          find.byTooltip(name),
          100,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.byTooltip(name));
        await tester.pumpAndSettle();
      }

      // First clip: no animation, opens on In.
      await tester.tap(find.byType(MainClipView).first);
      await tester.pump();
      await openTool('Animation');
      expect(
        tester.getSemantics(find.bySemanticsLabel('None')),
        isSemantics(isSelected: true),
      );
      expect(find.text('Plays over the whole clip.'), findsNothing);

      // Tap the second clip: the panel stays and shows its Combo.
      await tester.tap(find.byType(MainClipView).last);
      await tester.pumpAndSettle();
      expect(find.byType(AnimationPanel), findsOneWidget);
      expect(find.text('Plays over the whole clip.'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Pan up')),
        isSemantics(isSelected: true),
      );

      // Deselecting still closes it.
      final selection = ProviderScope.containerOf(
        tester.element(find.byType(ProjectScreen)),
      ).read(timelineSelectionControllerProvider('p1').notifier)..clear();
      await tester.pumpAndSettle();
      expect(find.byType(AnimationPanel), findsNothing);

      // Speed keeps the old rule: another clip closes it.
      selection.select(const MainClipSelection('m0'));
      await tester.pumpAndSettle();
      await openTool('Speed');
      expect(find.byType(SpeedPanel), findsOneWidget);
      selection.select(const MainClipSelection('m1'));
      await tester.pumpAndSettle();
      expect(find.byType(SpeedPanel), findsNothing);
    });
  });
}
