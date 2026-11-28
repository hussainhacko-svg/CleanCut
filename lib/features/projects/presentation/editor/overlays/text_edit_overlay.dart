import 'package:cleancut/app/l10n/gen/app_localizations.dart';
import 'package:cleancut/core/theme/app_tokens.dart';
import 'package:cleancut/features/projects/domain/model/text_clip.dart';
import 'package:cleancut/features/projects/domain/model/text_font.dart';
import 'package:flutter/material.dart';

/// On-preview inline text editor (Phase 8A): lets the user type Latin, Arabic,
/// or mixed multi-line text directly over the preview canvas with live updates.
class TextEditOverlay extends StatefulWidget {
  /// Creates the overlay.
  const new({
    required this.initialText,
    required this.style,
    required this.onChanged,
    required this.onDone,
    super.key,
  });

  /// Starting text of the clip.
  final String initialText;

  /// Current style (used to preview font family, weight, slant, and alignment).
  final TextStyleSpec style;

  /// Called live on every text change.
  final ValueChanged<String> onChanged;

  /// Called when the user taps Done or taps outside the input box.
  final VoidCallback onDone;

  /// Key of the editable text field (for widget tests).
  @visibleForTesting
  static const fieldKey = Key('textEditOverlayField');

  /// Key of the Done button (for widget tests).
  @visibleForTesting
  static const doneKey = Key('textEditOverlayDone');

  @override
  State<TextEditOverlay> createState() => _TextEditOverlayState();
}

class _TextEditOverlayState extends State<TextEditOverlay> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialText,
  );
  late final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final font = TextFont.byId(widget.style.fontId);
    final align = switch (widget.style.alignment) {
      TextAlignment.left => TextAlign.left,
      TextAlignment.center => TextAlign.center,
      TextAlignment.right => TextAlign.right,
    };

    return ColoredBox(
      color: scheme.scrim.withValues(alpha: 0.55),
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: widget.onDone,
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 420),
                padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(AppTokens.cardRadius),
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: 0.8),
                  ),
                ),
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _controller,
                  builder: (context, value, _) {
                    final isRtl = TextFont.containsArabic(value.text);
                    return Directionality(
                      textDirection: isRtl
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      child: TextField(
                        key: TextEditOverlay.fieldKey,
                        controller: _controller,
                        focusNode: _focusNode,
                        maxLines: null,
                        keyboardType: TextInputType.multiline,
                        textAlign: align,
                        textDirection: isRtl
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                        style: TextStyle(
                          fontFamily: font.flutterFamily,
                          fontSize: 22,
                          color: scheme.onSurface,
                          fontWeight: widget.style.bold
                              ? FontWeight.w700
                              : FontWeight.w400,
                          fontVariations: font.isVariable
                              ? [
                                  FontVariation.weight(
                                    widget.style.bold ? 700 : 400,
                                  ),
                                ]
                              : null,
                          fontStyle: widget.style.italic
                              ? FontStyle.italic
                              : FontStyle.normal,
                          decoration: widget.style.underline
                              ? TextDecoration.underline
                              : TextDecoration.none,
                          height: widget.style.lineHeight,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: l10n.textEditHint,
                          hintStyle: theme.textTheme.bodyLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        onChanged: widget.onChanged,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: 8,
            end: 8,
            child: FilledButton(
              key: TextEditOverlay.doneKey,
              onPressed: widget.onDone,
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 48),
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
              ),
              child: Text(l10n.textEditDone),
            ),
          ),
        ],
      ),
    );
  }
}
