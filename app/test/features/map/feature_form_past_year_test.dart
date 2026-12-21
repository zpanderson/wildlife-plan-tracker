// S05-11: the feature form opened from a past year's map (design 6.1, "On
// a past year's map"; 6.10, 6.11; D31, D35, D40, D42, O50). A new
// feature's form ends with "When was it there?" (AC1), its dates are
// checked as the write checks them (AC2), Save asks "Add to the 2023 map?"
// in the session's question phase (AC3), the dates are in the snapshot
// (AC4), the route's year is read against today (AC6), "Edit" from a past
// year says what isn't kept by year (AC7), and the box is on S04-43's guard
// list (AC9). Hilltop Ranch (`YearRanch`), today Nov 28, 2026; the map
// shows 2023 unless a test says otherwise.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/today.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/form_discard_helpers.dart'
    show formGuardsOf, systemBackSettled;
import '../../support/system_bar_surfaces.dart' show barSurfaces;
import '../../support/test_app.dart' show appBarText;
import '../../support/past_year_add_helpers.dart';
import '../../support/year_map_helpers.dart';

/// Where the new point is put.
final newAt = gp(30.75, -98.66);

String point(GeoPoint p) => toGeoJson(PointGeometry(p));

/// Today's calendar date in the local zone, as the app reads it (D2): the
/// clock is Nov 28, 2026 at 15:00 UTC, which is Nov 29 east of UTC+9.
DateTime today(YearRanch r) {
  final local = r.map.app.now.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// A feature repository whose `addPlaced` is counted, records its dates,
/// and throws [error] while it is set, writing nothing.
class CountingFeatures extends MapFeatureRepository {
  CountingFeatures(super.db, {required super.clock})
    : super(currentUserId: () async => 'local:test-user');

  var adds = 0;
  final dates = <(DateTime?, DateTime?)>[];
  Object? error;

  @override
  Future<StoredMapFeature> addPlaced(
    String propertyId,
    MapFeatureFields fields, {
    DateTime? since,
    DateTime? takenDown,
  }) async {
    adds++;
    dates.add((since, takenDown));
    final refusal = error;
    if (refusal != null) throw refusal;
    return super.addPlaced(
      propertyId,
      fields,
      since: since,
      takenDown: takenDown,
    );
  }
}

/// [finder]'s text, or null when it isn't shown.
String? textOf(WidgetTester tester, Finder finder) {
  if (finder.evaluate().isEmpty) return null;
  return tester
      .widgetList<Text>(
        find.descendant(of: finder, matching: find.byType(Text)),
      )
      .followedBy([if (tester.widget(finder) case final Text text) text])
      .map((text) => text.data ?? text.textSpan?.toPlainText())
      .whereType<String>()
      .join(' ');
}

/// Hilltop Ranch with 2023 chosen in "Filters" ([onlyWithWork] off unless
/// asked), the app pumped with [features] when given, on the Map tab.
Future<YearRanch> openRanch(
  WidgetTester tester, {
  int year = 2023,
  bool onlyWithWork = false,
  MapFeatureRepository? features,
}) async {
  final r = await YearRanch.make();
  await r.saveFilter(MapFilter(year: year, onlyWithWork: onlyWithWork));
  await r.open(tester, features: features);
  return r;
}

/// The new-point form for [year], by its route, with "Feeder" chosen when
/// [chooseType].
Future<void> openForm(
  WidgetTester tester,
  YearRanch r, {
  String? year = '2023',
  bool chooseType = true,
}) async {
  await pushTo(
    tester,
    Uri(
      path: AppRoutes.newMapFeaturePath,
      queryParameters: {
        'propertyId': r.property.id,
        'geometry': point(newAt),
        AppRoutes.formYearParam: ?year,
      },
    ).toString(),
  );
  expect(appBarText('New point'), findsOneWidget);
  if (chooseType) await chooseFeeder(tester);
}

bool hasChanges(WidgetTester tester) => formGuardsOf(tester).hasChanges;

void main() {
  group('S05-11 AC1: "When was it there?"', () {
    testWidgets('S05-11 AC1: "Add" on the 2023 map opens the form for 2023: '
        'it ends with "When was it there?", "On the property since" Jan 1, '
        '2023, "Still there today" on, and the line naming the maps', (
      tester,
    ) async {
      final r = await openRanch(tester);
      // A long-press on the 2023 map: the route carries the year in view.
      r.map.surface.longPress(newAt);
      await tester.pumpAndSettle();
      expect(appBarText('New point'), findsOneWidget);
      await tester.ensureVisible(whenThere);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: whenThere,
          matching: find.text('When was it there?'),
        ),
        findsOneWidget,
      );
      // Last on the form, after the location.
      expect(
        tester.getTopLeft(whenThere).dy,
        greaterThan(
          tester.getTopLeft(find.byKey(const ValueKey('feature-location'))).dy,
        ),
      );
      expect(formFieldText(tester, 'On the property since'), 'Jan 1, 2023');
      expect(sinceClear, findsOneWidget, reason: 'it can be cleared');
      // Today's helper isn't on a past year's form.
      expect(
        find.text('Leave blank if it has always been there.'),
        findsNothing,
      );
      expect(tester.widget<SwitchListTile>(stillThere).value, isTrue);
      expect(find.text('Still there today'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Taken down on'), findsNothing);
      expect(
        textOf(tester, whenThereLine),
        'It will be on the map from Jan 1, 2023 until today: the maps of 2023 '
        "to 2026, and today's.",
      );
      expect(whenThereAdvice, findsNothing);
    });

    testWidgets('S05-11 AC1: "Still there today" off shows "Taken down on", '
        'Jan 1, 2024, and the line reads "the 2023 map only."; on again, it '
        'goes', (tester) async {
      final r = await openRanch(tester);
      await openForm(tester, r);
      await toggleStillThere(tester);
      expect(formFieldText(tester, 'Taken down on'), 'Jan 1, 2024');
      expect(
        textOf(tester, whenThereLine),
        'It will be on the map from Jan 1, 2023 to Dec 31, 2023: the 2023 map '
        'only.',
      );
      expect(whenThereAdvice, findsNothing);

      await toggleStillThere(tester);
      expect(find.widgetWithText(TextField, 'Taken down on'), findsNothing);
      expect(
        textOf(tester, whenThereLine),
        'It will be on the map from Jan 1, 2023 until today: the maps of 2023 '
        "to 2026, and today's.",
      );
    });

    testWidgets('S05-11 AC1: "On the property since" cleared: the line '
        'follows ("in every year", "up to Dec 31, 2023")', (tester) async {
      final r = await openRanch(tester);
      await openForm(tester, r);
      await tapInForm(tester, sinceClear);
      expect(formFieldText(tester, 'On the property since'), '');
      expect(
        textOf(tester, whenThereLine),
        "It will be on the map in every year, today's included.",
      );
      await toggleStillThere(tester);
      expect(
        textOf(tester, whenThereLine),
        'It will be on the map up to Dec 31, 2023: the maps of 2023 and '
        'earlier.',
      );
    });

    testWidgets('S05-11 AC1: dates that keep it off the 2023 map show "With '
        'these dates it won\'t be on the 2023 map.", which blocks nothing', (
      tester,
    ) async {
      final r = await openRanch(tester);
      await openForm(tester, r);
      await setSince(tester, DateTime(2025, 1, 1));
      expect(
        textOf(tester, whenThereLine),
        'It will be on the map from Jan 1, 2025 until today: the maps of 2025 '
        "to 2026, and today's.",
      );
      expect(
        textOf(tester, whenThereAdvice),
        "With these dates it won't be on the 2023 map.",
      );

      // Taken down on Jan 1, 2023, from the beginning: up to 2022.
      await tapInForm(tester, sinceClear);
      await toggleStillThere(tester);
      await setTakenDown(tester, DateTime(2023, 1, 1));
      expect(
        textOf(tester, whenThereLine),
        'It will be on the map up to Dec 31, 2022: the maps of 2022 and '
        'earlier.',
      );
      expect(
        textOf(tester, whenThereAdvice),
        "With these dates it won't be on the 2023 map.",
      );
      await saveFeatureForm(tester);
      expect(yearAddBox, findsOneWidget, reason: 'advice never blocks');
    });

    testWidgets('S05-11 AC1: "Taken down on"\'s picker offers the days after '
        '"On the property since" up to today, opened on its date; "On the '
        'property since"\'s any day up to today', (tester) async {
      final r = await openRanch(tester);
      await openForm(tester, r);
      await toggleStillThere(tester);
      await tapInForm(tester, find.widgetWithText(TextField, 'Taken down on'));
      var picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2023, 1, 2));
      expect(picker.lastDate, today(r));
      expect(picker.initialDate, DateTime(2024, 1, 1));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tapInForm(
        tester,
        find.descendant(of: sinceField, matching: find.byType(TextField)),
      );
      picker = tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
      expect(picker.firstDate, DateTime(1900));
      expect(picker.lastDate, today(r));
      expect(picker.initialDate, DateTime(2023, 1, 1));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(formFieldText(tester, 'On the property since'), 'Jan 1, 2023');
    });
  });

  group('S05-11 AC2: Save is blocked by the dates\' validations', () {
    /// Moves the clock back a day once a date of today's is picked, so it
    /// is in the future (a phone's clock set back).
    Future<void> clockBackADay(WidgetTester tester, YearRanch r) async {
      r.map.app.now = r.map.app.now.subtract(const Duration(days: 1));
      ProviderScope.containerOf(tester.element(featureForm))
          .read(todayProvider.notifier)
          .refresh();
      await tester.pumpAndSettle();
    }

    testWidgets('S05-11 AC2: "On the property since" in the future: "Date '
        'can\'t be in the future", no box, nothing written', (tester) async {
      final r = await openRanch(tester);
      await openForm(tester, r);
      await setSince(tester, today(r));
      await clockBackADay(tester, r);
      await saveFeatureForm(tester);
      expect(
        formFieldError(tester, 'On the property since'),
        "Date can't be in "
        'the future',
      );
      expect(yearAddBox, findsNothing);
      expect(await addedTo(r), isNull);
    });

    testWidgets('S05-11 AC2: "Taken down on" in the future: "Date can\'t be '
        'in the future"', (tester) async {
      final r = await openRanch(tester);
      await openForm(tester, r);
      await toggleStillThere(tester);
      await setTakenDown(tester, today(r));
      await clockBackADay(tester, r);
      await saveFeatureForm(tester);
      expect(
        formFieldError(tester, 'Taken down on'),
        "Date can't be in the "
        'future',
      );
      expect(yearAddBox, findsNothing);
      expect(await addedTo(r), isNull);
    });

    testWidgets('S05-11 AC2: "Taken down on" not after "On the property '
        'since": "Choose a date after the day it was put in", shown at once '
        'and blocking Save; the line goes until the dates are valid', (
      tester,
    ) async {
      final r = await openRanch(tester);
      await openForm(tester, r);
      await toggleStillThere(tester);
      // Taken down on Jan 1, 2024 (the default), put in on Mar 1, 2024.
      await setSince(tester, DateTime(2024, 3, 1));
      expect(
        formFieldError(tester, 'Taken down on'),
        'Choose a date after the day it was put in',
      );
      expect(whenThereLine, findsNothing);
      await saveFeatureForm(tester);
      expect(yearAddBox, findsNothing);
      expect(await addedTo(r), isNull);

      // The same day is not after it either.
      await setSince(tester, DateTime(2024, 1, 1));
      expect(
        formFieldError(tester, 'Taken down on'),
        'Choose a date after the day it was put in',
      );
      await setSince(tester, DateTime(2023, 6, 1));
      expect(formFieldError(tester, 'Taken down on'), isNull);
      expect(whenThereLine, findsOneWidget);
    });

    for (final (name, error) in [
      ('fails', Exception('disk full')),
      ('is refused', const WriteRefused(WriteRefusalReason.invalid)),
    ]) {
      testWidgets('S05-11 AC2: the write $name: "The feature couldn\'t be '
          'saved." shows, the form stays with its dates, and Save works '
          'again', (tester) async {
        final r0 = await YearRanch.make();
        final features = CountingFeatures(r0.map.db, clock: r0.map.app.clock)
          ..error = error;
        await r0.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
        await r0.open(tester, features: features);
        await openForm(tester, r0);
        await toggleStillThere(tester);
        await saveFeatureForm(tester);
        await addInYearAddBox(tester);
        expect(tester.takeException(), isNull);
        expect(features.adds, 1);
        expect(find.text("The feature couldn't be saved."), findsOneWidget);
        expect(featureForm, findsOneWidget);
        expect(formFieldText(tester, 'On the property since'), 'Jan 1, 2023');
        expect(formFieldText(tester, 'Taken down on'), 'Jan 1, 2024');
        expect(await addedTo(r0), isNull);

        features.error = null;
        await saveFeatureForm(tester);
        await addInYearAddBox(tester);
        expect(featureForm, findsNothing);
        expect(features.adds, 2);
      });
    }
  });

  group('S05-11 AC3: "Add to the 2023 map?"', () {
    testWidgets('S05-11 AC3: Save asks "Add to the 2023 map?" with the '
        'dates and the maps; "Add" writes the feature and its first place '
        'from Jan 1, 2023 in one write', (tester) async {
      final r0 = await YearRanch.make();
      final features = CountingFeatures(r0.map.db, clock: r0.map.app.clock);
      await r0.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await r0.open(tester, features: features);
      await openForm(tester, r0);
      await saveFeatureForm(tester);
      expect(yearAddBox, findsOneWidget);
      expect(
        find.descendant(
          of: yearAddBox,
          matching: find.text('Add to the 2023 map?'),
        ),
        findsOneWidget,
      );
      expect(
        textOf(tester, yearAddBoxLine),
        'Feeder 5 will be on the map from Jan 1, 2023 until today: the maps '
        "of 2023 to 2026, and today's.",
      );
      expect(features.adds, 0, reason: 'nothing written while it asks');
      await addInYearAddBox(tester);
      expect(featureForm, findsNothing);
      expect(features.adds, 1);
      expect(features.dates.single, (DateTime.utc(2023), null));
      final feature = (await addedTo(r0))!;
      expect(feature.name, 'Feeder 5');
      expect(await placementRows(r0, feature.id), [
        ('2023-01-01', point(newAt)),
      ]);
    });

    testWidgets('S05-11 AC3: taken down, the box says "the 2023 map only." '
        'and "Add" writes the feature, its place and its "not there" row in '
        'one write', (tester) async {
      final r0 = await YearRanch.make();
      final features = CountingFeatures(r0.map.db, clock: r0.map.app.clock);
      await r0.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await r0.open(tester, features: features);
      await openForm(tester, r0);
      await toggleStillThere(tester);
      await saveFeatureForm(tester);
      expect(
        textOf(tester, yearAddBoxLine),
        'Feeder 5 will be on the map from Jan 1, 2023 to Dec 31, 2023: the '
        '2023 map only.',
      );
      await addInYearAddBox(tester);
      expect(features.adds, 1);
      final feature = (await addedTo(r0))!;
      expect(await placementRows(r0, feature.id), [
        ('2023-01-01', point(newAt)),
        ('2024-01-01', null),
      ]);
    });

    testWidgets('S05-11 AC3: "Cancel" returns to the form, changed, with '
        'nothing written; Save asks again', (tester) async {
      final r = await openRanch(tester);
      await openForm(tester, r);
      await saveFeatureForm(tester);
      await tester.tap(
        find.descendant(of: yearAddBox, matching: find.text('Cancel')),
      );
      await tester.pumpAndSettle();
      expect(yearAddBox, findsNothing);
      expect(featureForm, findsOneWidget);
      expect(hasChanges(tester), isTrue);
      expect(await addedTo(r), isNull);
      await saveFeatureForm(tester);
      expect(yearAddBox, findsOneWidget);
    });

    testWidgets('S05-11 AC3: while the box shows the form isn\'t busy and '
        'Save is off, so a second box can\'t open; Back closes the box, and '
        'nothing says "Saving…"', (tester) async {
      final r = await openRanch(tester);
      await openForm(tester, r);
      await saveFeatureForm(tester);
      expect(yearAddBox, findsOneWidget);
      final guards = formGuardsOf(tester);
      expect(guards.isSaving, isFalse);
      expect(guards.mayPush, isTrue);
      expect(tester.widget<FilledButton>(formSaveButton).onPressed, isNull);

      await systemBackSettled(tester);
      expect(yearAddBox, findsNothing);
      expect(find.text(DiscardTexts.saving), findsNothing);
      expect(featureForm, findsOneWidget);
      expect(tester.widget<FilledButton>(formSaveButton).onPressed, isNotNull);
      expect(await addedTo(r), isNull);
    });

    testWidgets('S05-11 AC3 (S04-47): while the box shows, a tapped reminder '
        'that pushes its route isn\'t dropped; back on the form, the box is '
        'there and "Add" writes', (tester) async {
      final r = await openRanch(tester);
      await openForm(tester, r);
      await saveFeatureForm(tester);
      r.map.app.notifications.tap(
        notificationPayload(
          route: '/schedule?propertyId=${r.property.id}&month=2026-12',
          fireAt: DateTime.utc(2026, 12, 10, 8),
        ),
      );
      await tester.pumpAndSettle();
      expect(appBarText('Agenda'), findsOneWidget, reason: 'not dropped');
      expect(find.text(DiscardTexts.saving), findsNothing);
      await systemBackSettled(tester);
      expect(yearAddBox, findsOneWidget);
      await addInYearAddBox(tester);
      expect(featureForm, findsNothing);
      expect(await addedTo(r), isNotNull);
    });

    testWidgets('S05-11 AC3 (D31): while the box shows, a reminder for Home '
        'asks "Discard changes?"; "Discard" closes the box and the form and '
        'writes nothing', (tester) async {
      final r = await openRanch(tester);
      await openForm(tester, r);
      await saveFeatureForm(tester);
      r.map.app.notifications.tap(
        notificationPayload(
          route: AppRoutes.home,
          fireAt: DateTime.utc(2026, 12, 10, 8),
        ),
      );
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await discardChanges(tester);
      expect(yearAddBox, findsNothing);
      expect(featureForm, findsNothing);
      expect(await addedTo(r), isNull);
    });
  });

  group('S05-11 AC4: the dates are in the snapshot', () {
    testWidgets('S05-11 AC4 (D31): untouched, the form closes with no '
        '"Discard changes?"; a changed date asks', (tester) async {
      final r = await openRanch(tester);
      await openForm(tester, r, chooseType: false);
      expect(formFieldText(tester, 'On the property since'), 'Jan 1, 2023');
      expect(hasChanges(tester), isFalse);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(featureForm, findsNothing);

      // "On the property since" changed.
      await openForm(tester, r, chooseType: false);
      await setSince(tester, DateTime(2023, 6, 1));
      expect(hasChanges(tester), isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton(DiscardTexts.keepEditing));
      await tester.pumpAndSettle();
      await setSince(tester, DateTime(2023, 1, 1));
      expect(hasChanges(tester), isFalse, reason: 'back to the date filled in');
    });

    testWidgets('S05-11 AC4 (D31): "Still there today" turned off changes '
        'the form, and so does a new "Taken down on"; turned on again, the '
        'date no longer counts', (tester) async {
      final r = await openRanch(tester);
      await openForm(tester, r, chooseType: false);
      await toggleStillThere(tester);
      expect(hasChanges(tester), isTrue);
      await toggleStillThere(tester);
      expect(hasChanges(tester), isFalse);

      await toggleStillThere(tester);
      await setTakenDown(tester, DateTime(2024, 6, 1));
      await toggleStillThere(tester);
      expect(hasChanges(tester), isFalse);
      await toggleStillThere(tester);
      expect(formFieldText(tester, 'Taken down on'), 'Jun 1, 2024');
      expect(hasChanges(tester), isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await discardChanges(tester);
      expect(featureForm, findsNothing);
    });
  });

  group('S05-11 AC6: the route\'s year', () {
    for (final year in ['2026', '2027', 'abc', '-2023', '20233']) {
      testWidgets('S05-11 AC6: a hand-made route with year=$year opens '
          'today\'s form', (tester) async {
        final r = await openRanch(tester, year: 2026);
        await openForm(tester, r, year: year, chooseType: false);
        expect(whenThere, findsNothing);
        await tester.ensureVisible(sinceField);
        expect(formFieldText(tester, 'On the property since'), '');
        expect(
          find.text('Leave blank if it has always been there.'),
          findsOneWidget,
        );
        await chooseFeeder(tester);
        await saveFeatureForm(tester);
        expect(yearAddBox, findsNothing);
        expect(featureForm, findsNothing);
        final feature = (await addedTo(r))!;
        expect(await placementRows(r, feature.id), [(null, point(newAt))]);
      });
    }
  });

  group('S05-11 AC7: "Edit" from a past year', () {
    testWidgets('S05-11 AC7: "Edit" on the 2023 map\'s sheet: the form says '
        '"Name, type, activity and notes are the same in every year."; '
        '"On the property since" still changes the first place\'s date', (
      tester,
    ) async {
      final r = await openRanch(tester);
      r.map.surface.tapFeature(r.f2);
      await tester.pumpAndSettle();
      await tapInSheetScrolled(tester, FeatureSheetTexts.edit);
      expect(appBarText('Edit feature'), findsOneWidget);
      expect(
        textOf(tester, sameEveryYear),
        'Name, type, activity and notes are the same in every year.',
      );
      expect(whenThere, findsNothing);
      await setSince(tester, DateTime(2022, 5, 1));
      await saveFeatureForm(tester);
      expect(featureForm, findsNothing);
      expect(await placementRows(r, r.f2), [
        ('2022-05-01', point(gp(30.741, -98.665))),
        ('2024-03-01', null),
      ]);
    });

    testWidgets('S05-11 AC7: "Edit" on today\'s map and on the current '
        'year\'s has no such line', (tester) async {
      for (final year in [null, 2026]) {
        final r = await YearRanch.make();
        await r.saveFilter(MapFilter(year: year, onlyWithWork: false));
        await r.open(tester);
        r.map.surface.tapFeature(r.f1);
        await tester.pumpAndSettle();
        await tapInSheetScrolled(tester, FeatureSheetTexts.edit);
        expect(appBarText('Edit feature'), findsOneWidget, reason: '$year');
        expect(sameEveryYear, findsNothing, reason: '$year');
        expect(
          find.text(
            'Name, type, activity and notes are the same in every '
            'year.',
          ),
          findsNothing,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('S05-11 AC9: "Add to the 2023 map?" on S04-43\'s guard list', () {
    test('S05-11 AC9: the box is on the guard list', () {
      expect(
        barSurfaces.map((s) => s.scanKey),
        contains(
          'dialog features/map/feature_form_screen.dart '
          '_FeatureFormState._askYearAdd',
        ),
      );
    });

    testWidgets('S05-11 AC9: its buttons are at least 48 dp', (tester) async {
      final r = await openRanch(tester);
      await openForm(tester, r);
      await saveFeatureForm(tester);
      for (final label in ['Add', 'Cancel']) {
        final button = find.descendant(
          of: yearAddBox,
          matching: find.widgetWithText(TextButton, label),
        );
        expect(
          tester.getSize(button).height,
          greaterThanOrEqualTo(48),
          reason: label,
        );
      }
    });
  });

  // QA S05-11 (round 14): the year's end, "Taken down on" with no day left
  // (reading 4), a double-tapped Save, and a long name at 2.0x text.
  group('QA S05-11 (round 14)', () {
    testWidgets('QA S05-11 AC1, AC6 (round 14): on Jan 1, 2027 the 2026 map '
        'is a past year: the form for 2026 has "Taken down on" Jan 1, 2027 '
        '(today), valid, and "the 2026 map only."; on Dec 31, 2026 a route '
        'with year=2026 opens today\'s form', (tester) async {
      final r = await YearRanch.make();
      r.map.app.now = DateTime.utc(2027, 1, 1, 12);
      await r.saveFilter(MapFilter(year: 2026, onlyWithWork: false));
      await r.open(tester);
      r.map.surface.longPress(newAt);
      await tester.pumpAndSettle();
      expect(whenThere, findsOneWidget);
      expect(formFieldText(tester, 'On the property since'), 'Jan 1, 2026');
      await chooseFeeder(tester);
      await toggleStillThere(tester);
      expect(formFieldText(tester, 'Taken down on'), 'Jan 1, 2027');
      expect(formFieldError(tester, 'Taken down on'), isNull);
      expect(
        textOf(tester, whenThereLine),
        'It will be on the map from Jan 1, 2026 to Dec 31, 2026: the 2026 map '
        'only.',
      );
      await saveFeatureForm(tester);
      expect(
        find.descendant(
          of: yearAddBox,
          matching: find.text('Add to the 2026 map?'),
        ),
        findsOneWidget,
      );
      await addInYearAddBox(tester);
      final feature = (await addedTo(r))!;
      expect(await placementRows(r, feature.id), [
        ('2026-01-01', point(newAt)),
        ('2027-01-01', null),
      ]);
      await tester.pumpWidget(const SizedBox());

      // The day before: 2026 is the current year, today's map for every
      // change.
      final r2 = await YearRanch.make();
      r2.map.app.now = DateTime.utc(2026, 12, 31, 12);
      await r2.open(tester);
      await openForm(tester, r2, year: '2026', chooseType: false);
      expect(whenThere, findsNothing);
      expect(
        find.text('Leave blank if it has always been there.'),
        findsOneWidget,
      );
    });

    testWidgets('QA S05-11 AC2 (round 14, reading 4): put in today, "Taken '
        'down on" has no day left: a tap opens no picker and says "Choose a '
        'date after the day it was put in", and Save is blocked', (
      tester,
    ) async {
      final r = await openRanch(tester);
      await openForm(tester, r);
      await setSince(tester, today(r));
      await toggleStillThere(tester);
      await tapInForm(tester, find.widgetWithText(TextField, 'Taken down on'));
      expect(find.byType(DatePickerDialog), findsNothing);
      expect(
        formFieldError(tester, 'Taken down on'),
        'Choose a date after the day it was put in',
      );
      await saveFeatureForm(tester);
      expect(yearAddBox, findsNothing);
      expect(await addedTo(r), isNull);
      // "Still there today" on again: nothing blocks, and Save asks.
      await toggleStillThere(tester);
      await saveFeatureForm(tester);
      expect(yearAddBox, findsOneWidget);
    });

    testWidgets('QA S05-11 AC3 (round 14): Save tapped twice before the box '
        'shows opens one box, and "Add" writes one feature', (tester) async {
      final r0 = await YearRanch.make();
      final features = CountingFeatures(r0.map.db, clock: r0.map.app.clock);
      await r0.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await r0.open(tester, features: features);
      await openForm(tester, r0);
      await tester.tap(formSaveButton);
      await tester.tap(formSaveButton, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(yearAddBox, findsOneWidget);
      await addInYearAddBox(tester);
      expect(yearAddBox, findsNothing);
      expect(featureForm, findsNothing);
      expect(features.adds, 1);
    });

    testWidgets('QA S05-11 AC1, AC3, AC9 (round 14): on a 360 x 640 dp phone '
        'at 2.0x text with a 60-character name, "When was it there?" and '
        '"Add to the 2023 map?" overflow nothing, and "Cancel" and "Add" '
        'can be reached', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const name =
          'Feeder 4 by the big live oaks at the north end of the creeks';
      final r = await openRanch(tester);
      await openForm(tester, r);
      await toggleStillThere(tester);
      await setSince(tester, DateTime(2025, 1, 1));
      await setTakenDown(tester, DateTime(2026, 1, 1));
      await tester.enterText(find.widgetWithText(TextField, 'Name'), name);
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(whenThereAdvice);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await saveFeatureForm(tester);
      expect(yearAddBox, findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(
        textOf(tester, yearAddBoxLine),
        '$name will be on the map from Jan 1, 2025 to Dec 31, 2025: the 2025 '
        'map only.',
      );
      for (final label in ['Cancel', 'Add']) {
        final button = find.descendant(
          of: yearAddBox,
          matching: find.widgetWithText(TextButton, label),
        );
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        final target = button.evaluate().single.renderObject!;
        final path = tester.hitTestOnBinding(tester.getCenter(button)).path;
        expect(
          path.any((entry) => identical(entry.target, target)),
          isTrue,
          reason: label,
        );
      }
      await addInYearAddBox(tester);
      expect(featureForm, findsNothing);
      expect((await addedTo(r))!.name, name);
    });
  });
}

/// Taps the feature sheet's button [label], scrolled into view.
Future<void> tapInSheetScrolled(WidgetTester tester, String label) async {
  final button = featureSheetButton(label);
  await tester.scrollUntilVisible(
    button,
    100,
    scrollable: inFeatureSheet(find.byType(Scrollable)).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}
