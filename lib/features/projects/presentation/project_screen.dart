import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui show Clip;

import 'package:cleancut/app/l10n/gen/app_localizations.dart';
import 'package:cleancut/core/theme/app_tokens.dart';
import 'package:cleancut/core/widgets/app_icon.dart';
import 'package:cleancut/features/projects/domain/commands/audio_commands.dart';
import 'package:cleancut/features/projects/domain/commands/clip_commands.dart';
import 'package:cleancut/features/projects/domain/commands/overlay_commands.dart';
import 'package:cleancut/features/projects/domain/commands/project_commands.dart';
import 'package:cleancut/features/projects/domain/commands/style_commands.dart';
import 'package:cleancut/features/projects/domain/commands/text_commands.dart';
import 'package:cleancut/features/projects/domain/commands/transition_commands.dart';
import 'package:cleancut/features/projects/domain/history/edit_command.dart';
import 'package:cleancut/features/projects/domain/model/animatable.dart';
import 'package:cleancut/features/projects/domain/model/canvas_background.dart';
import 'package:cleancut/features/projects/domain/model/clip.dart';
import 'package:cleancut/features/projects/domain/model/clip_animation.dart';
import 'package:cleancut/features/projects/domain/model/clip_effects.dart';
import 'package:cleancut/features/projects/domain/model/clip_style.dart';
import 'package:cleancut/features/projects/domain/model/clip_transform.dart';
import 'package:cleancut/features/projects/domain/model/clip_transition.dart';
import 'package:cleancut/features/projects/domain/model/keyframe.dart';
import 'package:cleancut/features/projects/domain/model/media_ref.dart';
import 'package:cleancut/features/projects/domain/model/project.dart';
import 'package:cleancut/features/projects/domain/model/project_canvas.dart';
import 'package:cleancut/features/projects/domain/model/text_animation.dart';
import 'package:cleancut/features/projects/domain/model/text_clip.dart';
import 'package:cleancut/features/projects/domain/model/text_font.dart';
import 'package:cleancut/features/projects/domain/model/text_style_preset.dart';
import 'package:cleancut/features/projects/domain/project_repository.dart';
import 'package:cleancut/features/projects/domain/timeline/audio_lookup.dart';
import 'package:cleancut/features/projects/domain/timeline/clip_lookup.dart';
import 'package:cleancut/features/projects/domain/timeline/text_lookup.dart';
import 'package:cleancut/features/projects/domain/timeline/timeline_selection.dart';
import 'package:cleancut/features/projects/presentation/editor/editor_state.dart';
import 'package:cleancut/features/projects/presentation/editor/overlays/crop_overlay.dart';
import 'package:cleancut/features/projects/presentation/editor/overlays/mask_overlay.dart';
import 'package:cleancut/features/projects/presentation/editor/overlays/text_edit_overlay.dart';
import 'package:cleancut/features/projects/presentation/editor/overlays/transform_gizmo.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/adjust_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/animation_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/blur_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/crop_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/filters_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/mask_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/ratio_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/speed_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/text_animation_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/text_style_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/transform_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/transition_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/voiceover_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/volume_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/timeline/timeline_view.dart';
import 'package:cleancut/features/projects/presentation/editor/tool_dock.dart';
import 'package:cleancut/features/projects/presentation/playback/playback_controller.dart';
import 'package:cleancut/features/projects/presentation/playback/preview_widgets.dart';
import 'package:cleancut/features/projects/presentation/project_providers.dart';
import 'package:cleancut/features/projects/presentation/project_session.dart';
import 'package:cleancut/features/projects/presentation/text_preset_providers.dart';
import 'package:flutter/material.dart' hide Animatable, TransformProperty;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The editor (Clipcraft Editor B on phones, Neon Focus on tablets): preview,
/// transport, timeline and the contextual tool dock.
class ProjectScreen extends ConsumerWidget {
  /// Creates the screen for [projectId].
  const new({required this.projectId, super.key});

  /// The open project.
  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final provider = projectSessionProvider(projectId);
    final session = ref.watch(provider);

    ref.listen(provider.select((s) => s.value?.saveFailed ?? false), (
      _,
      failed,
    ) {
      if (failed) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.editorSaveFailed)));
      }
    });

    Future<void> leave() async {
      // Save before leaving so the project list is up to date.
      await ref.read(provider.notifier).flush();
      // A double tap runs this twice; only the first may pop this route.
      if (context.mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        Navigator.of(context).pop();
      }
    }

    final history = session.value?.history;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        // Back closes inline text editing first, then any open tool panel.
        final editing = textEditingClipIdProvider(projectId);
        if (ref.read(editing) != null) {
          ref.read(editing.notifier).stop();
          ref.read(provider.notifier).seal();
          return;
        }
        final panel = openToolPanelProvider(projectId);
        final open = ref.read(panel);
        if (open != null) {
          if (open == ToolPanelKind.voiceover) {
            await ref
                .read(voiceoverControllerProvider(projectId).notifier)
                .cancel();
          }
          if (open == ToolPanelKind.transition) {
            ref
                .read(timelineSelectionControllerProvider(projectId).notifier)
                .clear();
          } else {
            ref.read(panel.notifier).close();
          }
          return;
        }
        await leave();
      },
      child: _PlaybackBinding(
        projectId: projectId,
        child: Scaffold(
          backgroundColor: scheme.surface,
          body: switch (session) {
            AsyncData(:final value) => _Editor(
              projectId: projectId,
              project: value.history.present,
              onHome: leave,
              onUndo: history?.canUndo ?? false
                  ? ref.read(provider.notifier).undo
                  : null,
              onRedo: history?.canRedo ?? false
                  ? ref.read(provider.notifier).redo
                  : null,
            ),
            AsyncError(:final error) => SafeArea(
              child: Center(
                child: Text(
                  error is ProjectNotFoundException
                      ? l10n.editorNotFound
                      : l10n.homeLoadFailed,
                ),
              ),
            ),
            _ => const SafeArea(
              child: Center(child: CircularProgressIndicator()),
            ),
          },
        ),
      ),
    );
  }
}

/// The editor layout (DESIGN.md §2): on phones (Editor B) the preview above a
/// rounded bottom sheet holding the transport, timeline and tool tray or panel;
/// on tablets (≥ 840dp, Neon Focus) a top bar, the preview beside a floating
/// inspector card, the transport, a full-width timeline and a bottom tool tray.
class _Editor extends ConsumerWidget {
  const new({
    required this.projectId,
    required this.project,
    required this.onHome,
    required this.onUndo,
    required this.onRedo,
  });

  final String projectId;
  final Project project;
  final VoidCallback onHome;
  final VoidCallback? onUndo;
  final VoidCallback? onRedo;

  /// Width from which the tablet layout is used (AGENTS.md §8).
  static const double expandedWidth = 840;

  /// Timeline height kept visible above an open tool panel on phones.
  static const double _minTimelineHeight = 80;

  Future<void> _onTool(
    BuildContext context,
    WidgetRef ref,
    DockTool tool,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    switch (tool) {
      case DockTool.back:
        ref
            .read(timelineSelectionControllerProvider(projectId).notifier)
            .clear();
      case DockTool.add:
        final List<MediaRef> media;
        try {
          media = await ref.read(mediaPickerProvider).pickVisualMedia();
        } on PlatformException {
          if (context.mounted) {
            messenger.showSnackBar(
              SnackBar(content: Text(l10n.mediaPickerFailed)),
            );
          }
          return;
        }
        if (media.isEmpty || !context.mounted) return;
        ref
            .read(projectSessionProvider(projectId).notifier)
            .apply(
              AppendMediaCommand(media, newId: ref.read(idGeneratorProvider)),
            );
      case DockTool.overlay:
        final List<MediaRef> media;
        try {
          media = await ref.read(mediaPickerProvider).pickVisualMedia();
        } on PlatformException {
          if (context.mounted) {
            messenger.showSnackBar(
              SnackBar(content: Text(l10n.mediaPickerFailed)),
            );
          }
          return;
        }
        if (media.isEmpty || !context.mounted) return;
        final idGen = ref.read(idGeneratorProvider);
        String? firstClipId;
        String nextClipId() {
          final id = idGen();
          firstClipId ??= id;
          return id;
        }
        final atUs = ref.read(playbackPositionProvider(projectId));
        ref.read(projectSessionProvider(projectId).notifier)
          ..apply(
            AddOverlayCommand(
              media,
              atUs: atUs,
              newId: nextClipId,
              newTrackId: idGen,
            ),
          )
          ..seal();
        final updated = ref
            .read(projectSessionProvider(projectId))
            .value
            ?.history
            .present;
        if (updated != null && firstClipId != null) {
          final loc = locateClip(updated, firstClipId!);
          if (loc != null && loc.overlayTrackId != null) {
            ref
                .read(timelineSelectionControllerProvider(projectId).notifier)
                .select(
                  OverlaySelection(
                    trackId: loc.overlayTrackId!,
                    clipId: firstClipId!,
                  ),
                );
          }
        }
      case DockTool.text:
        final idGen = ref.read(idGeneratorProvider);
        final clipId = idGen();
        final atUs = ref.read(playbackPositionProvider(projectId));
        ref.read(projectSessionProvider(projectId).notifier)
          ..apply(
            AddTextCommand(
              text: l10n.textDefaultContent,
              atUs: atUs,
              newId: () => clipId,
              newTrackId: idGen,
            ),
          )
          ..seal();
        final updated = ref
            .read(projectSessionProvider(projectId))
            .value
            ?.history
            .present;
        if (updated != null) {
          final loc = locateTextClip(updated, clipId);
          if (loc != null) {
            ref
                .read(timelineSelectionControllerProvider(projectId).notifier)
                .select(
                  TextClipSelection(trackId: loc.track.id, clipId: clipId),
                );
            ref
                .read(textEditingClipIdProvider(projectId).notifier)
                .start(clipId);
          }
        }
      case DockTool.edit || DockTool.style:
        final selection = ref.read(
          timelineSelectionControllerProvider(projectId),
        );
        final textLoc = locateTextSelection(project, selection);
        if (textLoc == null) {
          _soon(messenger, l10n);
          return;
        }
        _onTextTool(ref, messenger, l10n, tool, textLoc);
      case DockTool.split ||
          DockTool.duplicate ||
          DockTool.delete ||
          DockTool.speed ||
          DockTool.crop ||
          DockTool.transform ||
          DockTool.filters ||
          DockTool.adjust ||
          DockTool.blur ||
          DockTool.mask ||
          DockTool.animation ||
          DockTool.volume:
        final selection = ref.read(
          timelineSelectionControllerProvider(projectId),
        );
        final textLoc = locateTextSelection(project, selection);
        if (textLoc != null) {
          _onTextTool(ref, messenger, l10n, tool, textLoc);
          return;
        }
        final audioLoc = locateAudioSelection(project, selection);
        if (audioLoc != null) {
          _onAudioTool(ref, messenger, l10n, tool, audioLoc);
          return;
        }
        final loc = locateSelection(project, selection);
        if (loc == null) {
          _soon(messenger, l10n);
          return;
        }
        _onClipTool(ref, messenger, l10n, tool, loc.clip.id);
      case DockTool.music:
        await _onMusicTool(context, ref, messenger, l10n);
      case DockTool.voice:
        ref
            .read(openToolPanelProvider(projectId).notifier)
            .open(ToolPanelKind.voiceover);
      case DockTool.ratio:
        ref
            .read(openToolPanelProvider(projectId).notifier)
            .open(ToolPanelKind.ratio);
      case DockTool.effect:
        _soon(messenger, l10n);
    }
  }

