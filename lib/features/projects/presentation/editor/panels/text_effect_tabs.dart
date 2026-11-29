import 'dart:async';

import 'package:cleancut/app/l10n/gen/app_localizations.dart';
import 'package:cleancut/core/theme/app_tokens.dart';
import 'package:cleancut/features/projects/domain/model/text_clip.dart';
import 'package:cleancut/features/projects/domain/model/text_effects.dart';
import 'package:cleancut/features/projects/domain/model/text_style_preset.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/panel_widgets.dart';
import 'package:cleancut/features/projects/presentation/editor/panels/text_look_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Style edit callbacks shared by the Phase 8B text style tabs.
///
/// `onChanged` is a live (coalesced) slider update, `onSet` a one-tap edit
/// (its own undo step), and `onDragEnd` seals a slider drag.
typedef TextStyleEdits = ({
  ValueChanged<TextStyleSpec> onChanged,
  ValueChanged<TextStyleSpec> onSet,
  VoidCallback onDragEnd,
});

/// Opaque swatch color of [argb] (drops its alpha), for swatch selection.
int _opaque(int argb) => 0xFF000000 | (argb & 0x00FFFFFF);

/// [argb]'s alpha as `0..1`.
double _alphaOf(int argb) => ((argb >>> 24) & 0xFF) / 255;

/// [argb] with alpha [alpha] (`0..1`).
int _withAlpha(int argb, double alpha) =>
    ((alpha.clamp(0.0, 1.0) * 255).round() << 24) | (argb & 0x00FFFFFF);

/// [rgb]'s color with the alpha of [alphaFrom].
int _keepAlpha(int rgb, int alphaFrom) =>
    (alphaFrom & 0xFF000000) | (rgb & 0x00FFFFFF);

List<T> _replaced<T>(List<T> list, int index, T value) => [
  ...list.take(index),
  value,
  ...list.skip(index + 1),
];

List<T> _removed<T>(List<T> list, int index) => [
  for (final (i, v) in list.indexed)
    if (i != index) v,
];

/// A slider over `[min, max]` whose value is shown and typed as an integer
/// `value * scale` (e.g. a fraction of the font size as 0–30).
class _ScaledSliderRow extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.defaultValue,
    required this.onChanged,
    required this.onSet,
    required this.onDragEnd,
    this.scale = 100,
    this.format,
    this.snaps = const [],
    super.key,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final double defaultValue;
  final double scale;
  final String Function(int shown)? format;
  final List<double> snaps;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onSet;
  final VoidCallback onDragEnd;

  double _pos(double v) => ((v - min) / (max - min)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shown = (value * scale).round();
    final lo = (min * scale).round();
    final hi = (max * scale).round();
    return GradientSliderRow(
      label: label,
      valueText: format?.call(shown) ?? '$shown',
      position: _pos(value),
      snapPositions: [_pos(defaultValue), for (final s in snaps) _pos(s)],
      onChanged: (p) => onChanged(min + p * (max - min)),
      onChangeEnd: onDragEnd,
      onTapValue: () => unawaited(() async {
        final typed = await showValueDialog(
          context,
          title: label,
          label: l10n.valueRangeLabel('$lo', '$hi'),
          invalidText: l10n.valueRangeInvalid('$lo', '$hi'),
          initialText: '$shown',
          parse: (s) {
            final v = double.tryParse(s);
            if (v == null || !v.isFinite || v < lo || v > hi) return null;
            return v / scale;
          },
        );
        if (typed != null && context.mounted) onSet(typed);
      }()),
    );
  }
}

/// A row of numbered layer chips with add and remove buttons, for stacked
/// strokes and shadows.
class _LayerChips extends StatelessWidget {
  const new({
    required this.count,
    required this.selected,
    required this.layerLabel,
    required this.addLabel,
    required this.removeLabel,
    required this.onSelect,
    required this.onAdd,
    required this.onRemove,
    required this.keyPrefix,
  });

