import 'dart:async';
import 'dart:math' as math;

import 'package:cleancut/app/l10n/gen/app_localizations.dart';
import 'package:cleancut/core/theme/app_tokens.dart';
import 'package:cleancut/core/widgets/app_icon.dart';
import 'package:cleancut/features/projects/domain/model/clip.dart'
    show VolumeLimits;
import 'package:cleancut/features/projects/domain/model/time.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/panel_widgets.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/tool_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Unified Volume & Fade panel (Phase 9) for main video clips, overlay video
/// clips, and audio clips: 0%–200% keyframable gain, mute toggle, fade in/out,
/// and optional one-tap Extract Audio for video clips.
class VolumePanel extends StatelessWidget {
  /// Creates the panel.
  const new({
    required this.hasAudio,
    required this.volume,
    required this.muted,
    required this.fadeInUs,
    required this.fadeOutUs,
    required this.clipDurationUs,
    required this.onVolumeDrag,
    required this.onVolumeDragEnd,
    required this.onVolumeSet,
    required this.onMutedChanged,
    required this.onFadeInDrag,
    required this.onFadeInDragEnd,
    required this.onFadeInSet,
    required this.onFadeOutDrag,
    required this.onFadeOutDragEnd,
    required this.onFadeOutSet,
    required this.onReset,
    required this.onClose,
    this.animated = false,
    this.keyframeActive = false,
    this.onToggleKeyframe,
    this.onExtractAudio,
    super.key,
  });

  /// False for still images, which have no audio track.
  final bool hasAudio;

  /// Current linear gain in `0.0..2.0` at the playhead (`1.0` = 100%).
  final double volume;

  /// Whether the clip's audio is muted.
  final bool muted;

  /// Current fade-in duration in microseconds.
  final int fadeInUs;

  /// Current fade-out duration in microseconds.
  final int fadeOutUs;

  /// Total timeline duration of the clip, in microseconds.
  final int clipDurationUs;

  /// Whether volume has keyframes on the clip.
  final bool animated;

  /// Whether a volume keyframe sits at the playhead.
  final bool keyframeActive;

  /// Toggles a volume keyframe at the playhead.
  final VoidCallback? onToggleKeyframe;

  /// Called live while dragging the volume slider (coalesced).
  final ValueChanged<double> onVolumeDrag;

  /// Called when the volume drag ends (seals the undo step).
  final VoidCallback onVolumeDragEnd;

  /// Called for discrete volume edits (typed value).
  final ValueChanged<double> onVolumeSet;

  /// Toggles mute on the clip.
  final ValueChanged<bool> onMutedChanged;

  /// Called live while dragging fade-in.
  final ValueChanged<int> onFadeInDrag;

  /// Called when fade-in drag ends.
  final VoidCallback onFadeInDragEnd;

  /// Called for discrete fade-in edits (typed value).
  final ValueChanged<int> onFadeInSet;

  /// Called live while dragging fade-out.
  final ValueChanged<int> onFadeOutDrag;

  /// Called when fade-out drag ends.
  final VoidCallback onFadeOutDragEnd;

  /// Called for discrete fade-out edits (typed value).
  final ValueChanged<int> onFadeOutSet;

  /// Extracts audio from a video clip onto an audio track; null for audio.
  final VoidCallback? onExtractAudio;

  /// Resets volume to 100% constant, unmuted, and fades to 0.
  final VoidCallback? onReset;

  /// Closes the panel.
  final VoidCallback onClose;

  int get _maxFadeUs =>
      math.min(VolumeLimits.maxFadeUs, math.max(0, clipDurationUs));

  Future<void> _typeVolume(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final typed = await showValueDialog(
      context,
      title: l10n.volumeLevel,
      label: l10n.valueRangeLabel('0', '200'),
      invalidText: l10n.valueRangeInvalid('0', '200'),
      initialText: (volume * 100).round().toString(),
      parse: (text) {
        final v = double.tryParse(text.replaceAll('−', '-'));
        if (v == null || !v.isFinite || v < 0 || v > 200) return null;
        return v / 100;
      },
    );
    if (typed != null) {
      onVolumeSet(typed.clamp(VolumeLimits.min, VolumeLimits.max));
    }
  }