  /// Opens the Add audio sheet: import audio files via SAF, or pick a video
  /// from the gallery to use its audio track zero-copy.
  Future<void> _onMusicTool(
    BuildContext context,
    WidgetRef ref,
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
  ) async {
    final choice = await showModalBottomSheet<_MusicSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final sheetL10n = AppLocalizations.of(sheetContext);
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 8),
                  child: Text(
                    sheetL10n.musicAddTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontVariations: const [FontVariation.weight(700)],
                    ),
                  ),
                ),
                ListTile(
                  leading: const AppIcon(AppIcons.dockMusic, size: 22),
                  title: Text(sheetL10n.musicFromDevice),
                  subtitle: Text(sheetL10n.musicFromDeviceSubtitle),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(_MusicSource.device),
                ),
                ListTile(
                  leading: const AppIcon(AppIcons.film, size: 22),
                  title: Text(sheetL10n.musicExtractFromVideo),
                  subtitle: Text(sheetL10n.musicExtractFromVideoSubtitle),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(_MusicSource.extractVideo),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (choice == null || !context.mounted) return;

    final List<MediaRef> picked;
    try {
      if (choice == _MusicSource.device) {
        picked = await ref.read(mediaPickerProvider).pickAudio();
      } else {
        final video = await ref.read(mediaPickerProvider).pickVideo();
        if (video == null || !context.mounted) return;
        // Verify the picked video actually has an audio track before adding.
        final wave = await ref
            .read(mediaEngineProvider)
            .waveform(video.uri, peaksPerSecond: 10);
        if (!context.mounted) return;
        if (wave == null) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(l10n.audioVideoNoTrack)));
          return;
        }
        picked = [video];
      }
    } on PlatformException {
      if (context.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.mediaPickerFailed)));
      }
      return;
    }
    if (picked.isEmpty || !context.mounted) return;

    final idGen = ref.read(idGeneratorProvider);
    String? firstClipId;
    String nextClipId() {
      final id = idGen();
      firstClipId ??= id;
      return id;
    }

    final atUs = ref.read(playbackPositionProvider(projectId));
    ref.read(projectSessionProvider(projectId).notifier)
      ..apply(
        AddAudioClipsCommand(
          picked,
          atUs: atUs,
          newId: nextClipId,
          newTrackId: idGen,
        ),
      )
      ..seal();
    final updated = ref
        .read(projectSessionProvider(projectId))
        .value
        ?.history
        .present;
    if (updated != null && firstClipId != null) {
      final loc = locateAudioClip(updated, firstClipId!);
      if (loc != null) {
        ref
            .read(timelineSelectionControllerProvider(projectId).notifier)
            .select(
              AudioSelection(trackId: loc.track.id, clipId: firstClipId!),
            );
      }
    }
  }

  /// Tools that act on the selected audio clip [loc].
  void _onAudioTool(
    WidgetRef ref,
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
    DockTool tool,
    AudioClipLocation loc,
  ) {
    final session = ref.read(projectSessionProvider(projectId).notifier);
    final idGen = ref.read(idGeneratorProvider);
    switch (tool) {
      case DockTool.split:
        final timeUs = ref.read(playbackPositionProvider(projectId));
        if (!canSplitAudioAt(project, loc.clip.id, timeUs)) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(l10n.audioSplitOutside)));
          return;
        }
        session
          ..apply(
            SplitAudioClipCommand(loc.clip.id, timeUs: timeUs, newId: idGen),
          )
          ..seal();
      case DockTool.duplicate:
        final copyId = idGen();
        session
          ..apply(
            DuplicateAudioClipCommand(
              loc.clip.id,
              newId: () => copyId,
              newTrackId: idGen,
            ),
          )
          ..seal();
        final updated = ref
            .read(projectSessionProvider(projectId))
            .value
            ?.history
            .present;
        final copyLoc = updated == null
            ? null
            : locateAudioClip(updated, copyId);
        if (copyLoc != null) {
          ref
              .read(timelineSelectionControllerProvider(projectId).notifier)
              .select(
                AudioSelection(trackId: copyLoc.track.id, clipId: copyId),
              );
        }
      case DockTool.volume:
        ref
            .read(openToolPanelProvider(projectId).notifier)
            .open(ToolPanelKind.volume);
      case DockTool.speed:
        ref
            .read(openToolPanelProvider(projectId).notifier)
            .open(ToolPanelKind.speed);
      case DockTool.delete:
        session
          ..apply(DeleteAudioClipCommand(loc.clip.id))
          ..seal();
      case _:
        _soon(messenger, l10n);
    }
  }

  /// Seeks to the start of text clip [loc] unless the playhead already
  /// shows it.
  void _seekOntoTextClip(WidgetRef ref, TextClipLocation loc) {
    final positionUs = ref.read(playbackPositionProvider(projectId));
    final includeEnd = loc.endUs == project.durationUs;
    final onClip =
        positionUs >= loc.startUs &&
        (positionUs < loc.endUs || (includeEnd && positionUs == loc.endUs));
    if (!onClip) {
      unawaited(
        ref.read(playbackProvider(projectId).notifier).seekTo(loc.startUs),
      );
    }
  }

  /// Tools that act on the selected text clip [loc].
  void _onTextTool(
    WidgetRef ref,
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
    DockTool tool,
    TextClipLocation loc,
  ) {
    final session = ref.read(projectSessionProvider(projectId).notifier);
    final idGen = ref.read(idGeneratorProvider);
    switch (tool) {
      case DockTool.edit:
        _seekOntoTextClip(ref, loc);
        ref
            .read(textEditingClipIdProvider(projectId).notifier)
            .start(loc.clip.id);
      case DockTool.style:
        _seekOntoTextClip(ref, loc);
        ref
            .read(openToolPanelProvider(projectId).notifier)
            .open(ToolPanelKind.textStyle);
      case DockTool.animation:
        _seekOntoTextClip(ref, loc);
        ref
            .read(openToolPanelProvider(projectId).notifier)
            .open(ToolPanelKind.textAnimation);
      case DockTool.split:
        final timeUs = ref.read(playbackPositionProvider(projectId));
        if (!canSplitTextAt(project, loc.clip.id, timeUs)) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(l10n.textSplitOutside)));
          return;
        }
        session
          ..apply(SplitTextCommand(loc.clip.id, timeUs: timeUs, newId: idGen))
          ..seal();
      case DockTool.duplicate:
        final copyId = idGen();
        session
          ..apply(
            DuplicateTextCommand(
              loc.clip.id,
              newId: () => copyId,
              newTrackId: idGen,
            ),
          )
          ..seal();
        final updated = ref
            .read(projectSessionProvider(projectId))
            .value
            ?.history
            .present;
        final copyLoc = updated == null
            ? null
            : locateTextClip(updated, copyId);
        if (copyLoc != null) {
          ref
              .read(timelineSelectionControllerProvider(projectId).notifier)
              .select(
                TextClipSelection(trackId: copyLoc.track.id, clipId: copyId),
              );
        }
      case DockTool.delete:
        session
          ..apply(DeleteTextCommand(loc.clip.id))
          ..seal();
      case _:
        _soon(messenger, l10n);
    }
  }

  /// Seeks to the start of clip [clipId] unless the playhead already shows it
  /// (the very end of the project counts as on a clip ending there, like
  /// [_OnClipOnly]).
  void _seekOntoClip(WidgetRef ref, String clipId) {
    final loc = locateClip(project, clipId);
    if (loc == null) return;
    final startUs = loc.startUs;
    final endUs = loc.endUs;
    final positionUs = ref.read(playbackPositionProvider(projectId));
    final includeEnd =
        loc.isLastMainClip || (loc.isOverlay && endUs == project.durationUs);
    final onClip =
        positionUs >= startUs &&
        (positionUs < endUs || (includeEnd && positionUs == endUs));
    if (!onClip) {
      unawaited(ref.read(playbackProvider(projectId).notifier).seekTo(startUs));
    }
  }

  void _soon(ScaffoldMessengerState messenger, AppLocalizations l10n) =>
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.editorToolSoon)));

  /// Tools that act on the selected main-track clip [clipId].
  void _onClipTool(
    WidgetRef ref,
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
    DockTool tool,
    String clipId,
  ) {
    final session = ref.read(projectSessionProvider(projectId).notifier);
    final newId = ref.read(idGeneratorProvider);
    switch (tool) {
      case DockTool.split:
        final timeUs = ref.read(playbackPositionProvider(projectId));
        if (!canSplitAt(project, clipId, timeUs)) {
          final message = splitTooCloseToEdge(project, clipId, timeUs)
              ? l10n.editorSplitOutside
              : l10n.editorSplitTransition;
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
          return;
        }
        session.apply(SplitClipCommand(clipId, timeUs: timeUs, newId: newId));
      case DockTool.duplicate:
        session.apply(DuplicateClipCommand(clipId, newId: newId));
      case DockTool.delete:
        // Undoable, so no confirmation (AGENTS.md section 8).
        session.apply(DeleteClipCommand(clipId));
      case DockTool.speed:
        ref
            .read(openToolPanelProvider(projectId).notifier)
            .open(ToolPanelKind.speed);
      case DockTool.crop:
        // The crop handles sit over the frame on screen, so show this clip.
        _seekOntoClip(ref, clipId);
        ref
            .read(openToolPanelProvider(projectId).notifier)
            .open(ToolPanelKind.crop);
      case DockTool.transform:
        ref
            .read(openToolPanelProvider(projectId).notifier)
            .open(ToolPanelKind.transform);
      case DockTool.filters:
        ref
            .read(openToolPanelProvider(projectId).notifier)
            .open(ToolPanelKind.filters);
      case DockTool.adjust:
        ref
            .read(openToolPanelProvider(projectId).notifier)
            .open(ToolPanelKind.adjust);
      case DockTool.blur:
        ref
            .read(openToolPanelProvider(projectId).notifier)
            .open(ToolPanelKind.blur);
      case DockTool.mask:
        // The mask handles sit over the clip on screen, so seek onto it.
        _seekOntoClip(ref, clipId);
        ref
            .read(openToolPanelProvider(projectId).notifier)
            .open(ToolPanelKind.mask);
      case DockTool.animation:
        ref
            .read(openToolPanelProvider(projectId).notifier)
            .open(ToolPanelKind.animation);
      case DockTool.volume:
        ref
            .read(openToolPanelProvider(projectId).notifier)
            .open(ToolPanelKind.volume);
      // Only clip tools are routed here.
      case _:
        _soon(messenger, l10n);
    }
  }

  /// Opens the full screen preview, flagging it so the editor's preview
  /// tweaks (the uncropped clip under the crop handles) pause meanwhile.
  Future<void> _openFullscreen(BuildContext context, WidgetRef ref) async {
    final fullscreen = previewFullscreenProvider(projectId);
    ref.read(fullscreen.notifier).set(open: true);
    try {
      await FullscreenPreview.open(
        context,
        projectId: projectId,
        canvas: project.canvas,
      );
    } finally {
      if (context.mounted) ref.read(fullscreen.notifier).set(open: false);
    }
  }

  /// The open tool panel, or null.
  Widget? _toolPanel(WidgetRef ref, TimelineSelection selection) {
    final kind = ref.watch(openToolPanelProvider(projectId));
    if (kind == null) return null;
    if (kind == ToolPanelKind.ratio) {
      return _ProjectRatioPanel(projectId: projectId, project: project);
    }
    if (kind == ToolPanelKind.voiceover) {
      return _VoiceoverPanelHost(projectId: projectId);
    }
    if (kind == ToolPanelKind.transition) {
      if (selection is! TransitionSelection) return null;
      return _BoundaryTransitionPanel(
        projectId: projectId,
        project: project,
        afterClipId: selection.afterClipId,
      );
    }
    if (kind == ToolPanelKind.textAnimation) {
      final textLoc = locateTextSelection(project, selection);
      if (textLoc == null) return null;
      return _TextAnimationPanelHost(projectId: projectId, clip: textLoc.clip);
    }
    if (kind == ToolPanelKind.textStyle) {
      final textLoc = locateTextSelection(project, selection);
      if (textLoc == null) return null;
      return _TextStylePanelHost(
        projectId: projectId,
        clip: textLoc.clip,
        clipStartUs: textLoc.startUs,
        keyframeToleranceUs: keyframeToleranceUs(project),
      );
    }
    final audioLoc = locateAudioSelection(project, selection);
    if (audioLoc != null) {
      return switch (kind) {
        ToolPanelKind.volume => _ClipVolumePanel(
          projectId: projectId,
          clipId: audioLoc.clip.id,
          clipStartUs: audioLoc.startUs,
          clipDurationUs: audioLoc.clip.durationUs,
          hasAudio: true,
          canExtract: false,
          volume: audioLoc.clip.volume,
          muted: audioLoc.clip.muted,
          fadeInUs: audioLoc.clip.fadeInUs,
          fadeOutUs: audioLoc.clip.fadeOutUs,
          keyframeToleranceUs: keyframeToleranceUs(project),
        ),
        ToolPanelKind.speed => _AudioSpeedPanel(
          projectId: projectId,
          clip: audioLoc.clip,
        ),
        _ => null,
      };
    }
    final loc = locateSelection(project, selection);
    if (loc == null) return null;
    final clip = loc.clip;
    final clipStartUs = loc.startUs;
    return switch (kind) {
      ToolPanelKind.speed => _ClipSpeedPanel(
        projectId: projectId,
        clip: clip,
        clipStartUs: clipStartUs,
      ),
      ToolPanelKind.crop => _ClipCropPanel(
        projectId: projectId,
        clip: clip,
        clipStartUs: clipStartUs,
        canvasRatio: project.canvas.aspect.ratio,
        keyframeToleranceUs: keyframeToleranceUs(project),
      ),
      ToolPanelKind.transform => _ClipTransformPanel(
        projectId: projectId,
        clip: clip,
        clipStartUs: clipStartUs,
        keyframeToleranceUs: keyframeToleranceUs(project),
      ),
      ToolPanelKind.filters => _ClipFiltersPanel(
        projectId: projectId,
        clip: clip,
      ),
      ToolPanelKind.adjust => _ClipAdjustPanel(
        projectId: projectId,
        clip: clip,
      ),
      ToolPanelKind.blur => _ClipBlurPanel(
        projectId: projectId,
        clip: clip,
        clipStartUs: clipStartUs,
        keyframeToleranceUs: keyframeToleranceUs(project),
      ),
      ToolPanelKind.mask => _ClipMaskPanel(
        projectId: projectId,
        clip: clip,
        clipStartUs: clipStartUs,
        keyframeToleranceUs: keyframeToleranceUs(project),
      ),
      ToolPanelKind.animation => _ClipAnimationPanel(
        projectId: projectId,
        clip: clip,
        clipStartUs: clipStartUs,
      ),
      ToolPanelKind.volume => _ClipVolumePanel(
        projectId: projectId,
        clipId: clip.id,
        clipStartUs: clipStartUs,
        clipDurationUs: clip.durationUs,
        hasAudio: clip.media.kind == MediaKind.video,
        // Curved audio would drift from its video (constant-speed audio).
        canExtract: canExtractAudio(project, clip.id),
        volume: clip.volume,
        muted: clip.muted,
        fadeInUs: clip.fadeInUs,
        fadeOutUs: clip.fadeOutUs,
        keyframeToleranceUs: keyframeToleranceUs(project),
      ),
      ToolPanelKind.ratio ||
      ToolPanelKind.transition ||
      ToolPanelKind.textStyle ||
      ToolPanelKind.textAnimation ||
      ToolPanelKind.voiceover => const SizedBox.shrink(),
    };
  }

  /// Full-width inline text editor overlay shown over the preview region while
  /// editing a text clip (not clipped to a narrow portrait aspect box).
  Widget? _textEditOverlay(WidgetRef ref, TimelineSelection selection) {
    final textLoc = locateTextSelection(project, selection);
    if (textLoc == null) return null;
    final editingId = ref.watch(textEditingClipIdProvider(projectId));
    if (editingId != textLoc.clip.id) return null;
    final session = ref.read(projectSessionProvider(projectId).notifier);
    return TextEditOverlay(
      key: ValueKey(('textEdit', textLoc.clip.id)),
      initialText: textLoc.clip.text,
      style: textLoc.clip.style,
      onChanged: (value) =>
          session.apply(SetTextContentCommand(textLoc.clip.id, value)),
      onDone: () {
        ref.read(textEditingClipIdProvider(projectId).notifier).stop();
        session.seal();
      },
    );
  }

  /// The active preview overlay (text gizmo, crop handles, mask handles, or
  /// clip transform gizmo), shown only while the playhead is on that clip.
  Widget? _previewOverlay(WidgetRef ref, TimelineSelection selection) {
    final textLoc = locateTextSelection(project, selection);
    if (textLoc != null) {
      final editingId = ref.watch(textEditingClipIdProvider(projectId));
      if (editingId == textLoc.clip.id) return null;
      return _OnClipOnly(
        projectId: projectId,
        startUs: textLoc.startUs,
        endUs: textLoc.endUs,
        includeEnd: textLoc.endUs == project.durationUs,
        child: _TextTransformGizmo(
          projectId: projectId,
          clip: textLoc.clip,
          clipStartUs: textLoc.startUs,
          canvasRatio: project.canvas.aspect.ratio,
          keyframeToleranceUs: keyframeToleranceUs(project),
          onDoubleTap: () => ref
              .read(textEditingClipIdProvider(projectId).notifier)
              .start(textLoc.clip.id),
        ),
      );
    }
    final loc = locateSelection(project, selection);
    if (loc == null) return null;
    final clip = loc.clip;
    final clipStartUs = loc.startUs;
    final canvasRatio = project.canvas.aspect.ratio;
    final kind = ref.watch(openToolPanelProvider(projectId));
    final Widget overlay;
    if (kind == ToolPanelKind.crop) {
      overlay = _ClipCropOverlay(
        projectId: projectId,
        clip: clip,
        clipStartUs: clipStartUs,
        canvasRatio: canvasRatio,
      );
    } else if (kind == ToolPanelKind.mask && clip.mask != null) {
      overlay = _ClipMaskOverlay(
        projectId: projectId,
        clip: clip,
        mask: clip.mask!,
        clipStartUs: clipStartUs,
        canvasRatio: canvasRatio,
        keyframeToleranceUs: keyframeToleranceUs(project),
      );
    } else {
      overlay = _ClipTransformGizmo(
        projectId: projectId,
        clip: clip,
        clipStartUs: clipStartUs,
        canvasRatio: canvasRatio,
        showFrame: kind == ToolPanelKind.transform || loc.isOverlay,
        keyframeToleranceUs: keyframeToleranceUs(project),
      );
    }
    return _OnClipOnly(
      projectId: projectId,
      startUs: clipStartUs,
      endUs: clipStartUs + clip.durationUs,
      // At the very end of the project the preview still shows the final frame.
      includeEnd:
          loc.isLastMainClip ||
          (loc.isOverlay && loc.endUs == project.durationUs),
      child: overlay,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Listened to here, not in ProjectScreen, so no native preview is
    // created for a project that failed to load.
    ref.listen(playbackProvider(projectId).select((s) => s.error), (_, e) {
      if (e != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.editorPlaybackFailed)));
      }
    });
    final scheme = Theme.of(context).colorScheme;
    final selection = ref.watch(timelineSelectionControllerProvider(projectId));
    // Keep the inline text editing provider alive for the editor's lifetime so
    // tapping the root Text tool can start editing before the rebuild.
    ref.watch(textEditingClipIdProvider(projectId));
    final tools = dockToolsFor(selection);
    final panel = _toolPanel(ref, selection);
    final overlay = _previewOverlay(ref, selection);
    final textEditor = _textEditOverlay(ref, selection);
    void onTool(DockTool t) => unawaited(_onTool(context, ref, t));
    final transport = TransportBar(
      projectId: projectId,
      onUndo: onUndo,
      onRedo: onRedo,
      onFullscreen: () => unawaited(_openFullscreen(context, ref)),
    );
    final timeline = TimelineView(projectId: projectId, project: project);

    return LayoutBuilder(
      builder: (context, constraints) {
        // Tablet (Clipcraft Neon Focus): top bar, large preview + floating
        // right inspector/panel, PlayRow, full-width timeline, bottom ToolTray.
        if (constraints.maxWidth >= expandedWidth) {
          return SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _EditorTopBar(onHome: onHome, floating: false),
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              AppTokens.cardRadius,
                            ),
                            child: ColoredBox(
                              color: scheme.surfaceContainerLowest,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  PreviewView(
                                    projectId: projectId,
                                    canvas: project.canvas,
                                    overlay: overlay,
                                  ),
                                  ?textEditor,
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        SizedBox(
                          width: PropertiesPanel.width,
                          child: Align(
                            alignment: AlignmentDirectional.topCenter,
                            child: panel != null
                                ? Material(
                                    color: scheme.surfaceContainer,
                                    elevation: 4,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppTokens.inspectorRadius,
                                      ),
                                      side: BorderSide(
                                        color: scheme.outlineVariant,
                                      ),
                                    ),
                                    clipBehavior: ui.Clip.antiAlias,
                                    child: panel,
                                  )
                                : PropertiesPanel(
                                    project: project,
                                    selection: selection,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                transport,
                Expanded(flex: 2, child: timeline),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    border: Border(
                      top: BorderSide(color: scheme.outlineVariant),
                    ),
                  ),
                  child: ToolDock(tools: tools, onTool: onTool),
                ),
              ],
            ),
          );
        }

        // Phone (Clipcraft Editor B): floating top bar and a rounded bottom
        // sheet holding PlayRow, timeline & tray; the preview fits between.
        final viewportHeight = constraints.maxHeight;
        final sheetHeight = panel == null
            ? math.min<double>(340, viewportHeight * 0.44)
            : math.min<double>(430, viewportHeight * 0.62);
        const sheetRadius = BorderRadius.vertical(
          top: Radius.circular(AppTokens.sheetRadius),
        );
        return ColoredBox(
          color: scheme.surfaceContainerLowest,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // The preview fits the space between the top bar and the sheet,
              // so no part of the video or its crop/transform handles hides
              // behind them.
              Positioned(
                top: MediaQuery.paddingOf(context).top + _EditorTopBar.height,
                left: 0,
                right: 0,
                bottom: sheetHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PreviewView(
                      projectId: projectId,
                      canvas: project.canvas,
                      overlay: overlay,
                    ),
                    ?textEditor,
                  ],
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: _EditorTopBar(onHome: onHome, floating: true),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  height: sheetHeight,
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      borderRadius: sheetRadius,
                      border: Border(
                        top: BorderSide(color: scheme.outlineVariant),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: scheme.shadow.withValues(alpha: 0.35),
                          blurRadius: 20,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: sheetRadius,
                      child: SafeArea(
                        top: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Container(
                                width: 40,
                                height: 4,
                                margin: const EdgeInsets.only(
                                  top: 8,
                                  bottom: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.onSurfaceVariant.withValues(
                                    alpha: 0.45,
                                  ),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                            transport,
                            // Keep TimelineView in the same tree slot whether a
                            // tool panel or the tray is below it so opening or
                            // closing a panel preserves its scroll state.
                            Expanded(
                              child: LayoutBuilder(
                                builder: (context, area) => Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(child: timeline),
                                    if (panel != null)
                                      ConstrainedBox(
                                        constraints: BoxConstraints(
                                          maxHeight: math.max(
                                            0,
                                            area.maxHeight - _minTimelineHeight,
                                          ),
                                        ),
                                        child: panel,
                                      )
                                    else
                                      ToolDock(tools: tools, onTool: onTool),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// [SpeedPanel] bound to [clip]: each change is its own undo step.
class _ClipSpeedPanel extends ConsumerWidget {
  const new({
    required this.projectId,
    required this.clip,
    required this.clipStartUs,
  });

  final String projectId;
  final Clip clip;
  final int clipStartUs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.read(projectSessionProvider(projectId).notifier);
    void apply(EditCommand command) {
      session
        ..apply(command)
        ..seal();
    }

    // Where the playhead is inside the clip, for the curve editor. Only
    // rebuilds when that changes, not on every position tick elsewhere.
    final progress = ref.watch(
      playbackPositionProvider(projectId).select((positionUs) {
        final offset = positionUs - clipStartUs;
        if (offset < 0 || offset > clip.durationUs) return null;
        return (clip.sourceOffsetAt(offset) / clip.sourceDurationUs * 1000)
                .round() /
            1000;
      }),
    );

    final isImage = clip.media.kind == MediaKind.image;
    return SpeedPanel(
      speed: clip.speed,
      keepPitch: clip.keepPitch,
      curve: isImage ? null : clip.speedCurve,
      playheadProgress: progress,
      onChanged: (speed) => apply(SetClipSpeedCommand(clip.id, speed: speed)),
      onCurveChanged: isImage
          ? null
          : (curve) => apply(SetClipSpeedCurveCommand(clip.id, curve)),
      onKeepPitchChanged: isImage
          ? null
          : (keep) => apply(SetClipKeepPitchCommand(clip.id, keepPitch: keep)),
      onClose: ref.read(openToolPanelProvider(projectId).notifier).close,
    );
  }
}

/// [CropPanel] bound to [clip]. Ruler drags are one undo step; every other
/// control is its own.
class _ClipCropPanel extends ConsumerStatefulWidget {
  const new({
    required this.projectId,
    required this.clip,
    required this.clipStartUs,
    required this.canvasRatio,
    required this.keyframeToleranceUs,
  });

  final String projectId;
  final Clip clip;
  final int clipStartUs;

  /// Used for the crop presets when the media's size is unknown.
  final double canvasRatio;

  /// How near a keyframe an edit updates it instead of adding one.
  final int keyframeToleranceUs;

  @override
  ConsumerState<_ClipCropPanel> createState() => _ClipCropPanelState();
}

class _ClipCropPanelState extends ConsumerState<_ClipCropPanel> {
  /// Playhead time captured when a ruler drag starts, so dragging while
  /// playing edits one timestamp and coalesces into one undo step.
  int? _dragAtUs;

  @override
  void didUpdateWidget(_ClipCropPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clip.id != oldWidget.clip.id) _dragAtUs = null;
  }

  @override
  Widget build(BuildContext context) {
    final clip = widget.clip;
    final clipStartUs = widget.clipStartUs;
    final session = ref.read(projectSessionProvider(widget.projectId).notifier);
    final position = playbackPositionProvider(widget.projectId);
    // Clip-relative playhead, read when an edit happens (not watched, so
    // playback doesn't rebuild the panel).
    int atUs() => ref.read(position) - clipStartUs;
    void apply(EditCommand command) {
      session
        ..apply(command)
        ..seal();
    }

    // The rotation an edit at the playhead (or at the ruler drag's time
    // while dragging) changes; only rebuilds when it changes.
    final dragAtUs = _dragAtUs;
    final toleranceUs = widget.keyframeToleranceUs;
    final rotation = ref.watch(
      position.select(
        (positionUs) => clip.transform
            .editableAt(
              (dragAtUs ?? positionUs - clipStartUs).clamp(0, clip.durationUs),
              toleranceUs: toleranceUs,
            )
            .rotation,
      ),
    );
    final media = clip.media;
    final sourceRatio = media.displayWidth > 0 && media.displayHeight > 0
        ? media.displayWidth / media.displayHeight
        : widget.canvasRatio;
    final transform = clip.transform;
    final crop = clip.crop;
    final untouched =
        crop.isFull &&
        crop.aspect == null &&
        !transform.flipX &&
        !transform.flipY &&
        sameAngle(rotation, 0);
    return CropPanel(
      aspect: crop.aspect,
      rotation: rotation,
      mirrored: transform.flipX,
      flipped: transform.flipY,
      onAspect: (aspect) {
        if (aspect == crop.aspect) return;
        apply(
          SetClipCropCommand(
            clip.id,
            aspect == null
                ? crop.copyWith(aspect: null)
                : CropRect.centered(aspect, sourceRatio),
            coalesce: false,
          ),
        );
      },
      onRotationDrag: (degrees) {
        final dragAt = _dragAtUs ??= atUs();
        session.apply(
          SetClipTransformValuesCommand(
            clip.id,
            atUs: dragAt,
            rotation: degrees,
          ),
        );
      },
      onRotationDragEnd: () {
        // May run after a frame (the panel closed mid-drag), when this is
        // gone.
        if (mounted) setState(() => _dragAtUs = null);
        session.seal();
      },
      onRotationSet: (degrees) => apply(
        SetClipTransformValuesCommand(
          clip.id,
          atUs: atUs(),
          rotation: degrees,
          coalesce: false,
        ),
      ),
      onMirror: () => apply(ToggleClipFlipCommand(clip.id, horizontal: true)),
      onFlip: () => apply(ToggleClipFlipCommand(clip.id, horizontal: false)),
      onRotateQuarter: () =>
          apply(RotateClipQuarterCommand(clip.id, atUs: atUs())),
      onReset: untouched
          ? null
          : () => apply(ResetClipCropCommand(clip.id, atUs: atUs())),
      onClose: ref.read(openToolPanelProvider(widget.projectId).notifier).close,
    );
  }
}

/// [TransformPanel] bound to [clip]: slider drags coalesce into one undo step
/// (at a captured playhead time); discrete taps, swatches and resets each form
/// their own undo step.
class _ClipTransformPanel extends ConsumerStatefulWidget {
  const new({
    required this.projectId,
    required this.clip,
    required this.clipStartUs,
    required this.keyframeToleranceUs,
  });

  final String projectId;
  final Clip clip;
  final int clipStartUs;
  final int keyframeToleranceUs;

  @override
  ConsumerState<_ClipTransformPanel> createState() =>
      _ClipTransformPanelState();
}

class _ClipTransformPanelState extends ConsumerState<_ClipTransformPanel> {
  int? _dragAtUs;

  @override
  void didUpdateWidget(_ClipTransformPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clip.id != oldWidget.clip.id) _dragAtUs = null;
  }

  @override
  Widget build(BuildContext context) {
    final clip = widget.clip;
    final clipStartUs = widget.clipStartUs;
    final toleranceUs = widget.keyframeToleranceUs;
    final session = ref.read(projectSessionProvider(widget.projectId).notifier);
    final position = playbackPositionProvider(widget.projectId);
    int atUs() => ref.read(position) - clipStartUs;
    void applyDiscrete(EditCommand command) {
      session
        ..apply(command)
        ..seal();
    }

    // While a slider drags, show the values at the drag's time so playback
    // moving on doesn't make the thumb jump.
    final dragAtUs = _dragAtUs;
    final snapshot = ref.watch(
      position.select((positionUs) {
        final at = (dragAtUs ?? positionUs - clipStartUs).clamp(
          0,
          clip.durationUs,
        );
        final t = clip.transform;
        return (
          // What an edit here changes: a keyframe within tolerance reads
          // as the value just dragged to, not the interpolated one.
          resolved: t.editableAt(at, toleranceUs: toleranceUs),
          posKf: t.hasKeyframeNear(
            TransformProperty.position,
            at,
            toleranceUs: toleranceUs,
          ),
          scaleKf: t.hasKeyframeNear(
            TransformProperty.scale,
            at,
            toleranceUs: toleranceUs,
          ),
          rotKf: t.hasKeyframeNear(
            TransformProperty.rotation,
            at,
            toleranceUs: toleranceUs,
          ),
          opKf: t.hasKeyframeNear(
            TransformProperty.opacity,
            at,
            toleranceUs: toleranceUs,
          ),
        );
      }),
    );
    final animatedProperties = {
      for (final prop in TransformProperty.values)
        if (clip.transform.isAnimatedProperty(prop)) prop,
    };
    final activeKeyframes = {
      if (snapshot.posKf) TransformProperty.position,
      if (snapshot.scaleKf) TransformProperty.scale,
      if (snapshot.rotKf) TransformProperty.rotation,
      if (snapshot.opKf) TransformProperty.opacity,
    };
    final resolved = snapshot.resolved;
    return TransformPanel(
      fitMode: clip.fitMode,
      position: resolved.position,
      scale: resolved.scale,
      rotation: resolved.rotation,
      opacity: resolved.opacity,
      border: clip.border,
      animatedProperties: animatedProperties,
      activeKeyframes: activeKeyframes,
      onToggleKeyframe: (property) => applyDiscrete(
        ToggleClipKeyframeCommand(clip.id, property, atUs: atUs()),
      ),
      onFitMode: (mode) => applyDiscrete(SetClipFitModeCommand(clip.id, mode)),
      onTransformDrag: ({position, scale, rotation, opacity}) {
        final dragAt = _dragAtUs ??= atUs();
        session.apply(
          SetClipTransformValuesCommand(
            clip.id,
            atUs: dragAt,
            position: position,
            scale: scale,
            rotation: rotation,
            opacity: opacity,
          ),
        );
      },
      onTransformDragEnd: () {
        if (mounted) setState(() => _dragAtUs = null);
        session.seal();
      },
      onTransformSet: ({position, scale, rotation, opacity}) => applyDiscrete(
        SetClipTransformValuesCommand(
          clip.id,
          atUs: atUs(),
          position: position,
          scale: scale,
          rotation: rotation,
          opacity: opacity,
          coalesce: false,
        ),
      ),
      onBorderDrag: (border) =>
          session.apply(SetClipBorderCommand(clip.id, border)),
      onBorderDragEnd: session.seal,
      onBorderSet: (border) =>
          applyDiscrete(SetClipBorderCommand(clip.id, border, coalesce: false)),
      onClose: ref.read(openToolPanelProvider(widget.projectId).notifier).close,
    );
  }
}

/// [FiltersPanel] bound to [clip]: preset taps and Reset are single undo
/// steps; intensity slider drags coalesce and seal on release.
class _ClipFiltersPanel extends ConsumerWidget {
  const new({required this.projectId, required this.clip});

  final String projectId;
  final Clip clip;

  static const int _previewHeightPx = 128;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.read(projectSessionProvider(projectId).notifier);
    final previewTimeUs = clip.media.kind == MediaKind.image
        ? 0
        : clip.sourceInUs;
    final baseThumb = ref
        .watch(
          clipThumbnailProvider(
            clip.media.uri,
            previewTimeUs,
            _previewHeightPx,
          ),
        )
        .value;
    final previews =
        ref
            .watch(
              clipFilterPreviewsProvider(
                clip.media.uri,
                previewTimeUs,
                _previewHeightPx,
              ),
            )
            .value ??
        const <String, String?>{};
    return FiltersPanel(
      filter: clip.filter,
      baseThumbnailPath: baseThumb,
      previewPaths: previews,
      onSelect: (next) => session
        ..apply(SetClipFilterCommand(clip.id, next))
        ..seal(),
      onIntensityDrag: (intensity) {
        final current = clip.filter;
        if (current == null) return;
        session.apply(
          SetClipFilterCommand(
            clip.id,
            current.copyWith(intensity: intensity),
            coalesce: true,
          ),
        );
      },
      onIntensityDragEnd: session.seal,
      onIntensitySet: (intensity) {
        final current = clip.filter;
        if (current == null) return;
        session
          ..apply(
            SetClipFilterCommand(
              clip.id,
              current.copyWith(intensity: intensity),
            ),
          )
          ..seal();
      },
      onClose: ref.read(openToolPanelProvider(projectId).notifier).close,
    );
  }
}

/// [AdjustPanel] bound to [clip]: slider drags coalesce and seal on release;
/// typed values and resets are discrete undo steps.
class _ClipAdjustPanel extends ConsumerWidget {
  const new({required this.projectId, required this.clip});

  final String projectId;
  final Clip clip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.read(projectSessionProvider(projectId).notifier);
    return AdjustPanel(
      adjustments: clip.adjustments,
      onDrag: (next) => session.apply(SetClipAdjustmentsCommand(clip.id, next)),
      onDragEnd: session.seal,
      onSet: (next) => session
        ..apply(SetClipAdjustmentsCommand(clip.id, next, coalesce: false))
        ..seal(),
      onClose: ref.read(openToolPanelProvider(projectId).notifier).close,
    );
  }
}

/// [BlurPanel] bound to [clip]: slider drags coalesce at a captured playhead
/// time and seal on release; presets, typed values, resets and keyframes are
/// discrete undo steps.
class _ClipBlurPanel extends ConsumerStatefulWidget {
  const new({
    required this.projectId,
    required this.clip,
    required this.clipStartUs,
    required this.keyframeToleranceUs,
  });

  final String projectId;
  final Clip clip;
  final int clipStartUs;
  final int keyframeToleranceUs;

  @override
  ConsumerState<_ClipBlurPanel> createState() => _ClipBlurPanelState();
}

class _ClipBlurPanelState extends ConsumerState<_ClipBlurPanel> {
  int? _dragAtUs;

  @override
  void didUpdateWidget(_ClipBlurPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clip.id != oldWidget.clip.id) _dragAtUs = null;
  }

  @override
  Widget build(BuildContext context) {
    final clip = widget.clip;
    final clipStartUs = widget.clipStartUs;
    final toleranceUs = widget.keyframeToleranceUs;
    final session = ref.read(projectSessionProvider(widget.projectId).notifier);
    final position = playbackPositionProvider(widget.projectId);
    int atUs() => ref.read(position) - clipStartUs;
    void applyDiscrete(EditCommand command) {
      session
        ..apply(command)
        ..seal();
    }

    final dragAtUs = _dragAtUs;
    final snapshot = ref.watch(
      position.select((positionUs) {
        final at = (dragAtUs ?? positionUs - clipStartUs).clamp(
          0,
          clip.durationUs,
        );
        final near = clip.blur.keyframeNear(at, toleranceUs: toleranceUs);
        return (
          amount: near?.value ?? clip.blur.valueAt(at, lerpDouble),
          activeKf: near != null,
        );
      }),
    );

    return BlurPanel(
      amount: snapshot.amount,
      animated: clip.blur.isAnimated,
      keyframeActive: snapshot.activeKf,
      onToggleKeyframe: () =>
          applyDiscrete(ToggleClipBlurKeyframeCommand(clip.id, atUs: atUs())),
      onDrag: (amount) {
        final dragAt = _dragAtUs ??= atUs();
        session.apply(
          SetClipBlurCommand(clip.id, atUs: dragAt, amount: amount),
        );
      },
      onDragEnd: () {
        if (mounted) setState(() => _dragAtUs = null);
        session.seal();
      },
      onSet: (amount) => applyDiscrete(
        SetClipBlurCommand(
          clip.id,
          atUs: atUs(),
          amount: amount,
          coalesce: false,
        ),
      ),
      onClose: ref.read(openToolPanelProvider(widget.projectId).notifier).close,
    );
  }
}

/// [AnimationPanel] bound to [clip]: preset taps, typed durations and Reset
/// are discrete undo steps; duration drags coalesce and seal on release. A
/// preset tap plays its part of the clip once.
class _ClipAnimationPanel extends ConsumerWidget {
  const new({
    required this.projectId,
    required this.clip,
    required this.clipStartUs,
  });

  final String projectId;
  final Clip clip;
  final int clipStartUs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.read(projectSessionProvider(projectId).notifier);
    final playback = ref.read(playbackProvider(projectId).notifier);
    return AnimationPanel(
      // The panel follows clip switches; a fresh state per clip opens on
      // that clip's tab.
      key: ValueKey(clip.id),
      animation: clip.animation,
      clipDurationUs: clip.durationUs,
      onSet: (next) => session
        ..apply(SetClipAnimationCommand(clip.id, next))
        ..seal(),
      onDrag: (next) =>
          session.apply(SetClipAnimationCommand(clip.id, next, coalesce: true)),
      onDragEnd: session.seal,
      onPreview: (phase) {
        // Read the clip back after the edit: its animation just changed.
        final project = ref
            .read(projectSessionProvider(projectId))
            .value
            ?.history
            .present;
        final loc = project == null ? null : locateClip(project, clip.id);
        if (loc == null) return;
        final d = loc.clip.animation.playedDurations(loc.clip.durationUs);
        final (from, to) = switch (phase) {
          AnimationPhase.intro => (0, d.intro),
          AnimationPhase.outro => (
            loc.clip.durationUs - d.outro,
            loc.clip.durationUs,
          ),
          AnimationPhase.combo => (0, loc.clip.durationUs),
        };
        unawaited(playback.playRange(loc.startUs + from, loc.startUs + to));
      },
      onClose: ref.read(openToolPanelProvider(projectId).notifier).close,
    );
  }
}

