// S03-19: where each entry was logged, and "Logged on site": the entry
// form's one request (AC1 to AC4), and the Entry screen's chip and line
// (AC6, AC7, AC9), with the photos' fallback (AC8). S05-8 AC3: each reads
// the boundary on the entry's start date.
// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'dart:async';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';

import '../../support/feature_helpers.dart';
import '../../support/home_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/test_app.dart';

/// Stands for the phone: [permitted] says whether location permission is
/// given; asked while it isn't, it counts a prompt and grants it as
/// [grantOnPrompt] says. With [hold] set, each answer waits for it.
class PhoneLocation implements LocationService {
  PhoneLocation({this.permitted = true, this.grantOnPrompt = true});

  bool permitted;
  bool grantOnPrompt;
  LocationResult result = const LocationFound(
    latitude: 30.0051234,
    longitude: -97.9951234,
    accuracyMeters: 8,
  );
  Completer<void>? hold;
  var prompts = 0;
  final timeouts = <Duration>[];

  @override
  Future<bool> hasPermission() async => permitted;

  @override
  Future<LocationResult> currentPosition({
    Duration timeout = locationTimeout,
  }) async {
    timeouts.add(timeout);
    if (!permitted) {
      prompts++;
      permitted = grantOnPrompt;
      if (!permitted) return const LocationPermissionDenied();
    }
    final wait = hold;
    if (wait != null) await wait.future;
    return result;
  }
}

List<PracticeFields> _brush() => [
  practiceFields('Brush management', Activity.habitatControl, target: 60),
];

Finder _logWorkFab() => find.widgetWithText(FloatingActionButton, 'Log work');

/// "Home Ranch" with a plan, its entries found by [location].
Future<(TestApp, Property, PlannedPractice)> _ranch(
  PhoneLocation location,
) async {
  final (app, property, practices) = await appWithPlan(
    _brush(),
    now: DateTime.utc(2026, 3, 14, 15),
  );
  app.entryLocation = PhoneEntryLocation(
    location: location,
    settings: app.settings,
  );
  return (app, property, practices.single);
}

/// S01-11 AC5's taps: "Log work", the practice, the amount, Save.
Future<void> _quickAdd(WidgetTester tester) async {
  await tester.tap(_logWorkFab());
  await tester.pumpAndSettle();
  // Once there are entries, "Recent" lists it too.
  await tester.tap(find.text('Brush management').first);
  await tester.pumpAndSettle();
  await typeANumber(tester);
  await tester.enterText(field('Acres'), '12.5');
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  await tester.pumpAndSettle();
}

Future<List<LogEntry>> _entries(TestApp app) =>
    app.db.select(app.db.logEntries).get();

Finder get _siteLine => find.byKey(const ValueKey('entry-logged-site'));
Finder get _onSiteChip => find.byKey(const ValueKey('logged-on-site'));

String _lineText(WidgetTester tester) => tester.widget<Text>(_siteLine).data!;

/// An entry of [propertyId] logged at [latitude], [longitude] with
/// [accuracy] meters, or with no position.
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

/// Two tracts: S03-6 AC5's rectangle, and a second one east of it with a
/// gap between.
final _twoParts = AreaGeometry([
  ...rectangle.parts,
  AreaPart([
    gp(30.00, -97.98),
    gp(30.00, -97.97),
    gp(30.01, -97.97),
    gp(30.01, -97.98),
  ]),
]);

