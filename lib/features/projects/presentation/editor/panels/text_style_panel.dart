import 'dart:async';

import 'package:cleancut/app/l10n/gen/app_localizations.dart';
import 'package:cleancut/core/theme/accent_gradient.dart';
import 'package:cleancut/core/theme/app_tokens.dart';
import 'package:cleancut/features/projects/domain/model/text_clip.dart';
import 'package:cleancut/features/projects/domain/model/text_font.dart';
import 'package:cleancut/features/projects/domain/model/text_style_preset.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/panel_widgets.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/text_effect_tabs.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/tool_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Filter mode in the Font tab of [TextStylePanel].
enum _FontFilter { all, arabic, latin }

/// Tabs of [TextStylePanel], in display order.
enum _Tab { font, presets, color, stroke, shadow, box, spacing }

/// Text style tool panel: Font (with All / Arabic / Latin filter), Presets
/// (built-in + app-wide saved looks), Color (solid or 2-color gradient) +
/// keyframable Opacity, stacked Strokes and Shadows, background Box, and
/// Spacing / Alignment / Bold-Italic-Underline (Phases 8A + 8B).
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
    this.savedPresets = const [],
    this.onSavePreset,
    this.onDeletePreset,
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

  /// App-wide user-saved presets, newest first.
  final List<TextStylePreset> savedPresets;

  /// Saves a look to the app-wide presets.
  final ValueChanged<TextLook>? onSavePreset;

  /// Deletes saved preset id.
  final ValueChanged<String>? onDeletePreset;

  @override
  State<TextStylePanel> createState() => _TextStylePanelState();
}

class _TextStylePanelState extends State<TextStylePanel> {
  _Tab _tab = _Tab.font;
  late _FontFilter _fontFilter = widget.containsArabic
      ? _FontFilter.arabic
      : _FontFilter.all;

  TextStyleSpec get _style => widget.style;

  TextStyleEdits get _edits => (
    onChanged: widget.onStyleChanged,
    onSet: widget.onStyleSet,
    onDragEnd: widget.onStyleDragEnd,
  );

  bool get _canResetTab => switch (_tab) {
    _Tab.font => _style.fontId != TextFont.defaultId,
    _Tab.presets => false,
    _Tab.color =>
      _style.colorArgb != TextStyleLimits.defaultColorArgb ||
          _style.gradient != null ||
          (widget.opacity - 1.0).abs() > 1e-4,
    _Tab.stroke => _style.strokes.isNotEmpty,
    _Tab.shadow => _style.shadows.isNotEmpty,
    _Tab.box => _style.background != null,
    _Tab.spacing =>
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
      case _Tab.font:
        widget.onStyleSet(_style.copyWith(fontId: TextFont.defaultId));
      case _Tab.presets:
        break;
      case _Tab.color:
        if (_style.colorArgb != TextStyleLimits.defaultColorArgb ||
            _style.gradient != null) {
          widget.onStyleSet(
            _style.copyWith(
              colorArgb: TextStyleLimits.defaultColorArgb,
              gradient: null,
            ),
          );
        }
        if ((widget.opacity - 1.0).abs() > 1e-4) {
          widget.onOpacitySet(1);
        }
      case _Tab.stroke:
        widget.onStyleSet(_style.copyWith(strokes: const []));
      case _Tab.shadow:
        widget.onStyleSet(_style.copyWith(shadows: const []));
      case _Tab.box:
        widget.onStyleSet(_style.copyWith(background: null));
      case _Tab.spacing:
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
        if (v == null || !v.isFinite || v < 0 || v > 100) return null;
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
        if (v == null || !v.isFinite || v < 2 || v > 35) return null;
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
        if (v == null || !v.isFinite || v < -10 || v > 50) return null;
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
            !v.isFinite ||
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
      header: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelTabs(
            labels: [
              for (final tab in _Tab.values)
                switch (tab) {
                  _Tab.font => l10n.textTabFont,
                  _Tab.presets => l10n.textTabPresets,
                  _Tab.color => l10n.textTabColor,
                  _Tab.stroke => l10n.textTabStroke,
                  _Tab.shadow => l10n.textTabShadow,
                  _Tab.box => l10n.textTabBox,
                  _Tab.spacing => l10n.textTabSpacing,
                },
            ],
            selected: _tab.index,
            onSelect: (i) => setState(() => _tab = _Tab.values[i]),
          ),
          const SizedBox(height: 6),
        ],
      ),
      child: switch (_tab) {
        _Tab.font => _buildFontTab(context, l10n),
        _Tab.presets => TextPresetsTab(
          style: _style,
          savedPresets: widget.savedPresets,
          onApply: (look) => widget.onStyleSet(look.applyTo(_style)),
          onSave: widget.onSavePreset,
          onDelete: widget.onDeletePreset,
        ),
        _Tab.color => _buildColorTab(context, l10n),
        _Tab.stroke => TextStrokeTab(style: _style, edits: _edits),
        _Tab.shadow => TextShadowTab(style: _style, edits: _edits),
        _Tab.box => TextBoxTab(style: _style, edits: _edits),
        _Tab.spacing => _buildSpacingTab(context, l10n),
      },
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
                TextChoiceChip(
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
        TextFillSection(style: _style, edits: _edits),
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
