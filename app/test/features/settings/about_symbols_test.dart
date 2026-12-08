// S04-6 AC9 and AC10 on About: the map icons' credits end "Data sources",
// and a "Licenses" row opens Flutter's licenses page, which holds the
// bundled Apache License 2.0 for Material Design Icons.
import 'dart:io';

import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_licenses.dart';
import 'package:wildlife_plan_tracker/core/domain/about_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_credits.dart';

import '../../support/test_app.dart' show FakeLinkOpener;
import 'about_screen_test.dart'
    show linkButton, pumpAbout, texts, useTallScreen;

Finder get _licensesRow => find.byKey(const ValueKey('about-licenses'));

/// The bundled license text, read from disk.
String _bundledLicense() =>
    File(materialDesignIconsLicenseAsset).readAsStringSync();

void main() {
  group('S04-6 AC9: the credits on About', () {
    testWidgets('S04-6 AC9: "Data sources" ends with both credit lines, each '
        'with its two links, and no "Retrieved" date', (tester) async {
      useTallScreen(tester);
      final opener = FakeLinkOpener();
      await pumpAbout(tester, opener: opener);

      final credits = symbolCredits();
      expect(credits, hasLength(2));
      final all = texts(tester);
      final tail = [
        for (final credit in credits) ...[
          credit.text,
          credit.home.toString(),
          credit.licenseLink.toString(),
        ],
      ];
      final end = all.indexOf(licensesLabel);
      expect(all.sublist(end - tail.length, end), tail);
      for (final credit in credits) {
        for (final link in [credit.home!, credit.licenseLink!]) {
          await tester.tap(linkButton(link.toString()));
          await tester.pumpAndSettle();
        }
      }
      expect(opener.opened, [
        for (final credit in credits) ...[credit.home, credit.licenseLink],
      ]);
    });

    testWidgets('S04-6 AC9: the credits show even when every data file '
        'fails, with no loading or failed state of their own', (tester) async {
      useTallScreen(tester);
      await pumpAbout(
        tester,
        opener: FakeLinkOpener(),
        failCounties: true,
        failEcoregions: true,
        failCatalog: true,
        failLayers: true,
      );
      for (final credit in symbolCredits()) {
        expect(find.text(credit.text), findsOneWidget);
        expect(linkButton(credit.home.toString()), findsOneWidget);
        expect(linkButton(credit.licenseLink.toString()), findsOneWidget);
      }
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  group('S04-6 AC10: the "Licenses" row', () {
    testWidgets('S04-6 AC10: a "Licenses" row at least 48 dp high, after '
        '"Data sources" and its last credit', (tester) async {
      useTallScreen(tester);
      await pumpAbout(tester, opener: FakeLinkOpener());
      expect(_licensesRow, findsOneWidget);
      expect(
        find.descendant(of: _licensesRow, matching: find.text('Licenses')),
        findsOneWidget,
      );
      expect(tester.getSize(_licensesRow).height, greaterThanOrEqualTo(48));
      final lastLink = linkButton(symbolCredits().last.licenseLink.toString());
      expect(
        tester.getTopLeft(_licensesRow).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(lastLink).dy),
      );
      expect(
        tester.getTopLeft(_licensesRow).dy,
        greaterThan(tester.getTopLeft(find.text(dataSourcesHeading)).dy),
      );
    });

    testWidgets("S04-6 AC10: it opens Flutter's licenses page, which lists "
        '"Material Design Icons"', (tester) async {
      useTallScreen(tester);
      addTearDown(() => rootBundle.evict(materialDesignIconsLicenseAsset));
      addTearDown(() => rootBundle.evict(liberationFontsLicenseAsset));
      await pumpAbout(tester, opener: FakeLinkOpener());
      // main() registers the entries; the row's tap again: still one entry.
      registerAppLicenses();
      await tester.tap(_licensesRow);
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
      // The page gathers the entries off the test's fake clock.
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        if (find.text(materialDesignIconsLicenseName).evaluate().isNotEmpty) {
          break;
        }
      }
      expect(find.text(materialDesignIconsLicenseName), findsOneWidget);
    });

    testWidgets('S04-6 AC10: the "Material Design Icons" entry is the '
        'Apache License 2.0, read from the bundled file', (tester) async {
      // rootBundle caches a load's future, which belongs to the test that
      // started it (the page's, above); read afresh.
      rootBundle.evict(materialDesignIconsLicenseAsset);
      rootBundle.evict(liberationFontsLicenseAsset);
      addTearDown(() => rootBundle.evict(materialDesignIconsLicenseAsset));
      addTearDown(() => rootBundle.evict(liberationFontsLicenseAsset));
      // What registerAppLicenses adds, read from the app's assets.
      final entries = (await tester.runAsync(() => appLicenses().toList()))!;
      // Its one entry for the icons (S06-10 adds the fonts' after it).
      final icons = entries
          .cast<LicenseEntryWithLineBreaks>()
          .where((e) => e.packages.contains(materialDesignIconsLicenseName))
          .toList();
      expect(icons, hasLength(1));
      expect(entries.first, same(icons.single));
      final entry = icons.single;
      expect(entry.packages, [materialDesignIconsLicenseName]);
      final text = _bundledLicense();
      expect(entry.text, text);
      expect(
        text,
        startsWith('\n                                 Apache License'),
      );
      expect(text, contains('Version 2.0, January 2004'));
      expect(text, contains('http://www.apache.org/licenses/'));
      expect(text, contains('END OF TERMS AND CONDITIONS'));
      expect(text.length, inInclusiveRange(11000, 12000));
    });
  });
}