  Future<void> _typeFade(
    BuildContext context, {
    required String title,
    required int currentUs,
    required ValueChanged<int> onCommit,
  }) async {
    final l10n = AppLocalizations.of(context);
    final maxUs = _maxFadeUs;
    final maxSec = maxUs / Micros.perSecond;
    final maxStr = maxSec.toStringAsFixed(1);
    final typed = await showValueDialog(
      context,
      title: title,
      label: l10n.valueRangeLabel('0.0', maxStr),
      invalidText: l10n.volumeFadeInvalid(maxStr),
      initialText: (currentUs / Micros.perSecond).toStringAsFixed(1),
      parse: (text) {
        final v = double.tryParse(text.replaceAll('−', '-'));
        if (v == null || !v.isFinite || v < 0) return null;
        final roundedMax = double.parse(maxStr);
        if (v > roundedMax + 1e-6) return null;
        return v;
      },
    );
    if (typed != null) {
      onCommit((typed * Micros.perSecond).round().clamp(0, maxUs));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (!hasAudio) {
      return ToolPanel(
        title: l10n.toolVolume,
        onClose: onClose,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 20),
          child: Text(
            l10n.volumeNoAudio,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final pct = (volume * 100).round();
    final maxFadeUs = _maxFadeUs;
    final fadeInClamped = fadeInUs.clamp(0, maxFadeUs);
    final fadeOutClamped = fadeOutUs.clamp(0, maxFadeUs);
    final fadeSnaps = <double>[0, if (maxFadeUs >= 500000) 500000 / maxFadeUs];

    int usFromPos(double pos) {
      if (maxFadeUs <= 0) return 0;
      // Round to 0.1 s steps for crisp tactile values.
      final tenths = (pos * maxFadeUs / 100000).round();
      return (tenths * 100000).clamp(0, maxFadeUs);
    }

    return ToolPanel(
      title: l10n.toolVolume,
      onClose: onClose,
      onReset: onReset,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 4),
            child: Row(
              children: [
                Expanded(
                  child: _ActionChipButton(
                    icon: muted ? AppIcons.mute : AppIcons.toolVolume,
                    label: muted ? l10n.volumeUnmute : l10n.volumeMute,
                    active: muted,
                    onTap: () {
                      unawaited(HapticFeedback.selectionClick());
                      onMutedChanged(!muted);
                    },
                  ),
                ),
                if (onExtractAudio != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionChipButton(
                      icon: AppIcons.dockMusic,
                      label: l10n.volumeExtractAudio,
                      active: false,
                      onTap: () {
                        unawaited(HapticFeedback.selectionClick());
                        onExtractAudio!();
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          GradientSliderRow(
            label: l10n.volumeLevel,
            valueText: l10n.percentValue(pct),
            position: (volume / VolumeLimits.max).clamp(0.0, 1.0),
            snapPositions: const [0, 0.5],
            onChanged: (p) => onVolumeDrag((p * 200).roundToDouble() / 100),
            onChangeEnd: onVolumeDragEnd,
            onTapValue: () => unawaited(_typeVolume(context)),
            trailing: onToggleKeyframe == null
                ? null
                : KeyframeToggleButton(
                    active: keyframeActive,
                    animated: animated,
                    tooltip: keyframeActive
                        ? l10n.keyframeRemove(l10n.volumeLevel)
                        : l10n.keyframeAdd(l10n.volumeLevel),
                    onPressed: onToggleKeyframe!,
                  ),
          ),
          GradientSliderRow(
            label: l10n.volumeFadeIn,
            valueText: l10n.volumeSecondsValue(
              (fadeInClamped / Micros.perSecond).toStringAsFixed(1),
            ),
            position: maxFadeUs <= 0 ? 0 : fadeInClamped / maxFadeUs,
            snapPositions: fadeSnaps,
            onChanged: (p) => onFadeInDrag(usFromPos(p)),
            onChangeEnd: onFadeInDragEnd,
            onTapValue: () => unawaited(
              _typeFade(
                context,
                title: l10n.volumeFadeIn,
                currentUs: fadeInClamped,
                onCommit: onFadeInSet,
              ),
            ),
          ),
          GradientSliderRow(
            label: l10n.volumeFadeOut,
            valueText: l10n.volumeSecondsValue(
              (fadeOutClamped / Micros.perSecond).toStringAsFixed(1),
            ),
            position: maxFadeUs <= 0 ? 0 : fadeOutClamped / maxFadeUs,
            snapPositions: fadeSnaps,
            onChanged: (p) => onFadeOutDrag(usFromPos(p)),
            onChangeEnd: onFadeOutDragEnd,
            onTapValue: () => unawaited(
              _typeFade(
                context,
                title: l10n.volumeFadeOut,
                currentUs: fadeOutClamped,
                onCommit: onFadeOutSet,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionChipButton extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final AppIcons icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTokens.cardRadius),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 12,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: active
                    ? scheme.primaryContainer
                    : scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppTokens.cardRadius),
                border: Border.all(
                  color: active ? scheme.primary : scheme.outlineVariant,
                  width: active ? 1.5 : 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(
                    icon,
                    size: 16,
                    color: active ? scheme.onPrimaryContainer : null,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: active
                            ? scheme.onPrimaryContainer
                            : scheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
