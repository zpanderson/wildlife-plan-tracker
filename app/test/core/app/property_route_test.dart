import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

import '../../support/home_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';

void main() {
  group(
    'S03-24 AC4: routes opened from outside the app name their property',
    () {
      test(
        'S03-24 AC4: AppRoutes.logPractice puts the property in the route',
        () {
          expect(
            AppRoutes.logPractice('k-1', propertyId: 'p-1'),
            '/log/new?propertyId=p-1&practiceKey=k-1',
          );
          expect(
            AppRoutes.logPractice('k-1', propertyId: 'p-1', dateToday: true),
            '/log/new?propertyId=p-1&practiceKey=k-1&date=today',
          );
          // Without a property, the route is as before.
          expect(AppRoutes.logPractice('k-1'), '/log/new?practiceKey=k-1');
        },
      );

      testWidgets(
        'S03-24 AC4: /log/new?propertyId=B&practiceKey=K opened while A is '
        'current makes B current and opens B\'s log form for K',
        (tester) async {
          useTallScreen(tester);
          final (app, _, _) = await scheduleApp();
          final creek = await app.addProperty('Creek Place');
          final (_, [nestBox]) = await app.addPlan(
            creek.id,
            practices: [
              windowed('Nest box setup', Activity.supplementalShelter, 1, 2),
            ],
          );
          await app.pump(tester);
          expect(appBarText('Home Ranch'), findsOneWidget);

          await goTo(
            tester,
            '/log/new?propertyId=${creek.id}'
            '&practiceKey=${nestBox.practiceKey}',
          );
          expect(appBarText('Log work'), findsOneWidget);
          expect(find.text('Nest box setup'), findsOneWidget);
          expect(find.textContaining("isn't in your plan"), findsNothing);
          expect(
            await app.settings.getValue(SettingKeys.lastPropertyId),
            creek.id,
          );

          await goTo(tester, AppRoutes.home);
          expect(appBarText('Creek Place'), findsOneWidget);
        },
      );

      testWidgets(
        'S03-24 AC4: the form saves its entry for the property the route names',
        (tester) async {
          useTallScreen(tester);
          final (app, home, _) = await scheduleApp();
          final creek = await app.addProperty('Creek Place');
          final (_, [nestBox]) = await app.addPlan(
            creek.id,
            practices: [
              windowed('Nest box setup', Activity.supplementalShelter, 1, 2),
            ],
          );
          await app.pump(tester);
          await pushTo(
            tester,
            AppRoutes.logPractice(
              nestBox.practiceKey,
              propertyId: creek.id,
              dateToday: true,
            ),
          );
          expect(find.text('Nest box setup'), findsOneWidget);

          await tapVisible(tester, find.text('Save'));
          final saved = await app.db.select(app.db.logEntries).get();
          expect(saved, hasLength(1));
          expect(saved.single.propertyId, creek.id);
          expect(saved.single.practiceKey, nestBox.practiceKey);
          expect(saved.single.propertyId, isNot(home.id));
        },
      );

      testWidgets('S03-24 AC4: without propertyId, the log form is the current '
          'property\'s, as before', (tester) async {
        useTallScreen(tester);
        final (app, home, added) = await scheduleApp();
        final creek = await app.addProperty('Creek Place');
        final (_, [nestBox]) = await app.addPlan(
          creek.id,
          practices: [
            windowed('Nest box setup', Activity.supplementalShelter, 1, 2),
          ],
        );
        await app.pump(tester);

        await goTo(tester, AppRoutes.logPractice(added.first.practiceKey));
        expect(appBarText('Log work'), findsOneWidget);
        expect(find.text('Prescribed burning'), findsOneWidget);

        // B's practice isn't in A's plan, and A stays current.
        await goTo(tester, AppRoutes.logPractice(nestBox.practiceKey));
        expect(
          find.text("This practice isn't in your plan for 2026."),
          findsOneWidget,
        );
        expect(
          await app.settings.getValue(SettingKeys.lastPropertyId),
          home.id,
        );
      });

      testWidgets(
        'S03-24 AC4: an unknown property id opens Home for the current '
        'property and no form',
        (tester) async {
          useTallScreen(tester);
          final (app, home, added) = await scheduleApp();
          await app.pump(tester);

          await goTo(
            tester,
            '/log/new?propertyId=no-such-id'
            '&practiceKey=${added.first.practiceKey}',
          );
          expect(appBarText('Log work'), findsNothing);
          expect(appBarText('Home Ranch'), findsOneWidget);
          expect(locationOf(tester), AppRoutes.home);
          expect(
            await app.settings.getValue(SettingKeys.lastPropertyId),
            home.id,
          );
        },
      );

      testWidgets(
        'S03-24 AC4: a deleted property id opens Home for the current '
        'property and no form',
        (tester) async {
          useTallScreen(tester);
          final (app, home, _) = await scheduleApp();
          final creek = await app.addProperty('Creek Place');
          final (_, [nestBox]) = await app.addPlan(
            creek.id,
            practices: [
              windowed('Nest box setup', Activity.supplementalShelter, 1, 2),
            ],
          );
          await (app.db.update(app.db.properties)
                ..where((p) => p.id.equals(creek.id)))
              .write(PropertiesCompanion(deletedAt: Value(dec10)));
          await app.pump(tester);

          await goTo(
            tester,
            AppRoutes.logPractice(nestBox.practiceKey, propertyId: creek.id),
          );
          expect(appBarText('Log work'), findsNothing);
          expect(appBarText('Home Ranch'), findsOneWidget);
          expect(locationOf(tester), AppRoutes.home);
          expect(
            await app.settings.getValue(SettingKeys.lastPropertyId),
            home.id,
          );
        },
      );

      testWidgets(
        'S03-24 AC4: a property deleted while its log form is open opens Home',
        (tester) async {
          useTallScreen(tester);
          final (app, _, _) = await scheduleApp();
          final creek = await app.addProperty('Creek Place');
          final (_, [nestBox]) = await app.addPlan(
            creek.id,
            practices: [
              windowed('Nest box setup', Activity.supplementalShelter, 1, 2),
            ],
          );
          await app.pump(tester);
          await goTo(
            tester,
            AppRoutes.logPractice(nestBox.practiceKey, propertyId: creek.id),
          );
          expect(appBarText('Log work'), findsOneWidget);

          await (app.db.update(app.db.properties)
                ..where((p) => p.id.equals(creek.id)))
              .write(PropertiesCompanion(deletedAt: Value(dec10)));
          await tester.pumpAndSettle();
          expect(appBarText('Log work'), findsNothing);
          expect(locationOf(tester), AppRoutes.home);
          expect(appBarText('Home Ranch'), findsOneWidget);
        },
      );
    },
  );
}
