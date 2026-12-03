/// Commands and helpers for audio tracks, clip mixing (volume, fades, mute),
/// audio extraction, and voiceovers (Phase 9).
library;

import 'dart:math' as math;

import 'package:cleancut/features/projects/domain/commands/clip_commands.dart';
import 'package:cleancut/features/projects/domain/history/edit_command.dart';
import 'package:cleancut/features/projects/domain/model/animatable.dart';
import 'package:cleancut/features/projects/domain/model/clip.dart';
import 'package:cleancut/features/projects/domain/model/keyframe.dart';
import 'package:cleancut/features/projects/domain/model/media_ref.dart';
import 'package:cleancut/features/projects/domain/model/project.dart';
import 'package:cleancut/features/projects/domain/model/retiming.dart';
import 'package:cleancut/features/projects/domain/model/time.dart';
import 'package:cleancut/features/projects/domain/model/tracks.dart';
import 'package:cleancut/features/projects/domain/timeline/audio_lookup.dart';
import 'package:cleancut/features/projects/domain/timeline/clip_lookup.dart';

/// Adds audio (or video-as-audio) [media] onto [Project.audioTracks] starting
/// at timeline time [atUs].
///
/// Multiple picked items are placed back-to-back starting at [atUs]; each
/// lands on the topmost non-overlapping audio lane, or on a new lane below
/// when all existing lanes collide.
final class AddAudioClipsCommand extends EditCommand {
  /// Creates the command. [newId] names each clip; [newTrackId] names any
  /// newly created audio track (defaults to [newId]).
  const new(
    this.media, {
    required this.atUs,
    required this.newId,
    this.newTrackId,
  });

  /// Audio or video media whose audio track is placed on the timeline.
  final List<MediaRef> media;

  /// Timeline start time in microseconds (clamped to `>= 0`).
  final int atUs;

  /// Id source for created clips.
  final IdGenerator newId;

  /// Optional id source for newly created audio tracks.
  final IdGenerator? newTrackId;

  @override
  Project apply(Project project) {
    if (media.isEmpty) return project;
    var tracks = project.audioTracks;
    var cursorUs = math.max(0, atUs);
    final trackIdGen = newTrackId ?? newId;
    for (final m in media) {
      if (m.kind == MediaKind.image) {
        throw InvalidEditException('Image cannot go on an audio track: $m');
      }
      final dur = m.durationUs;
      if (dur == null || dur <= 0) {
        throw InvalidEditException('Media has no duration: $m');
      }
      final clip = AudioClip.fromMedia(id: newId(), media: m);
      final placed = PlacedAudioClip(startUs: cursorUs, clip: clip);
      tracks = placeOnFreeAudioTrack(tracks, placed, newTrackId: trackIdGen);
      cursorUs = placed.range.endUs;
    }
    return project.copyWith(audioTracks: tracks);
  }
}

/// Extracts audio from visual video clip [clipId] (main or overlay track):
/// mutes the source video clip and drops a matching zero-copy [AudioClip] at
/// the exact same timeline start, source trim, speed, volume, and fades.
final class ExtractAudioCommand extends EditCommand {
  /// Creates the command.
  const new(this.clipId, {required this.newId, this.newTrackId});

  /// Source visual clip to extract audio from.
  final String clipId;

  /// Id source for the extracted [AudioClip].
  final IdGenerator newId;

  /// Optional id source for a newly created audio track.
  final IdGenerator? newTrackId;

  @override
  Project apply(Project project) {
    final loc = locateClip(project, clipId);
    if (loc == null) throw InvalidEditException('No clip $clipId');
    final clip = loc.clip;
    if (clip.media.kind != MediaKind.video) {
      throw const InvalidEditException('Only video clips have audio');
    }
    if (clip.speedCurve != null) {
      // Audio clips play at one constant speed, so curved audio would drift
      // out of sync with its video.
      throw const InvalidEditException(
        'Audio cannot be extracted from a speed-curved clip',
      );
    }
    final audioClip = AudioClip(
      id: newId(),
      media: clip.media,
      sourceInUs: clip.sourceInUs,
      sourceOutUs: clip.sourceOutUs,
      speed: clip.speed,
      keepPitch: clip.keepPitch,
      volume: clip.volume,
      fadeInUs: clip.fadeInUs,
      fadeOutUs: clip.fadeOutUs,
    );
    final placed = PlacedAudioClip(startUs: loc.startUs, clip: audioClip);
    final mutedProject = replaceClip(
      project,
      clipId,
      (c) => c.copyWith(muted: true, fadeInUs: 0, fadeOutUs: 0),
    );
    final audioTracks = placeOnFreeAudioTrack(
      mutedProject.audioTracks,
      placed,
      newTrackId: newTrackId ?? newId,
    );
    return mutedProject.copyWith(audioTracks: audioTracks);
  }
}

