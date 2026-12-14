// S07-5 AC6 to AC10: the forms' species picker
// (core/widgets/species_picker.dart), tested on its own, with no form.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/widgets/species_picker.dart';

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

    testWidgets("S07-5 AC6: the property's own listed species follow the "
        "file's, by name, with their kind; unlisted ones aren't in the "
        'picker', (tester) async {
      late String stag;
      await openPicker(
        tester,
        seed: (h) async {
          stag = (await h.repository.addCustom(
            h.propertyId,
            name: 'Red stag',
            group: 'hoofed',
          )).speciesKey;
          final emu = await h.repository.addCustom(
            h.propertyId,
            name: 'Emu',
            group: 'other',
          );
          await h.repository.setListed(
            h.propertyId,
            emu.speciesKey,
            listed: false,
          );
          await h.repository.setListed(h.propertyId, 'coyote', listed: false);
        },
      );
      await tester.tap(more);
      await tester.pumpAndSettle();
      final order = await rowsInOrder(tester);
      expect(order.take(6), [
        for (final key in listed.where((k) => k != 'coyote'))
          'species-pick-$key',
        'species-pick-$stag',
      ]);
      expect(order, contains('species-more-coyote'));
      expect(order.where((k) => k.contains('custom.')), ['species-pick-$stag']);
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
}
