// QA tests for S02-9, "I prepared this plan myself", on the import wizard's
// property step and Review. The Plan screen (S02-13), edit drafts copying
// the flag (S02-12) and the edit wizard's property step (S02-13) don't exist
// yet, so they are not covered here.
import 'package:drift/drift.dart' show Value, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../support/test_app.dart';

const myself = 'I prepared this plan myself';
const noOwners = "Add the owners' names in Edit property to show them here.";

void useScreen(
  WidgetTester tester, {
  double width = 540,
  double height = 1300,
}) {
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

Finder checkbox() => find.widgetWithText(CheckboxListTile, myself);
Finder ownersBox() => find.byKey(const ValueKey('prepared-by-owners'));
Finder nextButton() => find.widgetWithText(FilledButton, 'Next');

bool ticked(WidgetTester tester) =>
    tester.widget<CheckboxListTile>(checkbox()).value!;

String? preparerError(WidgetTester tester) => tester
    .widget<InputDecorator>(
      find.descendant(
        of: field('Prepared by'),
        matching: find.byType(InputDecorator),
      ),
    )
    .decoration
    .errorText;

/// The text shown in the read-only "Prepared by" box.
String ownersText(WidgetTester tester) =>
    (tester.widget<InputDecorator>(ownersBox()).child! as Text).data!;

Future<(TestApp, Property, PlanVersion)> openStep(
  WidgetTester tester, {
  List<String> owners = const ['Jane Doe'],
  int step = 2,
  PlanVersionsCompanion changes = const PlanVersionsCompanion(),
  double width = 540,
}) async {
  useScreen(tester, width: width);
  final app = TestApp();
  // Owners are rows since S03-29. A blank name can't be a row; the list
  // on the property keeps it, as S03-7's upgrade leaves a Sprint 1 list
  // until the owners are next saved.
  final property = await app.addProperty(
    'Home Ranch',
    totalAcres: 1250,
    owners: [
      for (final owner in owners)
        if (owner.trim().isNotEmpty) owner,
    ],
  );
  await app.writer.setDerived(
    app.db.properties,
    property.id,
    PropertiesCompanion(owners: Value(owners)),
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

Future<Map<String, Object?>> rawDraft(TestApp app, String id) async =>
    (await app.db
            .customSelect(
              'SELECT prepared_by_owner, preparer, status FROM plan_versions '
              'WHERE id = ?',
              variables: [Variable.withString(id)],
            )
            .getSingle())
        .data;

Future<void> guidelines(WidgetTester tester, String screen) async {
  for (final guideline in [androidTapTargetGuideline, textContrastGuideline]) {
    final handle = tester.ensureSemantics();
    try {
      await expectLater(tester, meetsGuideline(guideline), reason: screen);
    } finally {
      handle.dispose();
    }
  }
}

void main() {
  testWidgets(
    'QA S02-9 AC1: a draft saved with the box ticked opens ticked, showing the owners; a new draft opens unticked; the box sits right under "Prepared by"',
    (tester) async {
      await openStep(
        tester,
        changes: const PlanVersionsCompanion(preparedByOwner: Value(true)),
      );
      expect(ticked(tester), isTrue);
      expect(field('Prepared by'), findsNothing);
      expect(ownersText(tester), 'Jane Doe (landowner)');
      final boxBottom = tester.getBottomLeft(ownersBox()).dy;
      final checkTop = tester.getTopLeft(checkbox()).dy;
      expect(checkTop, greaterThanOrEqualTo(boxBottom));
      expect(checkTop - boxBottom, lessThan(24));
      await tester.pumpWidget(const SizedBox());

      await openStep(tester);
      expect(ticked(tester), isFalse);
      expect(field('Prepared by'), findsOneWidget);
      expect(ownersBox(), findsNothing);
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'QA S02-9 AC1 AC2: ticked with no owners (helper shown) and unticked, the step meets the tap-target and contrast guidelines (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await openStep(tester, owners: const []);
        await guidelines(tester, 'unticked');
        expect(tester.getSize(checkbox()).height, greaterThanOrEqualTo(48));
        await tapVisible(tester, checkbox());
        expect(ownersText(tester), 'The landowner');
        expect(find.text(noOwners), findsOneWidget);
        await guidelines(tester, 'ticked, no owners');
      },
    );
  }

  testWidgets(
    'QA S02-9 AC2: three and four owners, blank names skipped, and long names wrapping at 320 dp; the box can\'t be typed into',
    (tester) async {
      for (final (owners, label) in [
        (['Ann', 'Bob', 'Cy'], 'Ann, Bob and Cy (landowners)'),
        (['Ann', 'Bob', 'Cy', 'Di'], 'Ann, Bob, Cy and 1 more (landowners)'),
        (['   ', 'Jane Doe', ''], 'Jane Doe (landowner)'),
        (['  Jane Doe  ', 'John Doe'], 'Jane Doe and John Doe (landowners)'),
      ]) {
        await openStep(tester, owners: owners);
        await tapVisible(tester, checkbox());
        expect(ownersText(tester), label, reason: '$owners');
        expect(find.text(noOwners), findsNothing, reason: '$owners');
        expect(
          find.descendant(of: ownersBox(), matching: find.byType(EditableText)),
          findsNothing,
        );
        await tester.pumpWidget(const SizedBox());
      }

      final long = [
        'A${'a' * 99}',
        'B${'b' * 99}',
        'C${'c' * 99}',
        'D${'d' * 99}',
      ];
      await openStep(tester, owners: long, width: 320);
      await tapVisible(tester, checkbox());
      expect(
        ownersText(tester),
        '${long[0]}, ${long[1]}, ${long[2]} and 1 more (landowners)',
      );
      expect(tester.takeException(), isNull);
      expect(tester.getRect(ownersBox()).right, lessThanOrEqualTo(320));
    },
  );

  testWidgets(
    'QA S02-9 AC3: ticking and unticking twice brings back the typed text; while ticked a 101-character preparer is not checked, and once unticked it is',
    (tester) async {
      final (app, property, draft) = await openStep(tester);
      await tester.enterText(field('Plan start year'), '2026');
      await tester.enterText(field('Prepared by'), '  TPWD biologist  ');
      for (var i = 0; i < 2; i++) {
        await tapVisible(tester, checkbox());
        expect(field('Prepared by'), findsNothing);
        await tapVisible(tester, checkbox());
        expect(
          tester.widget<TextFormField>(field('Prepared by')).controller!.text,
          '  TPWD biologist  ',
        );
      }

      // 101 characters, then ticked: Next is allowed and stores no text.
      await tester.enterText(field('Prepared by'), 'p' * 101);
      await tester.pumpAndSettle();
      expect(preparerError(tester), 'Use 100 characters or fewer');
      await tapVisible(tester, checkbox());
      await tapVisible(tester, nextButton());
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      expect(await rawDraft(app, draft.id), {
        'prepared_by_owner': 1,
        'preparer': null,
        'status': 'draft',
      });

      // Back: the box is still ticked. Unticked, the field is empty (only
      // the flag was stored), and the 100-character rule applies again.
      await tapVisible(tester, find.widgetWithText(TextButton, 'Back'));
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      expect(ticked(tester), isTrue);
      await tapVisible(tester, checkbox());
      expect(
        tester.widget<TextFormField>(field('Prepared by')).controller!.text,
        '',
      );
      await tester.enterText(field('Prepared by'), 'p' * 101);
      await tapVisible(tester, nextButton());
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      expect(preparerError(tester), 'Use 100 characters or fewer');
      expect((await app.draftOf(property.id))!.preparedByOwner, isTrue);
    },
  );

  testWidgets(
    'QA S02-9 AC4: what is stored: unticked with only spaces stores false and NULL; ticked stores 1 and NULL, kept by "Save plan" on the active version',
    (tester) async {
      final (app, property, draft) = await openStep(tester);
      await tester.enterText(field('Plan start year'), '2026');
      await tester.enterText(field('Prepared by'), '    ');
      await tapVisible(tester, nextButton());
      expect(await rawDraft(app, draft.id), {
        'prepared_by_owner': 0,
        'preparer': null,
        'status': 'draft',
      });

      await tapVisible(tester, find.widgetWithText(TextButton, 'Back'));
      await tester.enterText(field('Prepared by'), 'Someone else');
      await tapVisible(tester, checkbox());
      await tapVisible(tester, nextButton());
      expect(await rawDraft(app, draft.id), {
        'prepared_by_owner': 1,
        'preparer': null,
        'status': 'draft',
      });

      // Finish the import: the saved version keeps the flag.
      await app.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          activities: Value([Activity.habitatControl]),
          importStep: Value(5),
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
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Continue'));
      expect(find.text('Step 5 of 5: Review'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Save plan'));
      expect(await rawDraft(app, draft.id), {
        'prepared_by_owner': 1,
        'preparer': null,
        'status': 'active',
      });
      expect((await app.plans.getVersion(draft.id))!.preparedByOwner, isTrue);
      expect(property.id, isNotEmpty);
    },
  );

  testWidgets(
    'QA S02-9 AC6: Review reads the owners each time, also after Edit property is used for real while the import is open, and when the owners are removed',
    (tester) async {
      final (app, property, draft) = await openStep(
        tester,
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
      final review = find.byKey(const ValueKey('review-property'));
      expect(
        find.descendant(
          of: review,
          matching: find.text('Jane Doe (landowner)'),
        ),
        findsOneWidget,
      );

      // Leave the import, change the owners in Edit property, come back.
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit property'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Add owner'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Name').last,
        'John Doe',
      );
      await tapVisible(tester, find.text('Add owner'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Name').last,
        'Pat Roe',
      );
      await tapVisible(tester, find.text('Add owner'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Name').last,
        'Sam Poe',
      );
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));
      await tapVisible(tester, find.text('Continue'));
      expect(find.text('Step 5 of 5: Review'), findsOneWidget);
      expect(
        find.descendant(
          of: review,
          matching: find.text(
            'Jane Doe, John Doe, Pat Roe and 1 more (landowners)',
          ),
        ),
        findsOneWidget,
      );

      // The owners removed: "The landowner".
      await app.owners.setOwners(property.id, const []);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: review, matching: find.text('The landowner')),
        findsOneWidget,
      );

      // Unticked: the preparer text; with none, "Not set".
      await app.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          preparedByOwner: Value(false),
          preparer: Value('TPWD biologist'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: review, matching: find.text('TPWD biologist')),
        findsOneWidget,
      );
      await app.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(preparer: Value(null)),
      );
      await tester.pumpAndSettle();
      // Each Review row is a column of its label and its value.
      final preparedRow = find.ancestor(
        of: find.descendant(of: review, matching: find.text('Prepared by')),
        matching: find.byType(Column),
      );
      expect(
        tester
            .widgetList<Text>(
              find.descendant(
                of: preparedRow.first,
                matching: find.byType(Text),
              ),
            )
            .map((t) => t.data),
        ['Prepared by', 'Not set'],
      );
    },
  );

  testWidgets(
    'QA S02-9 AC2: the property step reads the owners each time too',
    (tester) async {
      final (app, property, _) = await openStep(tester);
      await tapVisible(tester, checkbox());
      expect(ownersText(tester), 'Jane Doe (landowner)');
      await app.owners.setOwners(property.id, const [
        OwnerFields(name: 'Jo Roe'),
      ]);
      await tester.pumpAndSettle();
      expect(ownersText(tester), 'Jo Roe (landowner)');
    },
  );

  test('QA S02-9 AC5: preparerLabel at the edges', () {
    expect(
      preparerLabel(preparedByOwner: true, preparer: null, owners: const []),
      'The landowner',
    );
    expect(
      preparerLabel(
        preparedByOwner: true,
        owners: const ['A', 'B', 'C', 'D', 'E', 'F', 'G'],
      ),
      'A, B, C and 4 more (landowners)',
    );
    // Only the shown names count toward "more".
    expect(
      preparerLabel(
        preparedByOwner: true,
        owners: const ['A', ' ', 'B', '', 'C', 'D'],
      ),
      'A, B, C and 1 more (landowners)',
    );
    expect(
      preparerLabel(preparedByOwner: true, owners: const ['\u{1F98C} Doe']),
      '\u{1F98C} Doe (landowner)',
    );
    expect(preparerLabel(preparedByOwner: false, preparer: ''), isNull);
    expect(preparerLabel(preparedByOwner: false, preparer: '\tPat\n'), 'Pat');
    // Not ticked: the owners are ignored.
    expect(
      preparerLabel(
        preparedByOwner: false,
        preparer: 'Consultant',
        owners: const ['Jane Doe'],
      ),
      'Consultant',
    );
  });
}