/// Whether [ExtractAudioCommand] can extract audio from clip [clipId]: a
/// video clip without a speed curve.
bool canExtractAudio(Project project, String clipId) {
  final clip = locateClip(project, clipId)?.clip;
  return clip != null &&
      clip.media.kind == MediaKind.video &&
      clip.speedCurve == null;
}

/// Trims audio clip [clipId] to `[sourceInUs, sourceOutUs)` starting at
/// timeline time [startUs].
///
/// Moving [startUs] shifts volume keyframes so they stay pinned to the same
/// timeline instants. Rejects trims shorter than [minClipDurationUs], outside
/// the media, starting before 0, or overlapping a sibling on the same lane.
final class TrimAudioClipCommand extends EditCommand {
  /// Creates the command.
  const new(
    this.clipId, {
    required this.startUs,
    required this.sourceInUs,
    required this.sourceOutUs,
  });

  /// Target audio clip.
  final String clipId;

  /// New timeline start (`>= 0`).
  final int startUs;

  /// New source start.
  final int sourceInUs;

  /// New source end (exclusive).
  final int sourceOutUs;

  @override
  Object? get coalesceKey => (TrimAudioClipCommand, clipId);

  @override
  Project apply(Project project) {
    if (startUs < 0) {
      throw InvalidEditException('Audio start cannot be negative: $startUs');
    }
    final loc = locateAudioClip(project, clipId);
    if (loc == null) throw InvalidEditException('No audio clip $clipId');
    final clip = loc.clip;
    if (sourceInUs < 0) {
      throw InvalidEditException('Trim starts before the media: $sourceInUs');
    }
    if (clip.media.durationUs case final d? when sourceOutUs > d) {
      throw InvalidEditException('Trim ends after the media: $sourceOutUs');
    }
    final minDuration = math.min(minClipDurationUs, clip.durationUs);
    if (sourceOutUs <= sourceInUs ||
        Micros.scaledBySpeed(sourceOutUs - sourceInUs, clip.speed) <
            minDuration) {
      throw InvalidEditException('Trim leaves less than $minDuration us');
    }
    if (startUs == loc.startUs &&
        sourceInUs == clip.sourceInUs &&
        sourceOutUs == clip.sourceOutUs) {
      return project;
    }

    final shift = loc.startUs - startUs;
    final updatedClip = clip.copyWith(
      sourceInUs: sourceInUs,
      sourceOutUs: sourceOutUs,
      volume: shift == 0
          ? clip.volume
          : shiftKeyframes(clip.volume, shift, lerpDouble),
    );
    final updatedItem = PlacedAudioClip(startUs: startUs, clip: updatedClip);
    if (audioTrackOverlaps(
      loc.track,
      updatedItem.range,
      ignoreClipId: clipId,
    )) {
      throw InvalidEditException(
        'Trimmed audio $clipId overlaps a sibling on track ${loc.track.id}',
      );
    }

    final items = [...loc.track.items]
      ..[loc.itemIndex] = updatedItem
      ..sort((a, b) => a.startUs.compareTo(b.startUs));
    final tracks = [...project.audioTracks]
      ..[loc.trackIndex] = loc.track.copyWith(items: items);
    return project.copyWith(audioTracks: tracks);
  }
}

int _minAudioSourceUs(AudioClip clip) => clip.durationUs < minClipDurationUs
    ? clip.sourceDurationUs
    : (minClipDurationUs * clip.speed).ceil();

