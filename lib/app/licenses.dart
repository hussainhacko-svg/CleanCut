import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the licenses of bundled assets (fonts) to the app's license page.
void registerAssetLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (package, file) in const [
      ('Manrope', 'assets/fonts/OFL-Manrope.txt'),
      ('JetBrains Mono', 'assets/fonts/OFL-JetBrainsMono.txt'),
      ('Montserrat', 'assets/fonts/OFL-Montserrat.txt'),
      ('Anton', 'assets/fonts/OFL-Anton.txt'),
      ('Bebas Neue', 'assets/fonts/OFL-BebasNeue.txt'),
      ('Oswald', 'assets/fonts/OFL-Oswald.txt'),
      ('Playfair Display', 'assets/fonts/OFL-PlayfairDisplay.txt'),
      ('Fredoka', 'assets/fonts/OFL-Fredoka.txt'),
      ('Caveat', 'assets/fonts/OFL-Caveat.txt'),
      ('Pacifico', 'assets/fonts/OFL-Pacifico.txt'),
      ('Cinzel', 'assets/fonts/OFL-Cinzel.txt'),
      ('Bangers', 'assets/fonts/OFL-Bangers.txt'),
      ('Dancing Script', 'assets/fonts/OFL-DancingScript.txt'),
      ('Cairo', 'assets/fonts/OFL-Cairo.txt'),
      ('Tajawal', 'assets/fonts/OFL-Tajawal.txt'),
      ('Changa', 'assets/fonts/OFL-Changa.txt'),
      ('Lalezar', 'assets/fonts/OFL-Lalezar.txt'),
      ('Amiri', 'assets/fonts/OFL-Amiri.txt'),
      ('Aref Ruqaa', 'assets/fonts/OFL-ArefRuqaa.txt'),
      ('Reem Kufi', 'assets/fonts/OFL-ReemKufi.txt'),
      ('Marhey', 'assets/fonts/OFL-Marhey.txt'),
      ('IBM Plex Sans Arabic', 'assets/fonts/OFL-IBMPlexSansArabic.txt'),
      ('El Messiri', 'assets/fonts/OFL-ElMessiri.txt'),
      ('Lemonada', 'assets/fonts/OFL-Lemonada.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        package,
      ], await rootBundle.loadString(file));
    }
  });
}
