// QA round 14c, S03-19: the re-check of D03-190 (a fix that comes while
// Save waits for photos) and D03-193 (Save's label in the app bar). Beyond
// the developer's tests: "Finding your position…" only during the 5 s, a
// fix after the 5 s with no photos, a refused write then a second Save
// (one request per form), Discard while photos are prepared, the edit
// form, and every label at 320, 360 and 411 dp with 1.0x, 1.3x and 2.0x
// text in both themes (Back, the title, screen readers, 48 dp targets).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/widgets/action_bar.dart';
import 'package:wildlife_plan_tracker/core/widgets/entry_texts.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart';

/// A new form's request that answers when the test says.
class _HeldLocation implements EntryLocation {
  final answers = <Completer<LoggedFix?>>[];

  int get requests => answers.length;

  @override
  Future<LoggedFix?> request() {
    final answer = Completer<LoggedFix?>();
    answers.add(answer);
    return answer.future;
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

/// "Add photos", "Choose from gallery", the photo held in preparation.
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

Finder _inDialog(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

/// The Entry screen, then its "Edit entry" button: the Entry screen says
/// "Entry updated" when the form closes.
Future<void> _editEntry(WidgetTester tester, String entryId) async {
  await pushTo(tester, AppRoutes.entry(entryId));
  await tester.tap(find.byTooltip('Edit entry'));
  await tester.pumpAndSettle();
}

Future<List<LogEntry>> _entries(PhotoTestApp photos) =>
    photos.db.select(photos.db.logEntries).get();

/// Advances fake time by [ms] milliseconds in 100 ms frames.
Future<void> _advance(WidgetTester tester, int ms) async {
  for (var left = ms; left > 0; left -= 100) {
    await tester.pump(Duration(milliseconds: left < 100 ? left : 100));
  }
}

void main() {
  group('QA S03-19 AC2 (D03-190): the fix and Save\'s waits', () {
    testWidgets(
      'QA S03-19 AC2 (D03-190): photos ready 3 s after the tap: "Saving '
      'photos…", then "Finding your position…" only until 5 s; saved '
      'without a position; a fix at 6 s writes nothing; one request',
      (tester) async {
        final location = _HeldLocation();
        final (photos, _, key) = await _ranch(location);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await _addHeldPhoto(tester, photos);
        await tester.tap(_button('Save'));
        await tester.pump();
        await _advance(tester, 2000);
        expect(_button(savingPhotosLabel), findsOneWidget);
        expect(_button(findingPositionLabel), findsNothing);
        await _advance(tester, 1000);
        photos.intake.hold!.complete();
        await tester.pump();
        await tester.pump();
        expect(_button(findingPositionLabel), findsOneWidget, reason: '3 s');
        await _advance(tester, 1700);
        expect(_button(findingPositionLabel), findsOneWidget, reason: '4.7 s');
        expect(await _entries(photos), isEmpty, reason: 'still waiting');
        await _advance(tester, 500);
        expect(_button(findingPositionLabel), findsNothing, reason: '5.2 s');
        await tester.pumpAndSettle();
        final saved = (await _entries(photos)).single;
        expect(saved.loggedLatitude, isNull);
        expect(saved.loggedAccuracyM, isNull);
        expect(find.byType(PhotoSection), findsNothing, reason: 'closed');

        photos.app.now = DateTime.utc(2026, 3, 14, 15, 1);
        location.answers.single.complete(_fix);
        await tester.pumpAndSettle();
        final after = (await _entries(photos)).single;
        expect(after.loggedLatitude, isNull);
        expect(after.updatedAt, saved.updatedAt);
        expect(location.requests, 1);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'QA S03-19 AC2 (D03-190): no photos and no fix: saved without a '
      'position at 5 s, never "Saving photos…"; the fix coming just after '
      'writes nothing',
      (tester) async {
        final location = _HeldLocation();
        final (photos, _, key) = await _ranch(location);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await tester.tap(_button('Save'));
        await tester.pump();
        expect(_button(savingPhotosLabel), findsNothing);
        expect(_button(findingPositionLabel), findsOneWidget);
        await _advance(tester, 4900);
        expect(await _entries(photos), isEmpty);
        await _advance(tester, 200);
        location.answers.single.complete(_fix);
        await tester.pumpAndSettle();
        final entry = (await _entries(photos)).single;
        expect(entry.loggedLatitude, isNull);
        expect(location.requests, 1);
      },
    );

    testWidgets(
      'QA S03-19 AC2 (D03-190, NFR-8): a refused write after an 8 s wait '
      'for photos with no fix; the fix comes at 10 s; the second Save stores '
      'it at once, never "Finding your position…", with one request',
      (tester) async {
        final location = _HeldLocation();
        final (photos, _, key) = await _ranch(location);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await photos.db.customStatement(
          'CREATE TRIGGER qa_refuse BEFORE INSERT ON log_entries '
          "BEGIN SELECT RAISE(ABORT, 'refused'); END",
        );
        await _addHeldPhoto(tester, photos);
        await tester.tap(_button('Save'));
        await tester.pump();
        await _advance(tester, 8000);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(find.text("The entry couldn't be saved."), findsOneWidget);
        expect(
          tester.widget<FilledButton>(_button('Save')).onPressed,
          isNotNull,
        );

        await _advance(tester, 2000);
        location.answers.single.complete(_fix);
        await tester.pump();
        await photos.db.customStatement('DROP TRIGGER qa_refuse');
        await tester.tap(_button('Save'));
        await tester.pump();
        expect(_button(findingPositionLabel), findsNothing);
        await tester.pumpAndSettle();
        final entry = (await _entries(photos)).single;
        expect(entry.loggedLatitude, _fix.latitude);
        expect(entry.loggedLongitude, _fix.longitude);
        expect(entry.loggedAccuracyM, _fix.accuracyMeters);
        final stored = await photos.db.select(photos.db.photos).get();
        expect(stored.single.logEntryId, entry.id);
        expect(location.requests, 1, reason: 'one request per form');
      },
    );

    testWidgets(
      'QA S03-19 AC2 (D03-190): Back and Discard while a photo is prepared; '
      'the fix comes during the wait and after the form closed: nothing is '
      'written',
      (tester) async {
        final location = _HeldLocation();
        final (photos, _, key) = await _ranch(location);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await _addHeldPhoto(tester, photos);
        await tester.pageBack();
        await _frames(tester);
        await tester.tap(_inDialog('Discard'));
        await _frames(tester);
        await _advance(tester, 6000);
        location.answers.single.complete(_fix);
        await _frames(tester);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(find.byType(PhotoSection), findsNothing, reason: 'closed');
        expect(await _entries(photos), isEmpty);
        expect(await photos.db.select(photos.db.photos).get(), isEmpty);
        expect(photos.intake.discarded, hasLength(1));
        expect(location.requests, 1);
        expect(tester.takeException(), isNull);
      },
    );

    for (final logged in [true, false]) {
      testWidgets('QA S03-19 AC2, AC5 (D03-190): editing an entry logged '
          '${logged ? 'with' : 'without'} a position, Save waits 10 s for a '
          'photo: no request, never "Finding your position…", the logged '
          'position unchanged', (tester) async {
        final location = _HeldLocation();
        final (photos, property, key) = await _ranch(location);
        final saved = await photos.app.entries.addLogged(
          EntryFields(
            propertyId: property.id,
            practiceKey: key,
            activity: Activity.supplementalFood,
            startDate: DateTime.utc(2026, 3, 14),
          ),
          logged ? LoggedFix.tryCreate(30.75102, -98.67541, 12) : null,
        );
        await photos.pump(tester);
        await _editEntry(tester, saved.id);
        expect(find.text(EntryTexts.editTitle), findsWidgets);
        await _addHeldPhoto(tester, photos);
        await tester.tap(_button('Save'));
        await tester.pump();
        for (var i = 0; i < 10; i++) {
          await _advance(tester, 1000);
          expect(_button(findingPositionLabel), findsNothing);
        }
        expect(_button(savingPhotosLabel), findsOneWidget);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(find.text('Entry updated'), findsOneWidget);
        final entry = (await _entries(photos)).single;
        expect(entry.loggedLatitude, logged ? 30.75102 : null);
        expect(entry.loggedLongitude, logged ? -98.67541 : null);
        expect(entry.loggedAccuracyM, logged ? 12 : null);
        expect(location.requests, 0, reason: 'editing never asks');
      });
    }
  });

  group(
    'QA S03-16 AC2, S03-19 AC2 (D03-193): Save\'s label in its own bar',
    () {
      /// At each width and text size: nothing overflows; the button is on
      /// screen, at least 48 dp each way, with Back (48 dp) to its left and
      /// the title between them; screen readers get the whole label.
      Future<void> checkSizes(
        WidgetTester tester,
        String label, {
        required bool enabled,
        required String title,
      }) async {
        final semantics = tester.ensureSemantics();
        for (final width in [320.0, 360.0, 411.0]) {
          for (final scale in [1.0, 1.3, 2.0]) {
            final where = '"$label" at ${width.round()} dp, ${scale}x';
            tester.view.physicalSize = Size(width * 3, 800 * 3);
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            await _frames(tester, 2);
            expect(tester.takeException(), isNull, reason: where);

            final button = _button(label);
            expect(button, findsOneWidget, reason: where);
            final rect = tester.getRect(button);
            expect(rect.left, greaterThanOrEqualTo(0), reason: where);
            expect(rect.right, lessThanOrEqualTo(width), reason: where);
            expect(rect.width, greaterThanOrEqualTo(48), reason: where);
            expect(rect.height, greaterThanOrEqualTo(48), reason: where);
            expect(
              tester.widget<FilledButton>(button).onPressed != null,
              enabled,
              reason: where,
            );

            final back = find.descendant(
              of: find.byType(AppBar),
              matching: find.byType(BackButton),
            );
            expect(back, findsOneWidget, reason: where);
            final backRect = tester.getRect(back);
            expect(backRect.left, greaterThanOrEqualTo(0), reason: where);
            expect(backRect.width, greaterThanOrEqualTo(48), reason: where);
            expect(backRect.height, greaterThanOrEqualTo(48), reason: where);

            final titleText = find.descendant(
              of: find.byType(AppBar),
              matching: find.text(title),
            );
            final titleRect = tester.getRect(titleText);
            expect(
              titleRect.left,
              greaterThanOrEqualTo(backRect.right),
              reason: where,
            );
            // 2026-12-21 (S08-2, L1): Save left the app bar for the
            // bottom bar, so the title has the app bar to itself: Save is
            // below it, in the bar, not to its right.
            expect(
              find.descendant(
                of: find.byType(BottomActionBar),
                matching: button,
              ),
              findsOneWidget,
              reason: where,
            );
            expect(rect.top, greaterThan(titleRect.bottom), reason: where);
            // At least two of the test font's 1 em glyphs of the title show.
            expect(
              titleRect.width,
              greaterThanOrEqualTo(2 * 20 * scale),
              reason: where,
            );

            // The label isn't cut: the Text keeps the whole string, scaled
            // down as one piece, and the button's node reads it in full.
            final text = find.descendant(
              of: button,
              matching: find.text(label),
            );
            expect(text, findsOneWidget, reason: where);
            expect(
              tester.getSemantics(button),
              isSemantics(
                label: label,
                isButton: true,
                hasEnabledState: true,
                isEnabled: enabled,
              ),
              reason: where,
            );
            expect(find.bySemanticsLabel(label), findsOneWidget, reason: where);
          }
        }
        semantics.dispose();
      }

      for (final (name, brightness) in [
        ('light', Brightness.light),
        ('dark', Brightness.dark),
      ]) {
        void setUpView(WidgetTester tester) {
          tester.view.devicePixelRatio = 3;
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);
        }

        testWidgets(
          'QA S03-19 AC2 (D03-193): "Finding your position…" at 320, 360 and '
          '411 dp with 1.0x, 1.3x and 2.0x text, $name theme: fits beside Back '
          'and the title, 48 dp, read in full',
          (tester) async {
            setUpView(tester);
            final location = _HeldLocation();
            final (photos, _, key) = await _ranch(location);
            await photos.pump(tester);
            await pushTo(tester, AppRoutes.logPractice(key));
            await tester.tap(_button('Save'));
            await tester.pump();
            // 9 sizes at 200 ms each, inside Save's 5 seconds.
            await checkSizes(
              tester,
              findingPositionLabel,
              enabled: false,
              title: 'Log work',
            );
            location.answers.single.complete(_fix);
            await tester.pumpAndSettle();
            expect(
              (await _entries(photos)).single.loggedLatitude,
              _fix.latitude,
            );
          },
        );

        testWidgets(
          'QA S03-16 AC2 (D03-193): "Saving photos…" at 320, 360 and 411 dp '
          'with 1.0x, 1.3x and 2.0x text, $name theme: fits beside Back and '
          'the title, 48 dp, read in full',
          (tester) async {
            setUpView(tester);
            final (photos, _, key) = await _ranch(const NoEntryLocation());
            await photos.pump(tester);
            await pushTo(tester, AppRoutes.logPractice(key));
            await _addHeldPhoto(tester, photos);
            await tester.tap(_button('Save'));
            await tester.pump();
            await checkSizes(
              tester,
              savingPhotosLabel,
              enabled: false,
              title: 'Log work',
            );
            photos.intake.hold!.complete();
            await tester.pumpAndSettle();
            expect(await _entries(photos), hasLength(1));
          },
        );

        testWidgets(
          'QA S03-16 AC2 (D03-193): "Saving photos…" on the "Edit entry" form '
          'at 320, 360 and 411 dp with 1.0x, 1.3x and 2.0x text, $name theme',
          (tester) async {
            setUpView(tester);
            final (photos, property, key) = await _ranch(
              const NoEntryLocation(),
            );
            final saved = await photos.app.entries.add(
              EntryFields(
                propertyId: property.id,
                practiceKey: key,
                activity: Activity.supplementalFood,
                startDate: DateTime.utc(2026, 3, 14),
              ),
            );
            await photos.pump(tester);
            await _editEntry(tester, saved.id);
            await _addHeldPhoto(tester, photos);
            await tester.tap(_button('Save'));
            await tester.pump();
            await checkSizes(
              tester,
              savingPhotosLabel,
              enabled: false,
              title: EntryTexts.editTitle,
            );
            photos.intake.hold!.complete();
            await tester.pumpAndSettle();
            expect(find.text('Entry updated'), findsOneWidget);
          },
        );

        testWidgets(
          'QA S03-19 AC2 (D03-193): "Save" at 320, 360 and 411 dp with 1.0x, '
          '1.3x and 2.0x text, $name theme: fits, 48 dp, enabled, read in '
          'full; the form passes the tap target and contrast guidelines',
          (tester) async {
            setUpView(tester);
            final (photos, _, key) = await _ranch(const NoEntryLocation());
            await photos.pump(tester);
            await pushTo(tester, AppRoutes.logPractice(key));
            await checkSizes(tester, 'Save', enabled: true, title: 'Log work');
            for (final (width, scale) in [(320.0, 2.0), (411.0, 1.0)]) {
              tester.view.physicalSize = Size(width * 3, 800 * 3);
              tester.platformDispatcher.textScaleFactorTestValue = scale;
              await tester.pumpAndSettle();
              await expectGuidelines(
                tester,
                'Log work at ${width.round()} dp, ${scale}x ($name)',
              );
            }
          },
        );
      }
    },
  );
}