/// Clamps a left-edge trim of audio item [itemIndex] on [track] by timeline
/// delta [deltaTimelineUs], keeping its right edge anchored, `startUs >= 0`,
/// source within media, length `>= minClipDurationUs`, and clear of any
/// earlier sibling on [track].
({int startUs, int sourceInUs, int sourceOutUs}) clampAudioTrimStart(
  AudioTrack track,
  int itemIndex, {
  required int deltaTimelineUs,
}) {
  final item = track.items[itemIndex];
  final clip = item.clip;
  final anchorEndUs = item.range.endUs;
  final prevEndUs = itemIndex > 0 ? track.items[itemIndex - 1].range.endUs : 0;
  final minStartUs = math.max(0, prevEndUs);
  final maxSourceIn = math.max(0, clip.sourceOutUs - _minAudioSourceUs(clip));

  final desiredStartUs = math.max(minStartUs, item.startUs + deltaTimelineUs);
  final desiredTimelineLen = anchorEndUs - desiredStartUs;
  final desiredSourceLen = (desiredTimelineLen * clip.speed).round();
  final clampedSourceIn = (clip.sourceOutUs - desiredSourceLen).clamp(
    0,
    maxSourceIn,
  );
  final actualDurationUs = Micros.scaledBySpeed(
    clip.sourceOutUs - clampedSourceIn,
    clip.speed,
  );
  final actualStartUs = anchorEndUs - actualDurationUs;
  if (actualStartUs < minStartUs) {
    final maxDurationUs = math.max(0, anchorEndUs - minStartUs);
    final minSourceIn =
        (clip.sourceOutUs - (maxDurationUs * clip.speed).floor()).clamp(
          0,
          maxSourceIn,
        );
    final fixedDur = Micros.scaledBySpeed(
      clip.sourceOutUs - minSourceIn,
      clip.speed,
    );
    return (
      startUs: math.max(minStartUs, anchorEndUs - fixedDur),
      sourceInUs: minSourceIn,
      sourceOutUs: clip.sourceOutUs,
    );
  }
  return (
    startUs: actualStartUs,
    sourceInUs: clampedSourceIn,
    sourceOutUs: clip.sourceOutUs,
  );
}

/// Clamps a right-edge trim of audio item [itemIndex] on [track] to
/// [sourceOutUs], staying within media bounds, `>= minClipDurationUs`, and
/// clear of any later sibling on [track].
int clampAudioTrimEnd(
  AudioTrack track,
  int itemIndex, {
  required int sourceOutUs,
}) {
  final item = track.items[itemIndex];
  final clip = item.clip;
  final minOut = clip.sourceInUs + _minAudioSourceUs(clip);
  final maxOut = clip.media.durationUs;
  var clamped = sourceOutUs < minOut ? minOut : sourceOutUs;
  if (maxOut != null && clamped > maxOut) clamped = maxOut;
  if (maxOut != null && minOut >= maxOut) clamped = maxOut;

  if (itemIndex < track.items.length - 1) {
    final nextStartUs = track.items[itemIndex + 1].startUs;
    final maxTimelineUs = nextStartUs - item.startUs;
    if (Micros.scaledBySpeed(clamped - clip.sourceInUs, clip.speed) >
        maxTimelineUs) {
      final maxSource = clip.sourceInUs + (maxTimelineUs * clip.speed).floor();
      clamped = maxSource.clamp(minOut, maxOut ?? maxSource);
      while (clamped > clip.sourceInUs + 1 &&
          Micros.scaledBySpeed(clamped - clip.sourceInUs, clip.speed) >
              maxTimelineUs) {
        clamped--;
      }
    }
  }
  return clamped;
}

/// Moves audio clip [clipId] to timeline time [startUs] and audio lane
/// [trackIndex].
///
/// A [trackIndex] of `< 0` creates a new top audio lane; `>= length` creates
/// a new bottom audio lane. Empty lanes left behind are pruned.
final class MoveAudioClipCommand extends EditCommand {
  /// Creates the command.
  const new(
    this.clipId, {
    required this.startUs,
    required this.trackIndex,
    this.newTrackId,
  });

  /// Audio clip to move.
  final String clipId;

  /// New timeline start (`>= 0`).
  final int startUs;

  /// Destination audio lane index (relative to the project before moving).
  final int trackIndex;

  /// Id source when creating a new audio lane.
  final IdGenerator? newTrackId;

