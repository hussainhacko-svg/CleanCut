/// Commands and placement helpers for text clips on [Project.textTracks]
/// (Phase 8A).
library;

import 'dart:math' as math;

import 'package:cleancut/features/projects/domain/commands/style_commands.dart';
import 'package:cleancut/features/projects/domain/history/edit_command.dart';
import 'package:cleancut/features/projects/domain/model/clip_animation.dart';
import 'package:cleancut/features/projects/domain/model/clip_transform.dart';
import 'package:cleancut/features/projects/domain/model/project.dart';
import 'package:cleancut/features/projects/domain/model/retiming.dart';
import 'package:cleancut/features/projects/domain/model/text_animation.dart';
import 'package:cleancut/features/projects/domain/model/text_clip.dart';
import 'package:cleancut/features/projects/domain/model/time.dart';
import 'package:cleancut/features/projects/domain/model/tracks.dart';
import 'package:cleancut/features/projects/domain/model/vec2.dart';
import 'package:cleancut/features/projects/domain/timeline/text_lookup.dart';

/// Adds a new [TextClip] at timeline time [atUs] on the lowest free text lane
/// (or a new top lane if all lanes collide).
final class AddTextCommand extends EditCommand {
  /// Creates the command. [newId] names the clip; [newTrackId] names any
  /// newly created text track (defaults to [newId]).
  const new({
    required this.text,
    required this.atUs,
    required this.newId,
    this.newTrackId,
    this.durationUs = defaultTextDurationUs,
    this.style = const TextStyleSpec(),
    this.transform = const ClipTransform(),
  });

  /// Initial text content.
  final String text;

  /// Timeline start in microseconds (clamped to `>= 0`).
  final int atUs;

  /// Clip duration in microseconds (`>= minTextDurationUs`).
  final int durationUs;

  /// Initial text style.
  final TextStyleSpec style;

  /// Initial transform.
  final ClipTransform transform;

  /// Id source for the created clip.
  final IdGenerator newId;

  /// Optional id source for a newly created text track.
  final IdGenerator? newTrackId;

  @override
  Project apply(Project project) {
    final clip = TextClip(
      id: newId(),
      text: text,
      durationUs: durationUs,
      style: style,
      transform: transform,
    );
    final problems = clip.validate();
    if (problems.isNotEmpty) {
      throw InvalidEditException('Invalid text clip: ${problems.first}');
    }
    final placed = PlacedTextClip(startUs: math.max(0, atUs), clip: clip);
    final tracks = placeOnFreeTextTrack(
      project.textTracks,
      placed,
      newTrackId: newTrackId ?? newId,
    );
    return project.copyWith(textTracks: tracks);
  }
}

/// Replaces the string content of text clip [clipId].
final class SetTextContentCommand extends EditCommand {
  /// Creates the command.
  const new(this.clipId, this.text, {this.coalesce = true});

  /// Target text clip.
  final String clipId;

  /// New text string.
  final String text;

  /// Whether consecutive typing edits coalesce into one undo step.
  final bool coalesce;

  @override
  Object? get coalesceKey => coalesce ? (SetTextContentCommand, clipId) : null;

  @override
  Project apply(Project project) =>
      replaceTextClip(project, clipId, (c) => c.copyWith(text: text));
}

/// Replaces the [TextStyleSpec] of text clip [clipId].
final class SetTextStyleCommand extends EditCommand {
  /// Creates the command. Pass `coalesce: false` for one-tap presets/swatches.
  const new(this.clipId, this.style, {this.coalesce = true});

  /// Target text clip.
  final String clipId;

  /// New style.
  final TextStyleSpec style;

  /// Whether consecutive slider drags coalesce into one undo step.
  final bool coalesce;

  @override
  Object? get coalesceKey => coalesce ? (SetTextStyleCommand, clipId) : null;

