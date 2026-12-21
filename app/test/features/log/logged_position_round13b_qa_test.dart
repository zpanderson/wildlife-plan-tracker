// QA round 13b, S03-19: probes beyond the developer's tests. The position
// against Save's wait for photos, leaving while the position is found
// (D03-170 with S03-19), NFR-8 (one request per new form, none elsewhere,
// none after the form has gone), the time saved (Q74), late and back-filled
// entries, the boundary's edge, a point just outside, a hole, an unreadable
// boundary, fixes out of range through `PhoneEntryLocation`, and large text
// at 320 dp in both themes.
import 'dart:async';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart';

/// A new form's request that answers when the test says.
class HeldEntryLocation implements EntryLocation {
  final answers = <Completer<LoggedFix?>>[];

  int get requests => answers.length;

  @override
  Future<LoggedFix?> request() {
    final answer = Completer<LoggedFix?>();
    answers.add(answer);
    return answer.future;
  }
}

/// A [LocationService] answering [result], permission granted.
class _Answering implements LocationService {
  _Answering(this.result);

  final LocationResult result;
  var calls = 0;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<LocationResult> currentPosition({
    Duration timeout = locationTimeout,
  }) async {
    calls++;
    return result;
  }
}

final _fix = LoggedFix.tryCreate(30.0051234, -97.9951234, 8)!;

/// "Home Ranch" with a 2025 plan, Mar 14, 2026 at 15:00 UTC, its new forms
/// answered by [location].
Future<(PhotoTestApp, Property, String)> _ranch(EntryLocation location) async {
  final photos = PhotoTestApp(now: DateTime.utc(2026, 3, 14, 15));
  final property = await photos.map.property('Home Ranch');
  final (_, practices) = await photos.app.addPlan(
    property.id,
    startYear: 2025,
    practices: [practiceFields('Fill feeders', Activity.supplementalFood)],
  );
  photos.app.entryLocation = location;
  return (photos, property, practices.first.practiceKey);
}