/// [TextAnimationPanel] bound to text [clip]: preset taps, typed values and
/// Reset are discrete undo steps; slider drags coalesce and seal on release.
/// A preset tap plays its part of the clip once.
class _TextAnimationPanelHost extends ConsumerWidget {
  const new({required this.projectId, required this.clip});

  final String projectId;
  final TextClip clip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.read(projectSessionProvider(projectId).notifier);
    final playback = ref.read(playbackProvider(projectId).notifier);
    return TextAnimationPanel(
      // The panel follows taps between text clips; a fresh state per clip
      // opens on that clip's tab.
      key: ValueKey(('textAnimation', clip.id)),
      animation: clip.animation,
      clipDurationUs: clip.durationUs,
      onSet: (next) => session
        ..apply(SetTextAnimationCommand(clip.id, next))
        ..seal(),
      onDrag: (next) =>
          session.apply(SetTextAnimationCommand(clip.id, next, coalesce: true)),
      onDragEnd: session.seal,
      onPreview: (phase) {
        // Read the clip back after the edit: its animation just changed.
        final project = ref
            .read(projectSessionProvider(projectId))
            .value
            ?.history
            .present;
        final loc = project == null ? null : locateTextClip(project, clip.id);
        if (loc == null) return;
        final d = loc.clip.animation.playedDurations(loc.clip.durationUs);
        final (from, to) = switch (phase) {
          TextAnimationPhase.intro => (0, d.intro),
          TextAnimationPhase.outro => (
            loc.clip.durationUs - d.outro,
            loc.clip.durationUs,
          ),
          TextAnimationPhase.loop => (0, loc.clip.durationUs),
        };
        unawaited(playback.playRange(loc.startUs + from, loc.startUs + to));
      },
      onClose: ref.read(openToolPanelProvider(projectId).notifier).close,
    );
  }
}

