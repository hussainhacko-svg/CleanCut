import 'package:cleancut/features/projects/domain/model/text_style_preset.dart';

/// Stores the app-wide list of user-saved text style presets (Phase 8B).
///
/// The list is shared by every project, so it lives outside project files.
abstract interface class TextPresetRepository {
  /// Saved presets, newest first. A missing or corrupt store reads as empty.
  Future<List<TextStylePreset>> loadAll();

  /// Replaces the stored list with [presets].
  Future<void> saveAll(List<TextStylePreset> presets);
}

/// [presets] with a new preset for [look] (id [id]) at the front.
///
/// A saved preset with the same look moves to the front instead of being
/// duplicated, and the list is capped at [TextStylePreset.maxSaved] by
/// dropping the oldest. Invalid looks leave [presets] unchanged.
List<TextStylePreset> withSavedLook(
  List<TextStylePreset> presets,
  TextLook look, {
  required String id,
}) {
  if (look.validate().isNotEmpty) return presets;
  final normalized = look.canonical;
  final existing = presets
      .where((p) => p.look.canonical == normalized)
      .firstOrNull;
  final head = existing ?? TextStylePreset(id: id, look: normalized);
  return [
    head,
    ...presets.where((p) => p.look.canonical != normalized),
  ].take(TextStylePreset.maxSaved).toList();
}
