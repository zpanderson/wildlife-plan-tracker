// S07-5 AC6 to AC10 and S07-21: the forms' species picker
// (core/widgets/species_picker.dart), tested on its own, with no form.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/widgets/species_picker.dart';

import '../../support/home_helpers.dart' show useTallScreen;
import '../../support/species_helpers.dart';
import '../../support/test_app.dart';

void main() {
  const listed = [
    'white_tailed_deer',
    'feral_hog',
    'rio_grande_turkey',
    'bobwhite_quail',
    'mourning_dove',
    'coyote',
  ];
  Finder pick(String key) => find.byKey(ValueKey('species-pick-$key'));
  Finder morePick(String key) => find.byKey(ValueKey('species-more-$key'));
  final more = find.byKey(const ValueKey('species-more'));
  final add = find.byKey(const ValueKey('species-add'));

  Future<SpeciesHarness> openPicker(
    WidgetTester tester, {
    TestApp? app,
    Future<void> Function(SpeciesHarness h)? seed,
  }) async {
    final h = await speciesHarness(app ?? TestApp());
    await seed?.call(h);
    await h.pump(tester);
    await h.openPicker(tester);
    return h;
  }

  /// The keys of the picker's rows, top to bottom, scrolling through it.
  Future<List<String>> rowsInOrder(WidgetTester tester) async {
    final seen = <String>[];
    final list = find.descendant(
      of: find.byType(SpeciesPicker),
      matching: find.byType(Scrollable),
    );
    for (var i = 0; i < 40; i++) {
      final rows =
          find
              .descendant(
                of: find.byType(SpeciesPicker),
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is ListTile &&
                      w.key is ValueKey<String> &&
                      (w.key! as ValueKey<String>).value.startsWith('species-'),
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
      for (final row in rows) {
        final key = (row.widget.key! as ValueKey<String>).value;
        if (!seen.contains(key)) seen.add(key);
      }
      if (seen.contains('species-add')) break;
      await tester.drag(list.first, const Offset(0, -200));
      await tester.pumpAndSettle();
    }
    return seen;
  }

  group('S07-5 AC6: the picker', () {
    testWidgets('S07-5 AC6: titled "Species", it shows the listed species, '
        'then "More species", then "Add a species"; "More species" opens '
        'the rest of the bundled list', (tester) async {
      await openPicker(tester);
      expect(find.widgetWithText(AppBar, 'Species'), findsOneWidget);
      expect(await rowsInOrder(tester), [
        for (final key in listed) 'species-pick-$key',
        'species-more',
        'species-add',
      ]);
      expect(find.text('More species'), findsOneWidget);
      expect(find.text('Add a species'), findsOneWidget);
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.pumpAndSettle();
      // S07-30 AC2: the groups start closed.
      await openSpeciesGroups(tester, find.byType(SpeciesPicker));
      final order = await rowsInOrder(tester);
      final catalog = diskSpeciesCatalog();
      expect(order, [
        for (final key in listed) 'species-pick-$key',
        'species-more',
        for (final s in catalog.species)
          if (!listed.contains(s.key)) 'species-more-${s.key}',
        'species-add',
      ]);
    });

    // S07-21 (2026-12-14): the unlisted custom species was in neither
    // part of the picker (S07-5's reading 3); it is now in "More species",
    // after the bundled list. The listed one is still with the listed
    // species, by name, with its kind, and only there.
    testWidgets("S07-5 AC6: the property's own listed species follow the "
        "file's, by name, with their kind; unlisted ones are in \"More "
        'species" (S07-21)', (tester) async {
      late String stag;
      late String emu;
      await openPicker(
        tester,
        seed: (h) async {
          stag = (await h.repository.addCustom(
            h.propertyId,
            name: 'Red stag',
            group: 'hoofed',
          )).speciesKey;
          emu = (await h.repository.addCustom(
            h.propertyId,
            name: 'Emu',
            group: 'other',
          )).speciesKey;
          await h.repository.setListed(h.propertyId, emu, listed: false);
          await h.repository.setListed(h.propertyId, 'coyote', listed: false);
        },
      );
      await tester.tap(more);
      await tester.pumpAndSettle();
      // S07-30 AC2: the groups start closed.
      await openSpeciesGroups(tester, find.byType(SpeciesPicker));
      final order = await rowsInOrder(tester);
      expect(order.take(6), [
        for (final key in listed.where((k) => k != 'coyote'))
          'species-pick-$key',
        'species-pick-$stag',
      ]);
      expect(order, contains('species-more-coyote'));
      expect(order.where((k) => k.contains('custom.')), [
        'species-pick-$stag',
        'species-more-$emu',
      ]);
      await tester.dragUntilVisible(
        pick(stag),
        find.byType(Scrollable).last,
        const Offset(0, 200),
      );
      expect(
        find.descendant(
          of: pick(stag),
          matching: find.text('Other hoofed animals'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('S07-5 AC6: a listed species returns as it is, writing '
        'nothing', (tester) async {
      final h = await openPicker(tester);
      await tester.tap(pick('feral_hog'));
      await tester.pumpAndSettle();
      expect(find.byType(SpeciesPicker), findsNothing);
      expect(h.picked.single!.key, 'feral_hog');
      expect(h.picked.single!.name, 'Feral hog');
      expect(await h.repository.speciesFor(h.propertyId), isEmpty);
    });

    testWidgets('S07-5 AC6: a species from "More species" is listed for the '
        'property and returned', (tester) async {
      final h = await openPicker(tester);
      await tester.tap(more);
      await tester.pumpAndSettle();
      // S07-30 AC2: the groups start closed.
      await openSpeciesGroups(tester, find.byType(SpeciesPicker));
      await tester.tap(morePick('mule_deer'));
      await tester.pumpAndSettle();
      expect(find.byType(SpeciesPicker), findsNothing);
      expect(h.picked.single!.key, 'mule_deer');
      expect(h.picked.single!.name, 'Mule deer');
      final row = (await h.repository.speciesFor(h.propertyId)).single;
      expect((row.speciesKey, row.listed), ('mule_deer', true));
      // Opened again, it is with the listed species.
      await h.openPicker(tester);
      expect(pick('mule_deer'), findsOneWidget);
    });

    for (final (name, error) in [
      ('refused', refusedWrite as Object),
      ('failed', Exception('disk full')),
    ]) {
      testWidgets('S07-5 AC6: a $name write from "More species" says "The '
          'species list couldn\'t be saved." and the picker stays', (
        tester,
      ) async {
        final h = await openPicker(tester);
        h.repository.failWith = error;
        await tester.tap(more);
        await tester.pumpAndSettle();
        // S07-30 AC2: the groups start closed.
        await openSpeciesGroups(tester, find.byType(SpeciesPicker));
        await tester.tap(morePick('mule_deer'));
        await tester.pumpAndSettle();
        expect(
          find.text("The species list couldn't be saved."),
          findsOneWidget,
        );
        expect(find.byType(SpeciesPicker), findsOneWidget);
        expect(h.picked, isEmpty);
        h.repository.failWith = null;
        await tester.tap(morePick('mule_deer'));
        await tester.pumpAndSettle();
        expect(h.picked.single!.key, 'mule_deer');
      });
    }

    testWidgets('S07-5 AC6: Back returns nothing', (tester) async {
      final h = await openPicker(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(h.picked, [null]);
    });
  });

  group('S07-21: the unlisted custom species in "More species"', () {
    /// Home Ranch with "Red stag" and "Emu" turned off, "Bison" listed and
    /// coyote turned off; their keys by name.
    Future<Map<String, String>> seedOwn(SpeciesHarness h) async {
      final keys = <String, String>{};
      for (final (name, group, listed) in [
        ('Red stag', 'hoofed', false),
        ('Bison', 'nongame', true),
        ('Emu', 'other', false),
      ]) {
        final row = await h.repository.addCustom(
          h.propertyId,
          name: name,
          group: group,
        );
        keys[name] = row.speciesKey;
        if (!listed) {
          await h.repository.setListed(
            h.propertyId,
            row.speciesKey,
            listed: false,
          );
        }
      }
      await h.repository.setListed(h.propertyId, 'coyote', listed: false);
      return keys;
    }

    /// The species keys under the "Species" screen's "Not shown", in
    /// order, read from the whole app.
    Future<List<String>> screenNotShown(
      WidgetTester tester,
      SpeciesHarness h,
    ) async {
      await pumpSpeciesApp(tester, h);
      await pushLocation(tester, AppRoutes.species(h.propertyId));
      // S07-30 AC2: the groups start closed.
      await openSpeciesGroups(
        tester,
        find.byKey(const ValueKey('species-list')),
      );
      final scrollable = find.descendant(
        of: find.byKey(const ValueKey('species-list')),
        matching: find.byType(Scrollable),
      );
      final seen = <String>[];
      for (var i = 0; i < 60; i++) {
        final items =
            find
                .descendant(
                  of: scrollable,
                  matching: find.byWidgetPredicate((w) {
                    final key = w.key;
                    return key is ValueKey<String> &&
                        key.value.startsWith('species-') &&
                        !key.value.startsWith('species-switch-') &&
                        !key.value.startsWith('species-group-') &&
                        key.value != 'species-list';
                  }),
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
          if (!seen.contains(key)) seen.add(key);
        }
        final position = tester.state<ScrollableState>(scrollable).position;
        if (position.pixels >= position.maxScrollExtent) break;
        await tester.drag(scrollable, const Offset(0, -200));
        await tester.pumpAndSettle();
      }
      return [
        for (final key in seen.skip(seen.indexOf('species-not-shown') + 1))
          key.substring('species-'.length),
      ];
    }

    testWidgets('S07-21 AC1: opened, "More species" lists the rest of the '
        'bundled list in file order, then the unlisted custom species by '
        'name, then "Add a species": the "Species" screen\'s "Not shown"', (
      tester,
    ) async {
      final h = await speciesHarness(TestApp());
      final own = await seedOwn(h);
      final notShown = await screenNotShown(tester, h);
      final catalog = diskSpeciesCatalog();
      // S07-30 AC2: under the file's groups, each group's bundled species
      // in file order, then its custom species by name: "Red stag" under
      // "Other hoofed animals", "Emu" under "Other".
      final ownByGroup = {
        'hoofed': [own['Red stag']!],
        'other': [own['Emu']!],
      };
      final grouped = [
        for (final g in catalog.groups) ...[
          for (final s in catalog.species)
            if (s.group == g.key &&
                (s.key == 'coyote' || !listed.contains(s.key)))
              s.key,
          ...?ownByGroup[g.key],
        ],
      ];
      expect(notShown, grouped);

      await h.pump(tester);
      await h.openPicker(tester);
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.pumpAndSettle();
      // S07-30 AC2: the groups start closed.
      await openSpeciesGroups(tester, find.byType(SpeciesPicker));
      final order = await rowsInOrder(tester);
      final fold = order.sublist(
        order.indexOf('species-more') + 1,
        order.indexOf('species-add'),
      );
      expect(fold, [for (final key in notShown) 'species-more-$key']);
      expect(order.last, 'species-add');
      // Each custom row shows its name as typed, without its kind.
      for (final name in ['Emu', 'Red stag']) {
        final row = morePick(own[name]!);
        await tester.dragUntilVisible(
          row,
          find.byType(Scrollable).last,
          const Offset(0, 200),
        );
        expect(
          find.descendant(of: row, matching: find.text(name)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: row, matching: find.text('Other')),
          findsNothing,
        );
        expect(
          find.descendant(of: row, matching: find.text('Other hoofed animals')),
          findsNothing,
        );
      }
      // The listed custom species is with the listed ones, not the fold.
      expect(order, contains('species-pick-${own['Bison']}'));
      expect(fold, isNot(contains('species-more-${own['Bison']}')));
    });

    testWidgets('S07-21 AC2: "Red stag" picked from "More species" is listed '
        'on its own row, its key unchanged, and returned; it is then among '
        'the listed species', (tester) async {
      late Map<String, String> own;
      final h = await openPicker(
        tester,
        seed: (h) async => own = await seedOwn(h),
      );
      final stag = own['Red stag']!;
      final db = h.app.db;
      final before = await db.select(db.propertySpecies).get();
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.pumpAndSettle();
      // S07-30 AC2: the groups start closed.
      await openSpeciesGroups(tester, find.byType(SpeciesPicker));
      await tester.scrollUntilVisible(
        morePick(stag),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(morePick(stag));
      await tester.pumpAndSettle();
      await tester.tap(morePick(stag));
      await tester.pumpAndSettle();
      expect(find.byType(SpeciesPicker), findsNothing);
      final picked = h.picked.single!;
      expect((picked.key, picked.name), (stag, 'Red stag'));
      expect(picked.group!.key, 'hoofed');
      final after = await db.select(db.propertySpecies).get();
      expect(after.length, before.length, reason: 'no new row');
      final row = after.singleWhere((r) => r.speciesKey == stag);
      final was = before.singleWhere((r) => r.speciesKey == stag);
      expect((row.id, row.listed, row.name), (was.id, 1, 'Red stag'));
      expect(after.where((r) => r.name == 'Red stag'), hasLength(1));
      // Opened again, it is with the listed species, and not in the fold.
      await h.openPicker(tester);
      final order = await rowsInOrder(tester);
      expect(order, contains('species-pick-$stag'));
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.pumpAndSettle();
      // S07-30 AC2: the groups start closed.
      await openSpeciesGroups(tester, find.byType(SpeciesPicker));
      expect(await rowsInOrder(tester), isNot(contains('species-more-$stag')));
    });

    for (final (name, error) in [
      ('refused', refusedWrite as Object),
      ('failed', Exception('disk full')),
    ]) {
      testWidgets('S07-21 AC3: a $name write for "Red stag" says "The species '
          'list couldn\'t be saved." and the picker stays', (tester) async {
        late Map<String, String> own;
        final h = await openPicker(
          tester,
          seed: (h) async => own = await seedOwn(h),
        );
        final stag = own['Red stag']!;
        h.repository.failWith = error;
        await tester.ensureVisible(more);
        await tester.tap(more);
        await tester.pumpAndSettle();
        // S07-30 AC2: the groups start closed.
        await openSpeciesGroups(tester, find.byType(SpeciesPicker));
        await tester.scrollUntilVisible(
          morePick(stag),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(morePick(stag));
        await tester.pumpAndSettle();
        await tester.tap(morePick(stag));
        await tester.pumpAndSettle();
        expect(
          find.text("The species list couldn't be saved."),
          findsOneWidget,
        );
        expect(find.byType(SpeciesPicker), findsOneWidget);
        expect(h.picked, isEmpty);
        final row = (await h.repository.speciesFor(h.propertyId))
            .singleWhere((r) => r.speciesKey == stag);
        expect(row.listed, isFalse);
        h.repository.failWith = null;
        await tester.tap(morePick(stag));
        await tester.pumpAndSettle();
        expect(h.picked.single!.key, stag);
      });
    }

    for (final brightness in Brightness.values) {
      testWidgets('S07-21 AC5 (${brightness.name}): at 320 dp and 200% text, '
          'the open fold with a custom species doesn\'t overflow and every '
          'row is at least 48 dp', (tester) async {
        await useNarrowLargeText(tester, brightness);
        late String own;
        await openPicker(
          tester,
          seed: (h) async {
            own = (await h.repository.addCustom(
              h.propertyId,
              name: 'A species of our own with a rather long name, to wrap',
              group: 'hoofed',
            )).speciesKey;
            await h.repository.setListed(h.propertyId, own, listed: false);
          },
        );
        await tester.scrollUntilVisible(
          more,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(more);
        await tester.pumpAndSettle();
        // S07-30 AC2: the groups start closed.
        await openSpeciesGroups(tester, find.byType(SpeciesPicker));
        await expectGuidelines(tester);
        final rows = await rowsInOrder(tester);
        expect(rows, contains('species-more-$own'));
        expect(rows.last, 'species-add');
        for (final key in rows) {
          final row = find.byKey(ValueKey(key));
          await tester.dragUntilVisible(
            row,
            find.byType(Scrollable).last,
            const Offset(0, 200),
          );
          await tester.pumpAndSettle();
          expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
          expectNoClippedText(tester, row);
          expect(tester.takeException(), isNull);
        }
      });
    }
  });

  group('S07-5 AC7: "Add a species" from the picker', () {
    testWidgets('S07-5 AC7: it opens the box, and "Add" returns the new '
        'species, picked', (tester) async {
      final h = await openPicker(tester);
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(find.text('Add a species'), findsWidgets);
      expect(boxName, findsOneWidget);
      await tester.enterText(boxName, 'Ringtail');
      await chooseKind(tester, 'Predators');
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      expect(find.byType(SpeciesPicker), findsNothing);
      final species = h.picked.single!;
      expect(species.key, startsWith('custom.'));
      expect(species.name, 'Ringtail');
      expect(species.group!.key, 'predator');
      final row = (await h.repository.speciesFor(h.propertyId)).single;
      expect((row.speciesKey, row.listed), (species.key, true));
    });

    testWidgets('S07-5 AC7: the box left without adding keeps the picker '
        'open', (tester) async {
      final h = await openPicker(tester);
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pumpAndSettle();
      await tester.tap(boxCancel);
      await tester.pumpAndSettle();
      expect(find.byType(SpeciesPicker), findsOneWidget);
      expect(h.picked, isEmpty);
    });
  });

  group('S07-5 AC8: 320 dp at 200% text', () {
    for (final brightness in Brightness.values) {
      testWidgets('S07-5 AC8 (${brightness.name}): the picker doesn\'t '
          'overflow and every row is at least 48 dp', (tester) async {
        await useNarrowLargeText(tester, brightness);
        await openPicker(
          tester,
          seed: (h) => h.repository.addCustom(
            h.propertyId,
            name: 'A species with a rather long name, to wrap',
            group: 'hoofed',
          ),
        );
        await tester.scrollUntilVisible(
          more,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(more);
        await tester.pumpAndSettle();
        // S07-30 AC2: the groups start closed.
        await openSpeciesGroups(tester, find.byType(SpeciesPicker));
        await expectGuidelines(tester);
        final rows = await rowsInOrder(tester);
        expect(rows.last, 'species-add');
        for (final key in rows) {
          final row = find.byKey(ValueKey(key));
          await tester.dragUntilVisible(
            row,
            find.byType(Scrollable).last,
            const Offset(0, 200),
          );
          await tester.pumpAndSettle();
          expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
          expectNoClippedText(tester, row);
          expect(tester.takeException(), isNull);
        }
      });
    }
  });

  testWidgets("S07-5 AC9: the species file that can't be loaded: the picker "
      'says "The species list couldn\'t be loaded."', (tester) async {
    await openPicker(
      tester,
      app: TestApp(speciesCatalog: () => throw const FormatException('bad')),
    );
    expect(find.text("The species list couldn't be loaded."), findsOneWidget);
    expect(add, findsNothing);
  });

  group('S07-5 AC10: after a wait, the route check (D48)', () {
    testWidgets('S07-5 AC10: a "More species" write that answers after '
        'another page covers the picker returns nothing and closes nothing', (
      tester,
    ) async {
      final h = await openPicker(tester);
      final hold = h.repository.hold = Completer<void>();
      await tester.tap(more);
      await tester.pumpAndSettle();
      // S07-30 AC2: the groups start closed.
      await openSpeciesGroups(tester, find.byType(SpeciesPicker));
      await tester.tap(morePick('mule_deer'));
      await tester.pump();
      unawaited(
        Navigator.of(tester.element(more)).push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('On top')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      hold.complete();
      await tester.pumpAndSettle();
      expect(find.text('On top'), findsOneWidget);
      expect(h.picked, isEmpty);
      // Back on the picker, it is not stuck, and can be used again.
      Navigator.of(tester.element(find.text('On top'))).pop();
      await tester.pumpAndSettle();
      // The write was made: mule deer is listed now.
      await tester.tap(pick('mule_deer'));
      await tester.pumpAndSettle();
      expect(h.picked.single!.key, 'mule_deer');
    });

    testWidgets('S07-5 AC10: a failure that answers after another page '
        'covers the picker says nothing over it', (tester) async {
      final h = await openPicker(tester);
      final hold = h.repository.hold = Completer<void>();
      h.repository.failWith = refusedWrite;
      await tester.tap(more);
      await tester.pumpAndSettle();
      // S07-30 AC2: the groups start closed.
      await openSpeciesGroups(tester, find.byType(SpeciesPicker));
      await tester.tap(morePick('mule_deer'));
      await tester.pump();
      unawaited(
        Navigator.of(tester.element(more)).push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('On top')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      hold.complete();
      await tester.pumpAndSettle();
      expect(find.text("The species list couldn't be saved."), findsNothing);
    });
  });

  group('S07-30 AC2, AC3: "More species" under its groups', () {
    // The file's groups with species not shown by default, and how many.
    const closedHeadings = [
      ('deer', 'Deer', 4, false),
      ('hoofed', 'Other hoofed animals', 5, false),
      ('turkey', 'Turkeys', 1, false),
      ('gameBird', 'Game birds', 3, false),
      ('waterfowl', 'Waterfowl', 4, false),
      ('predator', 'Predators', 7, false),
      ('smallGame', 'Small game', 3, false),
      ('nongame', 'Nongame', 16, false),
    ];
    Finder heading(String group) =>
        find.byKey(ValueKey('species-more-group-$group'));

    testWidgets('S07-30 AC2: opened, "More species" shows each group as a '
        'heading with its count, all closed; a heading opens and closes its '
        'species, with a 56 dp row and its state for a screen reader', (
      tester,
    ) async {
      useTallScreen(tester);
      final semantics = tester.ensureSemantics();
      await openPicker(tester);
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(groupHeadings(tester), closedHeadings);
      expect(
        find.byKey(const ValueKey('species-more-mule_deer')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('species-more-eastern_bluebird')),
        findsNothing,
      );
      expect(
        tester.getSemantics(heading('nongame')),
        isSemantics(
          label: 'Nongame\n16 species',
          isButton: true,
          hasExpandedState: true,
          isExpanded: false,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSize(heading('nongame')).height,
        greaterThanOrEqualTo(48),
      );

      await tester.tap(heading('nongame'));
      await tester.pumpAndSettle();
      final catalog = diskSpeciesCatalog();
      final nongame = [
        for (final s in catalog.species)
          if (s.group == 'nongame') 'species-more-${s.key}',
      ];
      expect(nongame, hasLength(16));
      final order = await rowsInOrder(tester);
      expect(
        order.where((k) => k.startsWith('species-more-')).toList(),
        nongame,
      );
      expect(
        tester.getSemantics(heading('nongame')),
        isSemantics(isExpanded: true),
      );
      expect(
        [
          for (final h in groupHeadings(tester))
            if (h.$4) h.$1,
        ],
        ['nongame'],
      );

      await tester.tap(heading('nongame'));
      await tester.pumpAndSettle();
      expect(groupHeadings(tester), closedHeadings);
      expect(
        find.byKey(const ValueKey('species-more-eastern_bluebird')),
        findsNothing,
      );
      semantics.dispose();
    });

    testWidgets('S07-30 AC3: the species shown first (O81) stay above "More '
        'species" and its groups; one picked from a group is shown with them '
        'next time, under no heading', (tester) async {
      useTallScreen(tester);
      final h = await openPicker(tester);
      await tester.tap(more);
      await tester.pumpAndSettle();
      final order = await rowsInOrder(tester);
      expect(order, [
        for (final key in listed) 'species-pick-$key',
        'species-more',
        'species-add',
      ]);
      final moreTop = tester.getTopLeft(more).dy;
      for (final key in listed) {
        expect(tester.getTopLeft(pick(key)).dy, lessThan(moreTop), reason: key);
      }
      for (final group in closedHeadings) {
        expect(
          tester.getTopLeft(heading(group.$1)).dy,
          greaterThan(moreTop),
          reason: group.$1,
        );
      }
      await tester.tap(heading('nongame'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(morePick('eastern_bluebird'));
      await tester.tap(morePick('eastern_bluebird'));
      await tester.pumpAndSettle();
      expect(h.picked.single!.key, 'eastern_bluebird');

      await h.openPicker(tester);
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect((await rowsInOrder(tester)).take(7), [
        for (final key in listed) 'species-pick-$key',
        'species-pick-eastern_bluebird',
      ]);
      expect(
        tester.getTopLeft(pick('eastern_bluebird')).dy,
        lessThan(tester.getTopLeft(more).dy),
      );
      expect(groupHeadings(tester).last, ('nongame', 'Nongame', 15, false));
    });
  });
}