/// [MaskPanel] bound to [clip]: shape taps, invert, typed values and keyframes
/// are discrete undo steps; slider drags coalesce at a captured playhead time.
class _ClipMaskPanel extends ConsumerStatefulWidget {
  const new({
    required this.projectId,
    required this.clip,
    required this.clipStartUs,
    required this.keyframeToleranceUs,
  });

  final String projectId;
  final Clip clip;
  final int clipStartUs;
  final int keyframeToleranceUs;

  @override
  ConsumerState<_ClipMaskPanel> createState() => _ClipMaskPanelState();
}

class _ClipMaskPanelState extends ConsumerState<_ClipMaskPanel> {
  int? _dragAtUs;

  @override
  void didUpdateWidget(_ClipMaskPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clip.id != oldWidget.clip.id) _dragAtUs = null;
  }

  @override
  Widget build(BuildContext context) {
    final clip = widget.clip;
    final mask = clip.mask;
    final clipStartUs = widget.clipStartUs;
    final toleranceUs = widget.keyframeToleranceUs;
    final session = ref.read(projectSessionProvider(widget.projectId).notifier);
    final position = playbackPositionProvider(widget.projectId);
    int atUs() => ref.read(position) - clipStartUs;
    void applyDiscrete(EditCommand command) {
      session
        ..apply(command)
        ..seal();
    }

    final dragAtUs = _dragAtUs;
    final snapshot = mask == null
        ? null
        : ref.watch(
            position.select((positionUs) {
              final at = (dragAtUs ?? positionUs - clipStartUs).clamp(
                0,
                clip.durationUs,
              );
              return (
                resolved: mask.editableAt(at, toleranceUs: toleranceUs),
                centerKf: mask.hasKeyframeNear(
                  MaskProperty.center,
                  at,
                  toleranceUs: toleranceUs,
                ),
                sizeKf: mask.hasKeyframeNear(
                  MaskProperty.size,
                  at,
                  toleranceUs: toleranceUs,
                ),
                rotKf: mask.hasKeyframeNear(
                  MaskProperty.rotation,
                  at,
                  toleranceUs: toleranceUs,
                ),
                featherKf: mask.hasKeyframeNear(
                  MaskProperty.feather,
                  at,
                  toleranceUs: toleranceUs,
                ),
              );
            }),
          );

    final animatedProperties = mask == null
        ? const <MaskProperty>{}
        : {
            for (final prop in MaskProperty.values)
              if (mask.isAnimatedProperty(prop)) prop,
          };
    final activeKeyframes = snapshot == null
        ? const <MaskProperty>{}
        : {
            if (snapshot.centerKf) MaskProperty.center,
            if (snapshot.sizeKf) MaskProperty.size,
            if (snapshot.rotKf) MaskProperty.rotation,
            if (snapshot.featherKf) MaskProperty.feather,
          };

    return MaskPanel(
      shape: mask?.shape,
      resolved: snapshot?.resolved,
      invert: mask?.invert ?? false,
      animatedProperties: animatedProperties,
      activeKeyframes: activeKeyframes,
      onToggleKeyframe: mask == null
          ? null
          : (property) => applyDiscrete(
              ToggleClipMaskKeyframeCommand(clip.id, property, atUs: atUs()),
            ),
      onSelectShape: (shape) =>
          applyDiscrete(SetClipMaskShapeCommand(clip.id, shape)),
      onDrag: ({center, size, rotation, feather, invert}) {
        if (clip.mask == null) return;
        final dragAt = _dragAtUs ??= atUs();
        session.apply(
          SetClipMaskValuesCommand(
            clip.id,
            atUs: dragAt,
            center: center,
            size: size,
            rotation: rotation,
            feather: feather,
            invert: invert,
          ),
        );
      },
      onDragEnd: () {
        if (mounted) setState(() => _dragAtUs = null);
        session.seal();
      },
      onSet: ({center, size, rotation, feather, invert}) {
        if (clip.mask == null) return;
        applyDiscrete(
          SetClipMaskValuesCommand(
            clip.id,
            atUs: atUs(),
            center: center,
            size: size,
            rotation: rotation,
            feather: feather,
            invert: invert,
            coalesce: false,
          ),
        );
      },
      onClose: ref.read(openToolPanelProvider(widget.projectId).notifier).close,
    );
  }
}

