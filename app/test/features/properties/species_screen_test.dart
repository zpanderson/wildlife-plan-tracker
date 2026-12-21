// S07-5 AC1 to AC3, AC5 and AC8 to AC10 (CEN-7; design 6.1): Property
// details' "Species" row and the "Species" screen.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/features/properties/species_screen.dart';

import '../../support/home_helpers.dart' show useTallScreen;
import '../../support/late_answer_scan.dart';
import '../../support/species_helpers.dart';
import '../../support/system_bar_surfaces.dart' show barSurfaces;
import '../../support/test_app.dart';

void main() {
  final row = find.byKey(const ValueKey('species-row'));
  final summary = find.byKey(const ValueKey('species-summary'));
  Finder speciesRow(String key) => find.byKey(ValueKey('species-$key'));
  final list = find.byKey(const ValueKey('species-list'));

  Future<SpeciesHarness> world({
    TestApp? app,
    Future<void> Function(SpeciesHarness h)? seed,
  }) async {
    final h = await speciesHarness(app ?? TestApp());
    await seed?.call(h);
    return h;
  }

  Future<SpeciesHarness> openScreen(
    WidgetTester tester, {
    TestApp? app,
    Future<void> Function(SpeciesHarness h)? seed,
  }) async {
    final h = await world(app: app, seed: seed);
    await pumpSpeciesApp(tester, h);
    await pushLocation(tester, AppRoutes.species(h.propertyId));
    return h;
  }

  /// Scrolls the screen to its top.
  Future<void> toTop(WidgetTester tester) async {
    tester
        .state<ScrollableState>(
          find.descendant(of: list, matching: find.byType(Scrollable)),
        )
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
  }

  /// Scrolls the screen from its top until [finder] shows.
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await toTop(tester);
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.descendant(of: list, matching: find.byType(Scrollable)),
    );
    await tester.pumpAndSettle();
  }

  /// The species keys under "Shown in pickers" and "Not shown", in order.
  Future<(List<String>, List<String>)> parts(WidgetTester tester) async {
    final shown = <String>[];
    final notShown = <String>[];
    var current = shown;
    final scrollable = find.descendant(
      of: list,
      matching: find.byType(Scrollable),
    );
    final seen = <String>{};
    // S07-30 AC2: "Not shown"'s groups start closed.
    await openSpeciesGroups(tester, list);
    await toTop(tester);
    for (var i = 0; i < 60; i++) {
      final items =
          find
              .descendant(
                of: list,
                matching: find.byWidgetPredicate(
                  (w) =>
                      w.key is ValueKey<String> &&
                      ((w.key! as ValueKey<String>).value.startsWith(
                            'species-',
                          ) &&
                          !(w.key! as ValueKey<String>).value.startsWith(
                            'species-switch-',
                          ) &&
                          !(w.key! as ValueKey<String>).value.startsWith(
                            'species-group-',
                          ) &&
                          (w.key! as ValueKey<String>).value != 'species-list'),
                ),
              )
              .evaluate()
              .toList()
            ..sort(
              (a, b) => tester
                  .getTopLeft(find.byWidget(a.widget))
                  .dy
                  .compareTo(tester.getTopLeft(find.byWidget(b.widget)).dy),
            );
      for (final item in items) {
        final key = (item.widget.key! as ValueKey<String>).value;
        if (!seen.add(key)) continue;
        if (key == 'species-not-shown') {
          current = notShown;
        } else if (key != 'species-shown' && key != 'species-add-button') {
          current.add(key.substring('species-'.length));
        }
      }
      final position = tester.state<ScrollableState>(scrollable).position;
      if (position.pixels >= position.maxScrollExtent) break;
      await tester.drag(scrollable, const Offset(0, -200));
      await tester.pumpAndSettle();
    }
    return (shown, notShown);
  }

  bool switchValue(WidgetTester tester, String key) {
    final tile = speciesRow(key);
    return tester
        .widget<Switch>(
          find.descendant(of: tile, matching: find.byType(Switch)),
        )
        .value;
  }

  group('S07-5 AC1: Property details\' "Species" row', () {
    testWidgets('S07-5 AC1: after "Map icons", built like it, it reads "6 '
        'listed", follows the list, and opens "Species" at '
        '/properties/<id>/species', (tester) async {
      final h = await world();
      await pumpSpeciesApp(tester, h);
      await pushLocation(tester, AppRoutes.propertyDetails(h.propertyId));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(summary).data, '6 listed');
      final icons = find.byKey(const ValueKey('map-icons-row'));
      expect(
        tester.getRect(row).top,
        greaterThanOrEqualTo(tester.getRect(icons).bottom),
      );
      // Nothing between the two rows.
      expect(
        tester.getRect(row).top - tester.getRect(icons).bottom,
        lessThanOrEqualTo(12),
      );
      expect(
        tester.getSemantics(row),
        isSemantics(label: 'Species\n6 listed', isButton: true),
      );
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));

      await h.repository.setListed(h.propertyId, 'mule_deer', listed: true);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(summary).data, '7 listed');
      for (final key in [
        'white_tailed_deer',
        'feral_hog',
        'rio_grande_turkey',
        'bobwhite_quail',
        'mourning_dove',
        'coyote',
      ]) {
        await h.repository.setListed(h.propertyId, key, listed: false);
      }
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(summary).data, '1 listed');

      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(
        tester.widget<SpeciesScreen>(find.byType(SpeciesScreen)).propertyId,
        h.propertyId,
      );
      expect(
        GoRouter.of(tester.element(find.byType(SpeciesScreen)))
            .state
            .matchedLocation,
        '/properties/${h.propertyId}/species',
      );
      expect(find.widgetWithText(AppBar, 'Species'), findsOneWidget);
    });

    test('S07-5 AC1: AppRoutes.species is /properties/<id>/species', () {
      expect(AppRoutes.species('p1'), '/properties/p1/species');
    });
  });

  group('S07-5 AC2: the "Species" screen', () {
    testWidgets('S07-5 AC2: "Shown in pickers" lists the listed species in '
        'the file\'s order then custom by name; "Not shown" the rest of '
        'the bundled list, then the unlisted custom species; each has a '
        'switch, and a custom species its kind', (tester) async {
      late String stag, bison, emu;
      await openScreen(
        tester,
        seed: (h) async {
          final r = h.repository;
          stag = (await r.addCustom(
            h.propertyId,
            name: 'Red stag',
            group: 'hoofed',
          )).speciesKey;
          bison = (await r.addCustom(
            h.propertyId,
            name: 'Bison',
            group: 'nongame',
          )).speciesKey;
          emu = (await r.addCustom(
            h.propertyId,
            name: 'Emu',
            group: 'other',
          )).speciesKey;
          await r.setListed(h.propertyId, emu, listed: false);
          await r.setListed(h.propertyId, 'feral_hog', listed: false);
          await r.setListed(h.propertyId, 'axis_deer', listed: true);
        },
      );
      // S08-8 R4 (2026-12-21): was "Shown in pickers".
      expect(find.text('Species you count'), findsOneWidget);
      final (shown, notShown) = await parts(tester);
      expect(shown, [
        'white_tailed_deer',
        'axis_deer',
        'rio_grande_turkey',
        'bobwhite_quail',
        'mourning_dove',
        'coyote',
        bison,
        stag,
      ]);
      final catalog = diskSpeciesCatalog();
      expect(notShown, [
        for (final s in catalog.species)
          if (!shown.contains(s.key)) s.key,
        emu,
      ]);
      expect(notShown, contains('feral_hog'));
      // S08-8 R4 (2026-12-21): was "Not shown".
      await reveal(tester, find.text('Other species'));
      expect(find.text('Other species'), findsOneWidget);
      // Every row has a switch; the custom ones show their kind.
      for (final key in [...shown, ...notShown]) {
        await reveal(tester, speciesRow(key));
        expect(
          find.descendant(of: speciesRow(key), matching: find.byType(Switch)),
          findsOneWidget,
          reason: key,
        );
        expect(switchValue(tester, key), shown.contains(key), reason: key);
      }
      for (final (key, kind) in [
        (stag, 'Other hoofed animals'),
        (bison, 'Nongame'),
        (emu, 'Other'),
      ]) {
        await reveal(tester, speciesRow(key));
        expect(
          find.descendant(of: speciesRow(key), matching: find.text(kind)),
          findsOneWidget,
        );
      }
    });

    testWidgets('S07-5 AC2: turning a switch moves the species between the '
        "parts and writes the property's row (S07-4 AC10); nothing is "
        'deleted', (tester) async {
      late String stag;
      final h = await openScreen(
        tester,
        seed: (h) async => stag = (await h.repository.addCustom(
          h.propertyId,
          name: 'Red stag',
          group: 'hoofed',
        )).speciesKey,
      );
      // A catalog species, off.
      await tester.tap(speciesRow('coyote'));
      await tester.pumpAndSettle();
      // A catalog species, on, from its group (S07-30 AC2).
      await reveal(tester, find.byKey(const ValueKey('species-group-deer')));
      await tester.tap(find.byKey(const ValueKey('species-group-deer')));
      await tester.pumpAndSettle();
      await reveal(tester, speciesRow('mule_deer'));
      await tester.tap(speciesRow('mule_deer'));
      await tester.pumpAndSettle();
      // A custom species, off, with its switch.
      await reveal(tester, find.byKey(ValueKey('species-switch-$stag')));
      await tester.tap(find.byKey(ValueKey('species-switch-$stag')));
      await tester.pumpAndSettle();
      // The box didn't open: the switch only turns.
      expect(find.byKey(const ValueKey('species-box')), findsNothing);
      final (shown, notShown) = await parts(tester);
      expect(shown, contains('mule_deer'));
      expect(shown, isNot(contains('coyote')));
      expect(notShown, containsAll(['coyote', stag]));
      expect(notShown, isNot(contains('mule_deer')));
      expect(
        {
          for (final r in await h.repository.speciesFor(h.propertyId))
            r.speciesKey: (r.listed, r.isDeleted),
        },
        {
          'coyote': (false, false),
          'mule_deer': (true, false),
          stag: (false, false),
        },
      );
      // And back on: the same rows, listed again.
      await reveal(tester, speciesRow('coyote'));
      await tester.tap(speciesRow('coyote'));
      await tester.pumpAndSettle();
      final rows = await h.repository.speciesFor(h.propertyId);
      expect(rows, hasLength(3));
      expect(rows.firstWhere((r) => r.speciesKey == 'coyote').listed, isTrue);
      expect(
        await h.app.db
            .customSelect(
              'SELECT COUNT(*) AS n FROM property_species '
              'WHERE deleted_at IS NOT NULL',
            )
            .getSingle()
            .then((r) => r.read<int>('n')),
        0,
      );
    });

    for (final (name, error) in [
      ('refused', refusedWrite as Object),
      ('failed', Exception('disk full')),
    ]) {
      testWidgets('S07-5 AC5: a $name switch says "The species list '
          'couldn\'t be saved." and nothing moves', (tester) async {
        final h = await openScreen(tester);
        h.repository.failWith = error;
        await tester.tap(speciesRow('coyote'));
        await tester.pumpAndSettle();
        expect(
          find.text("The species list couldn't be saved."),
          findsOneWidget,
        );
        expect(switchValue(tester, 'coyote'), isTrue);
        expect(await h.repository.speciesFor(h.propertyId), isEmpty);
      });
    }
  });

  group('S07-5 AC3: adding and editing from the screen', () {
    testWidgets('S07-5 AC3: "Add a species" opens the box; "Add" lists the '
        'new species under "Shown in pickers" with its kind', (tester) async {
      final h = await openScreen(tester);
      await reveal(tester, find.byKey(const ValueKey('species-add-button')));
      await tester.tap(find.byKey(const ValueKey('species-add-button')));
      await tester.pumpAndSettle();
      expect(find.text('Add a species'), findsWidgets);
      await tester.enterText(boxName, 'Ringtail');
      await chooseKind(tester, 'Predators');
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      final key = (await h.repository.speciesFor(h.propertyId))
          .single
          .speciesKey;
      final (shown, _) = await parts(tester);
      expect(shown.last, key);
      await reveal(tester, speciesRow(key));
      expect(
        find.descendant(of: speciesRow(key), matching: find.text('Predators')),
        findsOneWidget,
      );
      expect(switchValue(tester, key), isTrue);
    });

    testWidgets('S07-5 AC3: tapping a custom species opens "Edit species" '
        'with its name and kind; "Save" renames it in place, keeping its '
        'key and part', (tester) async {
      late String stag;
      final h = await openScreen(
        tester,
        seed: (h) async {
          stag = (await h.repository.addCustom(
            h.propertyId,
            name: 'Red stag',
            group: 'hoofed',
          )).speciesKey;
          await h.repository.setListed(h.propertyId, stag, listed: false);
        },
      );
      // S07-30 AC2: under its kind's heading, closed at first.
      final hoofed = find.byKey(const ValueKey('species-group-hoofed'));
      await reveal(tester, hoofed);
      await tester.tap(hoofed);
      await tester.pumpAndSettle();
      await reveal(tester, speciesRow(stag));
      await tester.tap(
        find.descendant(of: speciesRow(stag), matching: find.text('Red stag')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Edit species'), findsOneWidget);
      expect(
        find.descendant(of: boxName, matching: find.text('Red stag')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: boxKind,
          matching: find.text('Other hoofed animals'),
        ),
        findsOneWidget,
      );
      await tester.enterText(boxName, 'Red deer');
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      final rowAfter = (await h.repository.speciesFor(h.propertyId)).single;
      expect(
        (rowAfter.speciesKey, rowAfter.name, rowAfter.listed),
        (stag, 'Red deer', false),
      );
      final (_, notShown) = await parts(tester);
      // S07-30 AC2: under its kind, after the file's other hoofed animals.
      expect(notShown.indexOf(stag), notShown.indexOf('nilgai') + 1);
      await reveal(tester, speciesRow(stag));
      expect(
        find.descendant(of: speciesRow(stag), matching: find.text('Red deer')),
        findsOneWidget,
      );
    });

    testWidgets("S07-5 AC3: a catalog species' name can't be edited: "
        'tapping it only turns its switch', (tester) async {
      await openScreen(tester);
      await tester.tap(
        find.descendant(
          of: speciesRow('coyote'),
          matching: find.text('Coyote'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('species-box')), findsNothing);
      expect(find.text('Edit species'), findsNothing);
    });
  });

  group('S07-5 AC8: 320 dp at 200% text', () {
    for (final brightness in Brightness.values) {
      testWidgets('S07-5 AC8 (${brightness.name}): the row doesn\'t overflow '
          'and is at least 48 dp', (tester) async {
        await useNarrowLargeText(tester, brightness);
        final h = await world();
        await pumpSpeciesApp(tester, h);
        await pushLocation(tester, AppRoutes.propertyDetails(h.propertyId));
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
        expectNoClippedText(tester, row);
      });

      testWidgets('S07-5 AC8 (${brightness.name}): the screen doesn\'t '
          'overflow, and every row and switch is at least 48 dp', (
        tester,
      ) async {
        await useNarrowLargeText(tester, brightness);
        late String stag;
        await openScreen(
          tester,
          seed: (h) async => stag = (await h.repository.addCustom(
            h.propertyId,
            name: 'A species with a rather long name, to wrap',
            group: 'hoofed',
          )).speciesKey,
        );
        await expectGuidelines(tester);
        final (shown, notShown) = await parts(tester);
        for (final key in [...shown, ...notShown]) {
          await reveal(tester, speciesRow(key));
          expect(
            tester.getSize(speciesRow(key)).height,
            greaterThanOrEqualTo(48),
            reason: key,
          );
          final toggle = find.descendant(
            of: speciesRow(key),
            matching: find.byType(Switch),
          );
          expect(tester.getSize(toggle).height, greaterThanOrEqualTo(48));
          expectNoClippedText(tester, speciesRow(key));
          expect(tester.takeException(), isNull);
        }
        expect(shown, contains(stag));
        final add = find.byKey(const ValueKey('species-add-button'));
        await reveal(tester, add);
        expect(tester.getSize(add).height, greaterThanOrEqualTo(48));
        expectNoClippedText(tester, add);
      });
    }
  });

  group("S07-5 AC9: the species file can't be loaded", () {
    TestApp failing() =>
        TestApp(speciesCatalog: () => throw const FormatException('bad'));

    testWidgets('S07-5 AC9: the screen says "The species list couldn\'t be '
        'loaded."', (tester) async {
      await openScreen(tester, app: failing());
      expect(find.text("The species list couldn't be loaded."), findsOneWidget);
      expect(find.byType(Switch), findsNothing);
    });

    testWidgets('S07-5 AC9: the row says so too, and still opens the '
        'screen', (tester) async {
      final h = await world(app: failing());
      await pumpSpeciesApp(tester, h);
      await pushLocation(tester, AppRoutes.propertyDetails(h.propertyId));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(summary).data,
        "The species list couldn't be loaded.",
      );
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byType(SpeciesScreen), findsOneWidget);
    });
  });

  group('S07-5 AC10: waits and surfaces', () {
    test('S07-5 AC10: every wait in the screen, the box and the picker is '
        "followed by the route's check (D48), by S05-18's scan", () {
      var waits = 0;
      for (final path in [
        'lib/features/properties/species_screen.dart',
        'lib/core/widgets/species_box.dart',
        'lib/core/widgets/species_picker.dart',
      ]) {
        final scan = scanLateAnswerSource(path, File(path).readAsStringSync());
        waits += scan.waits;
        expect(scan.problems, isEmpty, reason: path);
        expect(scan.exemptions, isEmpty, reason: path);
      }
      expect(waits, greaterThanOrEqualTo(3));
    });

    test('S07-5 AC10: the screen, the box and the picker are on the '
        "system bar guard's list (surface_scan.dart)", () {
      final keys = {for (final s in barSurfaces) s.scanKey};
      expect(
        keys,
        containsAll([
          "route '/properties/:propertyId/species'",
          'dialog core/widgets/species_box.dart showSpeciesBox',
          'page core/widgets/species_picker.dart SpeciesPicker.open',
        ]),
      );
    });

    testWidgets('S07-5 AC10: a switch whose write fails after the screen '
        'was left says nothing over what replaced it', (tester) async {
      final h = await openScreen(tester);
      h.repository
        ..failWith = refusedWrite
        ..hold = Completer<void>();
      await tester.tap(speciesRow('coyote'));
      await tester.pump();
      await tester.pageBack();
      await tester.pumpAndSettle();
      h.repository.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.text("The species list couldn't be saved."), findsNothing);
    });
  });

  group('S07-30 AC2, AC3: "Not shown" under its groups', () {
    Finder heading(String group) =>
        find.byKey(ValueKey('species-group-$group'));

    testWidgets('S07-30 AC2: "Not shown" shows each group as a heading with '
        'its count, all closed, under the heading "Not shown"; a heading '
        'opens and closes its species', (tester) async {
      useTallScreen(tester);
      await openScreen(tester);
      expect(groupHeadings(tester), [
        ('deer', 'Deer', 4, false),
        ('hoofed', 'Other hoofed animals', 5, false),
        ('turkey', 'Turkeys', 1, false),
        ('gameBird', 'Game birds', 3, false),
        ('waterfowl', 'Waterfowl', 4, false),
        ('predator', 'Predators', 7, false),
        ('smallGame', 'Small game', 3, false),
        ('nongame', 'Nongame', 16, false),
      ]);
      final notShownTop = tester
          .getTopLeft(find.byKey(const ValueKey('species-not-shown')))
          .dy;
      expect(tester.getTopLeft(heading('deer')).dy, greaterThan(notShownTop));
      expect(speciesRow('eastern_bluebird'), findsNothing);
      expect(speciesRow('mule_deer'), findsNothing);
      expect(
        tester.getSize(heading('waterfowl')).height,
        greaterThanOrEqualTo(48),
      );

      await tester.tap(heading('waterfowl'));
      await tester.pumpAndSettle();
      for (final key in [
        'ducks',
        'geese',
        'wood_duck',
        'black_bellied_whistling_duck',
      ]) {
        expect(speciesRow(key), findsOneWidget, reason: key);
        expect(switchValue(tester, key), isFalse, reason: key);
      }
      expect(speciesRow('mule_deer'), findsNothing);
      expect(
        [
          for (final h in groupHeadings(tester))
            if (h.$4) h.$1,
        ],
        ['waterfowl'],
      );

      await tester.tap(heading('waterfowl'));
      await tester.pumpAndSettle();
      expect(speciesRow('wood_duck'), findsNothing);
      expect([
        for (final h in groupHeadings(tester))
          if (h.$4) h.$1,
      ], isEmpty);
    });

    testWidgets('S07-30 AC3: the six shown first (O81) stay under "Shown in '
        'pickers", above the groups; a species turned on moves there, and one '
        'turned off goes under its group, which opens to show it', (
      tester,
    ) async {
      useTallScreen(tester);
      final h = await openScreen(tester);
      const shown = [
        'white_tailed_deer',
        'feral_hog',
        'rio_grande_turkey',
        'bobwhite_quail',
        'mourning_dove',
        'coyote',
      ];
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('species-shown'))).dy,
        lessThan(tester.getTopLeft(speciesRow(shown.first)).dy),
      );
      final firstGroup = tester.getTopLeft(heading('deer')).dy;
      for (final key in shown) {
        expect(
          tester.getTopLeft(speciesRow(key)).dy,
          lessThan(firstGroup),
          reason: key,
        );
      }

      await tester.tap(heading('nongame'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(speciesRow('eastern_bluebird'));
      await tester.tap(speciesRow('eastern_bluebird'));
      await tester.pumpAndSettle();
      final row = (await h.repository.speciesFor(h.propertyId)).single;
      expect((row.speciesKey, row.listed), ('eastern_bluebird', true));
      await toTop(tester);
      expect(
        tester.getTopLeft(speciesRow('eastern_bluebird')).dy,
        lessThan(tester.getTopLeft(heading('deer')).dy),
      );
      expect(groupHeadings(tester).last, ('nongame', 'Nongame', 15, true));

      // Turned off, feral hog goes under "Feral hogs", opened.
      await tester.tap(speciesRow('feral_hog'));
      await tester.pumpAndSettle();
      expect(groupHeadings(tester).firstWhere((g) => g.$1 == 'hog'), (
        'hog',
        'Feral hogs',
        1,
        true,
      ));
      expect(
        tester.getTopLeft(speciesRow('feral_hog')).dy,
        greaterThan(tester.getTopLeft(heading('hog')).dy),
      );
      expect(switchValue(tester, 'feral_hog'), isFalse);
    });
  });
}
