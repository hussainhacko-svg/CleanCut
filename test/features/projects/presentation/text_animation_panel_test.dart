// Phase 8C: text In / Out / Loop animation panel and editor wiring.
import 'package:cleancut/features/projects/domain/commands/text_commands.dart';
import 'package:cleancut/features/projects/domain/model/project.dart';
import 'package:cleancut/features/projects/domain/model/text_animation.dart';
import 'package:cleancut/features/projects/domain/model/time.dart';
import 'package:cleancut/features/projects/domain/timeline/timeline_selection.dart';
import 'package:cleancut/features/projects/presentation/editor/editor_state.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/animation_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/text_animation_panel.dart';
import 'package:cleancut/features/projects/presentation/project_screen.dart';
import 'package:cleancut/features/projects/presentation/project_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../domain/fixtures.dart';

const int s = Micros.perSecond;

void main() {
  group('TextAnimationPanel', () {
    Future<void> pumpPanel(
      WidgetTester tester, {
      required TextAnimation Function() get,
      required void Function(TextAnimation) set,
      int clipDurationUs = 3 * s,
      List<TextAnimationPhase>? previews,
      VoidCallback? onDragEnd,
    }) => tester.pumpWidget(
      localizedApp(
        Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: StatefulBuilder(
              builder: (context, setState) => TextAnimationPanel(
                animation: get(),
                clipDurationUs: clipDurationUs,
                onSet: (a) => setState(() => set(a)),
                onDrag: (a) => setState(() => set(a)),
                onDragEnd: onDragEnd ?? () {},
                onPreview: previews?.add,
                onClose: () {},
              ),
            ),
          ),
        ),
      ),
    );

    Future<void> tapPreset(WidgetTester tester, String label) async {
      // Tiles in the cache extent already exist off screen, so scroll them
      // fully into view rather than until they merely exist.
      await tester.scrollUntilVisible(
        find.text(label),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pump();
    }

    testWidgets('picks block and reveal presets with their own defaults', (
      tester,
    ) async {
      var current = TextAnimation.none;
      final previews = <TextAnimationPhase>[];
      await pumpPanel(
        tester,
        get: () => current,
        set: (a) => current = a,
        previews: previews,
      );
      expect(find.text('Loop'), findsOneWidget);

      await tapPreset(tester, 'Fade');
      expect(current.intro, const TextTimedMotion(motion: TextMotion.fade));
      expect(find.text('0.5s'), findsOneWidget);
      expect(previews, [TextAnimationPhase.intro]);

      // A reveal starts at its longer default.
      await tapPreset(tester, 'Typewriter');
      expect(current.intro!.motion, TextMotion.typewriter);
      expect(current.intro!.durationUs, TextAnimationLimits.defaultRevealUs);
      expect(find.text('1.0s'), findsOneWidget);

      // Out keeps In.
      await tester.tap(find.text('Out'));
      await tester.pump();
      await tapPreset(tester, 'Wipe');
      expect(current.outro!.motion, TextMotion.wipe);
      expect(current.intro!.motion, TextMotion.typewriter);

      // Loop replaces In and Out and shows the cycle slider.
      await tester.tap(find.text('Loop'));
      await tester.pump();
      await tapPreset(tester, 'Heartbeat');
      expect(
        current,
        const TextAnimation(loop: TextLoopMotion(motion: TextLoop.heartbeat)),
      );
      expect(find.text('Cycle'), findsOneWidget);
      expect(previews.last, TextAnimationPhase.loop);

      await tester.tap(find.text('Reset'));
      await tester.pump();
      expect(current, TextAnimation.none);
    });

    testWidgets('accepts the rounded maximum the dialog shows', (tester) async {
      var current = const TextAnimation(
        intro: TextTimedMotion(motion: TextMotion.typewriter, durationUs: s),
      );
      await pumpPanel(
        tester,
        get: () => current,
        set: (a) => current = a,
        clipDurationUs: 2498747,
      );
      await tester.tap(find.text('1.0s'));
      await tester.pumpAndSettle();
      expect(find.text('0.1 to 2.5'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '2.5');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      // Clamped to the clip.
      expect(current.intro!.durationUs, 2498747);
    });

    testWidgets('loop cycle slider drags and types', (tester) async {
      var current = const TextAnimation(
        loop: TextLoopMotion(motion: TextLoop.pulse),
      );
      var ended = 0;
      await pumpPanel(
        tester,
        get: () => current,
        set: (a) => current = a,
        onDragEnd: () => ended++,
      );
      // Opens on the Loop tab.
      expect(find.text('Cycle'), findsOneWidget);
      await tester.drag(find.byType(Slider), const Offset(80, 0));
      await tester.pump();
      expect(current.loop!.periodUs, greaterThan(s));
      expect(ended, 1);

      await tester.tap(
        find.text('${(current.loop!.periodUs / s).toStringAsFixed(1)}s'),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '0.5');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(current.loop!.periodUs, 500000);
    });

    testWidgets('keeps one height across presets and tabs', (tester) async {
      var current = TextAnimation.none;
      await pumpPanel(tester, get: () => current, set: (a) => current = a);
      double height() => tester.getSize(find.byType(TextAnimationPanel)).height;
      final none = height();
      await tapPreset(tester, 'Fade');
      expect(height(), none);
      await tester.tap(find.text('Loop'));
      await tester.pump();
      expect(height(), none);
      await tapPreset(tester, 'Swing');
      expect(height(), none);
    });

    testWidgets('trimmed clip with In + Out exceeding clip length shows '
        'played durations and never deadlocks the sliders', (tester) async {
      var current = const TextAnimation(
        intro: TextTimedMotion(
          motion: TextMotion.typewriter,
          durationUs: 1500000,
        ),
        outro: TextTimedMotion(motion: TextMotion.wipe, durationUs: 1500000),
      );
      await pumpPanel(
        tester,
        get: () => current,
        set: (a) => current = a,
        clipDurationUs: s,
      );
      // Played duration is 0.5 s (not locked at 0.1 s).
      expect(find.text('0.5s'), findsOneWidget);
      await tester.tap(find.text('0.5s'));
      await tester.pumpAndSettle();
      expect(find.text('0.1 to 0.5'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '0.3');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(current.intro!.durationUs, 300000);
      // Out keeps its played 0.5 s rather than staying at 1.5 s or jumping up.
      expect(current.outro!.durationUs, 500000);
    });

    testWidgets('adding Out when In fills a 1 s clip splits cleanly instead '
        'of locking Out at 0.1 s', (tester) async {
      var current = TextAnimation.none;
      await pumpPanel(
        tester,
        get: () => current,
        set: (a) => current = a,
        clipDurationUs: s,
      );
      await tapPreset(tester, 'Typewriter');
      expect(current.intro!.durationUs, s);
      await tester.tap(find.text('Out'));
      await tester.pump();
      await tapPreset(tester, 'Fade');
      expect(current.outro!.durationUs, 500000);
      expect(current.intro!.durationUs, 500000);
      expect(find.text('0.5s'), findsOneWidget);
    });
  });

  group('Editor integration (Phase 8C)', () {
    late TestEnv env;

    Project withTexts() {
      var p = project(mainSeconds: [6]);
      for (final (id, at) in [('t0', 0), ('t1', 3 * s)]) {
        p = AddTextCommand(
          text: id,
          atUs: at,
          durationUs: 2 * s,
          newId: () => id,
          newTrackId: () => 'tt0',
        ).apply(p);
      }
      return p;
    }

    Future<ProviderContainer> pumpEditor(WidgetTester tester) async {
      final initial = withTexts();
      env = TestEnv(projects: [initial]);
      await tester.pumpWidget(
        ProviderScope(
          overrides: env.overrides,
          child: localizedApp(const ProjectScreen(projectId: 'p1')),
        ),
      );
      await tester.pumpAndSettle();
      env.engine.emitState(durationUs: initial.durationUs);
      await tester.pump();
      return ProviderScope.containerOf(
        tester.element(find.byType(ProjectScreen)),
      );
    }

    testWidgets('Animation tool opens the text panel, which follows text '
        'clips, closes on a main clip, and reaches the engine', (tester) async {
      final container = await pumpEditor(tester);
      final selection = container.read(
        timelineSelectionControllerProvider('p1').notifier,
      );
      final trackId = container
          .read(projectSessionProvider('p1'))
          .requireValue
          .history
          .present
          .textTracks
          .single
          .id;

      selection.select(TextClipSelection(trackId: trackId, clipId: 't0'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Animation'));
      await tester.pumpAndSettle();
      expect(find.byType(TextAnimationPanel), findsOneWidget);
      expect(find.byType(AnimationPanel), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Typewriter'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.text('Typewriter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Typewriter'));
      await tester.pumpAndSettle();
      final clip = env.engine.specs.last.textTracks.single.clips.first;
      expect(clip.reveal, isNotEmpty);
      expect(clip.reveal.first.hi, 0);

      // Follows a tap on another text clip.
      selection.select(TextClipSelection(trackId: trackId, clipId: 't1'));
      await tester.pumpAndSettle();
      expect(
        container.read(openToolPanelProvider('p1')),
        ToolPanelKind.textAnimation,
      );
      expect(find.byType(TextAnimationPanel), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('None')),
        isSemantics(isSelected: true),
      );

      // A main clip closes it rather than showing it for the wrong clip.
      final mainId = container
          .read(projectSessionProvider('p1'))
          .requireValue
          .history
          .present
          .mainTrack
          .clips
          .first
          .id;
      selection.select(MainClipSelection(mainId));
      await tester.pumpAndSettle();
      expect(find.byType(TextAnimationPanel), findsNothing);
      expect(find.byType(AnimationPanel), findsNothing);
      expect(container.read(openToolPanelProvider('p1')), isNull);
    });
  });
}