/// [MaskOverlay] bound to [clip]'s active [mask]: drags and pinches coalesce
/// into one undo step at a playhead time captured on gesture start.
class _ClipMaskOverlay extends ConsumerStatefulWidget {
  const new({
    required this.projectId,
    required this.clip,
    required this.mask,
    required this.clipStartUs,
    required this.canvasRatio,
    required this.keyframeToleranceUs,
  });

  final String projectId;
  final Clip clip;
  final ClipMask mask;
  final int clipStartUs;
  final double canvasRatio;
  final int keyframeToleranceUs;

  @override
  ConsumerState<_ClipMaskOverlay> createState() => _ClipMaskOverlayState();
}

class _ClipMaskOverlayState extends ConsumerState<_ClipMaskOverlay> {
  int? _gestureAtUs;

  @override
  void didUpdateWidget(_ClipMaskOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clip.id != oldWidget.clip.id ||
        widget.mask.shape != oldWidget.mask.shape) {
      _gestureAtUs = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final clip = widget.clip;
    final mask = widget.mask;
    final clipStartUs = widget.clipStartUs;
    final session = ref.read(projectSessionProvider(widget.projectId).notifier);
    final positionProvider = playbackPositionProvider(widget.projectId);
    final gestureAtUs = _gestureAtUs;
    final toleranceUs = widget.keyframeToleranceUs;
    final snapshot = ref.watch(
      positionProvider.select((positionUs) {
        final at = (gestureAtUs ?? positionUs - clipStartUs).clamp(
          0,
          clip.durationUs,
        );
        return (
          transform: clip.transform.at(at),
          mask: mask.editableAt(at, toleranceUs: toleranceUs),
        );
      }),
    );
    final media = clip.media;
    final sourceRatio = media.displayWidth > 0 && media.displayHeight > 0
        ? media.displayWidth / media.displayHeight
        : widget.canvasRatio;
    return MaskOverlay(
      shape: mask.shape,
      mask: snapshot.mask,
      clipTransform: snapshot.transform,
      sourceRatio: sourceRatio,
      crop: clip.crop,
      fitMode: clip.fitMode,
      onChangeStart: () => setState(
        () => _gestureAtUs = ref.read(positionProvider) - clipStartUs,
      ),
      onChanged: ({center, size, rotation, feather}) {
        final atUs = _gestureAtUs ??= ref.read(positionProvider) - clipStartUs;
        session.apply(
          SetClipMaskValuesCommand(
            clip.id,
            atUs: atUs,
            center: center,
            size: size,
            rotation: rotation,
            feather: feather,
          ),
        );
      },
      onChangeEnd: () {
        if (mounted) setState(() => _gestureAtUs = null);
        session.seal();
      },
    );
  }
}

