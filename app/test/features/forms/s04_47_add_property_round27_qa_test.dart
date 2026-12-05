// QA round 27 (S04-47 AC2, observation 103): Add property after its write,
// while the new property is made current (`selectCurrentProperty` held by
// a fake read-back). The developer's test covers a pushed route; these
// cover Home's route, the selection failing, and the form disposed while
// it runs.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/current_property.dart'
    show CurrentPropertySelector, currentPropertySelectorProvider;
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/features/properties/property_form_screen.dart';

import '../../support/form_discard_helpers.dart';
import '../../support/property_helpers.dart'
    as property
    show typeIn, useScreenSize;
import '../../support/schedule_helpers.dart' show routerOf;
import '../../support/test_app.dart';

Finder get _save => find.widgetWithText(TextButton, 'Save');
Finder get _saving => find.text(DiscardTexts.saving);

/// Whether the held selection ends with an error.
var _selectionFails = false;

String _payload(String route) =>
    notificationPayload(route: route, fireAt: DateTime.utc(2026, 12, 10, 8));

/// Home Ranch, current, and the app pumped with the new property's
/// selection held until [selecting] completes. Returns Home Ranch and the
/// number of selections made so far.
Future<(TestApp, String, int Function())> _app(
  WidgetTester tester,
  Completer<void> selecting,
) async {
  final app = TestApp();
  final home = await app.propertyService.save(
    fields: const PropertyFields(name: 'Home Ranch', totalAcres: 1250),
  );
  await app.setLastProperty(home.id);
  var reads = 0;
  property.useScreenSize(tester, height: 3000);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...app.overrides,
        currentPropertySelectorProvider.overrideWith(
          (ref) => CurrentPropertySelector(
            settings: app.settings,
            endOverview: () => () {},
            readBack: (_) {
              reads++;
              // Made here, in the zone that selects, so that an error it
              // completes with reaches that zone (a test's guarded tap).
              final held = Completer<void>();
              unawaited(
                selecting.future.then((_) {
                  if (_selectionFails) {
                    held.completeError(StateError('QA: selection failed'));
                  } else {
                    held.complete();
                  }
                }),
              );
              return held.future;
            },
          ),
        ),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  return (app, home.id, () => reads);
}

/// Opens Add property and types the name.
Future<void> _openAdd(WidgetTester tester) async {
  unawaited(routerOf(tester).push<Object?>(AppRoutes.newProperty));
  await tester.pumpAndSettle();
  await property.typeIn(tester, 'Name', 'Creek Place');
  await tester.ensureVisible(_save);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => _selectionFails = false);

  group('QA S04-47 AC2 (round 27): Add property until it has gone Home', () {
    testWidgets('QA S04-47 AC2: a Home route reminder while the new property '
        'is made current shows "Saving…" with no dialog and is dropped; '
        'Home then shows the new property', (tester) async {
      final selecting = Completer<void>();
      final (app, homeId, reads) = await _app(tester, selecting);
      await _openAdd(tester);
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(reads(), 1);
      expect(formGuardsOf(tester).hasChanges, isTrue, reason: 'still busy');

      for (var tap = 0; tap < 2; tap++) {
        app.notifications.tap(_payload('/home?propertyId=$homeId'));
        await tester.pumpAndSettle();
        expect(_saving, findsOneWidget);
        expect(find.byType(SnackBar), findsOneWidget, reason: 'once');
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(PropertyFormScreen), findsOneWidget);
      }

      selecting.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(PropertyFormScreen), findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(formGuardsOf(tester).hasChanges, isFalse);
      final creek = (await app.properties.getAll()).singleWhere(
        (p) => p.name == 'Creek Place',
      );
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
    });

    testWidgets('QA S04-47 AC2: when making the new property current throws, '
        'the error goes on as before (no `go`); the form is unregistered, '
        'so a pushed reminder then opens, and Back leaves with no question; '
        'the property is saved once', (tester) async {
      final selecting = Completer<void>();
      final (app, homeId, reads) = await _app(tester, selecting);
      await _openAdd(tester);
      // Only the app's work runs in the guarded zone; a failed expect
      // there would never reach the test.
      final errors = <Object>[];
      await runZonedGuarded(() async {
        await tester.tap(_save);
        await tester.pumpAndSettle();
      }, (error, _) => errors.add(error));
      expect(reads(), 1);
      expect(formGuardsOf(tester).hasChanges, isTrue, reason: 'still busy');

      _selectionFails = true;
      selecting.complete();
      await tester.pumpAndSettle();
      expect(errors, [isA<StateError>()], reason: 'as before');
      expect(find.byType(PropertyFormScreen), findsOneWidget, reason: 'no go');
      expect(formGuardsOf(tester).hasChanges, isFalse, reason: '_closing');
      expect(formGuardsOf(tester).refusesPush(), isFalse);

      app.notifications.tap(_payload(AppRoutes.propertyDetails(homeId)));
      await tester.pumpAndSettle();
      expect(_saving, findsNothing);
      expect(appBarText('Home Ranch'), findsWidgets, reason: 'pushed');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(PropertyFormScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(PropertyFormScreen), findsNothing);
      expect(
        (await app.properties.getAll()).where((p) => p.name == 'Creek Place'),
        hasLength(1),
      );
    });

    testWidgets('QA S04-47 AC2: the form disposed while the new property is '
        'made current (the stack replaced directly): no exception, and Home '
        'then shows the new property', (tester) async {
      final selecting = Completer<void>();
      final (app, _, reads) = await _app(tester, selecting);
      await _openAdd(tester);
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(reads(), 1);

      routerOf(tester).go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(find.byType(PropertyFormScreen), findsNothing);
      expect(formGuardsOf(tester).hasChanges, isFalse, reason: 'disposed');

      selecting.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Creek Place'), findsOneWidget);
      final creek = (await app.properties.getAll()).singleWhere(
        (p) => p.name == 'Creek Place',
      );
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
    });
  });
}