  final int count;
  final int selected;
  final String Function(int index) layerLabel;
  final String addLabel;
  final String removeLabel;
  final ValueChanged<int> onSelect;
  final VoidCallback? onAdd;
  final VoidCallback? onRemove;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < count; i++)
                    Semantics(
                      button: true,
                      selected: i == selected,
                      label: layerLabel(i + 1),
                      child: InkWell(
                        key: ValueKey(('${keyPrefix}Layer', i)),
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => onSelect(i),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == selected
                                    ? scheme.primary.withValues(alpha: 0.22)
                                    : scheme.surfaceContainerHigh,
                                border: Border.all(
                                  color: i == selected
                                      ? scheme.primary
                                      : scheme.outlineVariant,
                                ),
                              ),
                              child: ExcludeSemantics(
                                child: Text(
                                  '${i + 1}',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: i == selected
                                        ? scheme.onSurface
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            key: ValueKey('${keyPrefix}Add'),
            tooltip: addLabel,
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
          ),
          IconButton(
            key: ValueKey('${keyPrefix}Remove'),
            tooltip: removeLabel,
            onPressed: onRemove,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
    );
  }
}

/// A full-width "add" button shown while a tab has no layer yet.
class _AddLayerButton extends StatelessWidget {
  const new({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.symmetric(horizontal: 20, vertical: 8),
    child: OutlinedButton.icon(
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      onPressed: onTap,
      icon: const Icon(Icons.add_rounded),
      label: Text(label),
    ),
  );
}

/// Stroke tab: stacked outline rings (innermost first), each with a color
/// and width.
class TextStrokeTab extends StatefulWidget {
  /// Creates the tab.
  const new({required this.style, required this.edits, super.key});

  /// Current style.
  final TextStyleSpec style;

  /// Edit callbacks.
  final TextStyleEdits edits;

  @override
  State<TextStrokeTab> createState() => _TextStrokeTabState();
}

class _TextStrokeTabState extends State<TextStrokeTab> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = widget.style;
    final strokes = style.strokes;
    final edits = widget.edits;
    void add() {
      unawaited(HapticFeedback.selectionClick());
      // A new ring defaults to white around a dark first ring and vice versa.
      final color = strokes.isEmpty || strokes.last.colorArgb != 0xFF000000
          ? TextEffectLimits.defaultStrokeArgb
          : 0xFFFFFFFF;
      edits.onSet(
        style.copyWith(
          strokes: [
            ...strokes,
            TextStroke(colorArgb: color),
          ],
        ),
      );
      setState(() => _selected = strokes.length);
    }

    if (strokes.isEmpty) {
      return _AddLayerButton(
        key: const ValueKey('textStrokeAddFirst'),
        label: l10n.textAddStroke,
        onTap: add,
      );
    }
    final index = _selected.clamp(0, strokes.length - 1);
    final stroke = strokes[index];
    void setStroke(TextStroke next, {required bool live}) {
      final updated = style.copyWith(strokes: _replaced(strokes, index, next));
      live ? edits.onChanged(updated) : edits.onSet(updated);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LayerChips(
          keyPrefix: 'textStroke',
          count: strokes.length,
          selected: index,
          layerLabel: l10n.textStrokeLayer,
          addLabel: l10n.textAddStroke,
          removeLabel: l10n.textRemoveLayer,
          onSelect: (i) => setState(() => _selected = i),
          onAdd: strokes.length < TextEffectLimits.maxStrokes ? add : null,
          onRemove: () {
            unawaited(HapticFeedback.selectionClick());
            edits.onSet(style.copyWith(strokes: _removed(strokes, index)));
            setState(() => _selected = (index - 1).clamp(0, 99));
          },
        ),
        ColorSwatchRow(
          selectedArgb: stroke.colorArgb,
          onSelect: (argb) {
            unawaited(HapticFeedback.selectionClick());
            setStroke(stroke.copyWith(colorArgb: argb), live: false);
          },
        ),
        _ScaledSliderRow(
          key: const ValueKey('textStrokeWidth'),
          label: l10n.textStrokeWidthLabel,
          value: stroke.width,
          min: TextEffectLimits.minStrokeWidth,
          max: TextEffectLimits.maxStrokeWidth,
          defaultValue: TextEffectLimits.defaultStrokeWidth,
          onChanged: (v) => setStroke(stroke.copyWith(width: v), live: true),
          onSet: (v) => setStroke(stroke.copyWith(width: v), live: false),
          onDragEnd: edits.onDragEnd,
        ),
      ],
    );
  }
}