/// [RatioPanel] bound to [project]'s canvas aspect and background.
class _ProjectRatioPanel extends ConsumerWidget {
  const new({required this.projectId, required this.project});

  final String projectId;
  final Project project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final session = ref.read(projectSessionProvider(projectId).notifier);
    final first = project.mainTrack.clips.firstOrNull?.media;
    final original =
        first != null && first.displayWidth > 0 && first.displayHeight > 0
        ? CanvasAspect.reduced(first.displayWidth, first.displayHeight)
        : null;

    Future<void> pickImage() async {
      final MediaRef? picked;
      try {
        picked = await ref.read(mediaPickerProvider).pickImage();
      } on PlatformException {
        if (context.mounted) {
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.mediaPickerFailed)),
          );
        }
        return;
      }
      if (picked == null || !context.mounted) return;
      final existing = project.canvas.background;
      final blur = existing is ImageBackground ? existing.blur : 0.0;
      session
        ..apply(
          SetCanvasBackgroundCommand(
            CanvasBackground.image(uri: picked.uri, blur: blur),
          ),
        )
        ..seal();
    }

    return RatioPanel(
      aspect: project.canvas.aspect,
      original: original,
      background: project.canvas.background,
      onAspect: (aspect) => session
        ..apply(SetCanvasAspectCommand(aspect))
        ..seal(),
      onBackgroundDrag: (bg) =>
          session.apply(SetCanvasBackgroundCommand(bg, coalesce: true)),
      onBackgroundDragEnd: session.seal,
      onBackgroundSet: (bg) => session
        ..apply(SetCanvasBackgroundCommand(bg))
        ..seal(),
      onPickImage: () => unawaited(pickImage()),
      onClose: ref.read(openToolPanelProvider(projectId).notifier).close,
    );
  }
}

/// [TransitionPanel] bound to the main-track boundary after [afterClipId].
class _BoundaryTransitionPanel extends ConsumerWidget {
  const new({
    required this.projectId,
    required this.project,
    required this.afterClipId,
  });

  final String projectId;
  final Project project;
  final String afterClipId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final main = project.mainTrack;
    final clips = main.clips;
    final index = clips.indexWhere((c) => c.id == afterClipId);
    if (index < 0 || index >= clips.length - 1) return const SizedBox.shrink();
    final session = ref.read(projectSessionProvider(projectId).notifier);
    final active = main.transitionAfter(index);
    final maxDurationUs = TransitionLimits.maxBetween(
      clips[index].durationUs,
      clips[index + 1].durationUs,
    );
    return TransitionPanel(
      transition: active,
      maxDurationUs: maxDurationUs,
      canApplyAll: clips.length >= 3,
      onSelect: (t) {
        session
          ..apply(SetTransitionCommand(afterClipId, t))
          ..seal();
        if (t != null) {
          final overlapUs = TransitionLimits.effectiveDurationUs(
            t.durationUs,
            clips[index].durationUs,
            clips[index + 1].durationUs,
          );
          if (overlapUs > 0) {
            final overlapEndUs = main.endOf(index);
            final overlapStartUs = overlapEndUs - overlapUs;
            final centerUs = overlapStartUs + overlapUs ~/ 2;
            final pos = ref.read(playbackPositionProvider(projectId));
            // Keep the playhead inside the transition so switching presets
            // shows a live preview instead of landing on the outgoing/incoming
            // boundary where progress is 0 or 1.
            if (pos <= overlapStartUs || pos >= overlapEndUs) {
              unawaited(
                ref.read(playbackProvider(projectId).notifier).seekTo(centerUs),
              );
            }
          }
        }
      },
      onDurationDrag: (durationUs) {
        if (active == null) return;
        session.apply(
          SetTransitionCommand(
            afterClipId,
            active.copyWith(durationUs: durationUs),
            coalesce: true,
          ),
        );
      },
      onDurationDragEnd: session.seal,
      onDurationSet: (durationUs) {
        if (active == null) return;
        session
          ..apply(
            SetTransitionCommand(
              afterClipId,
              active.copyWith(durationUs: durationUs),
            ),
          )
          ..seal();
      },
      onApplyAll: () => session
        ..apply(ApplyTransitionToAllCommand(active))
        ..seal(),
      onClose: () => ref
          .read(timelineSelectionControllerProvider(projectId).notifier)
          .clear(),
    );
  }
}

/// [CropOverlay] bound to [clip]: drags coalesce into one undo step and seal
/// on release.
class _ClipCropOverlay extends ConsumerWidget {
  const new({
    required this.projectId,
    required this.clip,
    required this.clipStartUs,
    required this.canvasRatio,
  });

  final String projectId;
  final Clip clip;
  final int clipStartUs;
  final double canvasRatio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.read(projectSessionProvider(projectId).notifier);
    final position = playbackPositionProvider(projectId);
    final rotation = ref.watch(
      position.select(
        (positionUs) => clip.transform
            .at((positionUs - clipStartUs).clamp(0, clip.durationUs))
            .rotation,
      ),
    );
    final media = clip.media;
    final sourceRatio = media.displayWidth > 0 && media.displayHeight > 0
        ? media.displayWidth / media.displayHeight
        : canvasRatio;
    return CropOverlay(
      crop: clip.crop,
      sourceRatio: sourceRatio,
      rotationDegrees: rotation,
      flipX: clip.transform.flipX,
      flipY: clip.transform.flipY,
      onChanged: (next) => session.apply(SetClipCropCommand(clip.id, next)),
      onChangeEnd: session.seal,
    );
  }
}

