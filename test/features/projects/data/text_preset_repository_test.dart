import 'dart:convert';
import 'dart:io';

import 'package:cleancut/features/projects/data/file_text_preset_repository.dart';
import 'package:cleancut/features/projects/domain/model/text_effects.dart';
import 'package:cleancut/features/projects/domain/model/text_style_preset.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('presets');
    file = File('${dir.path}${Platform.pathSeparator}text_presets.json');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('missing store reads as empty', () async {
    expect(await FileTextPresetRepository(file).loadAll(), isEmpty);
  });

  test('saveAll then loadAll round-trips in order', () async {
    final repo = FileTextPresetRepository(file);
    const presets = [
      TextStylePreset(
        id: 'a',
        look: TextLook(fontId: 'cairo', strokes: [TextStroke()]),
      ),
      TextStylePreset(
        id: 'b',
        look: TextLook(background: TextBackground()),
      ),
    ];
    await repo.saveAll(presets);
    expect(await repo.loadAll(), presets);
    final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    expect(json['version'], FileTextPresetRepository.version);
  });

  test('corrupt files read as empty; bad entries are skipped', () async {
    final repo = FileTextPresetRepository(file);
    file.writeAsStringSync('not json');
    expect(await repo.loadAll(), isEmpty);

    file.writeAsStringSync(
      jsonEncode({
        'version': 1,
        'presets': [
          {'id': 'ok', 'look': const TextLook().toJson()},
          {'id': 'bad'},
          {
            'id': 'range',
            'look': const TextLook(strokes: [TextStroke(width: 9)]).toJson(),
          },
          {'id': 'builtin.plain', 'look': const TextLook().toJson()},
          42,
        ],
      }),
    );
    expect([for (final p in await repo.loadAll()) p.id], ['ok']);
  });
}
