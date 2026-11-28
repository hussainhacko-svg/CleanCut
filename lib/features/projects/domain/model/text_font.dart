/// Bundled SIL OFL font catalog for text clips (Phase 8A).
///
/// Pure Dart so the domain model and engine mapper can reference fonts without
/// importing Flutter. Every font's TTF file and OFL license live in
/// `assets/fonts/`.
library;

/// Broad script category for filtering the font picker.
enum FontCategory {
  /// Primarily Latin / English fonts.
  latin,

  /// Arabic fonts (each also carries Latin glyphs).
  arabic,
}

/// Metadata for a bundled text font family.
final class TextFont {
  /// Creates a font descriptor.
  const new({
    required this.id,
    required this.displayName,
    required this.flutterFamily,
    required this.regularAsset,
    required this.category,
    this.boldAsset,
    this.isVariable = false,
  });

  /// Stable identifier stored in project JSON and sent to the native engine.
  final String id;

  /// Human-readable name shown in the font picker.
  final String displayName;

  /// Font family name declared in `pubspec.yaml`.
  final String flutterFamily;

  /// Asset path of the regular (or variable) TTF file.
  final String regularAsset;

  /// Optional asset path of a dedicated static bold TTF file.
  final String? boldAsset;

  /// Whether [regularAsset] is a variable-weight TTF supporting `wght`.
  final bool isVariable;

  /// Primary script category.
  final FontCategory category;

  /// Whether this font includes dedicated Arabic glyphs.
  bool get supportsArabic => category == FontCategory.arabic;

  /// Default font id for newly created text clips.
  static const String defaultId = 'manrope';

  /// Default Arabic font id when starting from Arabic content.
  static const String defaultArabicId = 'cairo';