/// [TransformGizmo] bound to [clip]: drags and pinches coalesce into one undo
/// step at a playhead time captured on gesture start, and seal on release.
class _ClipTransformGizmo extends ConsumerStatefulWidget {
  const new({
    required this.projectId,
    required this.clip,
    required this.clipStartUs,
    required this.canvasRatio,
    required this.showFrame,
    required this.keyframeToleranceUs,
  });

  final String projectId;
  final Clip clip;
  final int clipStartUs;
  final double canvasRatio;
  final bool showFrame;

  /// How near a keyframe an edit updates it instead of adding one.
  final int keyframeToleranceUs;

  @override
  ConsumerState<_ClipTransformGizmo> createState() =>
      _ClipTransformGizmoState();
}

class _ClipTransformGizmoState extends ConsumerState<_ClipTransformGizmo> {
  /// Clip-relative time captured when a gesture starts. While set, the gizmo
  /// shows and edits the values at this time, so playback moving on can't
  /// cancel the gesture or spread it over several keyframes.
  int? _gestureAtUs;

  @override
  void didUpdateWidget(_ClipTransformGizmo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clip.id != oldWidget.clip.id) _gestureAtUs = null;
  }

  @override
  Widget build(BuildContext context) {
    final clip = widget.clip;
    final clipStartUs = widget.clipStartUs;
    final session = ref.read(projectSessionProvider(widget.projectId).notifier);
    final positionProvider = playbackPositionProvider(widget.projectId);
    final gestureAtUs = _gestureAtUs;
    final toleranceUs = widget.keyframeToleranceUs;
    // What an edit at the playhead (or the gesture's time) changes, so the
    // values the gizmo wrote read back unchanged beside a keyframe.
    final resolved = ref.watch(
      positionProvider.select(
        (positionUs) => clip.transform.editableAt(
          (gestureAtUs ?? positionUs - clipStartUs).clamp(0, clip.durationUs),
          toleranceUs: toleranceUs,
        ),
      ),
    );
    final media = clip.media;
    final sourceRatio = media.displayWidth > 0 && media.displayHeight > 0
        ? media.displayWidth / media.displayHeight
        : widget.canvasRatio;
    return TransformGizmo(
      position: resolved.position,
      scale: resolved.scale,
      rotation: resolved.rotation,
      sourceRatio: sourceRatio,
      crop: clip.crop,
      fitMode: clip.fitMode,
      showFrame: widget.showFrame,
      onChangeStart: () => setState(
        () => _gestureAtUs = ref.read(positionProvider) - clipStartUs,
      ),
      onChanged: ({position, scale, rotation}) {
        final atUs = _gestureAtUs ??= ref.read(positionProvider) - clipStartUs;
        session.apply(
          SetClipTransformValuesCommand(
            clip.id,
            atUs: atUs,
            position: position,
            scale: scale,
            rotation: rotation,
          ),
        );
      },
      onChangeEnd: () {
        // May run after a frame (a cancelled gesture), when this is gone.
        if (mounted) setState(() => _gestureAtUs = null);
        session.seal();
      },
    );
  }
}

/// Shows [child] only while the playhead is within `[startUs, endUs)` (or
/// at [endUs] too with [includeEnd]), so an overlay never edits a clip the
/// preview isn't showing. Rebuilds only when that changes.
class _OnClipOnly extends ConsumerWidget {
  const new({
    required this.projectId,
    required this.startUs,
    required this.endUs,
    required this.includeEnd,
    required this.child,
  });

  final String projectId;
  final int startUs;
  final int endUs;
  final bool includeEnd;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onClip = ref.watch(
      playbackPositionProvider(projectId).select(
        (p) => p >= startUs && (p < endUs || (includeEnd && p == endUs)),
      ),
    );
    return onClip ? child : const SizedBox.shrink();
  }
}

/// Clipcraft EditorTopBar: back chevron on the left and a primary Export
/// button on the right. When [floating] over the phone editor's backdrop, the
/// back icon sits inside a subtle translucent circle for contrast.
class _EditorTopBar extends StatelessWidget {
  const new({required this.onHome, required this.floating});

  /// Height of the bar below the status bar.
  static const double height = 56;

