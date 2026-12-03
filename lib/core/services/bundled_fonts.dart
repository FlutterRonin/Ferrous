import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Interface fonts shipped in `assets/google_fonts/` (weights 400–700, upright).
///
/// google_fonts picks up a bundled file named `<Family>-<Variant>.ttf` before it
/// tries to download, so these families never touch the network. Reader fonts chosen
/// in the reader settings are not bundled and are still downloaded on first use.
class BundledFonts {
  BundledFonts._();

  static const List<String> families = [
    'DMSans',
    'FiraCode',
    'Inter',
    'JetBrainsMono',
    'Literata',
    'Merriweather',
    'Outfit',
    'RobotoMono',
    'RobotoSlab',
  ];

  /// Registers each bundled font's license (OFL / Apache 2.0) with Flutter's
  /// [LicenseRegistry], so it is listed wherever the app shows licenses.
  static void registerLicenses() {
    LicenseRegistry.addLicense(() async* {
      for (final family in families) {
        final text = await rootBundle.loadString('assets/google_fonts/licenses/$family.txt');
        yield LicenseEntryWithLineBreaks(<String>['google_fonts: $family'], text);
      }
    });
  }
}