  @override
  Project apply(Project project) {
    if (startUs < 0) {
      throw InvalidEditException('Audio start cannot be negative: $startUs');
    }
    final loc = locateAudioClip(project, clipId);
    if (loc == null) throw InvalidEditException('No audio clip $clipId');

    if (trackIndex == loc.trackIndex && startUs == loc.startUs) {
      return project;
    }

    final moved = PlacedAudioClip(startUs: startUs, clip: loc.clip);
    final tracks = [...project.audioTracks];
    tracks[loc.trackIndex] = loc.track.copyWith(
      items: [...loc.track.items]..removeAt(loc.itemIndex),
    );

    if (trackIndex < 0) {
      tracks.insert(
        0,
        AudioTrack(
          id: _freshAudioTrackId(tracks, newTrackId, clipId),
          items: [moved],
        ),
      );
    } else if (trackIndex >= tracks.length) {
      tracks.add(
        AudioTrack(
          id: _freshAudioTrackId(tracks, newTrackId, clipId),
          items: [moved],
        ),
      );
    } else {
      final target = tracks[trackIndex];
      if (audioTrackOverlaps(target, moved.range)) {
        throw InvalidEditException(
          'Audio $clipId would overlap another clip on track ${target.id}',
        );
      }
      final items = [...target.items, moved]
        ..sort((a, b) => a.startUs.compareTo(b.startUs));
      tracks[trackIndex] = target.copyWith(items: items);
    }

    tracks.removeWhere((t) => t.items.isEmpty);
    return project.copyWith(audioTracks: tracks);
  }
}

/// Whether placing an audio clip spanning [range] (ignoring [movingClipId]) on
/// [targetTrackIndex] is valid (always true for a new lane `< 0` or
/// `>= tracks.length`).
bool canPlaceAudioOnTrack(
  List<AudioTrack> tracks, {
  required String movingClipId,
  required int targetTrackIndex,
  required TimeRange range,
}) {
  if (range.startUs < 0) return false;
  if (targetTrackIndex < 0 || targetTrackIndex >= tracks.length) return true;
  return !audioTrackOverlaps(
    tracks[targetTrackIndex],
    range,
    ignoreClipId: movingClipId,
  );
}

/// Splits audio clip [clipId] under timeline time [timeUs] into two clips.
///
/// Volume keyframes are partitioned at the cut, each half pinning the value at
/// the cut; `fadeInUs` stays on the left half and `fadeOutUs` on the right.
final class SplitAudioClipCommand extends EditCommand {
  /// Creates the command.
  const new(this.clipId, {required this.timeUs, required this.newId});

  /// Audio clip to split.
  final String clipId;

  /// Timeline time of the cut.
  final int timeUs;

  /// Id source for the second part.
  final IdGenerator newId;

  @override
  Project apply(Project project) {
    final loc = locateAudioClip(project, clipId);
    if (loc == null) throw InvalidEditException('No audio clip $clipId');
    final clip = loc.clip;
    final offset = timeUs - loc.startUs;
    if (offset < minClipDurationUs ||
        clip.durationUs - offset < minClipDurationUs) {
      throw InvalidEditException(
        'Split at $timeUs us is too close to an edge of $clipId',
      );
    }
    final cut = clip.sourceInUs + clip.sourceOffsetAt(offset);
    final first = clip.copyWith(
      sourceOutUs: cut,
      volume: clipKeyframes(clip.volume, offset, lerpDouble),
      fadeOutUs: 0,
    );
    var second = clip.copyWith(
      id: newId(),
      sourceInUs: cut,
      volume: shiftKeyframes(clip.volume, -offset, lerpDouble),
      fadeInUs: 0,
    );
    final firstPlaced = PlacedAudioClip(startUs: loc.startUs, clip: first);
    // Both halves round their timeline length separately, so together they
    // can be a microsecond longer than the original and overlap the next clip
    // on the lane. Shave the excess off the second half's source end.
    while (firstPlaced.range.endUs + second.durationUs > loc.endUs) {
      second = second.copyWith(sourceOutUs: second.sourceOutUs - 1);
    }
    final secondPlaced = PlacedAudioClip(
      startUs: firstPlaced.range.endUs,
      clip: second,
    );
    final items = [...loc.track.items]
      ..replaceRange(loc.itemIndex, loc.itemIndex + 1, [
        firstPlaced,
        secondPlaced,
      ]);
    final tracks = [...project.audioTracks]
      ..[loc.trackIndex] = loc.track.copyWith(items: items);
    return project.copyWith(audioTracks: tracks);
  }
}

