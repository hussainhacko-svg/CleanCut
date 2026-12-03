/// Helpers for locating and placing [AudioClip]s on [Project.audioTracks]
/// (Phase 9).
library;

import 'package:cleancut/features/projects/domain/history/edit_command.dart';
import 'package:cleancut/features/projects/domain/model/clip.dart';
import 'package:cleancut/features/projects/domain/model/project.dart';
import 'package:cleancut/features/projects/domain/model/time.dart';
import 'package:cleancut/features/projects/domain/model/tracks.dart';
import 'package:cleancut/features/projects/domain/timeline/timeline_selection.dart';

/// Where an [AudioClip] sits in a [Project].
final class AudioClipLocation {
  /// Creates a location descriptor.
  const new({
    required this.trackIndex,
    required this.track,
    required this.itemIndex,
    required this.placed,
  });

  /// Index in `project.audioTracks` (0 = top audio lane, closest to video).
  final int trackIndex;

  /// The owning [AudioTrack].
  final AudioTrack track;

  /// Index inside [track]'s `items`.
  final int itemIndex;

  /// The placed audio clip.
  final PlacedAudioClip placed;

  /// The audio clip itself.
  AudioClip get clip => placed.clip;

  /// Timeline start in microseconds.
  int get startUs => placed.startUs;

  /// Timeline end (exclusive) in microseconds.
  int get endUs => placed.range.endUs;

  /// Timeline range.
  TimeRange get range => placed.range;
}

/// Locates audio clip [clipId] in [project], or `null` when absent.
AudioClipLocation? locateAudioClip(Project project, String clipId) {
  for (var t = 0; t < project.audioTracks.length; t++) {
    final track = project.audioTracks[t];
    for (var i = 0; i < track.items.length; i++) {
      final item = track.items[i];
      if (item.clip.id == clipId) {
        return AudioClipLocation(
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

/// Resolves [selection] to an [AudioClipLocation], or `null` when [selection]
/// does not point to an audio clip in [project].
AudioClipLocation? locateAudioSelection(
  Project project,
  TimelineSelection selection,
) => switch (selection) {
  AudioSelection(:final clipId) => locateAudioClip(project, clipId),
  _ => null,
};

/// Whether [range] overlaps any item on [track], optionally ignoring
/// [ignoreClipId].
bool audioTrackOverlaps(
  AudioTrack track,
  TimeRange range, {
  String? ignoreClipId,
}) {
  for (final item in track.items) {
    if (ignoreClipId != null && item.clip.id == ignoreClipId) continue;
    if (item.range.overlaps(range)) return true;
  }
  return false;
}

/// Inserts [placed] onto the first existing audio track (index 0 downward)
/// that has no time overlap, or appends a new bottom track when every existing
/// track collides.
List<AudioTrack> placeOnFreeAudioTrack(
  List<AudioTrack> tracks,
  PlacedAudioClip placed, {
  required IdGenerator newTrackId,
}) {
  for (var i = 0; i < tracks.length; i++) {
    final track = tracks[i];
    if (!audioTrackOverlaps(track, placed.range)) {
      final items = [...track.items, placed]
        ..sort((a, b) => a.startUs.compareTo(b.startUs));
      return [...tracks]..[i] = track.copyWith(items: items);
    }
  }
  return [
    ...tracks,
    AudioTrack(id: newTrackId(), items: [placed]),
  ];
}

/// Replaces audio clip [clipId] in [project] with `update(clip)`. Throws an
/// [InvalidEditException] if [clipId] does not exist or the updated clip is
/// invalid.
Project replaceAudioClip(
  Project project,
  String clipId,
  AudioClip Function(AudioClip clip) update,
) {
  final loc = locateAudioClip(project, clipId);
  if (loc == null) {
    throw InvalidEditException('No audio clip $clipId');
  }
  final updated = update(loc.clip);
  final problems = updated.validate();
  if (problems.isNotEmpty) {
    throw InvalidEditException('Invalid audio clip $clipId: ${problems.first}');
  }
  if (updated == loc.clip) return project;
  final items = [...loc.track.items]
    ..[loc.itemIndex] = loc.placed.copyWith(clip: updated);
  final tracks = [...project.audioTracks]
    ..[loc.trackIndex] = loc.track.copyWith(items: items);
  return project.copyWith(audioTracks: tracks);
}
