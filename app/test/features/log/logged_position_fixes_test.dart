// S03-19 AC2, round 13b's defects in the entry form: D03-190 (a fix that
// comes while Save waits for photos, after the 5 seconds, is used) and
// D03-193 (Save's labels fit the app bar, and screen readers read them).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/widgets/action_bar.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart';

/// A new form's request that answers when the test says.
class _HeldLocation implements EntryLocation {
  final answers = <Completer<LoggedFix?>>[];

  @override
  Future<LoggedFix?> request() {
    final answer = Completer<LoggedFix?>();
    answers.add(answer);
    return answer.future;
  }
}

final _fix = LoggedFix.tryCreate(30.0051234, -97.9951234, 8)!;

/// "Home Ranch" with a 2025 plan on Mar 14, 2026, its new forms answered
/// by [location]; returns the practice's key.
Future<(PhotoTestApp, String)> _ranch(EntryLocation location) async {
  final photos = PhotoTestApp(now: DateTime.utc(2026, 3, 14, 15));
  final property = await photos.map.property('Home Ranch');
  final (_, practices) = await photos.app.addPlan(
    property.id,
    startYear: 2025,
    practices: [practiceFields('Fill feeders', Activity.supplementalFood)],
  );
  photos.app.entryLocation = location;
  return (photos, practices.first.practiceKey);
}

