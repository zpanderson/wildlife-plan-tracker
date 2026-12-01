// S03-31 AC11 to AC14 (QA observation 23): the wizard's Property step
// shows a stored value it doesn't show as a field, and that breaks a rule,
// as advice, and never stops Next with no message (O18, NFR-15).
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/widgets/advice_view.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';

final _longName = 'N' * 101;

final _nameAdvice =
    'Name: Use 100 characters or fewer. This step keeps it as it is. Fix it '
    'in Edit property.';

// Since S03-29 (AC3) account numbers and owners are rows the step neither
// shows nor saves, so they get no advice here; a stored value of S03-29's
// new fields, which the step doesn't show either, does.
const _locationAdvice =
    'Location: Use 500 characters or fewer. This step keeps it as it is. Fix '
    'it in Edit property.';

const _overTotal = "Wildlife acres can't be more than total acres";

const _saveFailed = "This step couldn't be saved. Try again.";

/// A [PlanImportService] whose [savePropertyStep] throws while [fail] is
/// set.
class _FailingService extends PlanImportService {
  _FailingService(TestApp app)
    : super(
        db: app.db,
        plans: app.plans,
        properties: app.properties,
        documents: app.documents,
        planDocuments: app.planDocuments,
        store: app.store,
      );

  var fail = true;
  var calls = 0;

  @override
  Future<void> savePropertyStep(String draftId, PropertyStepValues values) {
    calls++;
    if (fail) return Future.error(StateError('disk full'));
    return super.savePropertyStep(draftId, values);
  }
}

/// The current property stored with [fields] (and [owners] and
/// [accountNumbers] as rows), below the repository's checks, and its import
/// draft saved at step 2 with a start year.
Future<(TestApp, Property)> appAtPropertyStep(
  PropertyFields fields, {
  List<String> owners = const [],
  List<String> accountNumbers = const [],
}) async {
  final app = TestApp();
  final property = await app.seedProperty(
    fields,
    owners: owners,
    accountNumbers: accountNumbers,
  );
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  await app.plans.updateDraft(
    draft.id,
    const PlanVersionsCompanion(
      importStep: Value(2),
      startYear: Value(2026),
      activities: Value([Activity.census]),
    ),
  );
  return (app, property);
}

/// Pumps [app] (with [overrides] on top) on a tall screen and opens the
/// import at its saved step.
Future<void> openStep(
  WidgetTester tester,
  TestApp app, {
  List<Override> overrides = const [],
}) async {
  useTallScreen(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...app.overrides, ...overrides],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tapVisible(tester, find.text('Continue'));
  expect(find.text('Step 2 of 5: Property'), findsOneWidget);
}

Finder get _next => find.widgetWithText(FilledButton, 'Next');

Finder advice(String field) => find.byKey(ValueKey('stored-value-$field'));

PropertyFields badStored() => PropertyFields(
  name: _longName,
  county: 'Llano',
  totalAcres: 100,
  wildlifeAcres: 80,
  locationDescription: 'L' * 501,
);

/// A stored account number the rules refuse, which the step leaves alone.
const badAccount = ['R#1'];

