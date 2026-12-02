import 'dart:async';
import 'dart:math' as math;

import 'package:cleancut/app/l10n/gen/app_localizations.dart';
import 'package:cleancut/features/projects/domain/model/clip_animation.dart';
import 'package:cleancut/features/projects/domain/model/text_animation.dart';
import 'package:cleancut/features/projects/domain/model/time.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/animation_panel.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/panel_widgets.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/tool_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// CapCut-style text animation panel (Phase 8C): `In | Out | Loop` tabs, a
/// strip of preset tiles (`None` first; block motions, then reveals such as
/// Typewriter), and a footer slider: In / Out duration (`0.1 s` up to what
/// the other phase leaves) or the Loop cycle length. Every slider has
/// tap-to-type and a haptic tick at its default.
class TextAnimationPanel extends StatefulWidget {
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

  /// The text clip's current animation.
  final TextAnimation animation;

  /// The text clip's timeline length.
  final int clipDurationUs;

  /// Discrete edits: preset taps, typed values, Reset.
  final ValueChanged<TextAnimation> onSet;

  /// Live slider drags (coalesced).
  final ValueChanged<TextAnimation> onDrag;

  /// Ends a slider drag (seals the undo step).
  final VoidCallback onDragEnd;

  /// Plays [TextAnimationPhase]'s part of the clip after a preset tap.
  final ValueChanged<TextAnimationPhase>? onPreview;

  /// Closes the panel.
  final VoidCallback onClose;

  @override
  State<TextAnimationPanel> createState() => _TextAnimationPanelState();
}

class _TextAnimationPanelState extends State<TextAnimationPanel> {
  // Ephemeral tab state: opens on Loop when one is set, else on In (or Out
  // when only Out is set).
  late TextAnimationPhase _phase = widget.animation.loop != null
      ? TextAnimationPhase.loop
      : (widget.animation.intro == null && widget.animation.outro != null
            ? TextAnimationPhase.outro
            : TextAnimationPhase.intro);

  TextTimedMotion? _timed(TextAnimationPhase phase) => switch (phase) {
    TextAnimationPhase.intro => widget.animation.intro,
    TextAnimationPhase.outro => widget.animation.outro,
    TextAnimationPhase.loop => null,
  };

  ({int intro, int outro}) get _played =>
      widget.animation.playedDurations(widget.clipDurationUs);

  /// Played length of the opposite phase, so a trimmed clip whose stored
  /// In + Out exceed `widget.clipDurationUs` never deadlocks both sliders.
  int _otherPlayedUs(TextAnimationPhase phase) {
    final played = _played;
    return switch (phase) {
      TextAnimationPhase.intro => played.outro,
      TextAnimationPhase.outro => played.intro,
      TextAnimationPhase.loop => 0,
    };
  }

  /// Longest length [phase] may take: the clip minus the other phase's played
  /// length.
  int _maxUs(TextAnimationPhase phase) => math.max(
    AnimationLimits.minDurationUs,
    widget.clipDurationUs - _otherPlayedUs(phase),
  );

  int _clampUs(TextAnimationPhase phase, int us) =>
      us.clamp(AnimationLimits.minDurationUs, _maxUs(phase));

  /// Replaces [phase] with [motion], keeping the other phase within both its
  /// played length and whatever room remains so edits on a trimmed or
  /// full-length clip match the slider readout without jumping.
  TextAnimation _withTimed(TextAnimationPhase phase, TextTimedMotion? motion) {
    final base = switch (phase) {
      TextAnimationPhase.intro => widget.animation.withIntro(motion),
      TextAnimationPhase.outro => widget.animation.withOutro(motion),
      TextAnimationPhase.loop => widget.animation,
    };
    if (motion == null || phase == TextAnimationPhase.loop) return base;
    final other = phase == TextAnimationPhase.intro ? base.outro : base.intro;
    if (other == null) return base;
    final room = widget.clipDurationUs - motion.durationUs;
    final targetOther = math.min(
      _otherPlayedUs(phase),
      math.max(AnimationLimits.minDurationUs, room),
    );
    if (other.durationUs <= targetOther) return base;
    final capped = other.copyWith(
      durationUs: math.max(AnimationLimits.minDurationUs, targetOther),
    );
    return phase == TextAnimationPhase.intro
        ? base.withOutro(capped)
        : base.withIntro(capped);
  }