  /// All bundled fonts in display order (Latin essentials, then Arabic).
  static const List<TextFont> all = [
    // Latin / CapCut-style essentials
    TextFont(
      id: 'manrope',
      displayName: 'Manrope',
      flutterFamily: 'Manrope',
      regularAsset: 'assets/fonts/manrope.ttf',
      isVariable: true,
      category: FontCategory.latin,
    ),
    TextFont(
      id: 'montserrat',
      displayName: 'Montserrat',
      flutterFamily: 'Montserrat',
      regularAsset: 'assets/fonts/montserrat.ttf',
      isVariable: true,
      category: FontCategory.latin,
    ),
    TextFont(
      id: 'anton',
      displayName: 'Anton',
      flutterFamily: 'Anton',
      regularAsset: 'assets/fonts/anton.ttf',
      category: FontCategory.latin,
    ),
    TextFont(
      id: 'bebas_neue',
      displayName: 'Bebas Neue',
      flutterFamily: 'BebasNeue',
      regularAsset: 'assets/fonts/bebas_neue.ttf',
      category: FontCategory.latin,
    ),
    TextFont(
      id: 'oswald',
      displayName: 'Oswald',
      flutterFamily: 'Oswald',
      regularAsset: 'assets/fonts/oswald.ttf',
      isVariable: true,
      category: FontCategory.latin,
    ),
    TextFont(
      id: 'playfair_display',
      displayName: 'Playfair',
      flutterFamily: 'PlayfairDisplay',
      regularAsset: 'assets/fonts/playfair_display.ttf',
      isVariable: true,
      category: FontCategory.latin,
    ),
    TextFont(
      id: 'cinzel',
      displayName: 'Cinzel',
      flutterFamily: 'Cinzel',
      regularAsset: 'assets/fonts/cinzel.ttf',
      isVariable: true,
      category: FontCategory.latin,
    ),
    TextFont(
      id: 'fredoka',
      displayName: 'Fredoka',
      flutterFamily: 'Fredoka',
      regularAsset: 'assets/fonts/fredoka.ttf',
      isVariable: true,
      category: FontCategory.latin,
    ),
    TextFont(
      id: 'bangers',
      displayName: 'Bangers',
      flutterFamily: 'Bangers',
      regularAsset: 'assets/fonts/bangers.ttf',
      category: FontCategory.latin,
    ),
    TextFont(
      id: 'caveat',
      displayName: 'Caveat',
      flutterFamily: 'Caveat',
      regularAsset: 'assets/fonts/caveat.ttf',
      isVariable: true,
      category: FontCategory.latin,
    ),
    TextFont(
      id: 'pacifico',
      displayName: 'Pacifico',
      flutterFamily: 'Pacifico',
      regularAsset: 'assets/fonts/pacifico.ttf',
      category: FontCategory.latin,
    ),
    TextFont(
      id: 'dancing_script',
      displayName: 'Dancing Script',
      flutterFamily: 'DancingScript',
      regularAsset: 'assets/fonts/dancing_script.ttf',
      isVariable: true,
      category: FontCategory.latin,
    ),
    TextFont(
      id: 'jetbrains_mono',
      displayName: 'JetBrains Mono',
      flutterFamily: 'JetBrainsMono',
      regularAsset: 'assets/fonts/jetbrains_mono.ttf',
      isVariable: true,
      category: FontCategory.latin,
    ),

    // Arabic CapCut-style fonts (support both Arabic and Latin)
    TextFont(
      id: 'cairo',
      displayName: 'Cairo',
      flutterFamily: 'Cairo',
      regularAsset: 'assets/fonts/cairo.ttf',
      isVariable: true,
      category: FontCategory.arabic,
    ),
    TextFont(
      id: 'tajawal',
      displayName: 'Tajawal',
      flutterFamily: 'Tajawal',
      regularAsset: 'assets/fonts/tajawal_regular.ttf',
      boldAsset: 'assets/fonts/tajawal_bold.ttf',
      category: FontCategory.arabic,
    ),
    TextFont(
      id: 'ibm_plex_sans_arabic',
      displayName: 'IBM Plex Arabic',
      flutterFamily: 'IBMPlexSansArabic',
      regularAsset: 'assets/fonts/ibm_plex_sans_arabic_regular.ttf',
      boldAsset: 'assets/fonts/ibm_plex_sans_arabic_bold.ttf',
      category: FontCategory.arabic,
    ),
    TextFont(
      id: 'changa',
      displayName: 'Changa',
      flutterFamily: 'Changa',
      regularAsset: 'assets/fonts/changa.ttf',
      isVariable: true,
      category: FontCategory.arabic,
    ),
    TextFont(
      id: 'lalezar',
      displayName: 'Lalezar',
      flutterFamily: 'Lalezar',
      regularAsset: 'assets/fonts/lalezar.ttf',
      category: FontCategory.arabic,
    ),
    TextFont(
      id: 'el_messiri',
      displayName: 'El Messiri',
      flutterFamily: 'ElMessiri',
      regularAsset: 'assets/fonts/el_messiri.ttf',
      isVariable: true,
      category: FontCategory.arabic,
    ),
    TextFont(
      id: 'amiri',
      displayName: 'Amiri',
      flutterFamily: 'Amiri',
      regularAsset: 'assets/fonts/amiri_regular.ttf',
      boldAsset: 'assets/fonts/amiri_bold.ttf',
      category: FontCategory.arabic,
    ),
    TextFont(
      id: 'aref_ruqaa',
      displayName: 'Aref Ruqaa',
      flutterFamily: 'ArefRuqaa',
      regularAsset: 'assets/fonts/aref_ruqaa_regular.ttf',
      boldAsset: 'assets/fonts/aref_ruqaa_bold.ttf',
      category: FontCategory.arabic,
    ),
    TextFont(
      id: 'reem_kufi',
      displayName: 'Reem Kufi',
      flutterFamily: 'ReemKufi',
      regularAsset: 'assets/fonts/reem_kufi.ttf',
      isVariable: true,
      category: FontCategory.arabic,
    ),
    TextFont(
      id: 'marhey',
      displayName: 'Marhey',
      flutterFamily: 'Marhey',
      regularAsset: 'assets/fonts/marhey.ttf',
      isVariable: true,
      category: FontCategory.arabic,
    ),
    TextFont(
      id: 'lemonada',
      displayName: 'Lemonada',
      flutterFamily: 'Lemonada',
      regularAsset: 'assets/fonts/lemonada.ttf',
      isVariable: true,
      category: FontCategory.arabic,
    ),
  ];

  /// Fonts matching [category].
  static List<TextFont> inCategory(FontCategory category) => [
    for (final f in all)
      if (f.category == category) f,
  ];

  /// Looks up a font by [id], falling back to the default font if unknown.
  static TextFont byId(String id) {
    for (final font in all) {
      if (font.id == id) return font;
    }
    return all.first;
  }

  /// Whether [text] contains any Arabic script code point.
  static bool containsArabic(String text) {
    for (final rune in text.runes) {
      if ((rune >= 0x0600 && rune <= 0x06FF) ||
          (rune >= 0x0750 && rune <= 0x077F) ||
          (rune >= 0x08A0 && rune <= 0x08FF) ||
          (rune >= 0xFB50 && rune <= 0xFDFF) ||
          (rune >= 0xFE70 && rune <= 0xFEFF)) {
        return true;
      }
    }
    return false;
  }
}
