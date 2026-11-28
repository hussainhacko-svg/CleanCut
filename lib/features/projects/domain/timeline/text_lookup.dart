/// Helpers for locating and placing [TextClip]s on [Project.textTracks]
/// (Phase 8A).
library;

import 'package:cleancut/features/projects/domain/history/edit_command.dart';
import 'package:cleancut/features/projects/domain/model/project.dart';
import 'package:cleancut/features/projects/domain/model/text_clip.dart';
import 'package:cleancut/features/projects/domain/model/time.dart';
import 'package:cleancut/features/projects/domain/model/tracks.dart';
import 'package:cleancut/features/projects/domain/timeline/timeline_selection.dart';

/// Where a [TextClip] sits in a [Project].
final class TextClipLocation {
  /// Creates a location descriptor.
  const new({
    required this.trackIndex,
    required this.track,
    required this.itemIndex,
    required this.placed,
  });

  /// Index in `project.textTracks` (0 = frontmost / top lane).
  final int trackIndex;

  /// The owning [TextTrack].
  final TextTrack track;

  /// Index inside [track]'s `items`.
  final int itemIndex;

  /// The placed text clip.
  final PlacedTextClip placed;

  /// The text clip itself.
  TextClip get clip => placed.clip;

  /// Timeline start in microseconds.
  int get startUs => placed.startUs;

  /// Timeline end (exclusive) in microseconds.
  int get endUs => placed.range.endUs;

  /// Timeline range.
  TimeRange get range => placed.range;
}

/// Locates text clip [clipId] in [project], or `null` when absent.
TextClipLocation? locateTextClip(Project project, String clipId) {
  for (var t = 0; t < project.textTracks.length; t++) {
    final track = project.textTracks[t];
    for (var i = 0; i < track.items.length; i++) {
      final item = track.items[i];
      if (item.clip.id == clipId) {
        return TextClipLocation(
          trackIndex: t,
          track: track,
          itemIndex: i,
          placed: item,
        );
      }
    }
  }
  return null;
}

/// Resolves [selection] to a [TextClipLocation], or `null` when [selection]
/// does not point to a text clip in [project].
TextClipLocation? locateTextSelection(
  Project project,
  TimelineSelection selection,
) => switch (selection) {
  TextClipSelection(:final clipId) => locateTextClip(project, clipId),
  _ => null,
};

/// Whether [range] overlaps any item on [track], optionally ignoring
/// [ignoreClipId].
bool textTrackOverlaps(
  TextTrack track,
  TimeRange range, {
  String? ignoreClipId,
}) {
  for (final item in track.items) {
    if (ignoreClipId != null && item.clip.id == ignoreClipId) continue;
    if (item.range.overlaps(range)) return true;
  }
  return false;
}

/// Inserts [placed] onto the lowest existing text track that has no time
/// overlap (scanning bottom-to-top, i.e. highest index down to 0), or creates
/// a new frontmost track at index 0 when every existing track collides.
List<TextTrack> placeOnFreeTextTrack(
  List<TextTrack> tracks,
  PlacedTextClip placed, {
  required IdGenerator newTrackId,
}) {
  for (var i = tracks.length - 1; i >= 0; i--) {
    final track = tracks[i];
    if (!textTrackOverlaps(track, placed.range)) {
      final items = [...track.items, placed]
        ..sort((a, b) => a.startUs.compareTo(b.startUs));
      return [...tracks]..[i] = track.copyWith(items: items);
    }
  }
  return [
    TextTrack(id: newTrackId(), items: [placed]),
    ...tracks,
  ];
}

/// Replaces text clip [clipId] in [project] with `update(clip)`. Throws an
/// [InvalidEditException] if [clipId] does not exist or the updated clip is
/// invalid.
Project replaceTextClip(
  Project project,
  String clipId,
  TextClip Function(TextClip clip) update,
) {
  final loc = locateTextClip(project, clipId);
  if (loc == null) {
    throw InvalidEditException('No text clip $clipId');
  }
  final updated = update(loc.clip);
  final problems = updated.validate();
  if (problems.isNotEmpty) {
    throw InvalidEditException('Invalid text clip $clipId: ${problems.first}');
  }
  if (updated == loc.clip) return project;
  final items = [...loc.track.items]
    ..[loc.itemIndex] = loc.placed.copyWith(clip: updated);
  final tracks = [...project.textTracks]
    ..[loc.trackIndex] = loc.track.copyWith(items: items);
  return project.copyWith(textTracks: tracks);
}
