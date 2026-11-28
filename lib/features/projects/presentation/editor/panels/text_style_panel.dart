import 'dart:async';

import 'package:cleancut/app/l10n/gen/app_localizations.dart';
import 'package:cleancut/core/theme/accent_gradient.dart';
import 'package:cleancut/core/theme/app_tokens.dart';
import 'package:cleancut/features/projects/domain/model/text_clip.dart';
import 'package:cleancut/features/projects/domain/model/text_font.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/panel_widgets.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/tool_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Filter mode in the Font tab of [TextStylePanel].
enum _FontFilter { all, arabic, latin }

/// Text style tool panel (Phase 8A): Font (with All / Arabic / Latin filter),
/// Color + keyframable Opacity, and Spacing / Alignment / Bold-Italic-Underline.
class TextStylePanel extends StatefulWidget {
  /// Creates the panel.
  const new({
    required this.style,
    required this.opacity,
    required this.opacityAnimated,
    required this.opacityKeyframeActive,
    required this.containsArabic,
    required this.onStyleChanged,
    required this.onStyleSet,
    required this.onStyleDragEnd,
    required this.onOpacityDrag,
    required this.onOpacitySet,
    required this.onOpacityDragEnd,
    required this.onToggleOpacityKeyframe,
    required this.onClose,
    super.key,
  });

  /// Current text style.
  final TextStyleSpec style;

  /// Editable opacity at the playhead (`0..1`).
  final double opacity;

  /// Whether opacity has keyframes anywhere on the text clip.
  final bool opacityAnimated;

  /// Whether an opacity keyframe sits at the playhead.
  final bool opacityKeyframeActive;

  /// Whether the clip's current text contains Arabic characters (defaults the
  /// font picker preview to Arabic when helpful).
  final bool containsArabic;

  /// Live slider change to [TextStyleSpec] (coalesced).
  final ValueChanged<TextStyleSpec> onStyleChanged;

  /// Discrete one-tap change to [TextStyleSpec] (font, color, toggle, typed).
  final ValueChanged<TextStyleSpec> onStyleSet;

  /// Seals the undo step after a style slider drag ends.
  final VoidCallback onStyleDragEnd;

  /// Live drag update of text opacity (`0..1`).
  final ValueChanged<double> onOpacityDrag;

  /// Discrete opacity update (reset or typed value).
  final ValueChanged<double> onOpacitySet;

  /// Seals the undo step after an opacity drag ends.
  final VoidCallback onOpacityDragEnd;

  /// Toggles an opacity keyframe at the playhead.
  final VoidCallback onToggleOpacityKeyframe;

  /// Closes the panel.
  final VoidCallback onClose;

  @override
  State<TextStylePanel> createState() => _TextStylePanelState();
}

class _TextStylePanelState extends State<TextStylePanel> {
  int _tab = 0;
  late _FontFilter _fontFilter = widget.containsArabic
      ? _FontFilter.arabic
      : _FontFilter.all;

  TextStyleSpec get _style => widget.style;

  bool get _canResetTab => switch (_tab) {
    0 => _style.fontId != TextFont.defaultId,
    1 =>
      _style.colorArgb != TextStyleLimits.defaultColorArgb ||
          (widget.opacity - 1.0).abs() > 1e-4,
    _ =>
      _style.fontSize != TextStyleLimits.defaultFontSize ||
          _style.letterSpacing != 0.0 ||
          _style.lineHeight != TextStyleLimits.defaultLineHeight ||
          _style.alignment != TextAlignment.center ||
          _style.bold ||
          _style.italic ||
          _style.underline,
  };

  void _resetTab() {
    switch (_tab) {
      case 0:
        widget.onStyleSet(_style.copyWith(fontId: TextFont.defaultId));
      case 1:
        if (_style.colorArgb != TextStyleLimits.defaultColorArgb) {
          widget.onStyleSet(
            _style.copyWith(colorArgb: TextStyleLimits.defaultColorArgb),
          );
        }
        if ((widget.opacity - 1.0).abs() > 1e-4) {
          widget.onOpacitySet(1);
        }
      case 2:
        widget.onStyleSet(
          _style.copyWith(
            fontSize: TextStyleLimits.defaultFontSize,
            letterSpacing: 0,
            lineHeight: TextStyleLimits.defaultLineHeight,
            alignment: TextAlignment.center,
            bold: false,
            italic: false,
            underline: false,
          ),
        );
    }
  }