  final VoidCallback onHome;
  final bool floating;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final backIcon = AppIcon(AppIcons.home, size: 22, color: scheme.onSurface);
    return Container(
      height: height,
      padding: const EdgeInsetsDirectional.fromSTEB(6, 0, 12, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: l10n.editorHome,
            onPressed: onHome,
            icon: floating
                ? Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer.withValues(alpha: 0.72),
                      shape: BoxShape.circle,
                    ),
                    child: backIcon,
                  )
                : backIcon,
          ),
          const Spacer(),
          Tooltip(
            message: l10n.editorExport,
            child: FilledButton(
              onPressed: () => ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(l10n.editorExportSoon))),
              style: FilledButton.styleFrom(
                minimumSize: const Size(76, 38),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
              ),
              child: Text(l10n.editorExport),
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps the preview in sync with the project (every edit, undo and redo
/// reloads it) and pauses it when the app goes to the background.
class _PlaybackBinding extends ConsumerStatefulWidget {
  const new({required this.projectId, required this.child});

  final String projectId;
  final Widget child;

  @override
  ConsumerState<_PlaybackBinding> createState() => _PlaybackBindingState();
}

class _PlaybackBindingState extends ConsumerState<_PlaybackBinding> {
  late final AppLifecycleListener _listener;
  ProviderSubscription<PlaybackState>? _keepPreview;

  String? _uncroppedClipId() {
    if (ref.read(openToolPanelProvider(widget.projectId)) !=
            ToolPanelKind.crop ||
        ref.read(previewFullscreenProvider(widget.projectId))) {
      return null;
    }
    final selection = ref.read(
      timelineSelectionControllerProvider(widget.projectId),
    );
    return switch (selection) {
      MainClipSelection(:final clipId) ||
      OverlaySelection(:final clipId) => clipId,
      _ => null,
    };
  }

  void _resyncPreview() => _syncPreview(
    ref.read(projectSessionProvider(widget.projectId)).value?.history.present,
  );

  void _syncPreview(Project? project) {
    if (project == null) return;
    final playback = playbackProvider(widget.projectId);
    // The editor owns the preview from the first loaded project until it
    // closes. Without this, a rebuild that briefly drops every widget
    // listener (e.g. after a rename) let autoDispose tear down and
    // recreate the native player.
    _keepPreview ??= ref.listenManual(playback, (_, _) {});
    unawaited(
      ref
          .read(playback.notifier)
          .load(project, uncroppedClipId: _uncroppedClipId()),
    );
  }

  @override
  void initState() {
    super.initState();
    ref
      ..listenManual(
        projectSessionProvider(widget.projectId)
            .select((s) => s.value?.history.present),
        (_, project) => _syncPreview(project),
        fireImmediately: true,
      )
      ..listenManual(
        openToolPanelProvider(widget.projectId),
        (_, _) => _resyncPreview(),
      )
      ..listenManual(
        previewFullscreenProvider(widget.projectId),
        (_, _) => _resyncPreview(),
      );
    _listener = AppLifecycleListener(
      onHide: () {
        // Don't create a preview just to pause it (e.g. after a load error).
        final playback = playbackProvider(widget.projectId);
        if (ref.read(playback.exists)) {
          unawaited(ref.read(playback.notifier).pause());
        }
      },
    );
  }

  @override
  void dispose() {
    _keepPreview?.close();
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// [TextStylePanel] bound to a [TextClip].
class _TextStylePanelHost extends ConsumerStatefulWidget {
  const new({
    required this.projectId,
    required this.clip,
    required this.clipStartUs,
    required this.keyframeToleranceUs,
  });

  final String projectId;
  final TextClip clip;
  final int clipStartUs;
  final int keyframeToleranceUs;

  @override
  ConsumerState<_TextStylePanelHost> createState() =>
      _TextStylePanelHostState();
}

class _TextStylePanelHostState extends ConsumerState<_TextStylePanelHost> {
  int? _opacityDragAtUs;

  @override
  void didUpdateWidget(_TextStylePanelHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clip.id != oldWidget.clip.id) _opacityDragAtUs = null;
  }

  @override
  Widget build(BuildContext context) {
    final clip = widget.clip;
    final clipStartUs = widget.clipStartUs;
    final session = ref.read(projectSessionProvider(widget.projectId).notifier);
    final position = playbackPositionProvider(widget.projectId);
    int atUs() => (ref.read(position) - clipStartUs).clamp(0, clip.durationUs);
    final dragAtUs = _opacityDragAtUs;
    final toleranceUs = widget.keyframeToleranceUs;

    final opacityState = ref.watch(
      position.select((positionUs) {
        final t = (dragAtUs ?? positionUs - clipStartUs).clamp(
          0,
          clip.durationUs,
        );
        return (
          value: clip.transform.editableAt(t, toleranceUs: toleranceUs).opacity,
          active: clip.transform.hasKeyframeNear(
            TransformProperty.opacity,
            t,
            toleranceUs: toleranceUs,
          ),
        );
      }),
    );

    final savedPresets =
        ref.watch(savedTextPresetsProvider).value ?? const <TextStylePreset>[];

    return TextStylePanel(
      style: clip.style,
      opacity: opacityState.value,
      opacityAnimated: clip.transform.isAnimatedProperty(
        TransformProperty.opacity,
      ),
      opacityKeyframeActive: opacityState.active,
      containsArabic: TextFont.containsArabic(clip.text),
      onStyleChanged: (next) =>
          session.apply(SetTextStyleCommand(clip.id, next)),
      onStyleSet: (next) => session
        ..apply(SetTextStyleCommand(clip.id, next, coalesce: false))
        ..seal(),
      onStyleDragEnd: session.seal,
      onOpacityDrag: (value) {
        final dragAt = _opacityDragAtUs ??= atUs();
        session.apply(
          SetTextTransformValuesCommand(clip.id, atUs: dragAt, opacity: value),
        );
      },
      onOpacitySet: (value) => session
        ..apply(
          SetTextTransformValuesCommand(
            clip.id,
            atUs: atUs(),
            opacity: value,
            coalesce: false,
          ),
        )
        ..seal(),
      onOpacityDragEnd: () {
        if (mounted) setState(() => _opacityDragAtUs = null);
        session.seal();
      },
      onToggleOpacityKeyframe: () => session
        ..apply(
          ToggleTextKeyframeCommand(
            clip.id,
            TransformProperty.opacity,
            atUs: atUs(),
          ),
        )
        ..seal(),
      onClose: ref.read(openToolPanelProvider(widget.projectId).notifier).close,
      savedPresets: savedPresets,
      onSavePreset: (look) => unawaited(
        ref
            .read(savedTextPresetsProvider.notifier)
            .save(look)
            .catchError((Object _) {}),
      ),
      onDeletePreset: (id) => unawaited(
        ref
            .read(savedTextPresetsProvider.notifier)
            .delete(id)
            .catchError((Object _) {}),
      ),
    );
  }
}

/// [TransformGizmo] bound to a [TextClip], with double-tap to open inline
/// editing.
class _TextTransformGizmo extends ConsumerStatefulWidget {
  const new({
    required this.projectId,
    required this.clip,
    required this.clipStartUs,
    required this.canvasRatio,
    required this.keyframeToleranceUs,
    required this.onDoubleTap,
  });

  final String projectId;
  final TextClip clip;
  final int clipStartUs;
  final double canvasRatio;
  final int keyframeToleranceUs;
  final VoidCallback onDoubleTap;

  @override
  ConsumerState<_TextTransformGizmo> createState() =>
      _TextTransformGizmoState();
}

class _TextTransformGizmoState extends ConsumerState<_TextTransformGizmo> {
  int? _gestureAtUs;

  @override
  void didUpdateWidget(_TextTransformGizmo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clip.id != oldWidget.clip.id) _gestureAtUs = null;
  }

  @override
  Widget build(BuildContext context) {
    final clip = widget.clip;
    final clipStartUs = widget.clipStartUs;
    final session = ref.read(projectSessionProvider(widget.projectId).notifier);
    final positionProvider = playbackPositionProvider(widget.projectId);
    final gestureAtUs = _gestureAtUs;
    final toleranceUs = widget.keyframeToleranceUs;
    final resolved = ref.watch(
      positionProvider.select(
        (positionUs) => clip.transform.editableAt(
          (gestureAtUs ?? positionUs - clipStartUs).clamp(0, clip.durationUs),
          toleranceUs: toleranceUs,
        ),
      ),
    );
    // Approximate box aspect for the gizmo frame based on text length and
    // line count (pixel rendering stays 100% native in TextRenderEffect).
    final lines = clip.text.split('\n');
    final longest = lines.fold<int>(
      1,
      (m, l) => l.runes.length > m ? l.runes.length : m,
    );
    final boxRatio = ((longest * 0.62) / (lines.length * clip.style.lineHeight))
        .clamp(0.4, 4.5);
    // Scale the gizmo's visual outline proportional to fontSize so it frames
    // the rendered text nicely while preserving the exact model `scale`.
    final frameScale =
        resolved.scale * (clip.style.fontSize * 4.2).clamp(0.22, 1.0);
    final frameScaleRatio = frameScale / resolved.scale;
    return TransformGizmo(
      position: resolved.position,
      scale: frameScale,
      rotation: resolved.rotation,
      sourceRatio: boxRatio,
      crop: CropRect.full,
      fitMode: FitMode.fit,
      showFrame: true,
      onDoubleTap: widget.onDoubleTap,
      onChangeStart: () {
        final at = (ref.read(positionProvider) - clipStartUs).clamp(
          0,
          clip.durationUs,
        );
        setState(() => _gestureAtUs = at);
      },
      onChanged: ({position, scale, rotation}) {
        final at =
            _gestureAtUs ??
            (ref.read(positionProvider) - clipStartUs).clamp(
              0,
              clip.durationUs,
            );
        session.apply(
          SetTextTransformValuesCommand(
            clip.id,
            atUs: at,
            position: position,
            scale: scale == null ? null : scale / frameScaleRatio,
            rotation: rotation,
          ),
        );
      },
      onChangeEnd: () {
        if (mounted) setState(() => _gestureAtUs = null);
        session.seal();
      },
    );
  }
}

enum _MusicSource { device, extractVideo }

/// [VolumePanel] bound to a main video clip, overlay video clip, or audio clip
/// (Phase 9).
class _ClipVolumePanel extends ConsumerStatefulWidget {
  const new({
    required this.projectId,
    required this.clipId,
    required this.clipStartUs,
    required this.clipDurationUs,
    required this.hasAudio,
    required this.canExtract,
    required this.volume,
    required this.muted,
    required this.fadeInUs,
    required this.fadeOutUs,
    required this.keyframeToleranceUs,
  });

  final String projectId;
  final String clipId;
  final int clipStartUs;
  final int clipDurationUs;
  final bool hasAudio;
  final bool canExtract;
  final Animatable<double> volume;
  final bool muted;
  final int fadeInUs;
  final int fadeOutUs;
  final int keyframeToleranceUs;

  @override
  ConsumerState<_ClipVolumePanel> createState() => _ClipVolumePanelState();
}

class _ClipVolumePanelState extends ConsumerState<_ClipVolumePanel> {
  int? _dragAtUs;

  @override
  void didUpdateWidget(_ClipVolumePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clipId != oldWidget.clipId) _dragAtUs = null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.read(projectSessionProvider(widget.projectId).notifier);
    final positionProvider = playbackPositionProvider(widget.projectId);
    final toleranceUs = widget.keyframeToleranceUs;
    final dragAt = _dragAtUs;

    int currentAtUs() => (ref.read(positionProvider) - widget.clipStartUs)
        .clamp(0, widget.clipDurationUs);

    final (currentVol, keyframeActive) = ref.watch(
      positionProvider.select((positionUs) {
        final at = (dragAt ?? positionUs - widget.clipStartUs).clamp(
          0,
          widget.clipDurationUs,
        );
        return (
          widget.volume.valueAt(at, lerpDouble),
          widget.volume.keyframeNear(at, toleranceUs: toleranceUs) != null,
        );
      }),
    );

    final isDefault =
        widget.volume == const Animatable<double>.constant(1) &&
        !widget.muted &&
        widget.fadeInUs == 0 &&
        widget.fadeOutUs == 0;

    void setVolume(double value, {required bool coalesce}) {
      final at = coalesce ? (_dragAtUs ??= currentAtUs()) : currentAtUs();
      final updated = widget.volume.withValueAt(
        at,
        value,
        toleranceUs: toleranceUs,
      );
      session.apply(
        SetClipAudioCommand(widget.clipId, volume: updated, coalesce: coalesce),
      );
      if (!coalesce) session.seal();
    }

    return VolumePanel(
      hasAudio: widget.hasAudio,
      volume: currentVol,
      muted: widget.muted,
      fadeInUs: widget.fadeInUs,
      fadeOutUs: widget.fadeOutUs,
      clipDurationUs: widget.clipDurationUs,
      animated: widget.volume.isAnimated,
      keyframeActive: keyframeActive,
      onToggleKeyframe: () {
        final at = currentAtUs();
        final toggled = widget.volume.toggledKeyframeAt(
          at,
          lerpDouble,
          toleranceUs: toleranceUs,
        );
        session
          ..apply(
            SetClipAudioCommand(
              widget.clipId,
              volume: toggled,
              coalesce: false,
            ),
          )
          ..seal();
      },
      onVolumeDrag: (v) => setVolume(v, coalesce: true),
      onVolumeDragEnd: () {
        if (mounted) setState(() => _dragAtUs = null);
        session.seal();
      },
      onVolumeSet: (v) => setVolume(v, coalesce: false),
      onMutedChanged: (m) => session
        ..apply(SetClipAudioCommand(widget.clipId, muted: m, coalesce: false))
        ..seal(),
      onFadeInDrag: (us) =>
          session.apply(SetClipAudioCommand(widget.clipId, fadeInUs: us)),
      onFadeInDragEnd: session.seal,
      onFadeInSet: (us) => session
        ..apply(
          SetClipAudioCommand(widget.clipId, fadeInUs: us, coalesce: false),
        )
        ..seal(),
      onFadeOutDrag: (us) =>
          session.apply(SetClipAudioCommand(widget.clipId, fadeOutUs: us)),
      onFadeOutDragEnd: session.seal,
      onFadeOutSet: (us) => session
        ..apply(
          SetClipAudioCommand(widget.clipId, fadeOutUs: us, coalesce: false),
        )
        ..seal(),
      onExtractAudio: widget.canExtract
          ? () {
              final idGen = ref.read(idGeneratorProvider);
              final audioId = idGen();
              session
                ..apply(
                  ExtractAudioCommand(
                    widget.clipId,
                    newId: () => audioId,
                    newTrackId: idGen,
                  ),
                )
                ..seal();
              final updated = ref
                  .read(projectSessionProvider(widget.projectId))
                  .value
                  ?.history
                  .present;
              final audioLoc = updated == null
                  ? null
                  : locateAudioClip(updated, audioId);
              if (audioLoc != null) {
                ref
                    .read(
                      timelineSelectionControllerProvider(widget.projectId)
                          .notifier,
                    )
                    .select(
                      AudioSelection(
                        trackId: audioLoc.track.id,
                        clipId: audioId,
                      ),
                    );
              }
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(l10n.volumeExtracted)));
            }
          : null,
      onReset: isDefault
          ? null
          : () => session
              ..apply(
                SetClipAudioCommand(
                  widget.clipId,
                  volume: const Animatable<double>.constant(1),
                  muted: false,
                  fadeInUs: 0,
                  fadeOutUs: 0,
                  coalesce: false,
                ),
              )
              ..seal(),
      onClose: ref.read(openToolPanelProvider(widget.projectId).notifier).close,
    );
  }
}

/// [SpeedPanel] bound to an [AudioClip] (Normal tab + Keep pitch, no Curve).
class _AudioSpeedPanel extends ConsumerWidget {
  const new({required this.projectId, required this.clip});

  final String projectId;
  final AudioClip clip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.read(projectSessionProvider(projectId).notifier);
    void apply(EditCommand command) {
      session
        ..apply(command)
        ..seal();
    }

    return SpeedPanel(
      speed: clip.speed,
      keepPitch: clip.keepPitch,
      onChanged: (speed) => apply(SetAudioSpeedCommand(clip.id, speed: speed)),
      onKeepPitchChanged: (keep) =>
          apply(SetAudioKeepPitchCommand(clip.id, keepPitch: keep)),
      onClose: ref.read(openToolPanelProvider(projectId).notifier).close,
    );
  }
}

/// [VoiceoverPanel] bound to [VoiceoverController] for [projectId] (Phase 9).
class _VoiceoverPanelHost extends ConsumerWidget {
  const new({required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(voiceoverControllerProvider(projectId));
    final controller = ref.read(
      voiceoverControllerProvider(projectId).notifier,
    );

    return VoiceoverPanel(
      state: state,
      onRecord: () {
        final startUs = ref.read(playbackPositionProvider(projectId));
        unawaited(
          controller.start(
            startUs: startUs,
            defaultName: l10n.voiceoverDefaultName,
          ),
        );
      },
      onStop: () {
        unawaited(
          controller.stop(defaultName: l10n.voiceoverDefaultName).then((id) {
            if (!context.mounted) return;
            if (id == null) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(l10n.voiceoverTooShort)));
              return;
            }
            final project = ref
                .read(projectSessionProvider(projectId))
                .value
                ?.history
                .present;
            final loc = project == null ? null : locateAudioClip(project, id);
            if (loc != null) {
              ref
                  .read(timelineSelectionControllerProvider(projectId).notifier)
                  .select(AudioSelection(trackId: loc.track.id, clipId: id));
            }
          }),
        );
      },
      onCancel: () => unawaited(controller.cancel()),
      onClose: () {
        unawaited(controller.cancel());
        ref.read(openToolPanelProvider(projectId).notifier).close();
      },
    );
  }
}