  @override
  Project apply(Project project) {
    final problems = style.validate();
    if (problems.isNotEmpty) {
      throw InvalidEditException('Invalid text style: ${problems.first}');
    }
    return replaceTextClip(project, clipId, (c) => c.copyWith(style: style));
  }
}

/// Sets transform values of text clip [clipId] at clip-relative [atUs].
final class SetTextTransformValuesCommand extends EditCommand {
  /// Creates the command. Null fields are left unchanged.
  const new(
    this.clipId, {
    required this.atUs,
    this.position,
    this.scale,
    this.rotation,
    this.opacity,
    this.coalesce = true,
  });

  /// Target text clip.
  final String clipId;

  /// Clip-relative time in microseconds (clamped into `[0, durationUs]`).
  final int atUs;

  /// New normalized center offset.
  final Vec2? position;

  /// New scale factor.
  final double? scale;

  /// New clockwise rotation in degrees.
  final double? rotation;

  /// New opacity in `0..1`.
  final double? opacity;

  /// Whether consecutive gesture/slider edits at [atUs] coalesce.
  final bool coalesce;

  @override
  Object? get coalesceKey =>
      coalesce ? (SetTextTransformValuesCommand, clipId, atUs) : null;

  @override
  Project apply(Project project) => replaceTextClip(
    project,
    clipId,
    (c) => c.copyWith(
      transform: c.transform.withValuesAt(
        atUs.clamp(0, c.durationUs),
        position: position,
        scale: scale,
        rotation: rotation,
        opacity: opacity,
        toleranceUs: keyframeToleranceUs(project),
      ),
    ),
  );
}

/// Toggles a keyframe of [property] at clip-relative [atUs] on text clip
/// [clipId].
final class ToggleTextKeyframeCommand extends EditCommand {
  /// Creates the command.
  const new(this.clipId, this.property, {required this.atUs});

  /// Target text clip.
  final String clipId;

  /// Transform property to keyframe.
  final TransformProperty property;

  /// Clip-relative time in microseconds.
  final int atUs;

  @override
  Project apply(Project project) => replaceTextClip(
    project,
    clipId,
    (c) => c.copyWith(
      transform: c.transform.toggledKeyframe(
        property,
        atUs.clamp(0, c.durationUs),
        toleranceUs: keyframeToleranceUs(project),
      ),
    ),
  );
}

/// Trims (or extends) text clip [clipId] to start at [startUs] with length
/// [durationUs]. Shifts transform keyframes when [startUs] changes so they stay
/// pinned to the same timeline moments.
final class TrimTextCommand extends EditCommand {
  /// Creates the command.
  const new(this.clipId, {required this.startUs, required this.durationUs});

  /// Target text clip.
  final String clipId;

  /// New timeline start (`>= 0`).
  final int startUs;

  /// New duration (`>= minTextDurationUs`).
  final int durationUs;

  @override
  Object? get coalesceKey => (TrimTextCommand, clipId);

  @override
  Project apply(Project project) {
    if (startUs < 0) {
      throw InvalidEditException('Text start cannot be negative: $startUs');
    }
    final loc = locateTextClip(project, clipId);
    if (loc == null) {
      throw InvalidEditException('No text clip $clipId');
    }
    final minDuration = math.min(minTextDurationUs, loc.clip.durationUs);
    if (durationUs < minDuration) {
      throw InvalidEditException('Text trim leaves less than $minDuration us');
    }
    if (startUs == loc.startUs && durationUs == loc.clip.durationUs) {
      return project;
    }

    final shift = loc.startUs - startUs;
    final updatedClip = loc.clip.copyWith(
      durationUs: durationUs,
      transform: shift == 0
          ? loc.clip.transform
          : loc.clip.transform.shifted(shift),
    );
    final updatedItem = PlacedTextClip(startUs: startUs, clip: updatedClip);
    if (textTrackOverlaps(loc.track, updatedItem.range, ignoreClipId: clipId)) {
      throw InvalidEditException(
        'Trimmed text $clipId would overlap a sibling on track ${loc.track.id}',
      );
    }

    final items = [...loc.track.items]
      ..[loc.itemIndex] = updatedItem
      ..sort((a, b) => a.startUs.compareTo(b.startUs));
    final tracks = [...project.textTracks]
      ..[loc.trackIndex] = loc.track.copyWith(items: items);
    return project.copyWith(textTracks: tracks);
  }
}