/// Whether [SplitAudioClipCommand] can cut audio clip [clipId] at [timeUs].
bool canSplitAudioAt(Project project, String clipId, int timeUs) {
  final loc = locateAudioClip(project, clipId);
  if (loc == null) return false;
  final offset = timeUs - loc.startUs;
  return offset >= minClipDurationUs &&
      loc.clip.durationUs - offset >= minClipDurationUs;
}

/// Inserts a copy of audio clip [clipId] right after it on the same lane if
/// free, or on another free audio lane (creating a new bottom lane if needed).
final class DuplicateAudioClipCommand extends EditCommand {
  /// Creates the command.
  const new(this.clipId, {required this.newId, this.newTrackId});

  /// Audio clip to copy.
  final String clipId;

  /// Id source for the copy.
  final IdGenerator newId;

  /// Optional id source for a newly created audio lane.
  final IdGenerator? newTrackId;

  @override
  Project apply(Project project) {
    final loc = locateAudioClip(project, clipId);
    if (loc == null) throw InvalidEditException('No audio clip $clipId');
    final placed = PlacedAudioClip(
      startUs: loc.endUs,
      clip: loc.clip.copyWith(id: newId()),
    );
    if (!audioTrackOverlaps(loc.track, placed.range)) {
      final items = [...loc.track.items, placed]
        ..sort((a, b) => a.startUs.compareTo(b.startUs));
      final tracks = [...project.audioTracks]
        ..[loc.trackIndex] = loc.track.copyWith(items: items);
      return project.copyWith(audioTracks: tracks);
    }
    final tracks = placeOnFreeAudioTrack(
      project.audioTracks,
      placed,
      newTrackId: newTrackId ?? newId,
    );
    return project.copyWith(audioTracks: tracks);
  }
}

/// Removes audio clip [clipId] and prunes its track when it becomes empty.
final class DeleteAudioClipCommand extends EditCommand {
  /// Creates the command.
  const new(this.clipId);

  /// Audio clip to remove.
  final String clipId;

  @override
  Project apply(Project project) {
    final loc = locateAudioClip(project, clipId);
    if (loc == null) throw InvalidEditException('No audio clip $clipId');
    final items = [...loc.track.items]..removeAt(loc.itemIndex);
    final tracks = [...project.audioTracks];
    if (items.isEmpty) {
      tracks.removeAt(loc.trackIndex);
    } else {
      tracks[loc.trackIndex] = loc.track.copyWith(items: items);
    }
    return project.copyWith(audioTracks: tracks);
  }
}

/// Sets the constant playback speed (and optionally pitch preservation) of
/// audio clip [clipId], re-timing its volume keyframes and moving it to a free
/// lane if lengthening would overlap a sibling.
final class SetAudioSpeedCommand extends EditCommand {
  /// Creates the command.
  const new(this.clipId, {required this.speed, this.keepPitch});

  /// Target audio clip.
  final String clipId;

  /// New constant speed within [SpeedLimits].
  final double speed;

  /// Whether sped-up or slowed-down audio keeps its pitch.
  final bool? keepPitch;

  @override
  Object? get coalesceKey => (SetAudioSpeedCommand, clipId);

  @override
  Project apply(Project project) {
    if (!SpeedLimits.contains(speed)) {
      throw InvalidEditException('Speed $speed outside the allowed range');
    }
    final loc = locateAudioClip(project, clipId);
    if (loc == null) throw InvalidEditException('No audio clip $clipId');
    final clip = loc.clip;
    final pitch = keepPitch ?? clip.keepPitch;
    if (speed == clip.speed && pitch == clip.keepPitch) return project;

    final rawUpdated = clip.copyWith(speed: speed, keepPitch: pitch);
    final factor = clip.durationUs > 0 && rawUpdated.durationUs > 0
        ? rawUpdated.durationUs / clip.durationUs
        : 1.0;
    final updated = rawUpdated.copyWith(
      volume: scaleKeyframes(clip.volume, factor),
    );
    final placed = PlacedAudioClip(startUs: loc.startUs, clip: updated);
    if (!audioTrackOverlaps(loc.track, placed.range, ignoreClipId: clipId)) {
      final items = [...loc.track.items]..[loc.itemIndex] = placed;
      final tracks = [...project.audioTracks]
        ..[loc.trackIndex] = loc.track.copyWith(items: items);
      return project.copyWith(audioTracks: tracks);
    }

    final remaining = [...loc.track.items]..removeAt(loc.itemIndex);
    final tracks = [...project.audioTracks];
    if (remaining.isEmpty) {
      tracks.removeAt(loc.trackIndex);
    } else {
      tracks[loc.trackIndex] = loc.track.copyWith(items: remaining);
    }
    return project.copyWith(
      audioTracks: placeOnFreeAudioTrack(
        tracks,
        placed,
        newTrackId: () => _freshAudioTrackId(tracks, null, clipId),
      ),
    );
  }
}

