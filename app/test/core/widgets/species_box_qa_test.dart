// QA for the "Add a species" and "Edit species" box
// (core/widgets/species_box.dart; S07-5 AC3 to AC5, AC9): the name's
// length in user-perceived characters, D41's write-on-change against
// another writer, the discard guard on "Edit species", the same-name
// advice that never blocks, and the box when the species file can't be
// loaded.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/widgets/advice_view.dart';

import '../../support/species_helpers.dart';
import '../../support/test_app.dart';

/// [TestSpeciesRepository] that counts its writes.
class _CountingRepository extends TestSpeciesRepository {
  _CountingRepository(super.app);

  var adds = 0;
  var renames = 0;

  @override
  Future<PropertySpeciesInfo> addCustom(
    String propertyId, {
    required String name,
    required String group,
  }) {
    adds++;
    return super.addCustom(propertyId, name: name, group: group);
  }

  @override
  Future<PropertySpeciesInfo> rename(
    String propertyId,
    String speciesKey, {
    String? name,
    String? group,
  }) {
    renames++;
    return super.rename(propertyId, speciesKey, name: name, group: group);
  }
}

/// 60 user-perceived characters, 270 UTF-16 code units: a thumb with a
/// skin tone, a flag, an e with a combining accent and a family, by turns.
final _sixty = [
  for (var i = 0; i < 60; i++) const ['👍🏽', '🇺🇸', 'é', '👨‍👩‍👧'][i % 4],
].join();

