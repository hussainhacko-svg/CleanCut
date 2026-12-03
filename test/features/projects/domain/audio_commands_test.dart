import 'package:cleancut/features/projects/domain/commands/audio_commands.dart';
import 'package:cleancut/features/projects/domain/commands/clip_commands.dart';
import 'package:cleancut/features/projects/domain/history/edit_command.dart';
import 'package:cleancut/features/projects/domain/history/history.dart';
import 'package:cleancut/features/projects/domain/model/animatable.dart';
import 'package:cleancut/features/projects/domain/model/clip.dart';
import 'package:cleancut/features/projects/domain/model/keyframe.dart';
import 'package:cleancut/features/projects/domain/model/speed_curve.dart';
import 'package:cleancut/features/projects/domain/model/tracks.dart';
import 'package:cleancut/features/projects/domain/timeline/audio_lookup.dart';
import 'package:cleancut/features/projects/domain/timeline/timeline_selection.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

void main() {
  group('Audio commands (Phase 9)', () {
    test('AddAudioClipsCommand places back-to-back and stacks overlaps', () {
      final base = project(mainSeconds: [6]);
      final ids = sequentialIds('a');
      final added = AddAudioClipsCommand(
        [
          audio(seconds: 2, uri: 'content://a1'),
          audio(seconds: 3, uri: 'content://a2'),
        ],
        atUs: 1000000,
        newId: ids,
      ).apply(base);

      expect(added.audioTracks, hasLength(1));
      final items = added.audioTracks.single.items;
      expect(items, hasLength(2));
      expect(items[0].startUs, 1000000);
      expect(items[0].range.endUs, 3000000);
      expect(items[1].startUs, 3000000);
      expect(items[1].range.endUs, 6000000);

      // Adding an overlapping clip creates a second lane below lane 0.
      final stacked = AddAudioClipsCommand(
        [audio(seconds: 2, uri: 'content://a3')],
        atUs: 2000000,
        newId: ids,
      ).apply(added);
      expect(stacked.audioTracks, hasLength(2));
      expect(stacked.audioTracks[1].items.single.startUs, 2000000);

      // Rejects images.
      expect(
        () => AddAudioClipsCommand([image()], atUs: 0, newId: ids).apply(base),
        throwsA(isA<InvalidEditException>()),
      );
    });

    test('ExtractAudioCommand mutes video and drops synced audio clip', () {
      final base = project(mainSeconds: [4]);
      final clip = base.mainTrack.clips.single.copyWith(
        sourceInUs: 500000,
        sourceOutUs: 3500000,
        speed: 1.5,
        keepPitch: false,
        volume: const Animatable<double>.constant(1.4),
        fadeInUs: 200000,
        fadeOutUs: 300000,
      );
      final prepared = base.copyWith(
        mainTrack: base.mainTrack.copyWith(clips: [clip]),
      );

      final extracted = ExtractAudioCommand(
        clip.id,
        newId: sequentialIds('ex'),
      ).apply(prepared);

      final updatedVideo = extracted.mainTrack.clips.single;
      expect(updatedVideo.muted, isTrue);
      expect(updatedVideo.fadeInUs, 0);
      expect(updatedVideo.fadeOutUs, 0);

      final extractedAudio = extracted.audioTracks.single.items.single;
      expect(extractedAudio.startUs, 0);
      expect(extractedAudio.clip.media, clip.media);
      expect(extractedAudio.clip.sourceInUs, 500000);
      expect(extractedAudio.clip.sourceOutUs, 3500000);
      expect(extractedAudio.clip.speed, 1.5);
      expect(extractedAudio.clip.keepPitch, isFalse);
      expect(
        extractedAudio.clip.volume,
        const Animatable<double>.constant(1.4),
      );
      expect(extractedAudio.clip.fadeInUs, 200000);
      expect(extractedAudio.clip.fadeOutUs, 300000);

      // Rejects images.
      final withImg = project(mainSeconds: [2]).copyWith(
        mainTrack: MainTrack(
          clips: [Clip.fromMedia(id: 'img', media: image())],
        ),
      );
      expect(
        () => ExtractAudioCommand(
          'img',
          newId: sequentialIds('x'),
        ).apply(withImg),
        throwsA(isA<InvalidEditException>()),
      );
    });

    test('TrimAudioClipCommand shifts volume keyframes and clamps bounds', () {
      final clip = AudioClip(
        id: 'a0',
        media: audio(seconds: 6),
        sourceInUs: 1000000,
        sourceOutUs: 5000000,
        volume: Animatable<double>.keyframed([
          Keyframe(timeUs: 0, value: 0.5),
          Keyframe(timeUs: 2000000, value: 1.5),
        ]),
      );
      final base = project(mainSeconds: [6]).copyWith(
        audioTracks: [
          AudioTrack(
            id: 'at0',
            items: [PlacedAudioClip(startUs: 1000000, clip: clip)],
          ),
        ],
      );

      final clamped = clampAudioTrimStart(
        base.audioTracks.single,
        0,
        deltaTimelineUs: 1000000,
      );
      expect(clamped.startUs, 2000000);
      expect(clamped.sourceInUs, 2000000);

      final trimmed = TrimAudioClipCommand(
        'a0',
        startUs: clamped.startUs,
        sourceInUs: clamped.sourceInUs,
        sourceOutUs: clamped.sourceOutUs,
      ).apply(base);
      final outClip = locateAudioClip(trimmed, 'a0')!.clip;
      // Moving startUs +1s shifts keyframes left by 1s and pins t=0 at 1.0.
      expect(outClip.volume.valueAt(0, lerpDouble), closeTo(1.0, 1e-6));
      expect(outClip.volume.valueAt(1000000, lerpDouble), closeTo(1.5, 1e-6));

      final endClamped = clampAudioTrimEnd(
        trimmed.audioTracks.single,
        0,
        sourceOutUs: 99999999,
      );
      expect(endClamped, 6000000);
    });

    test('SplitAudioClipCommand partitions volume keyframes and fades', () {
      final clip = AudioClip(
        id: 'a0',
        media: audio(seconds: 4),
        sourceInUs: 0,
        sourceOutUs: 4000000,
        fadeInUs: 500000,
        fadeOutUs: 700000,
        volume: Animatable<double>.keyframed([
          Keyframe(timeUs: 0, value: 0.2),
          Keyframe(timeUs: 4000000, value: 1.8),
        ]),
      );
      final base = project(mainSeconds: [4]).copyWith(
        audioTracks: [
          AudioTrack(
            id: 'at0',
            items: [PlacedAudioClip(startUs: 0, clip: clip)],
          ),
        ],
      );

      expect(canSplitAudioAt(base, 'a0', 50000), isFalse);
      expect(canSplitAudioAt(base, 'a0', 2000000), isTrue);

      final split = SplitAudioClipCommand(
        'a0',
        timeUs: 2000000,
        newId: sequentialIds('sp'),
      ).apply(base);

      final items = split.audioTracks.single.items;
      expect(items, hasLength(2));
      expect(items[0].clip.fadeInUs, 500000);
      expect(items[0].clip.fadeOutUs, 0);
      expect(
        items[0].clip.volume.valueAt(2000000, lerpDouble),
        closeTo(1, 1e-6),
      );

      expect(items[1].startUs, 2000000);
      expect(items[1].clip.fadeInUs, 0);
      expect(items[1].clip.fadeOutUs, 700000);
      expect(items[1].clip.volume.valueAt(0, lerpDouble), closeTo(1, 1e-6));
      expect(
        items[1].clip.volume.valueAt(2000000, lerpDouble),
        closeTo(1.8, 1e-6),
      );
    });

    test('Move, Duplicate, Delete, Speed, and SetMainTrackMuted commands', () {
      final base = AddAudioClipsCommand(
        [audio(seconds: 2)],
        atUs: 0,
        newId: sequentialIds('a'),
      ).apply(project(mainSeconds: [6]));
      final clipId = base.audioTracks.single.items.single.clip.id;

      // Duplicate right after original.
      final duped = DuplicateAudioClipCommand(
        clipId,
        newId: sequentialIds('d'),
      ).apply(base);
      expect(duped.audioTracks.single.items, hasLength(2));
      expect(duped.audioTracks.single.items[1].startUs, 2000000);

      // Slowing down the first clip from 1x to 0.5x doubles it to 4s, which
      // would overlap the duplicate at 2s, so it moves cleanly to a new lane.
      final slowed = SetAudioSpeedCommand(
        clipId,
        speed: 0.5,
        keepPitch: false,
      ).apply(duped);
      expect(slowed.audioTracks, hasLength(2));
      final slowLoc = locateAudioClip(slowed, clipId)!;
      expect(slowLoc.clip.durationUs, 4000000);
      expect(slowLoc.clip.keepPitch, isFalse);

      // Move onto a new top lane (-1) and prune empty lanes.
      final moved = MoveAudioClipCommand(
        clipId,
        startUs: 500000,
        trackIndex: -1,
        newTrackId: () => 'top_audio',
      ).apply(slowed);
      expect(moved.audioTracks.first.id, 'top_audio');
      expect(moved.audioTracks.first.items.single.startUs, 500000);

      // Delete prunes empty lane.
      final deleted = DeleteAudioClipCommand(clipId).apply(moved);
      expect(deleted.audioTracks, hasLength(1));

      // Project-level mute original toggle.
      final muted = const SetMainTrackMutedCommand(muted: true).apply(deleted);
      expect(muted.mainTrack.muted, isTrue);
    });

    test('SetClipAudioCommand coalesces drags and validates inputs', () {
      final base = project(mainSeconds: [4]);
      final id = base.mainTrack.clips.single.id;
      var history = History.initial(base);
      history = history.apply(
        SetClipAudioCommand(id, volume: const Animatable.constant(1.2)),
      );
      history = history.apply(
        SetClipAudioCommand(id, volume: const Animatable.constant(1.6)),
      );
      // Coalesced into a single undo step.
      expect(
        history.present.mainTrack.clips.single.volume,
        const Animatable<double>.constant(1.6),
      );
      expect(history.undo().present, base);

      // Out-of-range volume or negative fade throws.
      expect(
        () => SetClipAudioCommand(
          id,
          volume: const Animatable.constant(2.5),
        ).apply(base),
        throwsA(isA<InvalidEditException>()),
      );
      expect(
        () => SetClipAudioCommand(id, fadeInUs: -1).apply(base),
        throwsA(isA<InvalidEditException>()),
      );
    });

    test('SplitClipCommand partitions video volume keyframes and fades', () {
      final base = project(mainSeconds: [4]);
      final clip = base.mainTrack.clips.single.copyWith(
        volume: Animatable<double>.keyframed([
          Keyframe(timeUs: 0, value: 0.4),
          Keyframe(timeUs: 4000000, value: 1.6),
        ]),
        fadeInUs: 300000,
        fadeOutUs: 400000,
      );
      final prepared = base.copyWith(
        mainTrack: base.mainTrack.copyWith(clips: [clip]),
      );
      final split = SplitClipCommand(
        clip.id,
        timeUs: 2000000,
        newId: sequentialIds('v'),
      ).apply(prepared);
      expect(split.mainTrack.clips[0].fadeInUs, 300000);
      expect(split.mainTrack.clips[0].fadeOutUs, 0);
      expect(
        split.mainTrack.clips[0].volume.valueAt(2000000, lerpDouble),
        closeTo(1.0, 1e-6),
      );
      expect(split.mainTrack.clips[1].fadeInUs, 0);
      expect(split.mainTrack.clips[1].fadeOutUs, 400000);
      expect(
        split.mainTrack.clips[1].volume.valueAt(0, lerpDouble),
        closeTo(1.0, 1e-6),
      );
    });

    test('SplitAudioClipCommand never grows the clip past its neighbour', () {
      for (final speed in [0.4, 0.3, 0.7, 1.5, 3.0, 7.0]) {
        final base = AddAudioClipsCommand(
          [audio(seconds: 2)],
          atUs: 0,
          newId: sequentialIds('a'),
        ).apply(project(mainSeconds: [1]));
        final id = base.audioTracks.single.items.single.clip.id;
        final slowed = SetAudioSpeedCommand(
          id,
          speed: speed,
          keepPitch: true,
        ).apply(base);
        // The copy sits exactly at the original's end on the same lane.
        final duped = DuplicateAudioClipCommand(
          id,
          newId: sequentialIds('d'),
        ).apply(slowed);
        expect(duped.audioTracks, hasLength(1));
        final loc = locateAudioClip(duped, id)!;
        final dur = loc.clip.durationUs;
        // Both edges: near the left one and up to the right one.
        for (final offset in [
          for (var o = 100000; o < 103000; o++) o,
          for (var o = dur - 103000; o <= dur - 100000; o++) o,
        ]) {
          final split = SplitAudioClipCommand(
            id,
            timeUs: offset,
            newId: () => 'b',
          ).apply(duped);
          final items = split.audioTracks.single.items;
          expect(items[0].range.endUs, items[1].startUs);
          expect(
            items[1].range.endUs,
            lessThanOrEqualTo(loc.endUs),
            reason: 'speed $speed offset $offset',
          );
          expect(split.validate(), isEmpty);
        }
      }
    });

    test('an audio selection follows its clip onto another lane', () {
      final base = AddAudioClipsCommand(
        [audio(seconds: 2)],
        atUs: 0,
        newId: sequentialIds('a'),
      ).apply(project(mainSeconds: [6]));
      final track = base.audioTracks.single;
      final clipId = track.items.single.clip.id;
      final selection = AudioSelection(trackId: track.id, clipId: clipId);
      final moved = MoveAudioClipCommand(
        clipId,
        startUs: 0,
        trackIndex: -1,
        newTrackId: () => 'top',
      ).apply(base);
      expect(
        selection.validIn(moved),
        AudioSelection(trackId: 'top', clipId: clipId),
      );
      expect(
        selection.validIn(DeleteAudioClipCommand(clipId).apply(base)),
        TimelineSelection.none,
      );
    });

    test('ExtractAudioCommand rejects clips with a speed curve', () {
      final base = project(mainSeconds: [4]);
      final curved = base.mainTrack.clips.single.copyWith(
        speedCurve: SpeedCurvePreset.hero.curve,
      );
      final prepared = base.copyWith(
        mainTrack: base.mainTrack.copyWith(clips: [curved]),
      );
      expect(canExtractAudio(prepared, curved.id), isFalse);
      expect(canExtractAudio(base, curved.id), isTrue);
      expect(
        () => ExtractAudioCommand(
          curved.id,
          newId: sequentialIds('x'),
        ).apply(prepared),
        throwsA(isA<InvalidEditException>()),
      );
    });
  });
}
