// QA, Sprint 3 round 6b: S03-24 re-check after D03-60 (the "Log work"
// form keeps the property it opened with). Cases beyond QA round 5's two
// tests and the developer's two: a planned form saved and closed to Home
// under B's saved route, B's route opened with `go` over A's pushed form,
// and the form still loading when B becomes current.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/watch_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

import '../../support/home_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';
import 'log_work_test.dart' show saveForm, storedEntries;

/// Pumps a second of frames: the screens show spinners, so the tree
/// never settles while a plan is loading.
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group('QA S03-24 AC4 D03-60 (round 6b): the form keeps its property', () {
    testWidgets('QA S03-24 AC4 D03-60: A\'s planned form, under B\'s pushed '
        'route that is saved first, saves its own entry for A (planned, '
        'with A\'s version) and closes back to Home', (tester) async {
      useTallScreen(tester);
      final (app, home, added) = await scheduleApp();
      final creek = await app.addProperty('Creek Place');
      final (_, [nestBox]) = await app.addPlan(
        creek.id,
        practices: [
          practiceFields('Nest box setup', Activity.supplementalShelter),
        ],
      );
      await app.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(added.first.practiceKey));
      await tester.enterText(field('Notes'), 'Typed on A');

      await pushTo(
        tester,
        AppRoutes.logPractice(
          nestBox.practiceKey,
          propertyId: creek.id,
          dateToday: true,
        ),
      );
      await saveForm(tester);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
      expect(find.textContaining("isn't in your plan"), findsNothing);
      expect(find.text('Typed on A'), findsOneWidget);

      await saveForm(tester);
      expect(tester.takeException(), isNull);
      final entries = await storedEntries(app);
      expect(entries, hasLength(2));
      final onA = entries.singleWhere((e) => e.propertyId == home.id);
      expect(onA.practiceKey, added.first.practiceKey);
      expect(onA.notes, 'Typed on A');
      expect(onA.planVersionId, isNotNull);
      final onB = entries.singleWhere((e) => e.propertyId == creek.id);
      expect(onB.practiceKey, nestBox.practiceKey);
      expect(appBarText('Log work'), findsNothing);
      expect(locationOf(tester), AppRoutes.home);
      // Pushed, it pops; B (made current by its route) stays current, so
      // Home now shows B. Recorded as observation 80.
      expect(appBarText('Creek Place'), findsOneWidget);
    });

    testWidgets('QA S03-24 AC4 D03-60: B\'s route opened with go over A\'s '
        'pushed form replaces it; nothing is saved for either property '
        'until B is saved, and B\'s entry is B\'s', (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await scheduleApp();
      final creek = await app.addProperty('Creek Place');
      final (_, [nestBox]) = await app.addPlan(
        creek.id,
        practices: [
          practiceFields('Nest box setup', Activity.supplementalShelter),
        ],
      );
      await app.pump(tester);
      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.erosionControl));
      await tester.enterText(field('What was done'), 'Water bars on A');
      await goTo(
        tester,
        AppRoutes.logPractice(
          nestBox.practiceKey,
          propertyId: creek.id,
          dateToday: true,
        ),
      );
      expect(find.text('Water bars on A'), findsNothing);
      expect(await storedEntries(app), isEmpty);
      await saveForm(tester);
      expect(tester.takeException(), isNull);
      final saved = (await storedEntries(app)).single;
      expect(saved.propertyId, creek.id);
      expect(locationOf(tester), AppRoutes.home);
      expect(appBarText('Creek Place'), findsOneWidget);
    });

    // Observation 81 (round 6b): while the plan loads, the form still
    // follows the current property (accepted in D03-60's fix idea; the
    // window is a database read). These fail today: run them with
    // --run-skipped --plain-name "still loading".
    for (final planned in [true, false]) {
      final kind = planned ? 'planned-practice' : 'unplanned-work';
      testWidgets('QA S03-24 AC4 D03-60: A\'s $kind form still loading its '
          'plan when B\'s route makes B current shows A\'s form once it '
          'loads, and saves for A', (tester) async {
        useTallScreen(tester);
        final (app, home, added) = await scheduleApp();
        final creek = await app.addProperty('Creek Place');
        final (_, [nestBox]) = await app.addPlan(
          creek.id,
          practices: [
            practiceFields('Nest box setup', Activity.supplementalShelter),
          ],
        );
        // A's plan versions load only when the gate opens; B's load at once.
        final gate = Completer<void>();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...app.overrides,
              planVersionsProvider.overrideWith((ref, propertyId) {
                final versions = ref
                    .watch(planRepositoryProvider)
                    .watchVersions(propertyId);
                if (propertyId != home.id || gate.isCompleted) return versions;
                return gate.future.asStream().asyncExpand((_) => versions);
              }),
            ],
            child: const WildlifePlanTrackerApp(),
          ),
        );
        await _frames(tester);
        unawaited(
          routerOf(tester).push<Object?>(
            planned
                ? AppRoutes.logPractice(added.first.practiceKey)
                : AppRoutes.logUnplannedWork(Activity.erosionControl),
          ),
        );
        await _frames(tester);
        expect(appBarText('Log work'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsWidgets);

        // B's route is pushed and saved while A's form is still loading.
        unawaited(
          routerOf(tester).push<Object?>(
            AppRoutes.logPractice(
              nestBox.practiceKey,
              propertyId: creek.id,
              dateToday: true,
            ),
          ),
        );
        await _frames(tester);
        expect(find.text('Nest box setup'), findsWidgets);
        await tester.tap(find.widgetWithText(TextButton, 'Save'));
        await _frames(tester);
        expect(
          await app.settings.getValue(SettingKeys.lastPropertyId),
          creek.id,
        );
        expect(find.text('Nest box setup'), findsNothing, reason: 'B closed');

        // A's plan loads now.
        gate.complete();
        await tester.pumpAndSettle();
        expect(
          find.textContaining("isn't in your plan"),
          findsNothing,
          reason: "the form was opened for A's practice",
        );
        if (planned) {
          expect(find.text(added.first.description), findsWidgets);
        } else {
          await tester.enterText(field('What was done'), 'Water bars on A');
        }
        await saveForm(tester);
        expect(tester.takeException(), isNull);
        final entries = await storedEntries(app);
        expect(
          entries.where((e) => e.propertyId == home.id),
          hasLength(1),
          reason: 'the form opened on A saves for A',
        );
      }, skip: true); // Observation 81
    }
  });
}
