import 'dart:convert';

import 'package:cleancut/features/projects/domain/model/project.dart';
import 'package:cleancut/features/projects/domain/project_repository.dart';

/// Upgrades raw project JSON by exactly one schema version.
typedef JsonMigration = Map<String, dynamic> Function(Map<String, dynamic>);

/// Encodes and decodes project files, migrating older schemas.
final class ProjectCodec {
  /// Creates a codec. [migrations] maps version `n` to the migration that
  /// produces version `n + 1`; [currentVersion] is the version written.
  const new({
    this.migrations = projectMigrations,
    this.currentVersion = Project.currentSchemaVersion,
  });

  /// Migrations by source version.
  final Map<int, JsonMigration> migrations;

  /// Version this codec reads into and writes.
  final int currentVersion;

  /// Serializes [project] as indented JSON.
  String encode(Project project) =>
      const JsonEncoder.withIndent('  ')
          .convert(project.copyWith(schemaVersion: currentVersion).toJson());

  /// Parses a project file.
  ///
  /// Throws a [FormatException] for malformed files or projects that fail
  /// `Project.validate`, and an
  /// [UnsupportedSchemaException] for files newer than [currentVersion].
  Project decode(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Project file is not a JSON object');
    }
    final migrated = migrate(decoded);
    final Project project;
    try {
      project = Project.fromJson(migrated);
    } on Object catch (e) {
      // json_serializable reports missing or mistyped fields as TypeError.
      throw FormatException('Invalid project file: $e');
    }
    // Well-formed JSON can still break invariants (speed 0, negative
    // lengths) that would crash playback later; refuse it here.
    final problems = project.validate();
    if (problems.isNotEmpty) {
      throw FormatException('Invalid project: ${problems.join('; ')}');
    }
    return project;
  }

  /// Applies migrations until [json] reaches [currentVersion].
  Map<String, dynamic> migrate(Map<String, dynamic> json) {
    final version = json['schemaVersion'];
    if (version is! int || version < 1) {
      throw FormatException('Invalid schemaVersion: $version');
    }
    if (version > currentVersion) throw UnsupportedSchemaException(version);

    var current = json;
    for (var v = version; v < currentVersion; v++) {
      final migration = migrations[v];
      if (migration == null) {
        throw StateError('No migration from schema $v');
      }
      current = {...migration(current), 'schemaVersion': v + 1};
    }
    return current;
  }
}

/// Project schema migrations, keyed by the version they upgrade from.
///
/// When bumping `Project.currentSchemaVersion` to `n + 1`, add entry `n`
/// here and a migration test.
const Map<int, JsonMigration> projectMigrations = {
  // 1 -> 2: clips gained an optional `speedCurve`; a missing one means a
  // constant speed, so v1 files need no change.
  1: _addSpeedCurves,
  // 2 -> 3: the canvas color became a `background` union; clips gained
  // `crop` and `border`, whose defaults (no crop, no border) need no data.
  2: _canvasBackground,
  // 3 -> 4: clips gained optional `filter` and `adjustments`, whose defaults
  // (no filter, neutral adjustments) need no data.
  3: _addClipColor,
  // 4 -> 5: clips gained `blur` (default constant 0) and optional `mask`
  // (default null), neither needing existing JSON to change.
  4: _addBlurAndMask,
  // 5 -> 6: mainTrack gained `transitions` (default empty map), so v5 files
  // need no change.
  5: _addTransitions,
  // 6 -> 7: clips gained `animation` (default none), so v6 files need no
  // change.
  6: _addClipAnimation,
  // 7 -> 8: projects gained `textTracks` (default empty list), so v7 files
  // need no change.
  7: _addTextTracks,
  // 8 -> 9: text styles gained optional `gradient` / `background` and empty
  // `strokes` / `shadows` lists by default, so v8 files need no change.
  8: _addTextEffects,
  // 9 -> 10: text clips gained `animation` (default none), so v9 files need
  // no change.
  9: _addTextAnimation,
  // 10 -> 11: clip/audio `volume` became `Animatable<double>`, clips gained
  // `fadeInUs`/`fadeOutUs`, audio clips gained `keepPitch`/`muted`, and
  // `mainTrack` gained `muted`.
  10: _addAudioEnvelope,
};

Map<String, dynamic> _addSpeedCurves(Map<String, dynamic> json) => json;

Map<String, dynamic> _addClipColor(Map<String, dynamic> json) => json;

Map<String, dynamic> _addBlurAndMask(Map<String, dynamic> json) => json;

Map<String, dynamic> _addTransitions(Map<String, dynamic> json) => json;

Map<String, dynamic> _addClipAnimation(Map<String, dynamic> json) => json;

Map<String, dynamic> _addTextTracks(Map<String, dynamic> json) => json;

Map<String, dynamic> _addTextEffects(Map<String, dynamic> json) => json;

Map<String, dynamic> _addTextAnimation(Map<String, dynamic> json) => json;

Map<String, dynamic> _addAudioEnvelope(Map<String, dynamic> json) {
  Map<String, dynamic> migrateClip(Map<String, dynamic> clip) {
    final vol = clip['volume'];
    if (vol is num) {
      return {
        ...clip,
        'volume': {'value': vol.toDouble()},
      };
    }
    return clip;
  }

  List<dynamic>? migratePlacedTrackList(Object? rawTracks) {
    if (rawTracks is! List) return null;
    return [
      for (final track in rawTracks)
        if (track is Map<String, dynamic>)
          {
            ...track,
            if (track['items'] is List)
              'items': [
                for (final item in track['items'] as List)
                  if (item is Map<String, dynamic> &&
                      item['clip'] is Map<String, dynamic>)
                    {
                      ...item,
                      'clip': migrateClip(item['clip'] as Map<String, dynamic>),
                    }
                  else
                    item,
              ],
          }
        else
          track,
    ];
  }

  final main = json['mainTrack'];
  final migratedMain = main is Map<String, dynamic> && main['clips'] is List
      ? {
          ...main,
          'clips': [
            for (final c in main['clips'] as List)
              if (c is Map<String, dynamic>) migrateClip(c) else c,
          ],
        }
      : main;

  final migratedOverlays = migratePlacedTrackList(json['overlayTracks']);
  final migratedAudio = migratePlacedTrackList(json['audioTracks']);

  return {
    ...json,
    'mainTrack': ?migratedMain,
    'overlayTracks': ?migratedOverlays,
    'audioTracks': ?migratedAudio,
  };
}

Map<String, dynamic> _canvasBackground(Map<String, dynamic> json) {
  final canvas = json['canvas'];
  if (canvas is! Map<String, dynamic>) return json;
  final argb = canvas['backgroundArgb'];
  return {
    ...json,
    'canvas': {
      for (final e in canvas.entries)
        if (e.key != 'backgroundArgb') e.key: e.value,
      if (argb is int) 'background': {'type': 'color', 'argb': argb},
    },
  };
}