/// Moves text clip [clipId] to timeline time [startUs] and text lane
/// [trackIndex].
///
/// A [trackIndex] of `< 0` creates a new top text lane; `>= textTracks.length`
/// creates a new bottom text lane. Empty lanes left behind are pruned.
final class MoveTextCommand extends EditCommand {
  /// Creates the command.
  const new(
    this.clipId, {
    required this.startUs,
    required this.trackIndex,
    this.newTrackId,
  });

  /// Text clip to move.
  final String clipId;

  /// New timeline start (`>= 0`).
  final int startUs;

  /// Destination lane index relative to `project.textTracks` before moving.
  final int trackIndex;

  /// Optional id source when creating a new text lane.
  final IdGenerator? newTrackId;

  @override
  Project apply(Project project) {
    if (startUs < 0) {
      throw InvalidEditException('Text start cannot be negative: $startUs');
    }
    final loc = locateTextClip(project, clipId);
    if (loc == null) {
      throw InvalidEditException('No text clip $clipId');
    }
    if (trackIndex == loc.trackIndex && startUs == loc.startUs) {
      return project;
    }

    final moved = PlacedTextClip(startUs: startUs, clip: loc.clip);
    final tracks = [...project.textTracks];
    tracks[loc.trackIndex] = loc.track.copyWith(
      items: [...loc.track.items]..removeAt(loc.itemIndex),
    );

    if (trackIndex < 0) {
      final id = _freshTextTrackId(tracks, newTrackId, clipId);
      tracks.insert(0, TextTrack(id: id, items: [moved]));
    } else if (trackIndex >= tracks.length) {
      final id = _freshTextTrackId(tracks, newTrackId, clipId);
      tracks.add(TextTrack(id: id, items: [moved]));
    } else {
      final target = tracks[trackIndex];
      if (textTrackOverlaps(target, moved.range)) {
        throw InvalidEditException(
          'Text $clipId would overlap another clip on track ${target.id}',
        );
      }
      final items = [...target.items, moved]
        ..sort((a, b) => a.startUs.compareTo(b.startUs));
      tracks[trackIndex] = target.copyWith(items: items);
    }

    tracks.removeWhere((t) => t.items.isEmpty);
    return project.copyWith(textTracks: tracks);
  }
}

/// Whether text clip [clipId] can be split at timeline [timeUs] (leaves at
/// least [minTextDurationUs] on both halves).
bool canSplitTextAt(Project project, String clipId, int timeUs) {
  final loc = locateTextClip(project, clipId);
  if (loc == null) return false;
  final leftUs = timeUs - loc.startUs;
  final rightUs = loc.endUs - timeUs;
  return leftUs >= minTextDurationUs && rightUs >= minTextDurationUs;
}

/// Splits text clip [clipId] at timeline time [timeUs], partitioning its
/// transform keyframes across the two halves.
final class SplitTextCommand extends EditCommand {
  /// Creates the command. [newId] names the right half.
  const new(this.clipId, {required this.timeUs, required this.newId});

  /// Target text clip.
  final String clipId;

  /// Timeline split timestamp in microseconds.
  final int timeUs;

  /// Id generator for the newly created right half.
  final IdGenerator newId;

