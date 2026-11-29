import 'dart:convert';
import 'dart:io';

import 'package:cleancut/core/storage/atomic_file.dart';
import 'package:cleancut/features/projects/domain/model/text_style_preset.dart';
import 'package:cleancut/features/projects/domain/text_preset_repository.dart';

/// Stores saved text presets as one JSON file (`{"version": 1,
/// "presets": [...]}`).
final class FileTextPresetRepository implements TextPresetRepository {
  /// Creates a repository backed by [file].
  const new(this.file);

  /// The JSON store.
  final File file;

  /// Store format version written by this app.
  static const int version = 1;

  @override
  Future<List<TextStylePreset>> loadAll() async {
    if (!file.existsSync()) return [];
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) return [];
      final list = decoded['presets'];
      if (list is! List) return [];
      final presets = <TextStylePreset>[];
      for (final item in list) {
        if (item is! Map<String, dynamic>) continue;
        try {
          final preset = TextStylePreset.fromJson(item);
          // A bad entry must not hide the others.
          if (preset.look.validate().isEmpty && !preset.isBuiltIn) {
            presets.add(preset);
          }
        } on Object {
          continue;
        }
      }
      return presets;
    } on Object {
      return [];
    }
  }

  @override
  Future<void> saveAll(List<TextStylePreset> presets) => AtomicFile.writeString(
    file,
    const JsonEncoder.withIndent('  ').convert({
      'version': version,
      'presets': [for (final p in presets) p.toJson()],
    }),
  );
}