Future<void> _frames(WidgetTester tester, [int count = 10]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// "Add photos", then "Choose from gallery", with the photo still being
/// prepared (so nothing settles).
Future<void> _addHeldPhoto(WidgetTester tester, PhotoTestApp photos) async {
  photos.intake.hold = Completer<void>();
  photos.galleryGives(['a.jpg']);
  final button = find.widgetWithText(OutlinedButton, 'Add photos');
  await tester.ensureVisible(button);
  await _frames(tester);
  await tester.tap(button);
  await _frames(tester);
  await tester.tap(find.text('Choose from gallery'));
  await _frames(tester);
}

// 2026-12-21 (S08-2, L1): Save is the bottom bar's filled button.
Finder _button(String label) => find.widgetWithText(FilledButton, label);

Future<List<LogEntry>> _entries(PhotoTestApp photos) =>
    photos.db.select(photos.db.logEntries).get();

void main() {
  group('S03-19 AC2 (D03-190): the fix against Save\'s wait for photos', () {
    testWidgets(
      'S03-19 AC2 (D03-190): a fix that comes 6 s after the tap, while Save '
      'still waits for photos, is saved with the entry written at 8 s',
      (tester) async {
        final location = _HeldLocation();
        final (photos, key) = await _ranch(location);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await _addHeldPhoto(tester, photos);
        await tester.tap(_button('Save'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 6));
        expect(_button(savingPhotosLabel), findsOneWidget);
        location.answers.single.complete(_fix);
        await tester.pump(const Duration(seconds: 2));
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();

        final entry = (await _entries(photos)).single;
        expect(entry.loggedLatitude, _fix.latitude);
        expect(entry.loggedLongitude, _fix.longitude);
        expect(entry.loggedAccuracyM, _fix.accuracyMeters);
      },
    );

    testWidgets(
      'S03-19 AC2 (D03-190, NFR-8): photos ready 8 s after the tap with no '
      'fix yet: saved at once without one, never "Finding your position…"; '
      'a fix that comes after the form closed writes nothing',
      (tester) async {
        final location = _HeldLocation();
        final (photos, key) = await _ranch(location);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await _addHeldPhoto(tester, photos);
        await tester.tap(_button('Save'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 8));
        photos.intake.hold!.complete();
        await tester.pump();
        expect(_button(findingPositionLabel), findsNothing);
        await tester.pumpAndSettle();
        final saved = (await _entries(photos)).single;
        expect(saved.loggedLatitude, isNull);

        location.answers.single.complete(_fix);
        await tester.pumpAndSettle();
        final after = (await _entries(photos)).single;
        expect(after.loggedLatitude, isNull);
        expect(after.updatedAt, saved.updatedAt);
        expect(location.answers, hasLength(1));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('S03-16 AC2, S03-19 AC2 (D03-193): Save\'s labels in its own bar', () {
    /// Shows the label at each width and text size in turn, checking it
    /// fits beside Back and the title, and that screen readers read it.
    Future<void> checkSizes(WidgetTester tester, String label) async {
      final semantics = tester.ensureSemantics();
      for (final width in [320.0, 360.0, 411.0]) {
        for (final scale in [1.0, 1.3, 2.0]) {
          final where = '$label at ${width.round()} dp, ${scale}x';
          tester.view.physicalSize = Size(width * 3, 800 * 3);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          await _frames(tester, 2);
          expect(tester.takeException(), isNull, reason: where);
          final button = _button(label);
          expect(button, findsOneWidget, reason: where);
          final rect = tester.getRect(button);
          // 2026-12-21 (S08-2, L1): Save moved to the bottom bar, full
          // width inside the screen's 16 dp edges; Back and the title keep
          // the app bar above it.
          expect(rect.right, lessThanOrEqualTo(width - 16), reason: where);
          expect(rect.left, greaterThanOrEqualTo(16), reason: where);
          expect(
            find.descendant(of: find.byType(BottomActionBar), matching: button),
            findsOneWidget,
            reason: where,
          );
          expect(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.byType(BackButton),
            ),
            findsOneWidget,
            reason: where,
          );
          final title = find.descendant(
            of: find.byType(AppBar),
            matching: find.text('Log work'),
          );
          expect(tester.getSize(title).width, greaterThan(0), reason: where);
          // The whole label, for screen readers.
          expect(find.bySemanticsLabel(label), findsOneWidget, reason: where);
        }
      }
      semantics.dispose();
    }

    testWidgets(
      'S03-19 AC2 (D03-193): "Finding your position…" fits the app bar at '
      '1.0x, 1.3x and 2.0x text on 320, 360 and 411 dp phones, and is read '
      'in full',
      (tester) async {
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final location = _HeldLocation();
        final (photos, key) = await _ranch(location);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await tester.tap(_button('Save'));
        await tester.pump();
        // Within Save's 5 seconds: 9 sizes at 200 ms each.
        await checkSizes(tester, findingPositionLabel);
        location.answers.single.complete(_fix);
        await tester.pumpAndSettle();
        expect((await _entries(photos)).single.loggedLatitude, _fix.latitude);
      },
    );

    testWidgets(
      'S03-16 AC2 (D03-193): "Saving photos…" fits the app bar at 1.0x, 1.3x '
      'and 2.0x text on 320, 360 and 411 dp phones, and is read in full',
      (tester) async {
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final (photos, key) = await _ranch(const NoEntryLocation());
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await _addHeldPhoto(tester, photos);
        await tester.tap(_button('Save'));
        await tester.pump();
        await checkSizes(tester, savingPhotosLabel);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(await _entries(photos), hasLength(1));
      },
    );

    testWidgets('S03-19 AC2 (D03-193): "Save" keeps its full size at 1.0x, '
        '1.3x and 2.0x text on 320, 360 and 411 dp phones', (tester) async {
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final (photos, key) = await _ranch(const NoEntryLocation());
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      for (final width in [320.0, 360.0, 411.0]) {
        for (final scale in [1.0, 1.3, 2.0]) {
          final where = '${width.round()} dp, ${scale}x';
          tester.view.physicalSize = Size(width * 3, 800 * 3);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: where);
          final text = find.descendant(
            of: _button('Save'),
            matching: find.text('Save'),
          );
          final box = find.ancestor(of: text, matching: find.byType(FittedBox));
          // Not shrunk: the box is as big as the text.
          expect(tester.getSize(box), tester.getSize(text), reason: where);
        }
      }
    });
  });
}
