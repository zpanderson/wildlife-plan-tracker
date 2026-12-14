// QA for the "Species" screen (features/properties/species_screen.dart;
// S07-5 AC2, AC8, AC9): the longest name with no space to wrap at, at 320
// dp and 200% text in both themes, on the screen, in the picker and in the
// box; and rows that can't be read.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species.dart';

import '../../support/species_helpers.dart';
import '../../support/test_app.dart';

/// A repository whose rows can't be read.
class _UnreadableRows extends TestSpeciesRepository {
  _UnreadableRows(super.app);

  @override
  Stream<List<PropertySpeciesInfo>> watchSpeciesFor(String propertyId) =>
      Stream.error(StateError('rows unreadable'));
}

/// 60 characters and no space to wrap at: the longest name a species can
/// have.
final _longest = 'W' * 60;

void main() {
  final list = find.byKey(const ValueKey('species-list'));

  Future<(SpeciesHarness, String)> seeded() async {
    final h = await speciesHarness(TestApp());
    final key = (await h.repository.addCustom(
      h.propertyId,
      name: _longest,
      group: 'hoofed',
    )).speciesKey;
    return (h, key);
  }

  for (final brightness in Brightness.values) {
    testWidgets('QA S07-5 AC8 (round 3, ${brightness.name}): a 60-character '
        'name with no space wraps on the screen, without overflow or cut '
        'text, its row and switch at least 48 dp, on and off', (tester) async {
      await useNarrowLargeText(tester, brightness);
      final (h, key) = await seeded();
      await pumpSpeciesApp(tester, h);
      await pushLocation(tester, AppRoutes.species(h.propertyId));
      final row = find.byKey(ValueKey('species-$key'));
      final scrollable = find.descendant(
        of: list,
        matching: find.byType(Scrollable),
      );
      for (final listed in [true, false]) {
        await tester.scrollUntilVisible(row, 200, scrollable: scrollable);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
        expect(
          tester.getSize(find.byKey(ValueKey('species-switch-$key'))).height,
          greaterThanOrEqualTo(48),
        );
        expectNoClippedText(tester, row);
        final name = tester.getRect(
          find.descendant(of: row, matching: find.text(_longest)),
        );
        expect(name.right, lessThanOrEqualTo(320));
        expect(name.height, greaterThan(40), reason: 'wraps: $name');
        await expectGuidelines(tester);
        if (listed) {
          await tester.tap(find.byKey(ValueKey('species-switch-$key')));
          await tester.pumpAndSettle();
          tester.state<ScrollableState>(scrollable).position.jumpTo(0);
          await tester.pumpAndSettle();
        }
      }
      expect(
        (await h.repository.speciesFor(h.propertyId)).single.listed,
        isFalse,
      );
    });

    testWidgets('QA S07-5 AC8 (round 3, ${brightness.name}): the same name '
        'in the picker and in "Edit species" wraps without overflow or cut '
        'text', (tester) async {
      await useNarrowLargeText(tester, brightness);
      final (h, key) = await seeded();
      await h.pump(
        tester,
        editing: PropertySpeciesChoice(
          key: key,
          name: _longest,
          group: 'hoofed',
          listed: true,
        ),
      );
      await h.openPicker(tester);
      await expectGuidelines(tester);
      final pick = find.byKey(ValueKey('species-pick-$key'));
      await tester.scrollUntilVisible(
        pick,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(pick).height, greaterThanOrEqualTo(48));
      expectNoClippedText(tester, pick);
      final name = tester.getRect(
        find.descendant(of: pick, matching: find.text(_longest)),
      );
      expect(name.right, lessThanOrEqualTo(320));
      expect(name.height, greaterThan(40), reason: 'wraps: $name');
      // A row scrolled half under the app bar makes the contrast check
      // read the bar's color, so only the tap targets are checked here.
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await tester.pageBack();
      await tester.pumpAndSettle();

      await h.openBox(tester);
      expect(tester.takeException(), isNull);
      final box = find.byKey(const ValueKey('species-box'));
      expectNoClippedText(tester, box);
      expect(find.text('Edit species'), findsOneWidget);
      for (final control in [boxName, boxKind, boxSave, boxCancel]) {
        await tester.ensureVisible(control);
        await tester.pumpAndSettle();
        expect(tester.getSize(control).height, greaterThanOrEqualTo(48));
      }
      await expectGuidelines(tester);
    });
  }

  testWidgets("QA S07-5 AC9 (round 3): when the property's species rows "
      'can\'t be read, the screen and Property details\' row say "The '
      'species list couldn\'t be loaded."', (tester) async {
    final app = TestApp();
    final h = SpeciesHarness(app, _UnreadableRows(app));
    h.propertyId = (await app.addProperty('Home Ranch')).id;
    await pumpSpeciesApp(tester, h);
    await pushLocation(tester, AppRoutes.propertyDetails(h.propertyId));
    final row = find.byKey(const ValueKey('species-row'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('species-summary'))).data,
      "The species list couldn't be loaded.",
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text("The species list couldn't be loaded."), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
  });
}