  void _select(TextAnimationPhase phase, Object? preset) {
    unawaited(HapticFeedback.selectionClick());
    final TextAnimation next;
    if (phase == TextAnimationPhase.loop) {
      final loop = preset as TextLoop?;
      next = widget.animation.withLoop(
        loop == null
            ? null
            : TextLoopMotion(
                motion: loop,
                periodUs:
                    widget.animation.loop?.periodUs ??
                    TextAnimationLimits.defaultLoopPeriodUs,
              ),
      );
    } else {
      final motion = preset as TextMotion?;
      final current = _timed(phase);
      final played = _played;
      final currentPlayed = phase == TextAnimationPhase.intro
          ? played.intro
          : played.outro;
      // Keep a length the user chose; a fresh pick (or a switch between
      // block and reveal kinds) starts at the motion's own default.
      final keep =
          current != null && current.motion.isReveal == motion?.isReveal;
      final desired = motion == null
          ? 0
          : (keep ? currentPlayed : motion.defaultDurationUs);
      // If the opposite phase fills the whole clip, share half the clip
      // instead of pinning the newly picked phase to 0.1 s.
      final remaining = widget.clipDurationUs - _otherPlayedUs(phase);
      final cap = current == null && remaining < AnimationLimits.minDurationUs
          ? math.max(AnimationLimits.minDurationUs, widget.clipDurationUs ~/ 2)
          : _maxUs(phase);
      next = _withTimed(
        phase,
        motion == null
            ? null
            : TextTimedMotion(
                motion: motion,
                durationUs: desired.clamp(AnimationLimits.minDurationUs, cap),
              ),
      );
    }
    widget.onSet(next);
    if (preset != null) widget.onPreview?.call(phase);
  }

