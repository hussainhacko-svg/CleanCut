import 'dart:convert';
import 'dart:io';

import 'package:cleancut/features/projects/data/autosaver.dart';
import 'package:cleancut/features/projects/data/file_project_repository.dart';
import 'package:cleancut/features/projects/data/project_codec.dart';
import 'package:cleancut/features/projects/domain/model/clip_transition.dart';
import 'package:cleancut/features/projects/domain/model/project.dart';
import 'package:cleancut/features/projects/domain/model/text_animation.dart';
import 'package:cleancut/features/projects/domain/model/text_clip.dart';
import 'package:cleancut/features/projects/domain/model/text_effects.dart';
import 'package:cleancut/features/projects/domain/model/tracks.dart';
import 'package:cleancut/features/projects/domain/project_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../domain/fixtures.dart';

void main() {
  group('ProjectCodec', () {
    const codec = ProjectCodec();

    test('round-trips a project', () {
      final p = project(mainSeconds: [1, 2]);
      expect(codec.decode(codec.encode(p)), p);
    });

    test('round-trips transitions and migrates v5 projects to v6', () {
      final base = project(mainSeconds: [3, 4]);
      final withTransition = base.copyWith(
        mainTrack: base.mainTrack.copyWith(
          transitions: const {
            'm0': ClipTransition(
              type: TransitionType.slideLeft,
              durationUs: 700000,
            ),
          },
        ),
      );
      expect(codec.decode(codec.encode(withTransition)), withTransition);

      final v5Json = base.toJson()..['schemaVersion'] = 5;
      (v5Json['mainTrack'] as Map<String, dynamic>).remove('transitions');
      final decoded = codec.decode(jsonEncode(v5Json));
      expect(decoded.schemaVersion, Project.currentSchemaVersion);
      expect(decoded.mainTrack.transitions, isEmpty);
    });

    test('round-trips text tracks (Latin & Arabic) and migrates v7 to v8', () {
      final base = project(mainSeconds: [4]);
      final withText = base.copyWith(
        textTracks: const [
          TextTrack(
            id: 'tt0',
            items: [
              PlacedTextClip(
                startUs: 500000,
                clip: TextClip(
                  id: 't0',
                  text: 'مرحبا CleanCut',
                  durationUs: 2500000,
                  style: TextStyleSpec(
                    fontId: 'cairo',
                    fontSize: 0.12,
                    colorArgb: 0xFFFFD166,
                    bold: true,
                    italic: true,
                    underline: true,
                    alignment: TextAlignment.right,
                    letterSpacing: 0.05,
                    lineHeight: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      );
      expect(codec.decode(codec.encode(withText)), withText);

      final v7Json = base.toJson()
        ..['schemaVersion'] = 7
        ..remove('textTracks');
      final migrated = codec.decode(jsonEncode(v7Json));
      expect(migrated.schemaVersion, Project.currentSchemaVersion);
      expect(migrated.textTracks, isEmpty);
    });

    test('round-trips 8B text effects and migrates v8 text to v9', () {
      final base = project(mainSeconds: [4]);
      TextTrack track(TextStyleSpec style) => TextTrack(
        id: 'tt0',
        items: [
          PlacedTextClip(
            startUs: 0,
            clip: TextClip(
              id: 't0',
              text: 'Hi',
              durationUs: 2000000,
              style: style,
            ),
          ),
        ],
      );
      final styled = base.copyWith(
        textTracks: [
          track(
            const TextStyleSpec(
              gradient: TextGradient(angleDegrees: 30),
              strokes: [
                TextStroke(colorArgb: 0xFFFF0000, width: 0.1),
                TextStroke(),
              ],
              shadows: [TextShadow(distance: 0.2, angleDegrees: 270, blur: 0)],
              background: TextBackground(padding: 0.5, cornerRadius: 1),
            ),
          ),
        ],
      );
      expect(codec.decode(codec.encode(styled)), styled);

      // A v8 style has none of the 8B keys.
      final v8Json = jsonDecode(
        codec.encode(base.copyWith(textTracks: [track(const TextStyleSpec())])),
      ) as Map<String, dynamic>;
      v8Json['schemaVersion'] = 8;
      final track0 = (v8Json['textTracks'] as List).single as Map;
      final item0 = (track0['items'] as List).single as Map;
      final style = (item0['clip'] as Map)['style'] as Map<String, dynamic>
        ..remove('gradient')
        ..remove('strokes')
        ..remove('shadows')
        ..remove('background');
      expect(style.containsKey('strokes'), isFalse);
      final migrated = codec.decode(jsonEncode(v8Json));
      expect(migrated.schemaVersion, Project.currentSchemaVersion);
      final migratedStyle = migrated.textTracks.single.items.single.clip.style;
      expect(migratedStyle, const TextStyleSpec());
      expect(migratedStyle.strokes, isEmpty);
      expect(migratedStyle.gradient, isNull);
    });

    test('round-trips 8C text animation and migrates v9 text to v10', () {
      final base = project(mainSeconds: [4]);
      TextTrack track(TextAnimation animation) => TextTrack(
        id: 'tt0',
        items: [
          PlacedTextClip(
            startUs: 0,
            clip: TextClip(
              id: 't0',
              text: 'مرحبا',
              durationUs: 2000000,
              animation: animation,
            ),
          ),
        ],
      );
      final animated = base.copyWith(
        textTracks: [
          track(
            const TextAnimation(
              intro: TextTimedMotion(
                motion: TextMotion.typewriter,
                durationUs: 1200000,
              ),
              outro: TextTimedMotion(motion: TextMotion.pop),
            ),
          ),
        ],
      );
      expect(codec.decode(codec.encode(animated)), animated);
      final looped = base.copyWith(
        textTracks: [
          track(
            const TextAnimation(
              loop: TextLoopMotion(motion: TextLoop.float, periodUs: 2000000),
            ),
          ),
        ],
      );
      expect(codec.decode(codec.encode(looped)), looped);

      // A v9 text clip has no `animation` key.
      final v9Json = jsonDecode(
        codec.encode(base.copyWith(textTracks: [track(TextAnimation.none)])),
      ) as Map<String, dynamic>;
      v9Json['schemaVersion'] = 9;
      final track0 = (v9Json['textTracks'] as List).single as Map;
      final item0 = (track0['items'] as List).single as Map;
      (item0['clip'] as Map).remove('animation');
      final migrated = codec.decode(jsonEncode(v9Json));
      expect(migrated.schemaVersion, 10);
      expect(
        migrated.textTracks.single.items.single.clip.animation,
        TextAnimation.none,
      );
    });

    test('rejects text clips with an invalid animation', () {
      final bad = project(mainSeconds: [1]).copyWith(
        textTracks: const [
          TextTrack(
            id: 'tt0',
            items: [
              PlacedTextClip(
                startUs: 0,
                clip: TextClip(
                  id: 't0',
                  text: 'x',
                  durationUs: 1000000,
                  animation: TextAnimation(
                    intro: TextTimedMotion(motion: TextMotion.fade),
                    loop: TextLoopMotion(motion: TextLoop.pulse),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
      expect(bad.validate(), contains(contains('animation: loop with in/out')));
    });

    test('rejects text styles with out-of-range effects', () {
      final bad = project(mainSeconds: [1]).copyWith(
        textTracks: const [
          TextTrack(
            id: 'tt0',
            items: [
              PlacedTextClip(
                startUs: 0,
                clip: TextClip(
                  id: 't0',
                  text: 'x',
                  durationUs: 1000000,
                  style: TextStyleSpec(strokes: [TextStroke(width: 5)]),
                ),
              ),
            ],
          ),
        ],
      );
      expect(() => codec.decode(codec.encode(bad)), throwsFormatException);
    });

    test('rejects files from a newer app', () {
      final json = project().toJson()..['schemaVersion'] = 99;
      expect(
        () => codec.decode(jsonEncode(json)),
        throwsA(
          isA<UnsupportedSchemaException>().having((e) => e.found, 'found', 99),
        ),
      );
    });

    test('rejects malformed files', () {
      expect(() => codec.decode('[]'), throwsFormatException);
      expect(() => codec.decode('{"name": "x"}'), throwsFormatException);
      expect(() => codec.decode('not json'), throwsFormatException);
      expect(
        () => codec.decode('{"schemaVersion": 1, "name": "x"}'),
        throwsFormatException,
      );
    });

    test('runs migrations in order up to the current version', () {
      // Simulates a future schema 11 whose project name moved twice.
      final migrating = ProjectCodec(
        currentVersion: 11,
        migrations: {
          1: (json) => {...json, 'title': json['label']},
          2: (json) => {...json, 'name': json['title']},
          3: (json) => json,
          4: (json) => json,
          5: (json) => json,
          6: (json) => json,
          7: (json) => json,
          8: (json) => json,
          9: (json) => json,
          10: (json) => json,
        },
      );
      final v1 = project().toJson()
        ..remove('name')
        ..['label'] = 'Old'
        ..['schemaVersion'] = 1;
      final migrated = migrating.migrate(v1);
      expect(migrated['schemaVersion'], 11);
      expect(migrated['name'], 'Old');
    });

    test('fails loudly when a migration is missing', () {
      const gap = ProjectCodec(
        currentVersion: Project.currentSchemaVersion + 1,
      );
      expect(() => gap.migrate(project().toJson()), throwsStateError);
    });

    test('current schema has a migration for every older version', () {
      for (var v = 1; v < Project.currentSchemaVersion; v++) {
        expect(projectMigrations, contains(v));
      }
    });
  });

  group('FileProjectRepository', () {
    late Directory root;
    late FileProjectRepository repo;
    var now = testTime;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('cleancut_test');
      repo = FileProjectRepository(root, clock: () => now);
    });

    tearDown(() => root.delete(recursive: true));

    test('save stamps updatedAt and load reads it back', () async {
      now = testTime.add(const Duration(hours: 1));
      final stored = await repo.save(project(mainSeconds: [2]));
      expect(stored.updatedAt, now);
      expect(await repo.load('p1'), stored);
      expect(File('${root.path}/p1/project.json.tmp').existsSync(), isFalse);
    });

    test('loadAll sorts newest first and skips corrupt files', () async {
      now = testTime;
      await repo.save(project(id: 'old'));
      now = testTime.add(const Duration(days: 1));
      await repo.save(project(id: 'new'));
      await Directory('${root.path}/broken').create();
      await File('${root.path}/broken/project.json').writeAsString('{');
      await Directory('${root.path}/empty').create();

      final all = await repo.loadAll();
      expect(all.map((p) => p.id), ['new', 'old']);
    });

    test('loadAll on a missing root is empty', () async {
      await root.delete(recursive: true);
      expect(await repo.loadAll(), isEmpty);
      await root.create();
    });

    test('load of an unknown id throws', () {
      expect(repo.load('nope'), throwsA(isA<ProjectNotFoundException>()));
    });

    test('delete removes the project and tolerates unknown ids', () async {
      await repo.save(project());
      await repo.delete('p1');
      await repo.delete('p1');
      expect(await repo.loadAll(), isEmpty);
    });

    test('rejects ids that would escape the root', () {
      expect(repo.load('../x'), throwsArgumentError);
      expect(repo.delete('..'), throwsArgumentError);
    });
  });

  group('Autosaver', () {
    test('saves only the latest project after the delay', () async {
      final saved = <String>[];
      final autosaver =
          Autosaver(
              save: (p) async => saved.add(p.name),
              onError: (e, s) => fail('$e'),
              delay: const Duration(milliseconds: 10),
            )
            ..schedule(project().copyWith(name: 'a'))
            ..schedule(project().copyWith(name: 'b'));
      expect(autosaver.hasPending, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(saved, ['b']);
      expect(autosaver.hasPending, isFalse);
    });

    test('flush saves immediately and dispose saves the rest', () async {
      final saved = <String>[];
      final autosaver = Autosaver(
        save: (p) async => saved.add(p.name),
        onError: (e, s) => fail('$e'),
        delay: const Duration(hours: 1),
      )..schedule(project().copyWith(name: 'a'));
      await autosaver.flush();
      autosaver.schedule(project().copyWith(name: 'b'));
      await autosaver.dispose();
      expect(saved, ['a', 'b']);
    });

    test('timer save errors go to onError, flush errors to caller', () async {
      final errors = <Object>[];
      final autosaver = Autosaver(
        save: (p) async => throw StateError('disk full'),
        onError: (e, s) => errors.add(e),
        delay: const Duration(milliseconds: 1),
      )..schedule(project());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(errors, [isStateError]);

      autosaver.schedule(project());
      await expectLater(autosaver.flush(), throwsStateError);
      await autosaver.flush();
    });
  });
}
