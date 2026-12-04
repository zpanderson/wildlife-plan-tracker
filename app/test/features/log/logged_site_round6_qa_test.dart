// QA round 6 (v0.4.0), S04-29 AC2: the Entry screen's line with a stored
// boundary this version can't read. The developer's readings (the owner
// was away): "alone" leaves out the accuracy; a boundary that fails to load
// counts as no boundary. Also an unreadable boundary later deleted, and an
// entry with no position.
import 'package:drift/drift.dart' show Variable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/photo_providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';

import '../../support/feature_helpers.dart';
import '../../support/home_helpers.dart';
import '../../support/test_app.dart';

Finder get _line => find.byKey(const ValueKey('entry-logged-site'));
Finder get _chip => find.byKey(const ValueKey('logged-on-site'));

String _lineText(WidgetTester tester) => tester.widget<Text>(_line).data!;

Future<(TestApp, Property)> _ranch() async {
  final (app, property, _) = await appWithPlan([
    practiceFields('Brush management', Activity.habitatControl, target: 60),
  ], now: DateTime.utc(2026, 3, 14, 15));
  return (app, property);
}

Future<LogEntry> _logged(
  TestApp app,
  String propertyId, {
  double? latitude,
  double? longitude,
  double? accuracy,
}) => app.entries.addLogged(
  EntryFields(
    propertyId: propertyId,
    activity: Activity.habitatControl,
    startDate: DateTime.utc(2026, 3, 14),
    description: 'Cleared brush',
  ),
  LoggedFix.tryCreate(latitude, longitude, accuracy),
);

/// Writes a boundary this version can't read (D16), as a newer version or
/// another phone could leave it.
Future<void> _writeUnreadable(TestApp app, String propertyId) =>
    app.db.customUpdate(
      'UPDATE properties SET boundary = ? WHERE id = ?',
      variables: [
        Variable<String>(collectionGeoJson),
        Variable<String>(propertyId),
      ],
      updates: {app.db.properties},
    );

const _noBoundaryLine =
    'Logged at 30.00500, -97.99500. Draw the property boundary on the map '
    'to show whether entries were logged on site.';

void main() {
  group('QA S04-29 AC2 (reading 1): "alone" leaves out the accuracy', () {
    testWidgets('QA S04-29 AC2: an unreadable boundary and a poor fix (650 '
        'ft): the line is the position alone, no accuracy, no chip', (
      tester,
    ) async {
      final (app, property) = await _ranch();
      final entry = await _logged(
        app,
        property.id,
        latitude: 30.005,
        longitude: -97.995,
        accuracy: 198.12,
      );
      await _writeUnreadable(app, property.id);
      await app.pump(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(tester.takeException(), isNull);
      expect(_lineText(tester), 'Logged at 30.00500, -97.99500');
      expect(find.textContaining('accurate to'), findsNothing);
      expect(_chip, findsNothing);
    });

    testWidgets('QA S04-29 AC2: an unreadable boundary and an entry with no '
        'position: "Where it was logged wasn\'t recorded", as before', (
      tester,
    ) async {
      final (app, property) = await _ranch();
      final entry = await _logged(app, property.id);
      await _writeUnreadable(app, property.id);
      await app.pump(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(_lineText(tester), loggedNotRecordedLine);
      expect(_chip, findsNothing);
    });

    testWidgets('QA S04-29 AC2: the unreadable boundary deleted while the '
        'Entry screen shows: the no-boundary line again', (tester) async {
      final (app, property) = await _ranch();
      final entry = await _logged(
        app,
        property.id,
        latitude: 30.005,
        longitude: -97.995,
        accuracy: 8,
      );
      await _writeUnreadable(app, property.id);
      await app.pump(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(_lineText(tester), 'Logged at 30.00500, -97.99500');

      await app.properties.clearBoundary(property.id);
      await tester.pumpAndSettle();
      expect(_lineText(tester), _noBoundaryLine);
    });
  });

  group('QA S04-29 AC2 (reading 2): a boundary that fails to load', () {
    testWidgets('QA S04-29 AC2 (reading 2), today: a boundary that fails to '
        'load (a database error) shows the no-boundary line, not the '
        'position alone, and throws nothing', (tester) async {
      final (app, property) = await _ranch();
      final entry = await _logged(
        app,
        property.id,
        latitude: 30.005,
        longitude: -97.995,
        accuracy: 8,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...app.overrides,
            propertyBoundaryProvider.overrideWith(
              (ref, propertyId) => Stream.error(StateError('database closed')),
            ),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(tester.takeException(), isNull);
      expect(_lineText(tester), _noBoundaryLine);
      expect(_chip, findsNothing);
    });
  });
}