void main() {
  testWidgets(
    'S03-31 AC11 (S03-29 AC3): a stored 101-character name and 501-character Location show as advice under the name, in that order, with no error, and the stored account number "R#1" shows none; Next saves the step and goes on to step 3, keeping all three',
    (tester) async {
      final (app, property) = await appAtPropertyStep(
        badStored(),
        accountNumbers: badAccount,
      );
      await openStep(tester, app);

      expect(advice('name'), findsOneWidget);
      expect(advice('locationDescription'), findsOneWidget);
      expect(advice('accountNumbers'), findsNothing);
      expect(find.text(_nameAdvice), findsOneWidget);
      expect(find.text(_locationAdvice), findsOneWidget);
      expect(
        tester.widget<AdviceView>(advice('name')).placement,
        AdvicePlacement.banner,
      );
      final heading = tester.getRect(find.text(_longName));
      final nameAdvice = tester.getRect(advice('name'));
      final accountAdvice = tester.getRect(advice('locationDescription'));
      expect(nameAdvice.top, greaterThan(heading.bottom - 1));
      expect(accountAdvice.top, greaterThan(nameAdvice.bottom - 1));
      expect(
        accountAdvice.bottom,
        lessThan(tester.getRect(find.text('County')).top),
      );
      expect(find.text('Use 100 characters or fewer'), findsNothing);

      await tester.enterText(field('Total acres'), '120');
      await tester.pumpAndSettle();
      await tapVisible(tester, _next);

      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      final saved = (await app.properties.getById(property.id))!;
      expect(saved.totalAcres, 120);
      expect(saved.name, _longName);
      expect(saved.accountNumbers, ['R#1']);
      expect(saved.locationDescription, 'L' * 501);
      expect(saved.county, property.county);
      expect((await app.draftOf(property.id))!.importStep, 3);
    },
  );

  testWidgets(
    'S03-31 AC11: a property whose stored values pass every rule shows no such advice',
    (tester) async {
      final (app, _) = await appAtPropertyStep(
        const PropertyFields(
          name: 'Home Ranch',
          totalAcres: 100,
          wildlifeAcres: 80,
          locationDescription: 'North of Llano',
        ),
        accountNumbers: const ['R1'],
        owners: const ['Jane Doe'],
      );
      await openStep(tester, app);
      for (final key in [
        'name',
        'accountNumbers',
        'owners',
        'locationDescription',
      ]) {
        expect(advice(key), findsNothing);
      }
      expect(find.textContaining('This step keeps it as it is'), findsNothing);
    },
  );

  testWidgets(
    'S03-31 AC11 (changed by S03-29 AC3): an owner stored over 100 characters is a row the step doesn\'t save, so it shows no advice, and the step saves, keeping it',
    (tester) async {
      final (app, property) = await appAtPropertyStep(
        const PropertyFields(name: 'Home Ranch'),
        owners: ['O' * 101],
      );
      await openStep(tester, app);
      expect(advice('owners'), findsNothing);
      expect(find.textContaining('This step keeps it as it is'), findsNothing);
      await tapVisible(tester, _next);
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      expect((await app.properties.getById(property.id))!.owners, ['O' * 101]);
    },
  );

  testWidgets(
    'S03-31 AC11: the edit wizard\'s Property step shows the advice too, and Next saves',
    (tester) async {
      final plan = await appWithSavedPlan();
      final app = plan.app;
      await app.writer.update(
        app.db.properties,
        plan.property.id,
        PropertiesCompanion(
          name: Value(_longName),
          locationDescription: Value('L' * 501),
        ),
        (at: stampTime(app.now), by: 'local:test-user'),
      );
      await pumpTall(app, tester);
      await openEditWizard(tester);
      await nextStep(tester);
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      expect(find.text(_nameAdvice), findsOneWidget);
      expect(find.text(_locationAdvice), findsOneWidget);
      await nextStep(tester);
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      final saved = (await app.properties.getById(plan.property.id))!;
      expect(saved.name, _longName);
      expect(saved.locationDescription, 'L' * 501);
    },
  );

  testWidgets(
    'S03-31 AC12: stored wildlife acres over total acres (both shown) block Next with the field\'s error and no advice; once total acres is raised, Next saves',
    (tester) async {
      final (app, property) = await appAtPropertyStep(
        const PropertyFields(
          name: 'Home Ranch',
          totalAcres: 100,
          wildlifeAcres: 150,
        ),
      );
      await openStep(tester, app);
      for (final key in ['totalAcres', 'wildlifeAcres']) {
        expect(advice(key), findsNothing);
      }
      expect(find.textContaining('This step keeps it as it is'), findsNothing);

      await tapVisible(tester, _next);
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      expect(
        find.descendant(
          of: field('Wildlife acres'),
          matching: find.text(_overTotal),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('This step keeps it as it is'), findsNothing);
      expect((await app.draftOf(property.id))!.importStep, 2);
      expect((await app.properties.getById(property.id))!.totalAcres, 100);

      await tester.enterText(field('Total acres'), '200');
      await tester.pumpAndSettle();
      await tapVisible(tester, _next);
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      expect((await app.properties.getById(property.id))!.totalAcres, 200);
    },
  );

  testWidgets(
    'S03-31 AC13: when saving the step fails, the step stays as it was, a snackbar says so, and Next can be tapped again',
    (tester) async {
      final (app, property) = await appAtPropertyStep(badStored());
      final service = _FailingService(app);
      await openStep(
        tester,
        app,
        overrides: [planImportServiceProvider.overrideWithValue(service)],
      );
      await tester.enterText(field('Total acres'), '120');
      await tester.pumpAndSettle();

      await tapVisible(tester, _next);
      expect(service.calls, 1);
      expect(find.text(_saveFailed), findsOneWidget);
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      expect(
        find.descendant(of: field('Total acres'), matching: find.text('120')),
        findsOneWidget,
      );
      expect(tester.widget<FilledButton>(_next).onPressed, isNotNull);
      expect(tester.takeException(), isNull);

      // The snackbar sits over the step's buttons until it goes.
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();
      service.fail = false;
      await tapVisible(tester, _next);
      expect(service.calls, 2);
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      expect((await app.properties.getById(property.id))!.totalAcres, 120);
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'S03-31 AC14: the Property step with the two pieces of advice meets the tap-target and contrast guidelines (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final (app, _) = await appAtPropertyStep(badStored());
        await openStep(tester, app);
        expect(find.text(_nameAdvice), findsOneWidget);
        expect(find.text(_locationAdvice), findsOneWidget);
        final handle = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          handle.dispose();
        }
      },
    );
  }
}