/// Shadow tab: stacked drop shadows with color, opacity, distance, angle
/// and blur.
class TextShadowTab extends StatefulWidget {
  /// Creates the tab.
  const new({required this.style, required this.edits, super.key});

  /// Current style.
  final TextStyleSpec style;

  /// Edit callbacks.
  final TextStyleEdits edits;

  @override
  State<TextShadowTab> createState() => _TextShadowTabState();
}

class _TextShadowTabState extends State<TextShadowTab> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = widget.style;
    final shadows = style.shadows;
    final edits = widget.edits;
    void add() {
      unawaited(HapticFeedback.selectionClick());
      edits.onSet(style.copyWith(shadows: [...shadows, const TextShadow()]));
      setState(() => _selected = shadows.length);
    }

    if (shadows.isEmpty) {
      return _AddLayerButton(
        key: const ValueKey('textShadowAddFirst'),
        label: l10n.textAddShadow,
        onTap: add,
      );
    }
    final index = _selected.clamp(0, shadows.length - 1);
    final shadow = shadows[index];
    void setShadow(TextShadow next, {required bool live}) {
      final updated = style.copyWith(shadows: _replaced(shadows, index, next));
      live ? edits.onChanged(updated) : edits.onSet(updated);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LayerChips(
          keyPrefix: 'textShadow',
          count: shadows.length,
          selected: index,
          layerLabel: l10n.textShadowLayer,
          addLabel: l10n.textAddShadow,
          removeLabel: l10n.textRemoveLayer,
          onSelect: (i) => setState(() => _selected = i),
          onAdd: shadows.length < TextEffectLimits.maxShadows ? add : null,
          onRemove: () {
            unawaited(HapticFeedback.selectionClick());
            edits.onSet(style.copyWith(shadows: _removed(shadows, index)));
            setState(() => _selected = (index - 1).clamp(0, 99));
          },
        ),
        ColorSwatchRow(
          selectedArgb: _opaque(shadow.colorArgb),
          onSelect: (argb) {
            unawaited(HapticFeedback.selectionClick());
            setShadow(
              shadow.copyWith(colorArgb: _keepAlpha(argb, shadow.colorArgb)),
              live: false,
            );
          },
        ),
        _ScaledSliderRow(
          key: const ValueKey('textShadowOpacity'),
          label: l10n.textOpacityLabel,
          value: _alphaOf(shadow.colorArgb),
          min: 0,
          max: 1,
          defaultValue: _alphaOf(TextEffectLimits.defaultShadowArgb),
          format: l10n.percentValue,
          onChanged: (v) => setShadow(
            shadow.copyWith(colorArgb: _withAlpha(shadow.colorArgb, v)),
            live: true,
          ),
          onSet: (v) => setShadow(
            shadow.copyWith(colorArgb: _withAlpha(shadow.colorArgb, v)),
            live: false,
          ),
          onDragEnd: edits.onDragEnd,
        ),
        _ScaledSliderRow(
          key: const ValueKey('textShadowDistance'),
          label: l10n.textShadowDistanceLabel,
          value: shadow.distance,
          min: 0,
          max: TextEffectLimits.maxShadowDistance,
          defaultValue: TextEffectLimits.defaultShadowDistance,
          snaps: const [0],
          onChanged: (v) => setShadow(shadow.copyWith(distance: v), live: true),
          onSet: (v) => setShadow(shadow.copyWith(distance: v), live: false),
          onDragEnd: edits.onDragEnd,
        ),
        _ScaledSliderRow(
          key: const ValueKey('textShadowAngle'),
          label: l10n.textAngleLabel,
          value: shadow.angleDegrees,
          min: 0,
          max: 359,
          scale: 1,
          defaultValue: TextEffectLimits.defaultShadowAngle,
          snaps: const [0, 90, 180, 270],
          format: l10n.rotationValue,
          onChanged: (v) => setShadow(
            shadow.copyWith(angleDegrees: v.roundToDouble()),
            live: true,
          ),
          onSet: (v) =>
              setShadow(shadow.copyWith(angleDegrees: v), live: false),
          onDragEnd: edits.onDragEnd,
        ),
        _ScaledSliderRow(
          key: const ValueKey('textShadowBlur'),
          label: l10n.textShadowBlurLabel,
          value: shadow.blur,
          min: 0,
          max: TextEffectLimits.maxShadowBlur,
          defaultValue: TextEffectLimits.defaultShadowBlur,
          snaps: const [0],
          onChanged: (v) => setShadow(shadow.copyWith(blur: v), live: true),
          onSet: (v) => setShadow(shadow.copyWith(blur: v), live: false),
          onDragEnd: edits.onDragEnd,
        ),
      ],
    );
  }
}

