// S07-5 AC3 to AC5, AC8 and AC10: the "Add a species" and "Edit species"
// box (core/widgets/species_box.dart), opened on its own, with no form.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/widgets/advice_view.dart';
import 'package:wildlife_plan_tracker/core/widgets/species_box.dart';

import '../../support/species_helpers.dart';
import '../../support/test_app.dart';

const uuidV4 =
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$';

void main() {
  Future<SpeciesHarness> openBox(
    WidgetTester tester, {
    PropertySpeciesChoice? Function(SpeciesHarness h)? editing,
    Future<void> Function(SpeciesHarness h)? seed,
  }) async {
    final h = await speciesHarness(TestApp());
    await seed?.call(h);
    await h.pump(tester, editing: editing?.call(h));
    await h.openBox(tester);
    return h;
  }

  Future<List<PropertySpeciesChoice>> rowsOf(SpeciesHarness h) async => [
    for (final row in await h.repository.speciesFor(h.propertyId))
      PropertySpeciesChoice(
        key: row.speciesKey,
        name: row.name,
        group: row.speciesGroup,
        listed: row.listed,
      ),
  ];

  group('S07-5 AC3: "Add a species"', () {
    testWidgets('S07-5 AC3: the box asks "Name" and "Kind" ("Other" by '
        'default, the file\'s groups by name), with "Cancel" and "Add"', (
      tester,
    ) async {
      await openBox(tester);
      expect(find.text('Add a species'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Name'), findsOneWidget);
      expect(find.text('Kind'), findsOneWidget);
      expect(
        find.descendant(of: boxKind, matching: find.text('Other')),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextButton, 'Cancel'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Add'), findsOneWidget);
      await tester.tap(boxKind);
      await tester.pumpAndSettle();
      for (final kind in [
        'Deer',
        'Other hoofed animals',
        'Feral hogs',
        'Turkeys',
        'Game birds',
        'Waterfowl',
        'Predators',
        'Small game',
        'Nongame',
      ]) {
        expect(find.text(kind), findsWidgets, reason: kind);
      }
    });

    testWidgets('S07-5 AC3: "Name" is required and at most 60 characters, '
        'checked as typed; "Add" with an empty name writes nothing', (
      tester,
    ) async {
      final h = await openBox(tester);
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      expect(errorUnder(tester, boxName), 'Enter a name');
      expect(find.byKey(const ValueKey('species-box')), findsOneWidget);
      await tester.enterText(boxName, 'a' * 61);
      await tester.pump();
      expect(errorUnder(tester, boxName), 'Use 60 characters or fewer');
      await tester.enterText(boxName, 'a' * 60);
      await tester.pump();
      expect(errorUnder(tester, boxName), isNull);
      await tester.enterText(boxName, '   ');
      await tester.pump();
      expect(errorUnder(tester, boxName), 'Enter a name');
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      expect(await rowsOf(h), isEmpty);
      expect(h.boxed, isEmpty);
    });

    testWidgets('S07-5 AC3: "Add" writes a custom species, listed, named as '
        'typed (trimmed) with the kind chosen, keyed custom. and a UUID v4, '
        'and returns it', (tester) async {
      final h = await openBox(tester);
      await tester.enterText(boxName, '  Red stag ');
      await chooseKind(tester, 'Other hoofed animals');
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('species-box')), findsNothing);
      final row = (await rowsOf(h)).single;
      expect(row.name, 'Red stag');
      expect(row.group, 'hoofed');
      expect(row.listed, isTrue);
      expect(row.key, startsWith('custom.'));
      expect(row.key.substring('custom.'.length), matches(uuidV4));
      final returned = h.boxed.single!;
      expect(returned.key, row.key);
      expect(returned.name, 'Red stag');
    });

    testWidgets('S07-5 AC3: "Add" with the kind left at "Other" writes '
        'other', (tester) async {
      final h = await openBox(tester);
      await tester.enterText(boxName, 'Ringtail');
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      expect((await rowsOf(h)).single.group, 'other');
    });
  });

  group('S07-5 AC3: "Edit species"', () {
    late String key;
    Future<void> seedStag(SpeciesHarness h) async {
      key = (await h.repository.addCustom(
        h.propertyId,
        name: 'Red stag',
        group: 'hoofed',
      )).speciesKey;
      await h.repository.setListed(h.propertyId, key, listed: false);
    }

    PropertySpeciesChoice stag(SpeciesHarness h) => PropertySpeciesChoice(
      key: key,
      name: 'Red stag',
      group: 'hoofed',
      listed: false,
    );

    testWidgets('S07-5 AC3: the box opens with the name and kind, titled '
        '"Edit species" with "Save"; Save changes the name and the kind '
        'only, and the key never changes', (tester) async {
      final h = await openBox(tester, seed: seedStag, editing: stag);
      expect(find.text('Edit species'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Save'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Add'), findsNothing);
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
      await chooseKind(tester, 'Deer');
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      final row = (await rowsOf(h)).single;
      expect(row.key, key);
      expect(row.name, 'Red deer');
      expect(row.group, 'deer');
      // Still not shown: Save writes the name and kind only.
      expect(row.listed, isFalse);
      expect(h.boxed.single!.key, key);
    });

    testWidgets('S07-5 AC3: Save with only the kind changed writes the kind '
        'and keeps the name', (tester) async {
      final h = await openBox(tester, seed: seedStag, editing: stag);
      await chooseKind(tester, 'Predators');
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      final row = (await rowsOf(h)).single;
      expect((row.name, row.group), ('Red stag', 'predator'));
    });

    testWidgets("S07-5 AC3 (D41): a stored kind this build doesn't know shows "
        'as "Other" and is kept when only the name changes', (tester) async {
      late String unknownKey;
      final h = await openBox(
        tester,
        seed: (h) async {
          unknownKey = (await h.repository.addCustom(
            h.propertyId,
            name: 'Red stag',
            group: 'antelope',
          )).speciesKey;
        },
        editing: (_) => PropertySpeciesChoice(
          key: unknownKey,
          name: 'Red stag',
          group: 'antelope',
        ),
      );
      expect(
        find.descendant(of: boxKind, matching: find.text('Other')),
        findsOneWidget,
      );
      await tester.enterText(boxName, 'Red deer');
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      final row = (await rowsOf(h)).single;
      expect((row.name, row.group), ('Red deer', 'antelope'));
    });
  });

  group('S07-5 AC4: a name already used', () {
    testWidgets('S07-5 AC4: a catalog name, trimmed and without case, is '
        'advised as a Recommendation, and "Add" still saves (O18)', (
      tester,
    ) async {
      final h = await openBox(tester);
      expect(boxSameName, findsNothing);
      await tester.enterText(boxName, ' coyote ');
      await tester.pump();
      expect(
        tester.widget<Text>(boxSameName).data,
        'Another species is already called Coyote.',
      );
      expect(
        find.descendant(
          of: find.byType(AdviceView),
          matching: find.text(recommendationLabel),
        ),
        findsOneWidget,
      );
      expect(errorUnder(tester, boxName), isNull);
      await tester.tap(boxSave);
      await tester.pumpAndSettle();
      expect((await rowsOf(h)).single.name, 'coyote');
    });

    testWidgets("S07-5 AC4: another custom species' name is advised; the "
        "species being edited isn't another", (tester) async {
      late String key;
      await openBox(
        tester,
        seed: (h) async {
          await h.repository.addCustom(
            h.propertyId,
            name: 'Red stag',
            group: 'hoofed',
          );
          key = (await h.repository.addCustom(
            h.propertyId,
            name: 'Emu',
            group: 'other',
          )).speciesKey;
        },
        editing: (_) =>
            PropertySpeciesChoice(key: key, name: 'Emu', group: 'other'),
      );
      expect(boxSameName, findsNothing);
      await tester.enterText(boxName, 'RED STAG');
      await tester.pump();
      expect(
        tester.widget<Text>(boxSameName).data,
        'Another species is already called Red stag.',
      );
    });
  });

  group('S07-5 AC5: leaving the box, and a write that fails', () {
    testWidgets('S07-5 AC5: unchanged, Cancel closes at once and writes '
        'nothing', (tester) async {
      final h = await openBox(tester);
      await tester.tap(boxCancel);
      await tester.pumpAndSettle();
      expect(find.text(DiscardTexts.title), findsNothing);
      expect(find.byKey(const ValueKey('species-box')), findsNothing);
      expect(h.boxed, [null]);
    });

    for (final (how, leave) in [
      ('Cancel', (WidgetTester t) => t.tap(boxCancel)),
      ('system Back', (WidgetTester t) => t.binding.handlePopRoute()),
      ('a tap outside', (WidgetTester t) => t.tapAt(const Offset(4, 4))),
    ]) {
      testWidgets('S07-5 AC5: with a change, $how asks "Discard changes?"; '
          '"Keep editing" keeps what was typed, "Discard" closes and writes '
          'nothing', (tester) async {
        final h = await openBox(tester);
        await tester.enterText(boxName, 'Ringtail');
        await tester.pump();
        await leave(tester);
        await tester.pumpAndSettle();
        expect(find.text(DiscardTexts.title), findsOneWidget);
        await tester.tap(find.text(DiscardTexts.keepEditing));
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: boxName, matching: find.text('Ringtail')),
          findsOneWidget,
        );
        await leave(tester);
        await tester.pumpAndSettle();
        await tester.tap(find.text(DiscardTexts.discard));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('species-box')), findsNothing);
        expect(h.boxed, [null]);
        expect(await rowsOf(h), isEmpty);
      });
    }

    testWidgets('S07-5 AC5: a change of kind alone asks too', (tester) async {
      await openBox(tester);
      await chooseKind(tester, 'Predators');
      await tester.tap(boxCancel);
      await tester.pumpAndSettle();
      expect(find.text(DiscardTexts.title), findsOneWidget);
    });

    for (final (name, error) in [
      ('refused', refusedWrite as Object),
      ('failed', Exception('disk full')),
    ]) {
      testWidgets('S07-5 AC5: a $name write says "The species list couldn\'t '
          'be saved." over the box, which keeps what was typed', (
        tester,
      ) async {
        final h = await openBox(tester);
        h.repository.failWith = error;
        await tester.enterText(boxName, 'Ringtail');
        await chooseKind(tester, 'Predators');
        await tester.tap(boxSave);
        await tester.pumpAndSettle();
        final message = find.text("The species list couldn't be saved.");
        expect(message, findsOneWidget);
        // Over the box: in the box's own messenger, not under the barrier.
        expect(
          find.ancestor(of: message, matching: find.byType(SpeciesBox)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: boxName, matching: find.text('Ringtail')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: boxKind, matching: find.text('Predators')),
          findsOneWidget,
        );
        expect(h.boxed, isEmpty);
        // It can be tried again.
        h.repository.failWith = null;
        await tester.tap(boxSave);
        await tester.pumpAndSettle();
        expect((await rowsOf(h)).single.name, 'Ringtail');
        expect(h.boxed.single!.name, 'Ringtail');
      });
    }
  });

  group('S07-5 AC8: 320 dp at 200% text', () {
    for (final brightness in Brightness.values) {
      testWidgets('S07-5 AC8 (${brightness.name}): the box, its kinds and its '
          'advice don\'t overflow, and its fields and buttons are at least '
          '48 dp', (tester) async {
        await useNarrowLargeText(tester, brightness);
        await openBox(tester);
        await tester.enterText(boxName, 'Coyote');
        await chooseKind(tester, 'Other hoofed animals');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final box = find.byKey(const ValueKey('species-box'));
        expectNoClippedText(tester, box);
        // The kind chosen shows whole inside its field.
        final chosen = find.descendant(
          of: boxKind,
          matching: find.text('Other hoofed animals'),
        );
        final field = tester.getRect(boxKind);
        final text = tester.getRect(chosen.last);
        expect(
          field.top <= text.top && text.bottom <= field.bottom,
          isTrue,
          reason: '$text in $field',
        );
        for (final control in [boxName, boxKind, boxSave, boxCancel]) {
          await tester.ensureVisible(control);
          await tester.pumpAndSettle();
          expect(
            tester.getSize(control).height,
            greaterThanOrEqualTo(48),
            reason: '$control',
          );
        }
        await expectGuidelines(tester);
        // The kinds' menu.
        await tester.tap(boxKind);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Nongame').last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('S07-5 AC10: after a wait, the route check (D48)', () {
    testWidgets('S07-5 AC10: a write that answers after another page covers '
        'the box closes nothing', (tester) async {
      final h = await openBox(tester);
      final hold = h.repository.hold = Completer<void>();
      await tester.enterText(boxName, 'Ringtail');
      await tester.tap(boxSave);
      await tester.pump();
      unawaited(
        Navigator.of(tester.element(boxName)).push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('On top')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      hold.complete();
      await tester.pumpAndSettle();
      expect(find.text('On top'), findsOneWidget);
      expect((await rowsOf(h)).single.name, 'Ringtail');
      expect(h.boxed, isEmpty);
    });
  });
}