Future<void> _frames(WidgetTester tester, [int count = 10]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pickWhileSpinning(WidgetTester tester, String row) async {
  final button = find.widgetWithText(OutlinedButton, 'Add photos');
  await tester.ensureVisible(button);
  await _frames(tester);
  await tester.tap(button);
  await _frames(tester);
  await tester.tap(find.text(row));
  await _frames(tester);
}

Future<void> _attach(
  WidgetTester tester,
  PhotoTestApp photos,
  String name,
) async {
  photos.app.picker.nextFiles = [pickedFile(name)];
  final button = find.widgetWithText(OutlinedButton, 'Attach files');
  await tester.ensureVisible(button);
  await _frames(tester);
  await tester.tap(button);
  await _frames(tester);
}

Finder get _save => find.widgetWithText(FilledButton, 'Save');
Finder get _finding => find.widgetWithText(FilledButton, findingPositionLabel);
Finder get _savingPhotos => find.widgetWithText(FilledButton, 'Saving photos…');
Finder get _siteLine => find.byKey(const ValueKey('entry-logged-site'));
Finder get _onSiteChip => find.byKey(const ValueKey('logged-on-site'));

String _line(WidgetTester tester) => tester.widget<Text>(_siteLine).data!;

/// The Entry screen's list builds lazily: scrolls until the line is built
/// and shown.
Future<void> _scrollToLine(WidgetTester tester) async {
  await tester.dragUntilVisible(
    _siteLine,
    find.byType(ListView).first,
    const Offset(0, -100),
  );
  await tester.pumpAndSettle();
}

Future<List<LogEntry>> _entries(PhotoTestApp photos) =>
    photos.db.select(photos.db.logEntries).get();

/// An entry logged at [latitude], [longitude] with [accuracy] meters.
Future<LogEntry> _logged(
  PhotoTestApp photos,
  String propertyId, {
  double? latitude,
  double? longitude,
  double? accuracy,
  DateTime? start,
}) => photos.app.entries.addLogged(
  EntryFields(
    propertyId: propertyId,
    activity: Activity.supplementalFood,
    startDate: start ?? DateTime.utc(2026, 3, 14),
    description: 'Checked the troughs',
  ),
  LoggedFix.tryCreate(latitude, longitude, accuracy),
);

void main() {
  group('QA S03-19 AC2: the position and Save\'s other waits', () {
    testWidgets(
      'QA S03-19 AC2: a fix that comes while Save waits for photos, within '
      '5 seconds of the tap, is saved with the entry',
      (tester) async {
        final location = HeldEntryLocation();
        final (photos, _, key) = await _ranch(location);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.intake.hold = Completer<void>();
        photos.galleryGives(['a.jpg']);
        await _pickWhileSpinning(tester, 'Choose from gallery');
        await tester.tap(_save);
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        expect(_savingPhotos, findsOneWidget);
        location.answers.single.complete(_fix);
        await tester.pump(const Duration(seconds: 20));
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();

        final entry = (await _entries(photos)).single;
        expect(entry.loggedLatitude, _fix.latitude);
        expect(entry.loggedAccuracyM, 8);
      },
    );

    testWidgets(
      'QA S03-19 AC2: a fix that has come by the time the entry is written '
      '(Save waited 20 s for photos, the fix came at 10 s) is saved with '
      'the entry',
      (tester) async {
        final location = HeldEntryLocation();
        final (photos, _, key) = await _ranch(location);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.intake.hold = Completer<void>();
        photos.galleryGives(['a.jpg']);
        await _pickWhileSpinning(tester, 'Choose from gallery');
        await tester.tap(_save);
        await tester.pump();
        await tester.pump(const Duration(seconds: 10));
        expect(_savingPhotos, findsOneWidget);
        // The GPS answers 10 s after the tap; the photo is still prepared.
        location.answers.single.complete(_fix);
        await tester.pump(const Duration(seconds: 10));
        expect(_savingPhotos, findsOneWidget);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();

        final entry = (await _entries(photos)).single;
        expect(
          entry.loggedLatitude,
          _fix.latitude,
          reason:
              'the fix had come before the entry was written; AC2: "saves '
              'the entry with the position if it has come"',
        );
      },
      // D03-190 (fixed; re-checked in QA round 14c): after Save's waits the
      // entry takes whatever fix has come.
    );

    testWidgets(
      'QA S03-19 AC2 with D03-170 (S04-25 AC2): back while "Finding your '
      'position…" asks nothing and shows "Saving… The form closes when the '
      'entry is saved."; the entry is saved with its receipt and the fix, '
      'and no copy is discarded',
      (tester) async {
        final location = HeldEntryLocation();
        final (photos, _, key) = await _ranch(location);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await _attach(tester, photos, 'Feed store.pdf');
        await tester.tap(_save);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(_finding, findsOneWidget);
        expect(tester.widget<FilledButton>(_finding).onPressed, isNull);

        await tester.pageBack();
        await _frames(tester);
        await tester.pageBack();
        await _frames(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(_finding, findsOneWidget, reason: 'still open');
        // Changed on 2026-12-05 for S04-25 AC2: Back was refused silently
        // (D03-170); it now says why, once for both presses.
        expect(
          find.text('Saving… The form closes when the entry is saved.'),
          findsOneWidget,
        );

        location.answers.single.complete(_fix);
        await tester.pumpAndSettle();
        final entry = (await _entries(photos)).single;
        expect(entry.loggedLatitude, _fix.latitude);
        final documents = await photos.db.select(photos.db.documents).get();
        expect(documents.single.logEntryId, entry.id);
        expect(photos.attachments.discarded, isEmpty);
        expect(find.byType(PhotoSection), findsNothing, reason: 'closed');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'QA S03-19 AC2: when the 5 seconds run out, Save is enabled again only '
      'by a failure; a refused write leaves the form open, and a second '
      'Save waits again and stores the fix that has come',
      (tester) async {
        final location = HeldEntryLocation();
        final (photos, _, key) = await _ranch(location);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await photos.db.customStatement(
          'CREATE TRIGGER qa_refuse BEFORE INSERT ON log_entries '
          "BEGIN SELECT RAISE(ABORT, 'refused'); END",
        );
        await tester.tap(_save);
        await tester.pump();
        await tester.pump(const Duration(seconds: 6));
        await tester.pumpAndSettle();
        expect(find.text("The entry couldn't be saved."), findsOneWidget);
        expect(_save, findsOneWidget);
        expect(tester.widget<FilledButton>(_save).onPressed, isNotNull);

        await photos.db.customStatement('DROP TRIGGER qa_refuse');
        location.answers.single.complete(_fix);
        await tester.pump();
        await tester.tap(_save);
        await tester.pumpAndSettle();
        final entry = (await _entries(photos)).single;
        expect(entry.loggedLatitude, _fix.latitude);
        expect(location.requests, 1, reason: 'one request per form');
      },
    );
  });

  group('QA S03-19 NFR-8 and AC1: GPS only while adding an entry', () {
    testWidgets(
      'QA S03-19 NFR-8: a new form left before the fix closes at once; the '
      'late fix writes nothing and throws nothing; Home, the Entries list '
      'and the Entry screen never ask; each new form asks once',
      (tester) async {
        final location = HeldEntryLocation();
        final (photos, property, key) = await _ranch(location);
        final saved = await _logged(photos, property.id);
        await photos.pump(tester);
        expect(location.requests, 0, reason: 'Home');

        await pushTo(tester, AppRoutes.logPractice(key));
        expect(location.requests, 1);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(PhotoSection), findsNothing, reason: 'closed');
        location.answers.single.complete(_fix);
        await tester.pump(const Duration(seconds: 10));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect((await _entries(photos)).single.id, saved.id);

        await pushTo(tester, AppRoutes.entries);
        await pushTo(tester, AppRoutes.entry(saved.id));
        await tester.pump(const Duration(seconds: 40));
        expect(location.requests, 1, reason: 'Entries and the Entry screen');

        await pushTo(tester, AppRoutes.logPractice(key));
        expect(location.requests, 2, reason: 'a new form asks again');
      },
    );

    testWidgets(
      'QA S03-19 AC1: one request per form, whatever happens on it: typing, '
      'the theme changing, photos and a receipt added',
      (tester) async {
        final location = HeldEntryLocation();
        final (photos, _, key) = await _ranch(location);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await tester.enterText(field('Notes'), 'North pasture');
        tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.pumpAndSettle();
        photos.galleryGives(['a.jpg']);
        await _pickWhileSpinning(tester, 'Choose from gallery');
        await tester.pumpAndSettle();
        await _attach(tester, photos, 'Feed store.pdf');
        await tester.pumpAndSettle();
        expect(location.requests, 1);
      },
    );
  });

  group('QA S03-19 AC2 (Q74): the time saved', () {
    testWidgets(
      'QA S03-19 AC2 (Q74): when it was logged is the moment of Save, not '
      'when the form opened; the fix is kept as the phone gave it',
      (tester) async {
        final location = HeldEntryLocation();
        final (photos, _, key) = await _ranch(location);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        location.answers.single.complete(_fix);
        await tester.pumpAndSettle();
        photos.app.now = DateTime.utc(2026, 3, 14, 15, 7, 30, 250);
        await tester.tap(_save);
        await tester.pumpAndSettle();

        final entry = (await _entries(photos)).single;
        expect(entry.createdAt, DateTime.utc(2026, 3, 14, 15, 7, 30, 250));
        expect(entry.loggedLatitude, 30.0051234);
        expect(entry.loggedLongitude, -97.9951234);
      },
    );
  });

  group('QA S03-19 AC6: the boundary', () {
    testWidgets(
      'QA S03-19 AC6 (S03-6 AC15): on the edge and at a corner is on site; '
      '22 cm outside is outside; 100 ft exactly is on site, 30.49 m too '
      'rough; 0 m is on site',
      (tester) async {
        final (photos, property, _) = await _ranch(const NoEntryLocation());
        await photos.app.properties.setBoundary(property.id, rectangle);
        final cases = <(LogEntry, String, bool)>[
          (
            await _logged(
              photos,
              property.id,
              latitude: 30.0,
              longitude: -97.995,
              accuracy: 8,
            ),
            'Logged at 30.00000, -97.99500, accurate to about 26 ft',
            true,
          ),
          (
            await _logged(
              photos,
              property.id,
              latitude: 30.01,
              longitude: -98.0,
              accuracy: 8,
            ),
            'Logged at 30.01000, -98.00000, accurate to about 26 ft',
            true,
          ),
          (
            await _logged(
              photos,
              property.id,
              latitude: 29.999998,
              longitude: -97.995,
              accuracy: 8,
            ),
            'Logged outside the property boundary, at 30.00000, -97.99500',
            false,
          ),
          (
            await _logged(
              photos,
              property.id,
              latitude: 30.005,
              longitude: -97.995,
              accuracy: 30.48,
            ),
            'Logged at 30.00500, -97.99500, accurate to about 100 ft',
            true,
          ),
          (
            await _logged(
              photos,
              property.id,
              latitude: 30.005,
              longitude: -97.995,
              accuracy: 30.49,
            ),
            'Logged at 30.00500, -97.99500, accurate to about 100 ft. '
                "That's too rough to show it was on site.",
            false,
          ),
          (
            await _logged(
              photos,
              property.id,
              latitude: 30.005,
              longitude: -97.995,
              accuracy: 0,
            ),
            'Logged at 30.00500, -97.99500, accurate to about 0 ft',
            true,
          ),
        ];
        await photos.pump(tester);
        for (final (entry, line, onSite) in cases) {
          await pushTo(tester, AppRoutes.entry(entry.id));
          expect(_line(tester), line, reason: '${entry.loggedLatitude}');
          expect(
            _onSiteChip,
            onSite ? findsOneWidget : findsNothing,
            reason: line,
          );
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets(
      'QA S03-19 AC6 (M5): logged in a hole of the boundary (an inholding) '
      'is outside; beside the hole is on site',
      (tester) async {
        final (photos, property, _) = await _ranch(const NoEntryLocation());
        await photos.app.properties.setBoundary(
          property.id,
          AreaGeometry([
            AreaPart(
              rectangle.parts.single.outer,
              holes: [
                [
                  gp(30.004, -97.996),
                  gp(30.004, -97.994),
                  gp(30.006, -97.994),
                  gp(30.006, -97.996),
                ],
              ],
            ),
          ]),
        );
        final inHole = await _logged(
          photos,
          property.id,
          latitude: 30.005,
          longitude: -97.995,
          accuracy: 8,
        );
        final beside = await _logged(
          photos,
          property.id,
          latitude: 30.002,
          longitude: -97.995,
          accuracy: 8,
        );
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.entry(inHole.id));
        expect(_line(tester), startsWith('Logged outside the property'));
        expect(_onSiteChip, findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await pushTo(tester, AppRoutes.entry(beside.id));
        expect(_onSiteChip, findsOneWidget);
      },
    );

    testWidgets(
      "QA S03-19 AC6, AC7 (D16, Q131): a stored boundary this version can't "
      'read shows the position alone and no chip, throws nothing, and a '
      'readable one drawn later puts the entry on site at once',
      (tester) async {
        final (photos, property, _) = await _ranch(const NoEntryLocation());
        final entry = await _logged(
          photos,
          property.id,
          latitude: 30.005,
          longitude: -97.995,
          accuracy: 8,
        );
        await photos.db.customUpdate(
          'UPDATE properties SET boundary = ? WHERE id = ?',
          variables: [
            Variable<String>('{"type":"GeometryCollection","geometries":[]}'),
            Variable<String>(property.id),
          ],
          updates: {photos.db.properties},
        );
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.entry(entry.id));
        expect(tester.takeException(), isNull);
        // Changed on 2026-12-04 by S04-29 AC2 (Q131, observation 273): the
        // position alone, no longer the no-boundary line.
        expect(_line(tester), 'Logged at 30.00500, -97.99500');
        expect(_onSiteChip, findsNothing);

        await photos.app.properties.setBoundary(property.id, rectangle);
        await tester.pumpAndSettle();
        expect(_onSiteChip, findsOneWidget);
      },
    );
  });

  group('QA S03-19 AC6 (LOG-8): late and back-filled entries', () {
    for (final (name, brightness) in [
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets(
        'QA S03-19 AC6, AC9 (LOG-8): an unplanned 2025 entry logged on site '
        'in 2026 shows "Unplanned", "Late" and "Logged on site" together, at '
        '320 dp with 2.0x text in the $name theme: nothing overflows and '
        'the guidelines pass',
        (tester) async {
          tester.view.physicalSize = const Size(320 * 3, 640 * 3);
          tester.view.devicePixelRatio = 3;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          final (photos, property, _) = await _ranch(const NoEntryLocation());
          await photos.app.properties.setBoundary(property.id, rectangle);
          final late = await _logged(
            photos,
            property.id,
            latitude: 30.005,
            longitude: -97.995,
            accuracy: 8,
            start: DateTime.utc(2025, 12, 20),
          );
          final rough = await _logged(
            photos,
            property.id,
            latitude: 30.005,
            longitude: -97.995,
            accuracy: 198.12,
            start: DateTime.utc(2025, 12, 20),
          );
          await photos.pump(tester);
          await pushTo(tester, AppRoutes.entry(late.id));
          expect(tester.takeException(), isNull);
          expect(find.text('Unplanned'), findsOneWidget);
          expect(find.text('Late'), findsOneWidget);
          expect(_onSiteChip, findsOneWidget);
          await _scrollToLine(tester);
          expect(tester.takeException(), isNull);
          await expectGuidelines(tester, 'Late entry on site ($name)');
          await tester.pageBack();
          await tester.pumpAndSettle();

          await pushTo(tester, AppRoutes.entry(rough.id));
          await _scrollToLine(tester);
          expect(tester.takeException(), isNull);
          expect(_line(tester), endsWith('too rough to show it was on site.'));
          await expectGuidelines(tester, 'Late entry too rough ($name)');
        },
      );
    }
  });

  group('QA S03-19 AC2: the Save labels in the app bar', () {
    for (final (width, scale, brightness) in [
      (320.0, 1.0, Brightness.light),
      (360.0, 1.15, Brightness.dark),
      (411.0, 1.3, Brightness.light),
    ]) {
      testWidgets(
        'QA S03-19 AC2 (D03-193): on a ${width.round()} dp phone with '
        '${scale}x text ($brightness), "Finding your position…" fits the '
        'app bar',
        (tester) async {
          tester.view.physicalSize = Size(width * 3, 800 * 3);
          tester.view.devicePixelRatio = 3;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          final location = HeldEntryLocation();
          final (photos, _, key) = await _ranch(location);
          await photos.pump(tester);
          await pushTo(tester, AppRoutes.logPractice(key));
          expect(tester.takeException(), isNull, reason: 'Save');
          await tester.tap(_save);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(_finding, findsOneWidget);
          final error = tester.takeException();
          location.answers.single.complete(_fix);
          await tester.pumpAndSettle();
          expect(error, isNull);
        },
        // D03-193 (fixed; re-checked in QA round 14c): the label shrinks
        // to fit.
      );
    }

    testWidgets(
      'QA S03-16 AC2 (D03-193, NFR-10): on a 320 dp phone with 2.0x text, '
      '"Saving photos…" fits the app bar',
      (tester) async {
        tester.view.physicalSize = const Size(320 * 3, 800 * 3);
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final (photos, _, key) = await _ranch(const NoEntryLocation());
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.intake.hold = Completer<void>();
        photos.galleryGives(['a.jpg']);
        await _pickWhileSpinning(tester, 'Choose from gallery');
        await tester.tap(_save);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(_savingPhotos, findsOneWidget);
        final error = tester.takeException();
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(error, isNull);
      },
      // D03-193 (fixed; re-checked in QA round 14c). 200% text is NFR-10
      // (Next); Q160.
    );
  });

  group(
    'QA S03-19 AC2 (observation 102): fixes through PhoneEntryLocation',
    () {
      test('QA S03-19 AC2: a fix out of range, NaN or with a negative accuracy '
          'gives no position; permission refused for good gives none and asks '
          'nothing more', () async {
        final app = TestApp();
        await app.settings.setValue(
          SettingKeys.locationAskedForEntries,
          'true',
        );
        for (final result in const <LocationResult>[
          LocationFound(latitude: 90.0001, longitude: -98, accuracyMeters: 5),
          LocationFound(latitude: 30, longitude: -180.5, accuracyMeters: 5),
          LocationFound(
            latitude: double.nan,
            longitude: -98,
            accuracyMeters: 5,
          ),
          LocationFound(latitude: 30, longitude: -98, accuracyMeters: -1),
          LocationFound(
            latitude: 30,
            longitude: -98,
            accuracyMeters: double.infinity,
          ),
          LocationPermissionDeniedForever(),
        ]) {
          final location = _Answering(result);
          final fix = await PhoneEntryLocation(
            location: location,
            settings: app.settings,
          ).request();
          expect(fix, isNull, reason: '$result');
          expect(location.calls, 1);
        }
        // The edges themselves are positions.
        final edge = await PhoneEntryLocation(
          location: _Answering(
            const LocationFound(
              latitude: -90,
              longitude: 180,
              accuracyMeters: 0,
            ),
          ),
          settings: app.settings,
        ).request();
        expect(edge, LoggedFix.tryCreate(-90, 180, 0));
        await app.db.close();
      });
    },
  );

  group('QA S03-19 AC3, AC4 (Q130): a fresh install restored from another '
      "phone's backup", () {
    test(
      'QA S03-19 AC3 (D03-191): the restore clears the records of the old '
      "phone's location prompts, so this phone's first entry form asks once",
      () async {
        final app = TestApp();
        // The other phone had asked from an entry form and from the map.
        await app.settings.setValue(
          SettingKeys.locationAskedForEntries,
          'true',
        );
        await app.settings.setValue(
          SettingKeys.locationPermissionAsked,
          'true',
        );
        // What the app's restore does after the swap (DeviceIdentity.renew,
        // since S04-21).
        for (final key in SettingKeys.clearedByRestore) {
          await app.settings.remove(key);
        }
        // This phone has never asked: permission isn't granted.
        final location = _NeverAsked();
        final fix = await PhoneEntryLocation(
          location: location,
          settings: app.settings,
        ).request();
        await app.db.close();
        expect(
          location.prompts,
          1,
          reason:
              'clearedByRestore: ${SettingKeys.clearedByRestore}; AC3: '
              '"Given location permission has never been asked for, then '
              'the first new entry form asks for it once"',
        );
        expect(fix, isNotNull);
      },
      // D03-191 (fixed; re-checked in QA round 14c): both records are in
      // SettingKeys.clearedByRestore. This test runs the list as the app's
      // restore does; QA round 14c's entry_location_round14c_qa_test.dart
      // goes through backupServiceProvider itself.
    );
  });
}

/// A phone that has never shown the location prompt: permission isn't
/// granted until asked, and the user then allows it.
class _NeverAsked implements LocationService {
  var permitted = false;
  var prompts = 0;

  @override
  Future<bool> hasPermission() async => permitted;

  @override
  Future<LocationResult> currentPosition({
    Duration timeout = locationTimeout,
  }) async {
    if (!permitted) {
      prompts++;
      permitted = true;
    }
    return const LocationFound(
      latitude: 30.005,
      longitude: -97.995,
      accuracyMeters: 8,
    );
  }
}