/// Box tab: an optional rounded background box behind the text block.
class TextBoxTab extends StatelessWidget {
  /// Creates the tab.
  const new({required this.style, required this.edits, super.key});

  /// Current style.
  final TextStyleSpec style;

  /// Edit callbacks.
  final TextStyleEdits edits;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final box = style.background;
    if (box == null) {
      return _AddLayerButton(
        key: const ValueKey('textBoxAdd'),
        label: l10n.textAddBox,
        onTap: () {
          unawaited(HapticFeedback.selectionClick());
          edits.onSet(style.copyWith(background: const TextBackground()));
        },
      );
    }
    void setBox(TextBackground next, {required bool live}) {
      final updated = style.copyWith(background: next);
      live ? edits.onChanged(updated) : edits.onSet(updated);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ColorSwatchRow(
                selectedArgb: _opaque(box.colorArgb),
                onSelect: (argb) {
                  unawaited(HapticFeedback.selectionClick());
                  setBox(
                    box.copyWith(colorArgb: _keepAlpha(argb, box.colorArgb)),
                    live: false,
                  );
                },
              ),
            ),
            IconButton(
              key: const ValueKey('textBoxRemove'),
              tooltip: l10n.textRemoveLayer,
              onPressed: () {
                unawaited(HapticFeedback.selectionClick());
                edits.onSet(style.copyWith(background: null));
              },
              icon: const Icon(Icons.delete_outline_rounded),
            ),
            const SizedBox(width: 8),
          ],
        ),
        _ScaledSliderRow(
          key: const ValueKey('textBoxOpacity'),
          label: l10n.textOpacityLabel,
          value: _alphaOf(box.colorArgb),
          min: 0,
          max: 1,
          defaultValue: _alphaOf(TextEffectLimits.defaultBoxArgb),
          format: l10n.percentValue,
          onChanged: (v) => setBox(
            box.copyWith(colorArgb: _withAlpha(box.colorArgb, v)),
            live: true,
          ),
          onSet: (v) => setBox(
            box.copyWith(colorArgb: _withAlpha(box.colorArgb, v)),
            live: false,
          ),
          onDragEnd: edits.onDragEnd,
        ),
        _ScaledSliderRow(
          key: const ValueKey('textBoxPadding'),
          label: l10n.textBoxPaddingLabel,
          value: box.padding,
          min: 0,
          max: TextEffectLimits.maxBoxPadding,
          defaultValue: TextEffectLimits.defaultBoxPadding,
          onChanged: (v) => setBox(box.copyWith(padding: v), live: true),
          onSet: (v) => setBox(box.copyWith(padding: v), live: false),
          onDragEnd: edits.onDragEnd,
        ),
        _ScaledSliderRow(
          key: const ValueKey('textBoxRadius'),
          label: l10n.textBoxRadiusLabel,
          value: box.cornerRadius,
          min: 0,
          max: TextEffectLimits.maxBoxRadius,
          defaultValue: TextEffectLimits.defaultBoxRadius,
          snaps: const [0],
          onChanged: (v) => setBox(box.copyWith(cornerRadius: v), live: true),
          onSet: (v) => setBox(box.copyWith(cornerRadius: v), live: false),
          onDragEnd: edits.onDragEnd,
        ),
      ],
    );
  }
}

