// S06-10 AC10: the Licenses page has an entry for the Liberation fonts with
// the SIL Open Font License 1.1, naming the five bundled files (design 6.7;
// O65). The map icons' entry is S04-6 AC10's (about_symbols_test.dart).
import 'dart:io';

import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_licenses.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';

void evictLicenses() {
  rootBundle.evict(materialDesignIconsLicenseAsset);
  rootBundle.evict(liberationFontsLicenseAsset);
}

void main() {
  group('S06-10 AC10: the Liberation fonts on the Licenses page', () {
    testWidgets('S06-10 AC10: the Licenses page lists "Liberation Fonts"', (
      tester,
    ) async {
      evictLicenses();
      addTearDown(evictLicenses);
      registerAppLicenses();
      await tester.pumpWidget(const MaterialApp(home: LicensePage()));
      // The page gathers the entries off the test's fake clock.
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        if (find.text(liberationFontsLicenseName).evaluate().isNotEmpty) {
          break;
        }
      }
      expect(find.text(liberationFontsLicenseName), findsOneWidget);
      // Its page opens on the fonts' first lines and the license's name.
      await tester.tap(find.text(liberationFontsLicenseName));
      const first = 'Liberation Fonts, version 2.1.5';
      const license = 'licensed under the SIL Open Font License, Version 1.1';
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        if (find.textContaining(license).evaluate().isNotEmpty) break;
      }
      expect(find.textContaining(first), findsOneWidget);
      expect(find.textContaining(license), findsOneWidget);
    });

    testWidgets('S06-10 AC10: its text is the bundled file: the SIL Open Font '
        'License 1.1, the fonts\' copyright lines, and the five files with '
        'their sizes and SHA-256s', (tester) async {
      evictLicenses();
      addTearDown(evictLicenses);
      final entries = (await tester.runAsync(() => appLicenses().toList()))!;
      final fonts = entries
          .cast<LicenseEntryWithLineBreaks>()
          .where((e) => e.packages.contains(liberationFontsLicenseName))
          .toList();
      expect(fonts, hasLength(1));
      final entry = fonts.single;
      expect(entry.packages, [liberationFontsLicenseName]);
      final text = File(liberationFontsLicenseAsset).readAsStringSync();
      expect(entry.text, text);
      expect(text, contains('SIL OPEN FONT LICENSE'));
      expect(text, contains('Version 1.1 - 26 February 2007'));
      expect(
        text,
        contains(
          'This Font Software is licensed under the SIL Open Font License, '
          'Version 1.1.',
        ),
      );
      expect(
        text,
        contains(
          'Digitized data copyright (c) 2010 Google Corporation with Reserved '
          'Font Arimo, Tinos and Cousine.',
        ),
      );
      expect(
        text,
        contains(
          'Copyright (c) 2012 Red Hat, Inc. with Reserved Font Name '
          'Liberation.',
        ),
      );
      expect(text, contains('version 2.1.5'));
      String grouped(int n) =>
          n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
      for (final file in FormFontFile.values) {
        expect(
          text,
          contains(
            '${file.fileName}, ${grouped(file.bytes)} bytes, SHA-256 '
            '${file.sha256}',
          ),
        );
      }
      expect(text, contains('DISCLAIMER'));
      expect(text, contains('OTHER DEALINGS IN THE FONT SOFTWARE.'));
    });
  });
}
