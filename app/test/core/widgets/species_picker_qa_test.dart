// QA for the forms' species picker (core/widgets/species_picker.dart;
// S07-5 AC6, AC7, AC9): a catalog species turned off and picked again from
// "More species", a custom species turned off (in "More species" since
// S07-21), a list with nothing left for
// "More species", a second tap while a write is held, and rows that can't
// be read. Round 5 (S07-21): a custom species turned off, picked from
// "More species" in a count's form, counted and saved under its own key.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_species_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/widgets/species_picker.dart';

import '../../support/census_form_helpers.dart';
import '../../support/schedule_helpers.dart' show pushTo;
import '../../support/species_helpers.dart';
import '../../support/test_app.dart';

/// A repository whose rows can't be read.
class _UnreadableRows extends TestSpeciesRepository {
  _UnreadableRows(super.app);

  @override
  Stream<List<PropertySpeciesInfo>> watchSpeciesFor(String propertyId) =>
      Stream.error(StateError('rows unreadable'));
}

void main() {
  Finder pick(String key) => find.byKey(ValueKey('species-pick-$key'));
  Finder morePick(String key) => find.byKey(ValueKey('species-more-$key'));
  final more = find.byKey(const ValueKey('species-more'));
  final add = find.byKey(const ValueKey('species-add'));

  Future<SpeciesHarness> openPicker(
    WidgetTester tester, {
    Future<void> Function(SpeciesHarness h)? seed,
  }) async {
    final h = await speciesHarness(TestApp());
    await seed?.call(h);
    await h.pump(tester);
    await h.openPicker(tester);
    return h;
  }

  /// Every row key the picker has, scrolling it from top to bottom.
  Future<List<String>> allRows(WidgetTester tester) async {
    final scrollable = find
        .descendant(
          of: find.byType(SpeciesPicker),
          matching: find.byType(Scrollable),
        )
        .first;
    final seen = <String>[];
    for (var i = 0; i < 60; i++) {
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
      final position = tester.state<ScrollableState>(scrollable).position;
      if (position.pixels >= position.maxScrollExtent) break;
      await tester.drag(scrollable, const Offset(0, -200));
      await tester.pumpAndSettle();
    }
    return seen;
  }

  testWidgets('QA S07-5 AC6 (round 3): a catalog species turned off on the '
      'screen is under "More species"; picking it lists the same row again '
      '(no second row) and returns it, and the picker then shows it in its '
      "file's place", (tester) async {
    final h = await openPicker(
      tester,
      seed: (h) =>
          h.repository.setListed(h.propertyId, 'feral_hog', listed: false),
    );
    expect(pick('feral_hog'), findsNothing);
    await tester.tap(more);
    await tester.pumpAndSettle();
    // S07-30 AC2: the groups start closed.
    await openSpeciesGroups(tester, find.byType(SpeciesPicker));
    await tester.scrollUntilVisible(
      morePick('feral_hog'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(morePick('feral_hog'));
    await tester.pumpAndSettle();
    expect(h.picked.single!.key, 'feral_hog');
    final rows = await h.repository.speciesFor(h.propertyId);
    expect(rows, hasLength(1));
    expect(rows.single.id, propertySpeciesId(h.propertyId, 'feral_hog'));
    expect(rows.single.listed, isTrue);

    await h.openPicker(tester);
    final order = await allRows(tester);
    expect(order.take(3), [
      'species-pick-white_tailed_deer',
      'species-pick-feral_hog',
      'species-pick-rio_grande_turkey',
    ]);
  });

  // S07-21 (2026-12-14): the species turned off was in neither part of the
  // picker (QA round 3's observation 13); it is now in "More species", and
  // only there. "Add a species" with its name still advises it and still
  // adds a new species, as before.
  testWidgets("QA S07-5 AC6, AC7 (round 3), S07-21 AC1: the property's own "
      'species turned off is in "More species" alone (changed by S07-21); '
      '"Add a species" with its name advises it and returns a new species, '
      'picked; the one turned off stays off', (tester) async {
    late String ringtail;
    final h = await openPicker(
      tester,
      seed: (h) async {
        ringtail = (await h.repository.addCustom(
          h.propertyId,
          name: 'Ringtail',
          group: 'predator',
        )).speciesKey;
        await h.repository.setListed(h.propertyId, ringtail, listed: false);
      },
    );
    await tester.tap(more);
    await tester.pumpAndSettle();
    // S07-30 AC2: the groups start closed.
    await openSpeciesGroups(tester, find.byType(SpeciesPicker));
    final order = await allRows(tester);
    expect(order.where((k) => k.contains(ringtail)), [
      'species-more-$ringtail',
    ]);
    expect(order.last, 'species-add');

    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    await tester.enterText(boxName, 'Ringtail');
    await tester.pump();
    expect(
      tester.widget<Text>(boxSameName).data,
      'Another species is already called Ringtail.',
    );
    await tester.tap(boxSave);
    await tester.pumpAndSettle();
    final picked = h.picked.single!;
    expect(picked.key, isNot(ringtail));
    expect(isCustomSpeciesKey(picked.key), isTrue);
    expect(picked.name, 'Ringtail');
    final rows = {
      for (final r in await h.repository.speciesFor(h.propertyId))
        r.speciesKey: r.listed,
    };
    expect(rows, {ringtail: false, picked.key: true});
  });

  testWidgets('QA S07-5 AC6 (round 3): with every bundled species listed, '
      'there is no "More species"; "Add a species" follows the listed '
      'species', (tester) async {
    final catalog = diskSpeciesCatalog();
    await openPicker(
      tester,
      seed: (h) async {
        for (final s in catalog.species) {
          await h.repository.setListed(h.propertyId, s.key, listed: true);
        }
      },
    );
    expect(more, findsNothing);
    final order = await allRows(tester);
    expect(order, [
      for (final s in catalog.species) 'species-pick-${s.key}',
      'species-add',
    ]);
  });

  testWidgets('QA S07-5 AC6 (round 3): while a "More species" write is '
      'held, another species can\'t be picked; the picker returns the first '
      'once, and lists it alone', (tester) async {
    final h = await openPicker(tester);
    final hold = h.repository.hold = Completer<void>();
    await tester.tap(more);
    await tester.pumpAndSettle();
    // S07-30 AC2: the groups start closed.
    await openSpeciesGroups(tester, find.byType(SpeciesPicker));
    await tester.tap(morePick('mule_deer'));
    await tester.pump();
    await tester.tap(morePick('axis_deer'), warnIfMissed: false);
    await tester.tap(pick('coyote'), warnIfMissed: false);
    await tester.pump();
    expect(find.byType(SpeciesPicker), findsOneWidget);
    hold.complete();
    await tester.pumpAndSettle();
    expect(h.picked, hasLength(1));
    expect(h.picked.single!.key, 'mule_deer');
    final rows = await h.repository.speciesFor(h.propertyId);
    expect([for (final r in rows) r.speciesKey], ['mule_deer']);
  });

  testWidgets("QA S07-5 AC9 (round 3): when the property's species rows "
      'can\'t be read, the picker says "The species list couldn\'t be '
      'loaded." too', (tester) async {
    final app = TestApp();
    final h = SpeciesHarness(app, _UnreadableRows(app));
    h.propertyId = (await app.addProperty('Home Ranch')).id;
    await h.pump(tester);
    await h.openPicker(tester);
    expect(find.text("The species list couldn't be loaded."), findsOneWidget);
    expect(add, findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(h.picked, [null]);
  });

  testWidgets('QA S07-21 AC1, AC2 (round 5): in a count\'s form, "Red stag" '
      'turned off is picked from "More species", counted and saved under its '
      'own key; its one row is listed again and no species is added', (
    tester,
  ) async {
    final (app, property, practices) = await censusApp();
    final species = PropertySpeciesRepository(
      app.db,
      clock: app.clock,
      currentUserId: () async => 'local:test-user',
    );
    final stag = await species.addCustom(
      property.id,
      name: 'Red stag',
      group: 'hoofed',
    );
    await species.setListed(property.id, stag.speciesKey, listed: false);
    await pumpCensusApp(tester, app);
    await pushTo(tester, AppRoutes.logPractice(practices[0].practiceKey));
    await tapShown(tester, find.byKey(const ValueKey('count-another-species')));
    expect(pick(stag.speciesKey), findsNothing);
    await tester.tap(more);
    await tester.pumpAndSettle();
    // S07-30 AC2: the groups start closed.
    await openSpeciesGroups(tester, find.byType(SpeciesPicker));
    await tester.scrollUntilVisible(
      morePick(stag.speciesKey),
      200,
      scrollable: find
          .descendant(
            of: find.byType(SpeciesPicker),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(morePick(stag.speciesKey));
    await tester.pumpAndSettle();
    expect(find.byType(SpeciesPicker), findsNothing);
    expect(
      find.byKey(ValueKey('counts-row-${stag.speciesKey}')),
      findsOneWidget,
    );
    final males = (speciesKey: stag.speciesKey, classKey: 'adultMale');
    await enterCount(tester, males, '2');
    await tapSave(tester);

    final entry = (await liveEntries(app)).single;
    final survey = (await surveysOf(app, entry.id)).single;
    expect(await countsOf(app, survey.id), {males: 2});
    final rows = await species.speciesFor(property.id);
    expect(rows, hasLength(1));
    expect(rows.single.speciesKey, stag.speciesKey);
    expect(rows.single.stamps.id, stag.stamps.id);
    expect(rows.single.name, 'Red stag');
    expect(rows.single.listed, isTrue);
  });
}