/// Fill controls of the Color tab: Solid / Gradient mode, the gradient's
/// Start / End stop being edited, and the gradient angle.
class TextFillSection extends StatefulWidget {
  /// Creates the section.
  const new({required this.style, required this.edits, super.key});

  /// Current style.
  final TextStyleSpec style;

  /// Edit callbacks.
  final TextStyleEdits edits;

  @override
  State<TextFillSection> createState() => _TextFillSectionState();
}

class _TextFillSectionState extends State<TextFillSection> {
  bool _editingEnd = false;

  @override
  void didUpdateWidget(TextFillSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.style.gradient == null && oldWidget.style.gradient != null) {
      _editingEnd = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = widget.style;
    final edits = widget.edits;
    final gradient = style.gradient;
    void setGradient(TextGradient next, {required bool live}) {
      final updated = style.copyWith(gradient: next);
      live ? edits.onChanged(updated) : edits.onSet(updated);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                TextChoiceChip(
                  key: const ValueKey('textFillSolid'),
                  label: l10n.textFillSolid,
                  selected: gradient == null,
                  onTap: () {
                    if (gradient == null) return;
                    unawaited(HapticFeedback.selectionClick());
                    setState(() => _editingEnd = false);
                    edits.onSet(
                      style.copyWith(
                        gradient: null,
                        colorArgb: gradient.startArgb,
                      ),
                    );
                  },
                ),
                const SizedBox(width: 6),
                TextChoiceChip(
                  key: const ValueKey('textFillGradient'),
                  label: l10n.textFillGradient,
                  selected: gradient != null,
                  onTap: () {
                    if (gradient != null) return;
                    unawaited(HapticFeedback.selectionClick());
                    edits.onSet(
                      style.copyWith(
                        gradient: TextGradient(startArgb: style.colorArgb),
                      ),
                    );
                  },
                ),
                if (gradient != null) ...[
                  const SizedBox(width: 18),
                  TextChoiceChip(
                    key: const ValueKey('textGradientStart'),
                    label: l10n.textGradientStart,
                    selected: !_editingEnd,
                    onTap: () => setState(() => _editingEnd = false),
                  ),
                  const SizedBox(width: 6),
                  TextChoiceChip(
                    key: const ValueKey('textGradientEnd'),
                    label: l10n.textGradientEnd,
                    selected: _editingEnd,
                    onTap: () => setState(() => _editingEnd = true),
                  ),
                ],
              ],
            ),
          ),
        ),
        ColorSwatchRow(
          selectedArgb: gradient == null
              ? style.colorArgb
              : (_editingEnd ? gradient.endArgb : gradient.startArgb),
          onSelect: (argb) {
            unawaited(HapticFeedback.selectionClick());
            if (gradient == null) {
              edits.onSet(style.copyWith(colorArgb: argb));
            } else {
              setGradient(
                _editingEnd
                    ? gradient.copyWith(endArgb: argb)
                    : gradient.copyWith(startArgb: argb),
                live: false,
              );
            }
          },
        ),
        if (gradient != null)
          _ScaledSliderRow(
            key: const ValueKey('textGradientAngle'),
            label: l10n.textAngleLabel,
            value: gradient.angleDegrees,
            min: 0,
            max: 359,
            scale: 1,
            defaultValue: TextEffectLimits.defaultGradientAngle,
            snaps: const [0, 180, 270],
            format: l10n.rotationValue,
            onChanged: (v) => setGradient(
              gradient.copyWith(angleDegrees: v.roundToDouble()),
              live: true,
            ),
            onSet: (v) =>
                setGradient(gradient.copyWith(angleDegrees: v), live: false),
            onDragEnd: edits.onDragEnd,
          ),
      ],
    );
  }
}

