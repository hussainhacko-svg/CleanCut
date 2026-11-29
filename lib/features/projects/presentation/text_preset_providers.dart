import 'dart:io';

import 'package:cleancut/core/storage/app_directories.dart';
import 'package:cleancut/features/projects/data/file_text_preset_repository.dart';
import 'package:cleancut/features/projects/domain/model/text_style_preset.dart';
import 'package:cleancut/features/projects/domain/text_preset_repository.dart';
import 'package:cleancut/features/projects/presentation/project_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'text_preset_providers.g.dart';

/// Where the app-wide saved text presets are stored.
@Riverpod(keepAlive: true)
Future<TextPresetRepository> textPresetRepository(Ref ref) async {
  final docs = await ref.watch(appDocumentsDirectoryProvider.future);
  return FileTextPresetRepository(File(joinPath(docs, ['text_presets.json'])));
}

/// User-saved text style presets, newest first (shared by all projects).
@Riverpod(keepAlive: true)
class SavedTextPresets extends _$SavedTextPresets {
  Future<void> _queue = Future.value();

  @override
  Future<List<TextStylePreset>> build() async {
    final repo = await ref.watch(textPresetRepositoryProvider.future);
    return await repo.loadAll();
  }

  /// Saves [look] as a preset at the front of the list.
  Future<void> save(TextLook look) => _enqueue(() async {
    final current = state.value ?? await future;
    final next = withSavedLook(
      current,
      look,
      id: ref.read(idGeneratorProvider)(),
    );
    if (identical(next, current)) return;
    await _store(current, next);
  });

  /// Deletes the saved preset [id]; built-in presets cannot be deleted.
  Future<void> delete(String id) => _enqueue(() async {
    final current = state.value ?? await future;
    final next = [
      for (final p in current)
        if (p.id != id) p,
    ];
    if (next.length == current.length) return;
    await _store(current, next);
  });

  Future<void> _enqueue(Future<void> Function() action) {
    final next = _queue.then((_) => action(), onError: (_) => action());
    _queue = next.catchError((Object _) {});
    return next;
  }

  Future<void> _store(
    List<TextStylePreset> previous,
    List<TextStylePreset> next,
  ) async {
    state = AsyncData(next);
    try {
      final repo = await ref.read(textPresetRepositoryProvider.future);
      await repo.saveAll(next);
    } on Object {
      state = AsyncData(previous);
      rethrow;
    }
  }
}