/// Sets whether audio clip [clipId] keeps its pitch when speed changes.
final class SetAudioKeepPitchCommand extends EditCommand {
  /// Creates the command.
  const new(this.clipId, {required this.keepPitch});

  /// Target audio clip.
  final String clipId;

  /// Whether to keep pitch.
  final bool keepPitch;

  @override
  Project apply(Project project) => replaceAudioClip(
    project,
    clipId,
    (clip) => clip.copyWith(keepPitch: keepPitch),
  );
}

/// Updates audio mixing properties (volume/keyframes, mute, fade in, fade out)
/// of any main video clip, overlay video clip, or audio clip [clipId].
final class SetClipAudioCommand extends EditCommand {
  /// Creates the command. Any omitted property is left unchanged.
  const new(
    this.clipId, {
    this.volume,
    this.muted,
    this.fadeInUs,
    this.fadeOutUs,
    this.coalesce = true,
  });

  /// Target clip id (main, overlay, or audio).
  final String clipId;

  /// Replacement volume (constant or keyframed) in [VolumeLimits].
  final Animatable<double>? volume;

  /// Replacement mute flag.
  final bool? muted;

  /// Replacement fade-in duration in microseconds (`>= 0`).
  final int? fadeInUs;

  /// Replacement fade-out duration in microseconds (`>= 0`).
  final int? fadeOutUs;

  /// Whether consecutive edits coalesce (true for slider drags, false for
  /// one-tap toggles, resets, or typed values).
  final bool coalesce;

  @override
  Object? get coalesceKey => coalesce ? (SetClipAudioCommand, clipId) : null;

  @override
  Project apply(Project project) {
    if (volume case final v?
        when v.allValues.any((x) => !VolumeLimits.contains(x))) {
      throw const InvalidEditException('Volume out of range');
    }
    if (fadeInUs case final f? when f < 0) {
      throw InvalidEditException('Negative fade-in: $f');
    }
    if (fadeOutUs case final f? when f < 0) {
      throw InvalidEditException('Negative fade-out: $f');
    }

    final visual = locateClip(project, clipId);
    if (visual != null) {
      if (visual.clip.media.kind == MediaKind.image) {
        throw const InvalidEditException('Images have no audio');
      }
      return replaceClip(
        project,
        clipId,
        (c) => c.copyWith(
          volume: volume ?? c.volume,
          muted: muted ?? c.muted,
          fadeInUs: fadeInUs ?? c.fadeInUs,
          fadeOutUs: fadeOutUs ?? c.fadeOutUs,
        ),
      );
    }

    final audio = locateAudioClip(project, clipId);
    if (audio != null) {
      return replaceAudioClip(
        project,
        clipId,
        (c) => c.copyWith(
          volume: volume ?? c.volume,
          muted: muted ?? c.muted,
          fadeInUs: fadeInUs ?? c.fadeInUs,
          fadeOutUs: fadeOutUs ?? c.fadeOutUs,
        ),
      );
    }

    throw InvalidEditException('No clip $clipId');
  }
}

/// Toggles the project-level "Mute original audio" switch on
/// [Project.mainTrack].
final class SetMainTrackMutedCommand extends EditCommand {
  /// Creates the command.
  const new({required this.muted});

  /// Whether main-track original audio is muted.
  final bool muted;

  @override
  Project apply(Project project) {
    if (project.mainTrack.muted == muted) return project;
    return project.copyWith(
      mainTrack: project.mainTrack.copyWith(muted: muted),
    );
  }
}

String _freshAudioTrackId(
  List<AudioTrack> existing,
  IdGenerator? gen,
  String fallbackSeed,
) {
  if (gen != null) return gen();
  final used = {for (final t in existing) t.id};
  var n = 1;
  while (used.contains('${fallbackSeed}_audio_$n')) {
    n++;
  }
  return '${fallbackSeed}_audio_$n';
}
