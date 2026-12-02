import 'dart:async';
import 'dart:math' as math;

import 'package:cleancut/app/l10n/gen/app_localizations.dart';
import 'package:cleancut/core/theme/accent_gradient.dart';
import 'package:cleancut/core/theme/app_tokens.dart';
import 'package:cleancut/features/projects/domain/model/clip_animation.dart';
import 'package:cleancut/features/projects/domain/model/time.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/panel_widgets.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/tool_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// CapCut-style clip animation panel (Phase 7B): `In | Out | Combo` tabs, a
/// strip of preset tiles (`None` first), and for In / Out a duration slider
/// (`0.1s` up to what the other phase leaves of the clip) with tap-to-type
/// and a haptic tick at the 0.5 s default. Combo presets (Ken Burns, pans,
/// drift) span the whole clip.
class AnimationPanel extends StatefulWidget {
  /// Creates the panel.
  const new({
    required this.animation,
    required this.clipDurationUs,
    required this.onSet,
    required this.onDrag,
    required this.onDragEnd,
    required this.onClose,
    this.onPreview,
    super.key,
  });

  /// The clip's current animation.
  final ClipAnimation animation;

  /// The clip's timeline length.
  final int clipDurationUs;

  /// Discrete edits: preset taps, typed durations, Reset.
  final ValueChanged<ClipAnimation> onSet;

  /// Live duration drags (coalesced).
  final ValueChanged<ClipAnimation> onDrag;

  /// Ends a duration drag (seals the undo step).
  final VoidCallback onDragEnd;

  /// Plays [AnimationPhase]'s part of the clip after a preset tap.
  final ValueChanged<AnimationPhase>? onPreview;

  /// Closes the panel.
  final VoidCallback onClose;

  @override
  State<AnimationPanel> createState() => _AnimationPanelState();
}

class _AnimationPanelState extends State<AnimationPanel> {
  // Ephemeral tab state: opens on Combo when one is set, else on In.
  late AnimationPhase _phase = widget.animation.combo != null
      ? AnimationPhase.combo
      : (widget.animation.intro == null && widget.animation.outro != null
            ? AnimationPhase.outro
            : AnimationPhase.intro);

  TimedMotion? _timed(AnimationPhase phase) => switch (phase) {
    AnimationPhase.intro => widget.animation.intro,
    AnimationPhase.outro => widget.animation.outro,
    AnimationPhase.combo => null,
  };

  /// Longest length [phase] may take: the clip minus the other phase.
  int _maxUs(AnimationPhase phase) {
    final other = switch (phase) {
      AnimationPhase.intro => widget.animation.outro?.durationUs ?? 0,
      AnimationPhase.outro => widget.animation.intro?.durationUs ?? 0,
      AnimationPhase.combo => 0,
    };
    return math.max(
      AnimationLimits.minDurationUs,
      widget.clipDurationUs - other,
    );
  }

  int _clampUs(AnimationPhase phase, int us) =>
      us.clamp(AnimationLimits.minDurationUs, _maxUs(phase));

  ClipAnimation _withTimed(AnimationPhase phase, TimedMotion? motion) =>
      switch (phase) {
        AnimationPhase.intro => widget.animation.withIntro(motion),
        AnimationPhase.outro => widget.animation.withOutro(motion),
        AnimationPhase.combo => widget.animation,
      };

  void _select(AnimationPhase phase, Object? preset) {
    unawaited(HapticFeedback.selectionClick());
    final ClipAnimation next;
    if (phase == AnimationPhase.combo) {
      next = widget.animation.withCombo(preset as ComboMotion?);
    } else {
      final motion = preset as ClipMotion?;
      next = _withTimed(
        phase,
        motion == null
            ? null
            : TimedMotion(
                motion: motion,
                durationUs: _clampUs(
                  phase,
                  _timed(phase)?.durationUs ??
                      AnimationLimits.defaultDurationUs,
                ),
              ),
      );
    }
    widget.onSet(next);
    if (preset != null) widget.onPreview?.call(phase);
  }