void main() {
  late _CountingRepository repository;

  Future<SpeciesHarness> harness({TestApp? app}) async {
    final testApp = app ?? TestApp();
    repository = _CountingRepository(testApp);
    final h = SpeciesHarness(testApp, repository);
    h.propertyId = (await testApp.addProperty('Home Ranch')).id;
    return h;
  }

  /// Red stag, "Other hoofed animals", as the box opens it to edit.
  Future<(SpeciesHarness, PropertySpeciesChoice)> editStag(
    WidgetTester tester,
  ) async {
    final h = await harness();
    final added = await repository.addCustom(
      h.propertyId,
      name: 'Red stag',
      group: 'hoofed',
    );
    repository.adds = 0;
    final stag = PropertySpeciesChoice(
      key: added.speciesKey,
      name: 'Red stag',
      group: 'hoofed',
      listed: true,
    );
    await h.pump(tester, editing: stag);
    await h.openBox(tester);
    return (h, stag);
  }

  Future<PropertySpeciesInfo> stored(SpeciesHarness h, String key) async =>
      (await repository.speciesFor(h.propertyId))
          .singleWhere((r) => r.speciesKey == key);

  group('QA S07-5 AC3 (round 3): the name in user-perceived characters', () {
    test('QA S07-5 AC3 (round 3): the name the next test types is 60 '
        'user-perceived characters, 270 code units', () {
      expect(_sixty.characters.length, 60);
      expect(_sixty.length, 270);
      expect(_sixty.runes.length, greaterThan(60));
    });

    testWidgets('QA S07-5 AC3 (round 3): a name of 60 user-perceived '
        'characters (emoji with a skin tone, flags, combining accents, a '
        'family) is taken and saved as typed; 61 says "Use 60 characters or '
        'fewer" and writes nothing; spaces around 60 don\'t count', (
      tester,
    ) async {
      final h = await harness();
      await h.pump(tester);
      await h.openBox(tester);
      await tester.enterText(boxName, '${_sixty}é');
      await tester.pump();
      expect(errorUnder(tester, boxName), 'Use 60 characters or fewer');
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      expect(repository.adds, 0);
      expect(await repository.speciesFor(h.propertyId), isEmpty);

      await tester.enterText(boxName, '  $_sixty  ');
      await tester.pump();
      expect(errorUnder(tester, boxName), isNull);
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('species-box')), findsNothing);
      final row = (await repository.speciesFor(h.propertyId)).single;
      expect(row.name, _sixty);
      expect(h.boxed.single!.name, _sixty);
    });
  });

  group('QA S07-5 AC3 (round 3, D41): "Save" writes only what changed', () {
    testWidgets('QA S07-5 AC3 (round 3, D41): a kind another writer saved '
        'while the box was open survives a Save of the name, and a name '
        'another writer saved survives a Save of the kind', (tester) async {
      final (h, stag) = await editStag(tester);
      await repository.rename(h.propertyId, stag.key, group: 'predator');
      await tester.pumpAndSettle();
      await tester.enterText(boxName, 'Red deer');
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      var row = await stored(h, stag.key);
      expect((row.name, row.speciesGroup), ('Red deer', 'predator'));

      // The other way round, from a box opened on what it read then.
      await h.openBox(tester);
      await repository.rename(h.propertyId, stag.key, name: 'Elk');
      await tester.pumpAndSettle();
      await chooseKind(tester, 'Deer');
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      row = await stored(h, stag.key);
      expect((row.name, row.speciesGroup), ('Elk', 'deer'));
      expect(row.listed, isTrue);
    });

    testWidgets('QA S07-5 AC3 (round 3, D41): "Save" with nothing changed, '
        'or with only spaces around the same name, writes nothing and '
        'closes with the species', (tester) async {
      final (h, stag) = await editStag(tester);
      final before = await stored(h, stag.key);
      h.app.now = h.app.now.add(const Duration(minutes: 5));
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('species-box')), findsNothing);
      expect(h.boxed.single!.key, stag.key);

      await h.openBox(tester);
      await tester.enterText(boxName, '  Red stag   ');
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('species-box')), findsNothing);
      expect(repository.renames, 0);
      final after = await stored(h, stag.key);
      expect(after.stamps.updatedAt, before.stamps.updatedAt);
      expect(after.name, 'Red stag');
    });
  });

  group('QA S07-5 AC5 (round 3): leaving the box', () {
    testWidgets('QA S07-5 AC5 (round 3): "Edit species" with a change asks '
        '"Discard changes?" on system Back; "Discard" writes nothing', (
      tester,
    ) async {
      final (h, stag) = await editStag(tester);
      await chooseKind(tester, 'Predators');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(DiscardTexts.title), findsOneWidget);
      await tester.tap(find.text(DiscardTexts.discard));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('species-box')), findsNothing);
      expect(h.boxed, [null]);
      expect(repository.renames, 0);
      expect((await stored(h, stag.key)).speciesGroup, 'hoofed');
    });

    testWidgets('QA S07-5 AC5 (round 3): a name typed and then taken back '
        'is no change: Cancel closes at once', (tester) async {
      final h = await harness();
      await h.pump(tester);
      await h.openBox(tester);
      await tester.enterText(boxName, 'Ringtail');
      await tester.pump();
      await tester.enterText(boxName, '');
      await tester.pump();
      await tester.tap(boxCancel);
      await tester.pumpAndSettle();
      expect(find.text(DiscardTexts.title), findsNothing);
      expect(find.byKey(const ValueKey('species-box')), findsNothing);
      expect(h.boxed, [null]);
    });
  });

  group('QA S07-5 AC4 (round 3): one name, two species', () {
    testWidgets("QA S07-5 AC4 (round 3): the name of the property's own "
        'species that is turned off is advised too, and "Add" still adds a '
        'second species with a key of its own; the first stays off', (
      tester,
    ) async {
      final h = await harness();
      final first = await repository.addCustom(
        h.propertyId,
        name: 'Ringtail',
        group: 'predator',
      );
      await repository.setListed(h.propertyId, first.speciesKey, listed: false);
      await h.pump(tester);
      await h.openBox(tester);
      await tester.enterText(boxName, 'RINGTAIL');
      await tester.pump();
      expect(
        tester.widget<Text>(boxSameName).data,
        'Another species is already called Ringtail.',
      );
      expect(find.text(recommendationLabel), findsOneWidget);
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      final rows = await repository.speciesFor(h.propertyId);
      expect(rows, hasLength(2));
      final second = rows.singleWhere((r) => r.speciesKey != first.speciesKey);
      expect(isCustomSpeciesKey(second.speciesKey), isTrue);
      expect((second.name, second.listed), ('RINGTAIL', true));
      expect((await stored(h, first.speciesKey)).listed, isFalse);
    });
  });

  testWidgets("QA S07-5 AC9 (round 3): with the species file that can't be "
      'loaded, the box says "The species list couldn\'t be loaded." and its '
      '"Add" does nothing', (tester) async {
    final h = await harness(
      app: TestApp(speciesCatalog: () => throw const FormatException('bad')),
    );
    await h.pump(tester);
    await h.openBox(tester);
    expect(find.text("The species list couldn't be loaded."), findsOneWidget);
    expect(boxName, findsNothing);
    expect(tester.widget<TextButton>(boxSave).onPressed, isNull);
    await tester.tap(boxCancel);
    await tester.pumpAndSettle();
    expect(h.boxed, [null]);
    expect(repository.adds, 0);
  });
}
