import 'package:flutter/foundation.dart'
    show LicenseEntry, LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart' show AssetBundle, rootBundle;

/// The licenses page's entry for the map icons' Apache 2.0 text (S04-6
/// AC10, O32).
const materialDesignIconsLicenseName = 'Material Design Icons';

/// The Apache License 2.0, as published at
/// https://www.apache.org/licenses/LICENSE-2.0.txt, unchanged. Bundled, so
/// the licenses page opens with no signal.
const materialDesignIconsLicenseAsset =
    'assets/licenses/material-design-icons-apache-2.0.txt';

/// The licenses page's entry for the fonts of the report's form pages
/// (S06-10 AC10, O65): the Liberation fonts, under the SIL Open Font
/// License 1.1, naming the bundled files.
const liberationFontsLicenseName = 'Liberation Fonts';

/// The fonts' copyright lines, the bundled files with their sizes and
/// SHA-256s, and the SIL Open Font License 1.1, unchanged.
const liberationFontsLicenseAsset =
    'assets/licenses/liberation-fonts-ofl-1.1.txt';

var _registered = false;

/// Adds the app's own license entries to Flutter's [LicenseRegistry], once
/// however often it is called: `main` calls it, and so does About's
/// "Licenses" row before it opens the page, which is how widget tests
/// reach it. The text is read from [bundle] only when the page asks for
/// it.
void registerAppLicenses({AssetBundle? bundle}) {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(() => appLicenses(bundle: bundle));
}

/// The app's own license entries, read from [bundle] (the app's assets by
/// default): the map icons' Apache 2.0 text, as "Material Design Icons",
/// and the report fonts' SIL Open Font License 1.1, as "Liberation Fonts".
Stream<LicenseEntry> appLicenses({AssetBundle? bundle}) async* {
  final assets = bundle ?? rootBundle;
  final text = await assets.loadString(materialDesignIconsLicenseAsset);
  yield LicenseEntryWithLineBreaks([materialDesignIconsLicenseName], text);
  final fonts = await assets.loadString(liberationFontsLicenseAsset);
  yield LicenseEntryWithLineBreaks([liberationFontsLicenseName], fonts);
}