  Future<void> _typeDuration(AnimationPhase phase, TimedMotion timed) async {
    final l10n = AppLocalizations.of(context);
    const minSec = AnimationLimits.minDurationUs / Micros.perSecond;
    final maxSec = _maxUs(phase) / Micros.perSecond;
    final minText = minSec.toStringAsFixed(1);
    final maxText = maxSec.toStringAsFixed(1);
    final typed = await showValueDialog(
      context,
      title: l10n.animationDuration,
      label: l10n.valueRangeLabel(minText, maxText),
      invalidText: l10n.valueRangeInvalid(minText, maxText),
      initialText: (timed.durationUs / Micros.perSecond).toStringAsFixed(1),
      parse: (text) {
        final v = double.tryParse(text.replaceAll('−', '-'));
        if (v == null || !(v >= minSec - 1e-6 && v <= maxSec + 1e-6)) {
          return null;
        }
        return v;
      },
    );
    if (typed == null || !mounted) return;
    final us = _clampUs(phase, (typed * Micros.perSecond).round());
    widget.onSet(_withTimed(phase, timed.copyWith(durationUs: us)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final phase = _phase;
    final timed = _timed(phase);
    final List<Object> presets = phase == AnimationPhase.combo
        ? ComboMotion.values
        : ClipMotion.values;
    final Object? active = switch (phase) {
      AnimationPhase.intro => widget.animation.intro?.motion,
      AnimationPhase.outro => widget.animation.outro?.motion,
      AnimationPhase.combo => widget.animation.combo,
    };

    return ToolPanel(
      title: l10n.toolAnimation,
      onClose: widget.onClose,
      onReset: widget.animation.isNone
          ? null
          : () => widget.onSet(ClipAnimation.none),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelTabs(
            labels: [
              l10n.animationTabIn,
              l10n.animationTabOut,
              l10n.animationTabCombo,
            ],
            selected: phase.index,
            onSelect: (i) => setState(() => _phase = AnimationPhase.values[i]),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 70,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 14),
              children: [
                AnimationPresetTile(
                  preset: null,
                  label: l10n.animationNone,
                  selected: active == null,
                  onTap: () => _select(phase, null),
                ),
                for (final p in presets) ...[
                  const SizedBox(width: 6),
                  AnimationPresetTile(
                    preset: p,
                    label: _label(l10n, p),
                    selected: active == p,
                    onTap: () => _select(phase, p),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          // One height for every tab and preset state (the 48 dp slider row,
          // the Combo hint, or nothing under None), so picking a preset or
          // switching tabs never resizes the panel and shifts the timeline.
          ConstrainedBox(
            key: const ValueKey('animationPanelFooter'),
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: switch (phase) {
                AnimationPhase.combo => Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 8),
                  child: Text(
                    l10n.animationComboHint,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                _ when timed != null => _durationSlider(context, phase, timed),
                _ => const SizedBox.shrink(),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _durationSlider(
    BuildContext context,
    AnimationPhase phase,
    TimedMotion timed,
  ) {
    final l10n = AppLocalizations.of(context);
    const minUs = AnimationLimits.minDurationUs;
    final maxUs = _maxUs(phase);
    final currentUs = _clampUs(phase, timed.durationUs);
    final span = maxUs - minUs;
    final position = span <= 0
        ? 1.0
        : ((currentUs - minUs) / span).clamp(0.0, 1.0);
    const defaultUs = AnimationLimits.defaultDurationUs;
    final snaps = [
      if (span > 0 && defaultUs <= maxUs) (defaultUs - minUs) / span,
    ];
    final secText = (currentUs / Micros.perSecond).toStringAsFixed(1);
    return GradientSliderRow(
      label: l10n.animationDuration,
      valueText: l10n.animationDurationValue(secText),
      position: position,
      snapPositions: snaps,
      onChanged: (p) {
        if (span <= 0) return;
        // Quantize to 0.1 s steps so the slider and readout stay crisp.
        final raw = minUs + (p * span).round();
        final quantized = (raw / 100000).round() * 100000;
        final us = _clampUs(phase, quantized);
        if (us == timed.durationUs) return;
        widget.onDrag(_withTimed(phase, timed.copyWith(durationUs: us)));
      },
      onChangeEnd: widget.onDragEnd,
      onTapValue: () => unawaited(_typeDuration(phase, timed)),
    );
  }

  static String _label(AppLocalizations l10n, Object preset) =>
      switch (preset) {
        ClipMotion.fade => l10n.animationFade,
        ClipMotion.zoomIn => l10n.animationZoomIn,
        ClipMotion.zoomOut => l10n.animationZoomOut,
        ClipMotion.slideLeft => l10n.animationSlideLeft,
        ClipMotion.slideRight => l10n.animationSlideRight,
        ClipMotion.slideUp => l10n.animationSlideUp,
        ClipMotion.slideDown => l10n.animationSlideDown,
        ClipMotion.spin => l10n.animationSpin,
        ComboMotion.kenBurnsIn => l10n.animationKenBurnsIn,
        ComboMotion.kenBurnsOut => l10n.animationKenBurnsOut,
        ComboMotion.panLeft => l10n.animationPanLeft,
        ComboMotion.panRight => l10n.animationPanRight,
        ComboMotion.panUp => l10n.animationPanUp,
        ComboMotion.panDown => l10n.animationPanDown,
        ComboMotion.rotateDrift => l10n.animationRotateDrift,
        _ => '',
      };
}

/// One preset tile of an animation strip: a duotone glyph over a label,
/// outlined and accent-filled when [selected]. Shared by the clip and text
/// Animation panels.
class AnimationPresetTile extends StatelessWidget {
  /// Creates a tile; [painter] draws the glyph (defaults to the clip motion
  /// glyph of [preset]).
  const new({
    required this.preset,
    required this.label,
    required this.selected,
    required this.onTap,
    this.painter,
    super.key,
  });

  /// A [ClipMotion], a [ComboMotion], or null for None.
  final Object? preset;

  /// Name under the glyph.
  final String label;

  /// Whether this is the active preset.
  final bool selected;

  /// Picks the preset.
  final VoidCallback onTap;

  /// Builds the glyph painter for a foreground color and optional accent
  /// gradient; null uses [MotionGlyphPainter].
  final CustomPainter Function(Color color, Gradient? gradient)? painter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final gradient = selected ? AccentGradient.of(context).linear : null;
    final color = selected ? scheme.onSurface : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.cardRadius),
        child: Container(
          constraints: const BoxConstraints(minWidth: 68, minHeight: 60),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 8,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: selected
                ? scheme.surfaceContainerHigh
                : scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(AppTokens.cardRadius),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CustomPaint(
                size: const Size.square(22),
                painter:
                    painter?.call(color, gradient) ??
                    MotionGlyphPainter(
                      preset: preset,
                      color: color,
                      gradient: gradient,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  fontVariations: [FontVariation.weight(selected ? 700 : 500)],
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small duotone glyph of a motion preset: a frame plus an arrow, nested
/// frames for zooms, a tilted frame for drift.
class MotionGlyphPainter extends CustomPainter {
  /// Creates the painter for [preset] (a [ClipMotion], a [ComboMotion], or
  /// null for None).
  new({required this.preset, required this.color, this.gradient});

  /// The preset drawn.
  final Object? preset;

  /// Stroke color.
  final Color color;

  /// Accent gradient for a selected tile.
  final Gradient? gradient;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(2);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..color = color.withValues(alpha: gradient == null ? 0.22 : 0.35);
    if (gradient case final g?) {
      stroke.shader = g.createShader(rect);
      fill.shader = g.createShader(rect);
    }
    final frame = RRect.fromRectAndRadius(rect, const Radius.circular(3));

    switch (preset) {
      case null:
        final c = rect.center;
        final r = rect.shortestSide / 2;
        canvas
          ..drawCircle(c, r, stroke)
          ..drawLine(
            Offset(c.dx - r * 0.68, c.dy + r * 0.68),
            Offset(c.dx + r * 0.68, c.dy - r * 0.68),
            stroke,
          );
      case ClipMotion.fade:
        canvas
          ..save()
          ..clipRRect(frame)
          ..drawRect(
            Rect.fromLTRB(rect.left, rect.top, rect.center.dx, rect.bottom),
            fill,
          )
          ..restore()
          ..drawRRect(frame, stroke);
      case ClipMotion.zoomIn || ComboMotion.kenBurnsIn:
        _nested(canvas, rect, frame, stroke, fill, grow: true);
      case ClipMotion.zoomOut || ComboMotion.kenBurnsOut:
        _nested(canvas, rect, frame, stroke, fill, grow: false);
      case ClipMotion.slideLeft:
        _arrow(canvas, rect, frame, stroke, dx: -1, dy: 0);
      case ClipMotion.slideRight:
        _arrow(canvas, rect, frame, stroke, dx: 1, dy: 0);
      case ClipMotion.slideUp:
        _arrow(canvas, rect, frame, stroke, dx: 0, dy: -1);
      case ClipMotion.slideDown:
        _arrow(canvas, rect, frame, stroke, dx: 0, dy: 1);
      case ComboMotion.panLeft:
        _arrow(canvas, rect, frame, stroke, dx: -1, dy: 0, filled: fill);
      case ComboMotion.panRight:
        _arrow(canvas, rect, frame, stroke, dx: 1, dy: 0, filled: fill);
      case ComboMotion.panUp:
        _arrow(canvas, rect, frame, stroke, dx: 0, dy: -1, filled: fill);
      case ComboMotion.panDown:
        _arrow(canvas, rect, frame, stroke, dx: 0, dy: 1, filled: fill);
      case ClipMotion.spin:
        final r = rect.shortestSide * 0.36;
        final arc = Rect.fromCircle(center: rect.center, radius: r);
        canvas
          ..drawCircle(rect.center, r * 0.45, fill)
          ..drawArc(arc, -math.pi / 2, math.pi * 1.5, false, stroke);
        final tip = Offset(rect.center.dx - r, rect.center.dy);
        canvas
          ..drawLine(tip, tip.translate(-3, -3), stroke)
          ..drawLine(tip, tip.translate(3, -3), stroke);
      case ComboMotion.rotateDrift:
        canvas
          ..save()
          ..translate(rect.center.dx, rect.center.dy)
          ..rotate(-0.25)
          ..translate(-rect.center.dx, -rect.center.dy)
          ..drawRRect(
            RRect.fromRectAndRadius(rect.deflate(3), const Radius.circular(2)),
            fill,
          )
          ..restore()
          ..drawRRect(frame, stroke);
      case _:
        canvas.drawRRect(frame, stroke);
    }
  }

  void _nested(
    Canvas canvas,
    Rect rect,
    RRect frame,
    Paint stroke,
    Paint fill, {
    required bool grow,
  }) {
    final inner = RRect.fromRectAndRadius(
      rect.deflate(5),
      const Radius.circular(2),
    );
    canvas
      ..drawRRect(grow ? inner : frame, fill)
      ..drawRRect(frame, stroke)
      ..drawRRect(inner, stroke);
  }

  void _arrow(
    Canvas canvas,
    Rect rect,
    RRect frame,
    Paint stroke, {
    required double dx,
    required double dy,
    Paint? filled,
  }) {
    if (filled != null) canvas.drawRRect(frame, filled);
    canvas.drawRRect(frame, stroke);
    final c = rect.center;
    final len = rect.shortestSide * 0.26;
    final tail = Offset(c.dx - dx * len, c.dy - dy * len);
    final tip = Offset(c.dx + dx * len, c.dy + dy * len);
    final head = len * 0.7;
    final perpX = -dy * head * 0.7;
    final perpY = dx * head * 0.7;
    canvas
      ..drawLine(tail, tip, stroke)
      ..drawLine(
        tip,
        Offset(tip.dx - dx * head + perpX, tip.dy - dy * head + perpY),
        stroke,
      )
      ..drawLine(
        tip,
        Offset(tip.dx - dx * head - perpX, tip.dy - dy * head - perpY),
        stroke,
      );
  }

  @override
  bool shouldRepaint(MotionGlyphPainter old) =>
      old.preset != preset || old.color != color || old.gradient != gradient;
}