  @override
  Project apply(Project project) {
    final loc = locateTextClip(project, clipId);
    if (loc == null) {
      throw InvalidEditException('No text clip $clipId');
    }
    final leftUs = timeUs - loc.startUs;
    final rightUs = loc.endUs - timeUs;
    if (leftUs < minTextDurationUs || rightUs < minTextDurationUs) {
      throw InvalidEditException(
        'Cannot split text $clipId at $timeUs: each half must be at least '
        '$minTextDurationUs us',
      );
    }
    final leftTransform = loc.clip.transform.clipped(leftUs);
    final rightTransform = loc.clip.transform.shifted(-leftUs);
    final leftClip = loc.clip.copyWith(
      durationUs: leftUs,
      transform: leftTransform,
      animation: loc.clip.animation.forLeftPart,
    );
    final rightClip = loc.clip.copyWith(
      id: newId(),
      durationUs: rightUs,
      transform: rightTransform,
      animation: loc.clip.animation.forRightPart,
    );
    final items = [...loc.track.items]
      ..[loc.itemIndex] = PlacedTextClip(startUs: loc.startUs, clip: leftClip)
      ..insert(
        loc.itemIndex + 1,
        PlacedTextClip(startUs: timeUs, clip: rightClip),
      );
    final tracks = [...project.textTracks]
      ..[loc.trackIndex] = loc.track.copyWith(items: items);
    return project.copyWith(textTracks: tracks);
  }
}

/// Duplicates text clip [clipId] immediately after it on a free text lane
/// (preferring the same lane if space is open, otherwise placing on a free or
/// new lane).
final class DuplicateTextCommand extends EditCommand {
  /// Creates the command.
  const new(this.clipId, {required this.newId, this.newTrackId});

  /// Text clip to duplicate.
  final String clipId;

  /// Id generator for the duplicate clip.
  final IdGenerator newId;

  /// Optional id generator if a new lane must be created.
  final IdGenerator? newTrackId;

  @override
  Project apply(Project project) {
    final loc = locateTextClip(project, clipId);
    if (loc == null) {
      throw InvalidEditException('No text clip $clipId');
    }
    final copy = loc.clip.copyWith(id: newId());
    final placed = PlacedTextClip(startUs: loc.endUs, clip: copy);
    if (!textTrackOverlaps(loc.track, placed.range)) {
      final items = [...loc.track.items, placed]
        ..sort((a, b) => a.startUs.compareTo(b.startUs));
      final tracks = [...project.textTracks]
        ..[loc.trackIndex] = loc.track.copyWith(items: items);
      return project.copyWith(textTracks: tracks);
    }
    final tracks = placeOnFreeTextTrack(
      project.textTracks,
      placed,
      newTrackId: newTrackId ?? newId,
    );
    return project.copyWith(textTracks: tracks);
  }
}

/// Removes text clip [clipId] and prunes its track if it becomes empty.
final class DeleteTextCommand extends EditCommand {
  /// Creates the command.
  const new(this.clipId);

  /// Text clip to delete.
  final String clipId;

  @override
  Project apply(Project project) {
    final loc = locateTextClip(project, clipId);
    if (loc == null) {
      throw InvalidEditException('No text clip $clipId');
    }
    final remaining = [...loc.track.items]..removeAt(loc.itemIndex);
    final tracks = [...project.textTracks];
    if (remaining.isEmpty) {
      tracks.removeAt(loc.trackIndex);
    } else {
      tracks[loc.trackIndex] = loc.track.copyWith(items: remaining);
    }
    return project.copyWith(textTracks: tracks);
  }
}

/// Clamps a left-edge trim of text item [itemIndex] on [track] by
/// [deltaTimelineUs], keeping its right edge anchored, `startUs >= 0`,
/// `durationUs >= minTextDurationUs`, and clear of any earlier sibling.
({int startUs, int durationUs}) clampTextTrimStart(
  TextTrack track,
  int itemIndex, {
  required int deltaTimelineUs,
}) {
  final item = track.items[itemIndex];
  final anchorEndUs = item.range.endUs;
  final prevEndUs = itemIndex > 0 ? track.items[itemIndex - 1].range.endUs : 0;
  final minStartUs = math.max(0, prevEndUs);
  final minDurationUs = math.min(minTextDurationUs, item.clip.durationUs);
  final maxStartUs = math.max(minStartUs, anchorEndUs - minDurationUs);
  final newStartUs = (item.startUs + deltaTimelineUs).clamp(
    minStartUs,
    maxStartUs,
  );
  return (startUs: newStartUs, durationUs: anchorEndUs - newStartUs);
}