  List<TextFont> get _visibleFonts => switch (_fontFilter) {
    _FontFilter.all => TextFont.all,
    _FontFilter.arabic => TextFont.inCategory(FontCategory.arabic),
    _FontFilter.latin => TextFont.inCategory(FontCategory.latin),
  };

  Future<void> _editOpacity() async {
    final l10n = AppLocalizations.of(context);
    final pct = (widget.opacity * 100).round();
    final value = await showValueDialog(
      context,
      title: l10n.textOpacityLabel,
      label: l10n.valueRangeLabel('0', '100'),
      invalidText: l10n.valueRangeInvalid('0', '100'),
      initialText: '$pct',
      parse: (s) {
        final v = double.tryParse(s);
        if (v == null || v < 0 || v > 100) return null;
        return v / 100;
      },
    );
    if (value != null && mounted) widget.onOpacitySet(value);
  }

  Future<void> _editFontSize() async {
    final l10n = AppLocalizations.of(context);
    final display = (_style.fontSize * 100).round();
    final value = await showValueDialog(
      context,
      title: l10n.textSizeLabel,
      label: l10n.textSizeLabel,
      invalidText: l10n.textSizeInvalid,
      initialText: '$display',
      parse: (s) {
        final v = double.tryParse(s);
        if (v == null || v < 2 || v > 35) return null;
        return v / 100;
      },
    );
    if (value != null && mounted) {
      widget.onStyleSet(_style.copyWith(fontSize: value));
    }
  }

  Future<void> _editLetterSpacing() async {
    final l10n = AppLocalizations.of(context);
    final display = (_style.letterSpacing * 100).round();
    final value = await showValueDialog(
      context,
      title: l10n.textLetterSpacingLabel,
      label: l10n.textLetterSpacingLabel,
      invalidText: l10n.textLetterSpacingInvalid,
      initialText: '$display',
      parse: (s) {
        final v = double.tryParse(s);
        if (v == null || v < -10 || v > 50) return null;
        return v / 100;
      },
    );
    if (value != null && mounted) {
      widget.onStyleSet(_style.copyWith(letterSpacing: value));
    }
  }