  Future<double?> _typeSeconds(
    String title,
    double minSec,
    double maxSec,
    double current,
  ) {
    final l10n = AppLocalizations.of(context);
    final minText = minSec.toStringAsFixed(1);
    final maxText = maxSec.toStringAsFixed(1);
    // Accept exactly the range the label shows (rounded to 0.1 s): a clip of
    // 2.4987 s reads "0.1 to 2.5", so typing 2.5 must work; callers clamp.
    final lo = double.parse(minText);
    final hi = double.parse(maxText);
    return showValueDialog(
      context,
      title: title,
      label: l10n.valueRangeLabel(minText, maxText),
      invalidText: l10n.valueRangeInvalid(minText, maxText),
      initialText: current.toStringAsFixed(1),
      parse: (text) {
        final v = double.tryParse(text.replaceAll('−', '-'));
        if (v == null || !(v >= lo - 1e-6 && v <= hi + 1e-6)) {
          return null;
        }
        return v;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final phase = _phase;
    final timed = _timed(phase);
    final List<Object> presets = phase == TextAnimationPhase.loop
        ? TextLoop.values
        : TextMotion.values;
    final Object? active = switch (phase) {
      TextAnimationPhase.intro => widget.animation.intro?.motion,
      TextAnimationPhase.outro => widget.animation.outro?.motion,
      TextAnimationPhase.loop => widget.animation.loop?.motion,
    };

    return ToolPanel(
      title: l10n.toolAnimation,
      onClose: widget.onClose,
      onReset: widget.animation.isNone
          ? null
          : () => widget.onSet(TextAnimation.none),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelTabs(
            labels: [
              l10n.animationTabIn,
              l10n.animationTabOut,
              l10n.animationTabLoop,
            ],
            selected: phase.index,
            onSelect: (i) =>
                setState(() => _phase = TextAnimationPhase.values[i]),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 70,
            child: ListView(
              key: ValueKey(('textAnimationStrip', phase)),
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
                    painter: (color, gradient) =>
                        textMotionGlyph(p, color, gradient),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          // One height in every tab and preset state, so picking a preset or
          // switching tabs never resizes the panel (same as AnimationPanel).
          ConstrainedBox(
            key: const ValueKey('textAnimationPanelFooter'),
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: switch ((phase, widget.animation.loop)) {
                (TextAnimationPhase.loop, final TextLoopMotion loop) =>
                  _loopSlider(context, loop),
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
    TextAnimationPhase phase,
    TextTimedMotion timed,
  ) {
    final l10n = AppLocalizations.of(context);
    const minUs = AnimationLimits.minDurationUs;
    final maxUs = _maxUs(phase);
    final played = _played;
    final playedUs = phase == TextAnimationPhase.intro
        ? played.intro
        : played.outro;
    final currentUs = _clampUs(phase, playedUs);
    final defaultUs = timed.motion.defaultDurationUs;
    return _secondsSlider(
      label: l10n.animationDuration,
      minUs: minUs,
      maxUs: maxUs,
      currentUs: currentUs,
      defaultUs: defaultUs,
      onDrag: (us) {
        final next = _withTimed(phase, timed.copyWith(durationUs: us));
        if (next == widget.animation) return;
        widget.onDrag(next);
      },
      onTyped: (us) =>
          widget.onSet(_withTimed(phase, timed.copyWith(durationUs: us))),
    );
  }

  Widget _loopSlider(BuildContext context, TextLoopMotion loop) {
    final l10n = AppLocalizations.of(context);
    return _secondsSlider(
      label: l10n.animationLoopCycle,
      minUs: TextAnimationLimits.minLoopPeriodUs,
      maxUs: TextAnimationLimits.maxLoopPeriodUs,
      currentUs: TextAnimationLimits.clampLoopPeriod(loop.periodUs),
      defaultUs: TextAnimationLimits.defaultLoopPeriodUs,
      onDrag: (us) {
        if (us == loop.periodUs) return;
        widget.onDrag(widget.animation.withLoop(loop.copyWith(periodUs: us)));
      },
      onTyped: (us) =>
          widget.onSet(widget.animation.withLoop(loop.copyWith(periodUs: us))),
    );
  }

  /// A 0.1 s-step slider over `[minUs, maxUs]` with a snap at [defaultUs].
  Widget _secondsSlider({
    required String label,
    required int minUs,
    required int maxUs,
    required int currentUs,
    required int defaultUs,
    required ValueChanged<int> onDrag,
    required ValueChanged<int> onTyped,
  }) {
    final l10n = AppLocalizations.of(context);
    final span = maxUs - minUs;
    final position = span <= 0
        ? 1.0
        : ((currentUs - minUs) / span).clamp(0.0, 1.0);
    final snaps = [
      if (span > 0 && defaultUs >= minUs && defaultUs <= maxUs)
        (defaultUs - minUs) / span,
    ];
    final secText = (currentUs / Micros.perSecond).toStringAsFixed(1);
    return GradientSliderRow(
      label: label,
      valueText: l10n.animationDurationValue(secText),
      position: position,
      snapPositions: snaps,
      onChanged: (p) {
        if (span <= 0) return;
        // Quantize to 0.1 s steps so the slider and readout stay crisp.
        final raw = minUs + (p * span).round();
        final quantized = (raw / 100000).round() * 100000;
        onDrag(quantized.clamp(minUs, maxUs));
      },
      onChangeEnd: widget.onDragEnd,
      onTapValue: () => unawaited(() async {
        final typed = await _typeSeconds(
          label,
          minUs / Micros.perSecond,
          maxUs / Micros.perSecond,
          currentUs / Micros.perSecond,
        );
        if (typed == null || !mounted) return;
        onTyped((typed * Micros.perSecond).round().clamp(minUs, maxUs));
      }()),
    );
  }

  static String _label(AppLocalizations l10n, Object preset) =>
      switch (preset) {
        TextMotion.fade => l10n.animationFade,
        TextMotion.zoomIn => l10n.animationZoomIn,
        TextMotion.zoomOut => l10n.animationZoomOut,
        TextMotion.slideLeft => l10n.animationSlideLeft,
        TextMotion.slideRight => l10n.animationSlideRight,
        TextMotion.slideUp => l10n.animationSlideUp,
        TextMotion.slideDown => l10n.animationSlideDown,
        TextMotion.spin => l10n.animationSpin,
        TextMotion.bounce => l10n.animationBounce,
        TextMotion.pop => l10n.animationPop,
        TextMotion.typewriter => l10n.animationTypewriter,
        TextMotion.letterFade => l10n.animationLetterFade,
        TextMotion.wordByWord => l10n.animationWordByWord,
        TextMotion.wipe => l10n.animationWipe,
        TextLoop.pulse => l10n.animationPulse,
        TextLoop.swing => l10n.animationSwing,
        TextLoop.float => l10n.animationFloat,
        TextLoop.shake => l10n.animationShake,
        TextLoop.flicker => l10n.animationFlicker,
        TextLoop.heartbeat => l10n.animationHeartbeat,
        _ => '',
      };
}

/// The glyph painter of a text [preset]: block motions shared with clips use
/// the clip glyph; the rest get a text glyph.
CustomPainter textMotionGlyph(Object preset, Color color, Gradient? gradient) {
  final shared = switch (preset) {
    TextMotion.fade => ClipMotion.fade,
    TextMotion.zoomIn => ClipMotion.zoomIn,
    TextMotion.zoomOut => ClipMotion.zoomOut,
    TextMotion.slideLeft => ClipMotion.slideLeft,
    TextMotion.slideRight => ClipMotion.slideRight,
    TextMotion.slideUp => ClipMotion.slideUp,
    TextMotion.slideDown => ClipMotion.slideDown,
    TextMotion.spin => ClipMotion.spin,
    _ => null,
  };
  if (shared != null) {
    return MotionGlyphPainter(preset: shared, color: color, gradient: gradient);
  }
  return _TextGlyphPainter(preset: preset, color: color, gradient: gradient);
}

/// Duotone glyphs for text-only presets: bars standing for letters or words
/// (some dimmed to show a reveal in progress), plus a small motion mark.
class _TextGlyphPainter extends CustomPainter {
  new({required this.preset, required this.color, this.gradient});

  final Object preset;
  final Color color;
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
    final solid = Paint()..color = color;
    final dim = Paint()
      ..color = color.withValues(alpha: gradient == null ? 0.22 : 0.35);
    if (gradient case final g?) {
      stroke.shader = g.createShader(rect);
      solid.shader = g.createShader(rect);
    }
    final c = rect.center;
    final w = rect.width;
    final h = rect.height;

    // Letter bars across the middle: [lit] of [count] drawn solid.
    void letters(int count, int lit, {double fade = 1}) {
      final gap = w * 0.08;
      final barW = (w - gap * (count - 1)) / count;
      for (var i = 0; i < count; i++) {
        final left = rect.left + i * (barW + gap);
        final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, c.dy - h * 0.18, barW, h * 0.36),
          const Radius.circular(1.5),
        );
        final paint = i < lit
            ? solid
            : (i == lit && fade < 1
                  ? (Paint()..color = color.withValues(alpha: fade))
                  : dim);
        canvas.drawRRect(r, paint);
      }
    }

    switch (preset) {
      case TextMotion.typewriter:
        letters(4, 2);
        final x = rect.left + w * 0.52;
        canvas.drawLine(
          Offset(x, c.dy - h * 0.32),
          Offset(x, c.dy + h * 0.32),
          stroke,
        );
      case TextMotion.letterFade:
        letters(4, 2, fade: 0.55);
      case TextMotion.wordByWord:
        letters(2, 1);
      case TextMotion.wipe:
        canvas
          ..save()
          ..clipRect(Rect.fromLTRB(rect.left, rect.top, c.dx, rect.bottom));
        letters(4, 4);
        canvas
          ..restore()
          ..save()
          ..clipRect(Rect.fromLTRB(c.dx, rect.top, rect.right, rect.bottom));
        letters(4, 0);
        canvas
          ..restore()
          ..drawLine(Offset(c.dx, rect.top), Offset(c.dx, rect.bottom), stroke);
      case TextMotion.bounce:
        canvas
          ..drawCircle(Offset(c.dx, rect.top + h * 0.3), h * 0.16, solid)
          ..drawLine(
            Offset(rect.left, rect.bottom - 1),
            Offset(rect.right, rect.bottom - 1),
            stroke,
          )
          ..drawArc(
            Rect.fromCenter(
              center: Offset(c.dx, rect.bottom - h * 0.2),
              width: w * 0.6,
              height: h * 0.3,
            ),
            math.pi,
            math.pi,
            false,
            stroke,
          );
      case TextMotion.pop:
        canvas.drawCircle(c, h * 0.2, solid);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          final d = Offset(math.cos(a), math.sin(a));
          canvas.drawLine(c + d * h * 0.32, c + d * h * 0.46, stroke);
        }
      case TextLoop.pulse:
        canvas
          ..drawCircle(c, h * 0.2, solid)
          ..drawCircle(c, h * 0.42, stroke);
      case TextLoop.swing:
        letters(3, 3);
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: h * 0.46),
          math.pi * 1.2,
          math.pi * 0.6,
          false,
          stroke,
        );
      case TextLoop.float:
        letters(3, 3);
        canvas
          ..drawLine(
            Offset(c.dx, rect.top),
            Offset(c.dx, rect.top + h * 0.2),
            stroke,
          )
          ..drawLine(
            Offset(c.dx, rect.bottom - h * 0.2),
            Offset(c.dx, rect.bottom),
            stroke,
          );
      case TextLoop.shake:
        final path = Path()..moveTo(rect.left, c.dy);
        for (var i = 1; i <= 6; i++) {
          path.lineTo(
            rect.left + w * i / 6,
            c.dy + (i.isOdd ? -h * 0.25 : h * 0.25),
          );
        }
        canvas.drawPath(path, stroke);
      case TextLoop.flicker:
        letters(3, 3);
        canvas.drawRect(
          Rect.fromLTRB(rect.left, rect.top, rect.right, c.dy - h * 0.25),
          dim,
        );
      case TextLoop.heartbeat:
        final path = Path()
          ..moveTo(rect.left, c.dy)
          ..lineTo(rect.left + w * 0.3, c.dy)
          ..lineTo(rect.left + w * 0.42, rect.top + h * 0.1)
          ..lineTo(rect.left + w * 0.56, rect.bottom - h * 0.1)
          ..lineTo(rect.left + w * 0.68, c.dy)
          ..lineTo(rect.right, c.dy);
        canvas.drawPath(path, stroke);
      case _:
        letters(3, 3);
    }
  }

  @override
  bool shouldRepaint(_TextGlyphPainter old) =>
      old.preset != preset || old.color != color || old.gradient != gradient;
}