/// Presets tab: a Save tile, the user's saved presets (long-press to
/// delete), then the built-in presets.
class TextPresetsTab extends StatelessWidget {
  /// Creates the tab.
  const new({
    required this.style,
    required this.savedPresets,
    required this.onApply,
    required this.onSave,
    required this.onDelete,
    super.key,
  });

  /// Current style (to highlight the matching preset and preview fonts).
  final TextStyleSpec style;

  /// User-saved presets, newest first.
  final List<TextStylePreset> savedPresets;

  /// Applies a preset's look (one undo step).
  final ValueChanged<TextLook> onApply;

  /// Saves the current look as a preset.
  final ValueChanged<TextLook>? onSave;

  /// Deletes a saved preset by id.
  final ValueChanged<String>? onDelete;

  Future<void> _showDeleteMenu(BuildContext context, String id) async {
    final l10n = AppLocalizations.of(context);
    final delete = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: ListTile(
          key: const ValueKey('textPresetDelete'),
          minTileHeight: 56,
          leading: const Icon(Icons.delete_outline_rounded),
          title: Text(l10n.textPresetDelete),
          onTap: () => Navigator.of(context).pop(true),
        ),
      ),
    );
    if ((delete ?? false) && context.mounted) onDelete?.call(id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final current = TextLook.of(style);
    final alreadySaved = savedPresets.any(
      (p) => p.look.canonical == current.canonical,
    );
    final save = onSave;
    final tiles = <Widget>[
      _PresetTile(
        key: const ValueKey('textPresetSave'),
        label: l10n.textPresetSave,
        selected: false,
        onTap: alreadySaved || save == null
            ? null
            : () {
                unawaited(HapticFeedback.selectionClick());
                save(current);
                ScaffoldMessenger.maybeOf(context)
                  ?..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(l10n.textPresetSaved)));
              },
        child: Icon(
          alreadySaved ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
          color: alreadySaved ? scheme.primary : scheme.onSurfaceVariant,
        ),
      ),
      for (final (i, preset) in savedPresets.indexed)
        _PresetTile(
          key: ValueKey(('textPreset', preset.id)),
          label: l10n.textSavedPresetLabel(i + 1),
          selected: preset.look.matches(style),
          onTap: () {
            unawaited(HapticFeedback.selectionClick());
            onApply(preset.look);
          },
          onLongPress: () => unawaited(_showDeleteMenu(context, preset.id)),
          child: TextLookPreview(
            look: preset.look,
            fallbackFontId: style.fontId,
          ),
        ),
      for (final (i, preset) in builtInTextPresets.indexed)
        _PresetTile(
          key: ValueKey(('textPreset', preset.id)),
          label: l10n.textPresetLabel(i + 1),
          selected: preset.look.matches(style),
          onTap: () {
            unawaited(HapticFeedback.selectionClick());
            onApply(preset.look);
          },
          child: TextLookPreview(
            look: preset.look,
            fallbackFontId: style.fontId,
          ),
        ),
    ];
    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
        itemCount: tiles.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) => tiles[i],
      ),
    );
  }
}

class _PresetTile extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
    this.onLongPress,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTokens.cardRadius),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          width: 76,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppTokens.cardRadius),
            border: selected
                ? Border.all(color: scheme.primary, width: 1.6)
                : Border.all(color: scheme.outlineVariant),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(padding: const EdgeInsets.all(8), child: child),
          ),
        ),
      ),
    );
  }
}

/// A small pill toggle chip with a 48dp touch target.
class TextChoiceChip extends StatelessWidget {
  /// Creates the chip.
  const new({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  /// Chip text.
  final String label;

  /// Whether the chip is on.
  final bool selected;

  /// Called on tap.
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
