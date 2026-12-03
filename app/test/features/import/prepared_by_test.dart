// S02-9: "I prepared this plan myself" on the property step and Review.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../support/test_app.dart';

const myself = 'I prepared this plan myself';

void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// A property owned by [owners] with a draft at [step].
Future<(TestApp, Property, PlanVersion)> appWithDraft(
  WidgetTester tester, {
  List<String> owners = const ['Jane Doe'],
  int step = 2,
  PlanVersionsCompanion changes = const PlanVersionsCompanion(),
}) async {
  useTallScreen(tester);
  final app = TestApp();
  final property = await app.addProperty(
    'Home Ranch',
    totalAcres: 1250,
    owners: owners,
  );
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  await app.plans.updateDraft(
    draft.id,
    changes.copyWith(importStep: Value(step)),
  );
  await app.pump(tester);
  await tapVisible(tester, find.text('Continue'));
  return (app, property, draft);
}

Finder checkbox() => find.widgetWithText(CheckboxListTile, myself);

bool ticked(WidgetTester tester) =>
    tester.widget<CheckboxListTile>(checkbox()).value!;

Finder ownersLabel() => find.byKey(const ValueKey('prepared-by-owners'));

void main() {
  testWidgets(
    'S02-9 AC1: the checkbox shows under "Prepared by", unticked for a new draft',
    (tester) async {
      await appWithDraft(tester);
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      expect(checkbox(), findsOneWidget);
      expect(ticked(tester), isFalse);
      expect(
        tester.getTopLeft(checkbox()).dy,
        greaterThan(tester.getTopLeft(field('Prepared by')).dy),
      );
    },
  );

  testWidgets(
    'S02-9 AC2: ticked, the text field becomes read-only text from the owners',
    (tester) async {
      await appWithDraft(tester, owners: ['Jane Doe']);
      await tapVisible(tester, checkbox());
      expect(field('Prepared by'), findsNothing);
      expect(
        find.descendant(
          of: ownersLabel(),
          matching: find.text('Jane Doe (landowner)'),
        ),
        findsOneWidget,
      );
      expect(find.text('Prepared by'), findsOneWidget);
    },
  );

  testWidgets('S02-9 AC2: two owners', (tester) async {
    await appWithDraft(tester, owners: ['Jane Doe', 'John Doe']);
    await tapVisible(tester, checkbox());
    expect(find.text('Jane Doe and John Doe (landowners)'), findsOneWidget);
  });

  testWidgets('S02-9 AC2: no owners show "The landowner" with a helper', (
    tester,
  ) async {
    await appWithDraft(tester, owners: const []);
    await tapVisible(tester, checkbox());
    expect(find.text('The landowner'), findsOneWidget);
    expect(
      find.text("Add the owners' names in Edit property to show them here."),
      findsOneWidget,
    );
  });

  testWidgets(
    'S02-9 AC3: unticked again, the field returns with what was typed and keeps S02-7\'s rules',
    (tester) async {
      await appWithDraft(tester);
      await tester.enterText(field('Prepared by'), 'TPWD biologist');
      await tapVisible(tester, checkbox());
      expect(field('Prepared by'), findsNothing);
      await tapVisible(tester, checkbox());
      expect(
        tester.widget<TextFormField>(field('Prepared by')).controller!.text,
        'TPWD biologist',
      );
      await tester.enterText(field('Prepared by'), 'p' * 101);
      await tester.pumpAndSettle();
      expect(find.text('Use 100 characters or fewer'), findsOneWidget);
    },
  );

  testWidgets('S02-9 AC4: Next stores the flag and no preparer when ticked', (
    tester,
  ) async {
    final (app, property, _) = await appWithDraft(tester);
    await tester.enterText(field('Plan start year'), '2026');
    await tester.enterText(field('Prepared by'), 'Someone else');
    await tapVisible(tester, checkbox());
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
    expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
    final draft = (await app.draftOf(property.id))!;
    expect(draft.preparedByOwner, isTrue);
    expect(draft.preparer, isNull);
  });

  testWidgets(
    'S02-9 AC4: Next stores no flag and the trimmed text when unticked',
    (tester) async {
      final (app, property, _) = await appWithDraft(
        tester,
        changes: const PlanVersionsCompanion(preparedByOwner: Value(true)),
      );
      expect(ticked(tester), isTrue);
      await tapVisible(tester, checkbox());
      await tester.enterText(field('Plan start year'), '2026');
      await tester.enterText(field('Prepared by'), '  TPWD biologist  ');
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
      final draft = (await app.draftOf(property.id))!;
      expect(draft.preparedByOwner, isFalse);
      expect(draft.preparer, 'TPWD biologist');
    },
  );

  testWidgets(
    'S02-9 AC6: Review shows the owners under "Prepared by", and the new names after the owners change',
    (tester) async {
      final (app, property, draft) = await appWithDraft(
        tester,
        owners: ['Jane Doe'],
        step: 5,
        changes: const PlanVersionsCompanion(
          startYear: Value(2026),
          activities: Value([Activity.habitatControl]),
          preparedByOwner: Value(true),
        ),
      );
      await app.plans.addPractice(
        draft.id,
        PracticeFields(
          activity: Activity.habitatControl,
          description: 'Brush management',
          unit: PracticeUnit.acres,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Step 5 of 5: Review'), findsOneWidget);
      final review = find.byKey(const ValueKey('review-property'));
      expect(
        find.descendant(of: review, matching: find.text('Prepared by')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: review,
          matching: find.text('Jane Doe (landowner)'),
        ),
        findsOneWidget,
      );

      // The owners change (as Edit property saves them): Review follows.
      await app.owners.setOwners(property.id, [
        ...[
          for (final row in await app.owners.getForProperty(property.id))
            OwnerFields.of(row),
        ],
        const OwnerFields(name: 'John Doe'),
      ]);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: review,
          matching: find.text('Jane Doe and John Doe (landowners)'),
        ),
        findsOneWidget,
      );
    },
  );
}
