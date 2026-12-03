import 'dart:async';

import 'package:cleancut/app/l10n/gen/app_localizations.dart';
import 'package:cleancut/core/theme/accent_gradient.dart';
import 'package:cleancut/core/theme/app_tokens.dart';
import 'package:cleancut/core/utils/timecode.dart';
import 'package:cleancut/core/widgets/app_icon.dart';
import 'package:cleancut/features/projects/presentation/editor/editor_state.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/tool_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Voiceover recording tool panel (Phase 9): microphone permission prompt,
/// 3-2-1 countdown, live level meter + elapsed timer while preview plays
/// silently, and one-tap stop/cancel.
class VoiceoverPanel extends StatelessWidget {
  /// Creates the panel.
  const new({
    required this.state,
    required this.onRecord,
    required this.onStop,
    required this.onCancel,
    required this.onClose,
    super.key,
  });

  /// Live recording state.
  final VoiceoverState state;

  /// Starts permission check + 3-2-1 countdown + recording.
  final VoidCallback onRecord;

  /// Stops recording and inserts the recorded audio clip.
  final VoidCallback onStop;

  /// Cancels an active countdown or recording without inserting a clip.
  final VoidCallback onCancel;

  /// Closes the panel (cancels any active recording first).
  final VoidCallback onClose;

  /// Key of the main Record/Stop button (for tests).
  static const recordButtonKey = Key('voiceoverRecordButton');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final gradient = AccentGradient.of(context).linear;

    return ToolPanel(
      title: l10n.voiceoverTitle,
      onClose: onClose,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 6, 20, 12),
        child: switch (state.phase) {
          VoiceoverPhase.idle when state.permissionDenied => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.voiceoverPermissionDenied,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onRecord,
                icon: const AppIcon(AppIcons.dockVoice, size: 18),
                label: Text(l10n.voiceoverPermissionRetry),
              ),
            ],
          ),
          VoiceoverPhase.idle => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _RecordCircleButton(
                key: recordButtonKey,
                tooltip: l10n.voiceoverRecord,
                gradient: gradient,
                isRecording: false,
                onTap: () {
                  unawaited(HapticFeedback.mediumImpact());
                  onRecord();
                },
              ),
              const SizedBox(height: 8),
              Text(
                state.error != null
                    ? l10n.voiceoverFailed
                    : l10n.voiceoverTapToRecord,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: state.error != null
                      ? scheme.error
                      : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          VoiceoverPhase.countdown => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                liveRegion: true,
                label: l10n.voiceoverCountdown(state.countdownRemaining),
                child: Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: gradient,
                  ),
                  child: Text(
                    '${state.countdownRemaining}',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w700,
                      fontVariations: const [FontVariation.weight(700)],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              TextButton(onPressed: onCancel, child: Text(l10n.commonCancel)),
            ],
          ),
          VoiceoverPhase.recording => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _LevelMeter(amplitude: state.amplitude),
                  const SizedBox(width: 14),
                  Text(
                    formatClockUs(state.elapsedUs),
                    style: AppTokens.timecodeStyle(context).copyWith(
                      fontSize: 15,
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 84,
                    child: TextButton(
                      onPressed: onCancel,
                      child: Text(l10n.commonCancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _RecordCircleButton(
                    key: recordButtonKey,
                    tooltip: l10n.voiceoverStop,
                    gradient: gradient,
                    isRecording: true,
                    onTap: () {
                      unawaited(HapticFeedback.mediumImpact());
                      onStop();
                    },
                  ),
                  const SizedBox(width: 96),
                ],
              ),
            ],
          ),
        },
      ),
    );
  }
}

class _RecordCircleButton extends StatelessWidget {
  const new({
    required this.tooltip,
    required this.gradient,
    required this.isRecording,
    required this.onTap,
    super.key,
  });

  final String tooltip;
  final LinearGradient gradient;
  final bool isRecording;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isRecording ? scheme.error : null,
              gradient: isRecording ? null : gradient,
              border: Border.all(
                color: scheme.onSurface.withValues(alpha: 0.2),
                width: 2,
              ),
            ),
            child: isRecording
                ? Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: scheme.onError,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  )
                : AppIcon(AppIcons.dockVoice, color: scheme.onPrimary),
          ),
        ),
      ),
    );
  }
}

class _LevelMeter extends StatelessWidget {
  const new({required this.amplitude});

  final double amplitude;

  static const int _bars = 12;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final activeBars = (amplitude * _bars).round().clamp(0, _bars);
    return SizedBox(
      height: 24,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < _bars; i++)
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 1.5),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 50),
                width: 3,
                height: i < activeBars ? 8.0 + (i / (_bars - 1)) * 14.0 : 5.0,
                decoration: BoxDecoration(
                  color: i < activeBars
                      ? (i >= _bars - 2 ? scheme.error : scheme.primary)
                      : scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