  Future<void> _editLineHeight() async {
    final l10n = AppLocalizations.of(context);
    final value = await showValueDialog(
      context,
      title: l10n.textLineHeightLabel,
      label: l10n.textLineHeightLabel,
      invalidText: l10n.textLineHeightInvalid,
      initialText: _style.lineHeight.toStringAsFixed(1),
      parse: (s) {
        final v = double.tryParse(s);
        if (v == null ||
            v < TextStyleLimits.minLineHeight ||
            v > TextStyleLimits.maxLineHeight) {
          return null;
        }
        return v;
      },
    );
    if (value != null && mounted) {
      widget.onStyleSet(_style.copyWith(lineHeight: value));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ToolPanel(
      title: l10n.textStyleTitle,
      onClose: widget.onClose,
      onReset: _canResetTab ? _resetTab : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelTabs(
            labels: [l10n.textTabFont, l10n.textTabColor, l10n.textTabSpacing],
            selected: _tab,
            onSelect: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: 6),
          switch (_tab) {
            0 => _buildFontTab(context, l10n),
            1 => _buildColorTab(context, l10n),
            _ => _buildSpacingTab(context, l10n),
          },
        ],
      ),
    );
  }

  Widget _buildFontTab(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final gradient = AccentGradient.of(context).linear;
    final fonts = _visibleFonts;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
          child: Row(
            children: [
              for (final (filter, label) in [
                (_FontFilter.all, l10n.textFontFilterAll),
                (_FontFilter.arabic, l10n.textFontFilterArabic),
                (_FontFilter.latin, l10n.textFontFilterLatin),
              ]) ...[
                _FilterChipButton(
                  label: label,
                  selected: _fontFilter == filter,
                  onTap: () => setState(() => _fontFilter = filter),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 68,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
            itemCount: fonts.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final font = fonts[index];
              final selected = font.id == _style.fontId;
              final sample = font.supportsArabic ? 'أبجد' : 'Aa';
              return Semantics(
                button: true,
                selected: selected,
                label: font.displayName,
                child: InkWell(
                  key: ValueKey(('textFont', font.id)),
                  borderRadius: BorderRadius.circular(AppTokens.cardRadius),
                  onTap: () {
                    unawaited(HapticFeedback.selectionClick());
                    widget.onStyleSet(_style.copyWith(fontId: font.id));
                  },
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 82),
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(AppTokens.cardRadius),
                      border: selected
                          ? Border.all(color: scheme.primary, width: 1.6)
                          : Border.all(color: scheme.outlineVariant),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (selected)
                          ShaderMask(
                            blendMode: BlendMode.srcIn,
                            shaderCallback: gradient.createShader,
                            child: Text(
                              sample,
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: font.flutterFamily,
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                fontVariations: font.isVariable
                                    ? const [FontVariation.weight(500)]
                                    : null,
                                color: scheme.onSurface,
                              ),
                            ),
                          )
                        else
                          Text(
                            sample,
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: font.flutterFamily,
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              fontVariations: font.isVariable
                                  ? const [FontVariation.weight(500)]
                                  : null,
                              color: scheme.onSurface,
                            ),
                          ),
                        const SizedBox(height: 2),
                        Text(
                          font.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10,
                            color: selected
                                ? scheme.onSurface
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildColorTab(BuildContext context, AppLocalizations l10n) {
    final pct = (widget.opacity * 100).round();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColorSwatchRow(
          selectedArgb: _style.colorArgb,
          onSelect: (argb) {
            unawaited(HapticFeedback.selectionClick());
            widget.onStyleSet(_style.copyWith(colorArgb: argb));
          },
        ),
        const SizedBox(height: 4),
        GradientSliderRow(
          label: l10n.textOpacityLabel,
          valueText: l10n.percentValue(pct),
          position: widget.opacity.clamp(0.0, 1.0),
          snapPositions: const [1],
          onChanged: widget.onOpacityDrag,
          onChangeEnd: widget.onOpacityDragEnd,
          onTapValue: () => unawaited(_editOpacity()),
          trailing: KeyframeToggleButton(
            active: widget.opacityKeyframeActive,
            animated: widget.opacityAnimated,
            tooltip: widget.opacityKeyframeActive
                ? l10n.keyframeRemove(l10n.textOpacityLabel)
                : l10n.keyframeAdd(l10n.textOpacityLabel),
            onPressed: widget.onToggleOpacityKeyframe,
          ),
        ),
      ],
    );
  }

  Widget _buildSpacingTab(BuildContext context, AppLocalizations l10n) {
    const sizeRange = TextStyleLimits.maxFontSize - TextStyleLimits.minFontSize;
    final sizePos =
        ((_style.fontSize - TextStyleLimits.minFontSize) / sizeRange).clamp(
          0.0,
          1.0,
        );
    const defaultSizeSnap =
        (TextStyleLimits.defaultFontSize - TextStyleLimits.minFontSize) /
        sizeRange;

    const letterRange =
        TextStyleLimits.maxLetterSpacing - TextStyleLimits.minLetterSpacing;
    final letterPos =
        ((_style.letterSpacing - TextStyleLimits.minLetterSpacing) /
                letterRange)
            .clamp(0.0, 1.0);
    const zeroLetterSnap =
        (0.0 - TextStyleLimits.minLetterSpacing) / letterRange;

    const lineRange =
        TextStyleLimits.maxLineHeight - TextStyleLimits.minLineHeight;
    final linePos =
        ((_style.lineHeight - TextStyleLimits.minLineHeight) / lineRange).clamp(
          0.0,
          1.0,
        );
    const defaultLineSnap =
        (TextStyleLimits.defaultLineHeight - TextStyleLimits.minLineHeight) /
        lineRange;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _ToggleIconButton(
                  key: const ValueKey('textBoldToggle'),
                  tooltip: l10n.textBold,
                  selected: _style.bold,
                  onTap: () {
                    unawaited(HapticFeedback.selectionClick());
                    widget.onStyleSet(_style.copyWith(bold: !_style.bold));
                  },
                  child: const Icon(Icons.format_bold, size: 20),
                ),
                const SizedBox(width: 6),
                _ToggleIconButton(
                  key: const ValueKey('textItalicToggle'),
                  tooltip: l10n.textItalic,
                  selected: _style.italic,
                  onTap: () {
                    unawaited(HapticFeedback.selectionClick());
                    widget.onStyleSet(_style.copyWith(italic: !_style.italic));
                  },
                  child: const Icon(Icons.format_italic, size: 20),
                ),
                const SizedBox(width: 6),
                _ToggleIconButton(
                  key: const ValueKey('textUnderlineToggle'),
                  tooltip: l10n.textUnderline,
                  selected: _style.underline,
                  onTap: () {
                    unawaited(HapticFeedback.selectionClick());
                    widget.onStyleSet(
                      _style.copyWith(underline: !_style.underline),
                    );
                  },
                  child: const Icon(Icons.format_underlined, size: 20),
                ),
                const SizedBox(width: 14),
                for (final (align, icon, label) in [
                  (
                    TextAlignment.left,
                    Icons.format_align_left,
                    l10n.textAlignLeft,
                  ),
                  (
                    TextAlignment.center,
                    Icons.format_align_center,
                    l10n.textAlignCenter,
                  ),
                  (
                    TextAlignment.right,
                    Icons.format_align_right,
                    l10n.textAlignRight,
                  ),
                ]) ...[
                  _ToggleIconButton(
                    key: ValueKey(('textAlign', align.name)),
                    tooltip: label,
                    selected: _style.alignment == align,
                    onTap: () {
                      unawaited(HapticFeedback.selectionClick());
                      widget.onStyleSet(_style.copyWith(alignment: align));
                    },
                    child: Icon(icon, size: 20),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
        ),
        GradientSliderRow(
          label: l10n.textSizeLabel,
          valueText: l10n.textSizeValue('${(_style.fontSize * 100).round()}'),
          position: sizePos,
          snapPositions: const [defaultSizeSnap],
          onChanged: (p) => widget.onStyleChanged(
            _style.copyWith(
              fontSize: TextStyleLimits.minFontSize + p * sizeRange,
            ),
          ),
          onChangeEnd: widget.onStyleDragEnd,
          onTapValue: () => unawaited(_editFontSize()),
        ),
        GradientSliderRow(
          label: l10n.textLetterSpacingLabel,
          valueText: l10n.textLetterSpacingValue(
            '${(_style.letterSpacing * 100).round()}',
          ),
          position: letterPos,
          snapPositions: const [zeroLetterSnap],
          onChanged: (p) => widget.onStyleChanged(
            _style.copyWith(
              letterSpacing: TextStyleLimits.minLetterSpacing + p * letterRange,
            ),
          ),
          onChangeEnd: widget.onStyleDragEnd,
          onTapValue: () => unawaited(_editLetterSpacing()),
        ),
        GradientSliderRow(
          label: l10n.textLineHeightLabel,
          valueText: l10n.textLineHeightValue(
            _style.lineHeight.toStringAsFixed(1),
          ),
          position: linePos,
          snapPositions: const [defaultLineSnap],
          onChanged: (p) => widget.onStyleChanged(
            _style.copyWith(
              lineHeight: TextStyleLimits.minLineHeight + p * lineRange,
            ),
          ),
          onChangeEnd: widget.onStyleDragEnd,
          onTapValue: () => unawaited(_editLineHeight()),
        ),
      ],
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const new({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Center(
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? scheme.primary.withValues(alpha: 0.18)
                    : scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? scheme.primary : scheme.outlineVariant,
                ),
              ),
              child: Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 11,
                  color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  fontVariations: [FontVariation.weight(selected ? 700 : 500)],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToggleIconButton extends StatelessWidget {
  const new({
    required this.tooltip,
    required this.selected,
    required this.onTap,
    required this.child,
    super.key,
  });

  final String tooltip;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        toggled: selected,
        label: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox.square(
            dimension: 48,
            child: Center(
              child: Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? scheme.primary.withValues(alpha: 0.22)
                      : scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected ? scheme.primary : scheme.outlineVariant,
                  ),
                ),
                child: IconTheme(
                  data: IconThemeData(
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