void main() {
  group('S03-19 AC1 to AC4: the entry form asks once', () {
    testWidgets(
      'S03-19 AC1, AC2, AC4: S01-11 AC5\'s taps with permission granted ask '
      'once with a 30-second timeout and save the fix with the entry, as '
      'the phone reported it',
      (tester) async {
        useTallScreen(tester);
        final location = PhoneLocation();
        final (app, _, _) = await _ranch(location);
        await app.pump(tester);
        await _quickAdd(tester);

        expect(find.text('Entry saved'), findsOneWidget);
        expect(location.timeouts, [const Duration(seconds: 30)]);
        final entry = (await _entries(app)).single;
        expect(entry.loggedLatitude, 30.0051234);
        expect(entry.loggedLongitude, -97.9951234);
        expect(entry.loggedAccuracyM, 8);
        expect(entry.amount, 12.5);
      },
    );

    testWidgets(
      'S03-19 AC4: with permission already refused, the same taps save the '
      'entry without a position, ask nothing and show nothing extra',
      (tester) async {
        useTallScreen(tester);
        final location = PhoneLocation(permitted: false);
        final (app, _, _) = await _ranch(location);
        await app.settings.setValue(
          SettingKeys.locationAskedForEntries,
          'true',
        );
        await app.pump(tester);
        await _quickAdd(tester);

        expect(find.text('Entry saved'), findsOneWidget);
        expect(location.prompts, 0);
        expect(location.timeouts, isEmpty);
        final entry = (await _entries(app)).single;
        expect(entry.loggedLatitude, isNull);
        expect(entry.loggedLongitude, isNull);
        expect(entry.loggedAccuracyM, isNull);
      },
    );

    testWidgets(
      'S03-19 AC1: every new form asks (a practice\'s, unplanned work\'s, '
      '"Log work here"); editing an entry never asks',
      (tester) async {
        final location = PhoneLocation();
        final (app, property, practice) = await _ranch(location);
        final saved = await _logged(app, property.id);
        await app.pump(tester);

        await pushTo(tester, AppRoutes.logPractice(practice.practiceKey));
        expect(location.timeouts, hasLength(1));
        await tester.pageBack();
        await tester.pumpAndSettle();

        await pushTo(tester, AppRoutes.logUnplanned);
        await tester.tap(find.text(Activity.supplementalWater.label));
        await tester.pumpAndSettle();
        expect(location.timeouts, hasLength(2));
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();

        await pushTo(
          tester,
          AppRoutes.logPractice(
            practice.practiceKey,
            propertyId: property.id,
            dateToday: true,
          ),
        );
        expect(location.timeouts, hasLength(3));
        await tester.pageBack();
        await tester.pumpAndSettle();

        await pushTo(tester, AppRoutes.editEntry(saved.id));
        expect(find.text('Edit entry'), findsOneWidget);
        await tester.pump(const Duration(seconds: 40));
        expect(location.timeouts, hasLength(3), reason: 'editing never asks');
      },
    );

    testWidgets(
      'S03-19 AC2: with the request still pending, Save reads "Finding your '
      'position…" and waits; the fix arriving within 5 seconds is saved',
      (tester) async {
        useTallScreen(tester);
        final location = PhoneLocation()..hold = Completer<void>();
        final (app, _, _) = await _ranch(location);
        await app.pump(tester);
        await tester.tap(_logWorkFab());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Brush management'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));

        final finding = find.widgetWithText(
          FilledButton,
          'Finding your position…',
        );
        expect(finding, findsOneWidget);
        expect(tester.widget<FilledButton>(finding).onPressed, isNull);
        expect(await _entries(app), isEmpty);

        location.hold!.complete();
        await tester.pumpAndSettle();
        expect(find.text('Entry saved'), findsOneWidget);
        expect((await _entries(app)).single.loggedAccuracyM, 8);
      },
    );

    testWidgets(
      'S03-19 AC2: a request still pending 5 seconds after Save is dropped: '
      'the entry is saved without a position, and a late fix changes '
      'nothing',
      (tester) async {
        useTallScreen(tester);
        final location = PhoneLocation()..hold = Completer<void>();
        final (app, _, _) = await _ranch(location);
        await app.pump(tester);
        await tester.tap(_logWorkFab());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Brush management'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 4900));
        expect(await _entries(app), isEmpty);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();

        expect(find.text('Entry saved'), findsOneWidget);
        final entry = (await _entries(app)).single;
        expect(entry.loggedLatitude, isNull);

        location.hold!.complete();
        await tester.pumpAndSettle();
        final after = (await _entries(app)).single;
        expect(after.loggedLatitude, isNull);
        expect(after.updatedAt, entry.updatedAt);
      },
    );

    testWidgets(
      'S03-19 AC2 (observation 102): a fix with no accuracy is no position: '
      'the entry is saved without one, and its Entry screen says "Where it '
      'was logged wasn\'t recorded"',
      (tester) async {
        useTallScreen(tester);
        final location = PhoneLocation()
          ..result = const LocationFound(
            latitude: 30.005,
            longitude: -97.995,
            accuracyMeters: double.nan,
          );
        final (app, _, _) = await _ranch(location);
        await app.pump(tester);
        await _quickAdd(tester);
        final entry = (await _entries(app)).single;
        expect(entry.loggedLatitude, isNull);
        expect(entry.loggedAccuracyM, isNull);

        await pushTo(tester, AppRoutes.entry(entry.id));
        expect(_lineText(tester), "Where it was logged wasn't recorded");
      },
    );

    testWidgets(
      'S03-19 AC2: location off, a timeout or an error saves the entry '
      'without a position and shows nothing extra',
      (tester) async {
        useTallScreen(tester);
        final location = PhoneLocation();
        final (app, _, _) = await _ranch(location);
        await app.pump(tester);
        for (final result in const <LocationResult>[
          LocationOff(),
          LocationTimedOut(),
        ]) {
          location.result = result;
          await _quickAdd(tester);
          expect(find.text('Entry saved'), findsOneWidget);
          expect(find.textContaining('position'), findsNothing);
          expect(find.textContaining('location'), findsNothing);
        }
        final entries = await _entries(app);
        expect(entries, hasLength(2));
        expect(entries.map((e) => e.loggedLatitude), [null, null]);
      },
    );

    testWidgets('S03-19 AC3: the first new form asks once and records '
        'location.askedForEntries; after a refusal later forms never ask, '
        'and a permission given later is used', (tester) async {
      useTallScreen(tester);
      final location = PhoneLocation(permitted: false, grantOnPrompt: false);
      final (app, _, _) = await _ranch(location);
      await app.pump(tester);
      await _quickAdd(tester);
      expect(location.prompts, 1);
      expect(
        await app.settings.getValue(SettingKeys.locationAskedForEntries),
        'true',
      );
      await _quickAdd(tester);
      expect(location.prompts, 1);

      // Given later, for example through the map (S03-9).
      location.permitted = true;
      await _quickAdd(tester);
      final entries = await _entries(app);
      expect(entries, hasLength(3));
      expect(entries.where((e) => e.loggedLatitude != null), hasLength(1));
      expect(location.prompts, 1);
    });

    testWidgets(
      'S03-19 AC3: when the map or the camera has already asked, the entry '
      'form doesn\'t ask',
      (tester) async {
        useTallScreen(tester);
        final location = PhoneLocation(permitted: false);
        final (app, _, _) = await _ranch(location);
        await app.settings.setValue(
          SettingKeys.locationPermissionAsked,
          'true',
        );
        await app.pump(tester);
        await _quickAdd(tester);
        expect(location.prompts, 0);
        expect((await _entries(app)).single.loggedLatitude, isNull);
      },
    );
  });

  group('S03-19 AC6, AC7: the Entry screen', () {
    testWidgets(
      'S03-19 AC6: each status reads as section 1 says; only on site has '
      'the "Logged on site" chip, beside "Unplanned"',
      (tester) async {
        final (app, property, _) = await _ranch(PhoneLocation());
        await app.properties.setBoundary(property.id, rectangle);
        final cases = <(LogEntry, String, bool)>[
          (
            await _logged(
              app,
              property.id,
              latitude: 30.005,
              longitude: -97.995,
              accuracy: 8,
            ),
            'Logged at 30.00500, -97.99500, accurate to about 26 ft',
            true,
          ),
          (
            await _logged(
              app,
              property.id,
              latitude: 30.005,
              longitude: -97.995,
              accuracy: 198.12,
            ),
            'Logged at 30.00500, -97.99500, accurate to about 650 ft. '
                "That's too rough to show it was on site.",
            false,
          ),
          (
            await _logged(
              app,
              property.id,
              latitude: 30.05,
              longitude: -97.995,
              accuracy: 8,
            ),
            'Logged outside the property boundary, at 30.05000, -97.99500',
            false,
          ),
          (
            await _logged(app, property.id),
            "Where it was logged wasn't recorded",
            false,
          ),
        ];
        await app.pump(tester);
        for (final (entry, line, onSite) in cases) {
          await pushTo(tester, AppRoutes.entry(entry.id));
          expect(_lineText(tester), line);
          expect(_onSiteChip, onSite ? findsOneWidget : findsNothing);
          if (onSite) {
            expect(find.text('Logged on site'), findsOneWidget);
            expect(find.text('Unplanned'), findsOneWidget);
            // Beside the other chips, under "Logged by".
            final chips = find.byKey(const ValueKey('entry-chips'));
            expect(
              find.descendant(of: chips, matching: _onSiteChip),
              findsOneWidget,
            );
          }
          expect(
            tester.getTopLeft(_siteLine).dy,
            greaterThan(
              tester.getTopLeft(find.byKey(const ValueKey('entry-logged'))).dy,
            ),
          );
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets(
      'S03-19 AC6: with no boundary, "Draw the property boundary on the '
      'map …"',
      (tester) async {
        final (app, property, _) = await _ranch(PhoneLocation());
        final entry = await _logged(
          app,
          property.id,
          latitude: 30.005,
          longitude: -97.995,
          accuracy: 8,
        );
        await app.pump(tester);
        await pushTo(tester, AppRoutes.entry(entry.id));
        expect(
          _lineText(tester),
          'Logged at 30.00500, -97.99500. Draw the property boundary on the '
          'map to show whether entries were logged on site.',
        );
        expect(_onSiteChip, findsNothing);
      },
    );

    testWidgets(
      'S03-19 AC6 (M5, O11): with a boundary of two parts, an entry logged in '
      'the second part is on site and one logged between them is outside',
      (tester) async {
        final (app, property, _) = await _ranch(PhoneLocation());
        await app.properties.setBoundary(property.id, _twoParts);
        final inSecond = await _logged(
          app,
          property.id,
          latitude: 30.005,
          longitude: -97.975,
          accuracy: 8,
        );
        final between = await _logged(
          app,
          property.id,
          latitude: 30.005,
          longitude: -97.985,
          accuracy: 8,
        );
        await app.pump(tester);
        await pushTo(tester, AppRoutes.entry(inSecond.id));
        expect(_onSiteChip, findsOneWidget);
        expect(_lineText(tester), startsWith('Logged at 30.00500, -97.97500'));
        await tester.pageBack();
        await tester.pumpAndSettle();
        await pushTo(tester, AppRoutes.entry(between.id));
        expect(_onSiteChip, findsNothing);
        expect(
          _lineText(tester),
          'Logged outside the property boundary, at 30.00500, -97.98500',
        );
      },
    );

    testWidgets(
      'S03-19 AC7: drawing, changing and deleting the boundary updates the '
      'line without reopening; the entry row never changes',
      (tester) async {
        final (app, property, _) = await _ranch(PhoneLocation());
        final entry = await _logged(
          app,
          property.id,
          latitude: 30.005,
          longitude: -97.975,
          accuracy: 8,
        );
        await app.pump(tester);
        await pushTo(tester, AppRoutes.entry(entry.id));
        expect(_lineText(tester), contains('Draw the property boundary'));

        await app.properties.setBoundary(property.id, rectangle);
        await tester.pumpAndSettle();
        expect(_lineText(tester), startsWith('Logged outside'));

        await app.properties.setBoundary(property.id, _twoParts);
        await tester.pumpAndSettle();
        expect(_onSiteChip, findsOneWidget);
        expect(_lineText(tester), startsWith('Logged at'));

        await app.properties.clearBoundary(property.id);
        await tester.pumpAndSettle();
        expect(_onSiteChip, findsNothing);
        expect(_lineText(tester), contains('Draw the property boundary'));

        final stored = (await app.entries.getEntry(entry.id))!;
        expect(stored.updatedAt, entry.updatedAt);
        expect(stored.loggedLatitude, entry.loggedLatitude);
      },
    );

    for (final (name, brightness) in [
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets(
        'S03-19 AC9: the Entry screen with each status passes the guidelines '
        'in the $name theme',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          final (app, property, _) = await _ranch(PhoneLocation());
          await app.properties.setBoundary(property.id, rectangle);
          final other = await app.addProperty('No Boundary Ranch');
          final entries = [
            await _logged(
              app,
              property.id,
              latitude: 30.005,
              longitude: -97.995,
              accuracy: 8,
            ),
            await _logged(
              app,
              property.id,
              latitude: 30.005,
              longitude: -97.995,
              accuracy: 198.12,
            ),
            await _logged(
              app,
              property.id,
              latitude: 30.05,
              longitude: -97.995,
              accuracy: 8,
            ),
            await _logged(
              app,
              other.id,
              latitude: 30.005,
              longitude: -97.995,
              accuracy: 8,
            ),
            await _logged(app, property.id),
          ];
          await app.pump(tester);
          for (final entry in entries) {
            await pushTo(tester, AppRoutes.entry(entry.id));
            expect(_siteLine, findsOneWidget);
            await expectGuidelines(tester, 'Entry ${_lineText(tester)}');
            await tester.pageBack();
            await tester.pumpAndSettle();
          }
        },
      );
    }
  });

  group('S04-29 AC2: a stored boundary this version can\'t read', () {
    testWidgets('S04-29 AC2: the Entry screen\'s line is "Logged at 30.75102, '
        '-98.67541" alone, with no chip; with no boundary, or a readable one, '
        'it is as before', (tester) async {
      final (app, property, _) = await _ranch(PhoneLocation());
      final entry = await _logged(
        app,
        property.id,
        latitude: 30.75102,
        longitude: -98.67541,
        accuracy: 8,
      );
      await app.pump(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      // No boundary: as before.
      expect(
        _lineText(tester),
        'Logged at 30.75102, -98.67541. Draw the property boundary on the '
        'map to show whether entries were logged on site.',
      );

      // A boundary stored by a newer version or another phone (D16).
      await app.db.customUpdate(
        'UPDATE properties SET boundary = ? WHERE id = ?',
        variables: [
          Variable<String>('{"type":"GeometryCollection","geometries":[]}'),
          Variable<String>(property.id),
        ],
        updates: {app.db.properties},
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_lineText(tester), 'Logged at 30.75102, -98.67541');
      expect(_onSiteChip, findsNothing);
      expect(find.textContaining('Draw the property boundary'), findsNothing);

      // A readable boundary around it: on site, as before.
      await app.properties.setBoundary(
        property.id,
        AreaGeometry.ring([
          gp(30.75, -98.68),
          gp(30.75, -98.67),
          gp(30.76, -98.67),
          gp(30.76, -98.68),
        ]),
      );
      await tester.pumpAndSettle();
      expect(
        _lineText(tester),
        'Logged at 30.75102, -98.67541, accurate to about 26 ft',
      );
      expect(_onSiteChip, findsOneWidget);
    });
  });

  group('S03-19 AC8: photos without GPS', () {
    testWidgets(
      'S03-19 AC8 (O9): an entry logged on site with several features: its '
      'photo without GPS shows the logged position; with exactly one, the '
      "feature's",
      (tester) async {
        final photos = PhotoTestApp();
        final property = await photos.map.property('Home Ranch');
        await photos.app.properties.setBoundary(property.id, rectangle);
        final feeder = await photos.map.feeder(
          property.id,
          'Feeder 4',
          at: gp(30.002, -97.998),
        );
        final blind = await photos.map.feeder(
          property.id,
          'Blind 2',
          at: gp(30.008, -97.992),
        );
        final entry = await _logged(
          photos.app,
          property.id,
          latitude: 30.005,
          longitude: -97.995,
          accuracy: 8,
        );
        await photos.map.links.setFeatures(entry.id, {feeder.id, blind.id});
        final rows = await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
        ]);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.entry(entry.id));
        await tester.ensureVisible(thumbnail(rows[0].id));
        await tester.pumpAndSettle();
        await tester.tap(thumbnail(rows[0].id));
        await tester.pumpAndSettle();
        final location = find.byKey(const ValueKey('viewer-location'));
        expect(
          tester.widget<Text>(location).data,
          '30.00500, -97.99500 · From where the entry was logged on site, '
          'since the photo has no location',
        );

        await photos.map.links.setFeatures(entry.id, {feeder.id});
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(location).data,
          '30.00200, -97.99800 · From Feeder 4, since the photo has no '
          'location',
        );
      },
    );
  });

  group('S05-8 AC3: "Logged on site" uses the boundary on the entry\'s start '
      'date', () {
    // Today is Mar 14, 2026. The ranch had both tracts ([_twoParts]) until
    // it sold the east one on Mar 1, 2026; from then on it is [rectangle].
    const east = (latitude: 30.005, longitude: -97.975);
    final beforeSale = DateTime.utc(2026, 2, 1);

    /// The ranch's boundary rows: both tracts from the beginning (its
    /// first row), the west one alone from Mar 1, 2026.
    Future<void> sold(TestApp app, String propertyId) async {
      for (final (id, from, outline) in [
        (firstBoundaryId(propertyId), null, _twoParts),
        ('b-sold', '2026-03-01', rectangle),
      ]) {
        await app.db.customStatement(
          'INSERT INTO property_boundaries (id, created_at, created_by, '
          'updated_at, updated_by, deleted_at, property_id, effective_from, '
          'boundary) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?)',
          [
            id,
            '2025-01-01T15:00:00.000Z',
            'local:test-user',
            '2025-01-01T15:00:00.000Z',
            'local:test-user',
            propertyId,
            from,
            toGeoJson(outline),
          ],
        );
      }
      await app.properties.deriveBoundary(propertyId);
    }

    /// An entry of [propertyId] started on [date], logged in the east tract
    /// accurate to 8 m.
    Future<LogEntry> loggedEast(
      TestApp app,
      String propertyId,
      DateTime date,
    ) => app.entries.addLogged(
      EntryFields(
        propertyId: propertyId,
        activity: Activity.habitatControl,
        startDate: date,
        description: 'Cleared brush',
      ),
      LoggedFix.tryCreate(east.latitude, east.longitude, 8),
    );

    testWidgets('S05-8 AC3: on the Entry screen, an entry logged in the '
        'pasture before it was sold still reads "Logged on site"; one logged '
        'there after the sale reads outside', (tester) async {
      final (app, property, _) = await _ranch(PhoneLocation());
      await sold(app, property.id);
      final before = await loggedEast(app, property.id, beforeSale);
      final after = await loggedEast(
        app,
        property.id,
        DateTime.utc(2026, 3, 2),
      );
      await app.pump(tester);
      await pushTo(tester, AppRoutes.entry(before.id));
      expect(_onSiteChip, findsOneWidget);
      expect(
        _lineText(tester),
        'Logged at 30.00500, -97.97500, accurate to about 26 ft',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await pushTo(tester, AppRoutes.entry(after.id));
      expect(_onSiteChip, findsNothing);
      expect(
        _lineText(tester),
        'Logged outside the property boundary, at 30.00500, -97.97500',
      );
    });

    testWidgets("S05-8 AC3: for a photo's fallback, in the entry's viewer: "
        'the entry logged before the sale gives where it was logged on site', (
      tester,
    ) async {
      final photos = PhotoTestApp(now: DateTime.utc(2026, 3, 14, 15));
      final property = await photos.map.property('Home Ranch');
      await sold(photos.app, property.id);
      final entry = await loggedEast(photos.app, property.id, beforeSale);
      final rows = await photos.onEntry(property.id, entry.id, [
        preparedPhoto(property.id),
      ]);
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.ensureVisible(thumbnail(rows[0].id));
      await tester.pumpAndSettle();
      await tester.tap(thumbnail(rows[0].id));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('viewer-location'))).data,
        '30.00500, -97.97500 · From where the entry was logged on site, '
        'since the photo has no location',
      );
    });

    testWidgets("S05-8 AC3: in the entry form, the photo's fallback follows "
        "the form's start date: before the sale, logged on site; moved after "
        'it, "No location"', (tester) async {
      final photos = PhotoTestApp(now: DateTime.utc(2026, 3, 14, 15));
      final property = await photos.map.property('Home Ranch');
      await sold(photos.app, property.id);
      final entry = await loggedEast(photos.app, property.id, beforeSale);
      final rows = await photos.onEntry(property.id, entry.id, [
        preparedPhoto(property.id),
      ]);
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      Future<String?> line() async {
        await tapVisible(tester, thumbnail(rows[0].id));
        final text = tester
            .widget<Text>(find.byKey(const ValueKey('viewer-location')))
            .data;
        await tester.pageBack();
        await tester.pumpAndSettle();
        return text;
      }

      expect(
        await line(),
        '30.00500, -97.97500 · From where the entry was logged on site, '
        'since the photo has no location',
      );

      // Mar 10, 2026: after the sale.
      Finder inPicker(Finder finder) =>
          find.descendant(of: find.byType(DatePickerDialog), matching: finder);
      await tapVisible(tester, find.byKey(const ValueKey('date-Date')));
      await tester.tap(inPicker(find.byTooltip('Next month')));
      await tester.pumpAndSettle();
      await tester.tap(inPicker(find.text('10')));
      await tester.pumpAndSettle();
      await tester.tap(inPicker(find.text('OK')));
      await tester.pumpAndSettle();
      expect(await line(), 'No location');
    });
  });
}