/// Clamps a right-edge trim (or extension) of text item [itemIndex] on [track]
/// to [desiredDurationUs], staying `>= minTextDurationUs` and clear of any
/// later sibling on [track].
int clampTextTrimEnd(
  TextTrack track,
  int itemIndex, {
  required int desiredDurationUs,
}) {
  final item = track.items[itemIndex];
  final minDurationUs = math.min(minTextDurationUs, item.clip.durationUs);
  var clamped = math.max(minDurationUs, desiredDurationUs);
  if (itemIndex < track.items.length - 1) {
    final nextStartUs = track.items[itemIndex + 1].startUs;
    final maxDurationUs = math.max(minDurationUs, nextStartUs - item.startUs);
    if (clamped > maxDurationUs) clamped = maxDurationUs;
  }
  return clamped;
}

/// Whether placing a text clip spanning [range] (ignoring [movingClipId]) on
/// [targetTrackIndex] is valid (always true for a new lane `< 0` or
/// `>= tracks.length`).
bool canPlaceTextOnTrack(
  List<TextTrack> tracks, {
  required String movingClipId,
  required int targetTrackIndex,
  required TimeRange range,
}) {
  if (range.startUs < 0) return false;
  if (targetTrackIndex < 0 || targetTrackIndex >= tracks.length) return true;
  return !textTrackOverlaps(
    tracks[targetTrackIndex],
    range,
    ignoreClipId: movingClipId,
  );
}

String _freshTextTrackId(
  List<TextTrack> existing,
  IdGenerator? gen,
  String fallbackSeed,
) {
  if (gen != null) return gen();
  final used = {for (final t in existing) t.id};
  var n = 1;
  while (used.contains('${fallbackSeed}_text_lane_$n')) {
    n++;
  }
  return '${fallbackSeed}_text_lane_$n';
}

/// Sets the In / Out / Loop animation of text clip [clipId] (Phase 8C).
///
/// In / Out lengths are clamped into `[0.1 s, clip length]`, a loop period
/// into its allowed range, and a Loop drops any In / Out.
final class SetTextAnimationCommand extends EditCommand {
  /// Creates the command. Duration drags pass `coalesce: true` and seal on
  /// release; preset taps and typed values keep the default `false`.
  const new(this.clipId, this.animation, {this.coalesce = false});

  /// Target text clip.
  final String clipId;

  /// The new animation; [TextAnimation.none] removes it.
  final TextAnimation animation;

  /// Whether consecutive animation edits of this clip merge into one step.
  final bool coalesce;

  @override
  Object? get coalesceKey =>
      coalesce ? (SetTextAnimationCommand, clipId) : null;

  @override
  Project apply(Project project) {
    if (locateTextClip(project, clipId) == null) {
      throw InvalidEditException('No text clip $clipId');
    }
    return replaceTextClip(project, clipId, (c) {
      TextTimedMotion? clamp(TextTimedMotion? m) => m?.copyWith(
        durationUs: m.durationUs.clamp(
          AnimationLimits.minDurationUs,
          math.max(AnimationLimits.minDurationUs, c.durationUs),
        ),
      );
      final a = animation;
      return c.copyWith(
        animation: a.loop != null
            ? TextAnimation(
                loop: a.loop!.copyWith(
                  periodUs: TextAnimationLimits.clampLoopPeriod(
                    a.loop!.periodUs,
                  ),
                ),
              )
            : TextAnimation(intro: clamp(a.intro), outro: clamp(a.outro)),
      );
    });
  }
}
