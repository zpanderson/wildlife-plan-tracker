// QA's tests of the entry form (`entry_form_screen.dart`), filed by unit
// (T1). Helpers come only from `test/support/` (T2).
//
// QA Sprint 5 round 1 (2026-12-05), S05-19: the form's session (D42) and
// S04-47 AC1 after a saved entry, in the frame between the session's
// `leave()` and the route's pop.
//
// 2026-12-05 (developer, D05-1 fixed): the two expected tests are no
// longer skipped, and their two "(as built)" twins (the registry let the
// reminder's route be pushed, and the form's pop closed it instead) are
// deleted (T3): the session now closes itself until the pop has run
// (`FormSession.leaveAfterFrame`).
//
// QA Sprint 5 round 2 (2026-12-05), D05-1's retest: in the same frame a
// Home reminder (which replaces the stack) still goes on and the form's
// pop then doesn't close the new screen; and once the pop has run, the
// form no longer closes itself, so the next pushed reminder goes on.
//
// QA Sprint 7 round 4 (2026-12-15), S07-7: the census part's choice left
// without a kind, the row on unplanned work changed to Census, a count
// emptied on "Edit entry", the survey name's limit in user-perceived
// characters, and the plain Log work form as it was before S07-7.
//
// QA Sprint 7 round 6 (2026-12-16), S07-9 and S07-11 as merged: "Start
// counting" and Save both open "More details" for an error there, in the
// entry's fields (a count's "Counts as") or in a harvest's own and the
// entry's fields it puts there ("Hunter"); and D07-4 (S07-8's) on "Start
// counting" of a saved count (Q249), which saves through the same path.
//
// QA Sprint 7 round 7 (2026-12-17), D07-4's retest: the census Save keeps
// a link another writer added while "Edit entry" was open, and removes the
// one the user took off, for another survey too; "Start counting" on a
// saved count does the same with its route changed; and a plain entry's
// Save, which D07-4's fix left as it was (observation 24, as built).
//
// QA Sprint 11 round 1 (2026-12-23): S11-1, S11-2 and S11-4 on one form:
// last time's answers used, the setup row's editor saved over the unsaved
// form, then the entry saved, on Log work, Edit entry and a census form.
//
// QA Sprint 12 round 1 (2026-12-23): S12-2 and S12-3: entries saved before
// v0.8.2 keep their amount; what is typed stays through the list, the cross
// and the feature form, each left with Android's Back; the amount after ticks,
// dates and typed numbers change.
//
// 2026-12-17 (developer, S07-25): the "(as built, observation 17)" test of a
// census entry stored with a date range is deleted (T3); S07-25's tests in
// `census/census_form_test.dart` take its place (the end date is kept).
// S08-8 L6 (2026-12-21): plain words in the finders: "Who did it" was
// "Performed by".
// 2026-12-21 (S08-4, L7): "Date range" is a link under the date ("Took
// more than one day?", then "Just one day"), not a switch; it is on while
// the end date shows.
// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/app/property_route.dart';
import 'package:wildlife_plan_tracker/core/data/census_fields.dart'
    show SurveyFields;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_detail_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart'
    show EntryFields;
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart'
    show MapFeatureFields;
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart'
    show PracticeFields;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/attachments.dart'
    show receiptsSectionTitle;
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart'
    show CensusMethods;
import 'package:wildlife_plan_tracker/core/domain/details/entry_marks.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart'
    show DiscardTexts;
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart'
    show photosSectionTitle;
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/log/place_picker.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/place_point_screen.dart';

import '../../support/census_form_helpers.dart';
import '../../support/count_form_helpers.dart'
    show CountRanch, chooseRoute, linksOf, routeChoice;
import '../../support/discard_helpers.dart'
    show dialogButton, pageBackDiscarding;
import '../../support/feature_helpers.dart'
    show FeatureTestApp, enterPickerDate, gp;
import '../../support/food_plot_year.dart'
    show answerJob, cropsKey, foodPlotField, foodPlotPractices;
import '../../support/harvest_helpers.dart'
    show HarvestRanch, harvestDetails, harvestField, openMoreDetails, typeInto;
import '../../support/home_helpers.dart' show useTallScreen;
import '../../support/photo_widget_helpers.dart'
    show PhotoTestApp, addPhotosVia;
import '../../support/places_helpers.dart';
import '../../support/report_review_helpers.dart' show ReviewWorld;
import '../../support/schedule_helpers.dart';
import '../../support/tally_helpers.dart'
    show activeRun, startCountingButton, tally;
import '../../support/test_app.dart';
import '../../support/test_dates.dart' show localDate;

/// A new form's position request that answers only when the test says.
class _HeldLocation implements EntryLocation {
  final answers = <Completer<LoggedFix?>>[];

  @override
  Future<LoggedFix?> request() {
    final answer = Completer<LoggedFix?>();
    answers.add(answer);
    return answer.future;
  }
}

String _payloadFor(String route) =>
    notificationPayload(route: route, fireAt: DateTime.utc(2026, 12, 10, 8));

FormGuards _guardsOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(formGuardsProvider);

Finder get _logForm => find.byType(EntryFormScreen, skipOffstage: false);

String _agendaOf(Property creek) =>
    '/schedule?propertyId=${creek.id}&month=2026-12';

/// A custom chore's Home route for [creek] (S03-5 AC8): it replaces the
/// stack and makes Creek Place current.
String _homeOf(Property creek) => Uri(
  path: AppRoutes.home,
  queryParameters: {propertyIdParam: creek.id},
).toString();

/// Log work for Home Ranch's first practice, pushed over Home; Save
/// tapped and waiting for the position; then the position comes and the
/// write lands with no frame pumped, so the form has left (`leave()`) and
/// waits for the next frame to pop. Returns the registry.
Future<FormGuards> _savedNotYetPopped(
  WidgetTester tester,
  TestApp app,
  Property home,
  _HeldLocation location,
) async {
  await app.pump(tester);
  final practices = await app.plans.getSavedPractices(home.id);
  await pushTo(
    tester,
    AppRoutes.logPractice(practices.first.practiceKey, propertyId: home.id),
  );
  expect(_logForm, findsOneWidget);
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  final guards = _guardsOf(tester);
  expect(guards.isSaving, isTrue, reason: 'Save waits for the position');
  location.answers.single.complete(null);
  for (var i = 0; i < 20 && guards.isSaving; i++) {
    await tester.idle();
  }
  expect(guards.isSaving, isFalse, reason: 'the save has ended');
  expect(_logForm, findsOneWidget, reason: 'not popped yet');
  expect(
    await app.entries.getForYear(home.id, 2026),
    hasLength(1),
    reason: 'the entry is written',
  );
  return guards;
}

/// Log work for Home Ranch's first practice, pushed over Home, with Notes
/// typed; Back, then "Discard": the discard runs and the form closes,
/// waiting for the next frame to pop (no frame is pumped after the tap).
/// Returns the registry.
Future<FormGuards> _discardedNotYetPopped(
  WidgetTester tester,
  TestApp app,
  Property home,
) async {
  await app.pump(tester);
  final practices = await app.plans.getSavedPractices(home.id);
  await pushTo(
    tester,
    AppRoutes.logPractice(practices.first.practiceKey, propertyId: home.id),
  );
  final notes = find.widgetWithText(TextFormField, 'Notes');
  await tester.ensureVisible(notes);
  await tester.pumpAndSettle();
  await tester.enterText(notes, 'Burned the east unit');
  await tester.pump();
  final guards = _guardsOf(tester);
  expect(guards.count, 1, reason: 'changed');
  await tester.pageBack();
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Discard'),
    ),
  );
  for (var i = 0; i < 20 && guards.count > 0; i++) {
    await tester.idle();
  }
  expect(guards.count, 0, reason: 'the form has closed');
  expect(_logForm, findsOneWidget, reason: 'not popped yet');
  return guards;
}

/// Home Ranch (current, the schedule plan) and Creek Place (Fence repair,
/// year-round), on 2026-12-10, with the position held.
Future<(TestApp, Property, Property, _HeldLocation)> _ranches() async {
  final (app, home, _) = await scheduleApp();
  final creek = await app.addProperty('Creek Place');
  await app.addPlan(
    creek.id,
    practices: [windowed('Fence repair', Activity.habitatControl, 1, 12)],
  );
  final location = _HeldLocation();
  app.entryLocation = location;
  return (app, home, creek, location);
}

void main() {
  group('QA S05-19 (round 1): a saved entry form between its leave() and '
      'its pop (S04-47 AC1)', () {
    testWidgets(
      'QA S05-19 (D05-1): Log work pushed over Home, saved after a wait for '
      'the position; an Agenda reminder tapped before the frame that pops '
      'the form is dropped, the form closes and Home shows',
      (tester) async {
        final (app, home, creek, location) = await _ranches();
        await _savedNotYetPopped(tester, app, home, location);
        app.notifications.tap(_payloadFor(_agendaOf(creek)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_logForm, findsNothing, reason: 'the form closed');
        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(
          await app.settings.getValue(SettingKeys.lastPropertyId),
          home.id,
          reason: 'the dropped reminder makes nothing current',
        );
        expect(await app.entries.getForYear(home.id, 2026), hasLength(1));
      },
    );

    testWidgets(
      'QA S05-19 (D05-1): Log work changed, Back and "Discard"; an Agenda '
      'reminder tapped before the frame that pops the form is dropped, the '
      'form closes and Home shows (S04-47 AC4, reading 2)',
      (tester) async {
        final (app, home, creek, _) = await _ranches();
        await _discardedNotYetPopped(tester, app, home);
        app.notifications.tap(_payloadFor(_agendaOf(creek)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_logForm, findsNothing, reason: 'the form closed');
        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(
          await app.settings.getValue(SettingKeys.lastPropertyId),
          home.id,
        );
        expect(await app.entries.getForYear(home.id, 2026), isEmpty);
      },
    );
  });

  group('QA S05-19 (round 2): D05-1 retested on the entry form', () {
    testWidgets(
      'QA D05-1 (round 2): Log work saved after a wait; a Home reminder for '
      'Creek Place tapped before the frame that pops the form goes on: Creek '
      "Place's Home shows, the form's pop closes nothing else, and nothing "
      'closes itself afterwards',
      (tester) async {
        final (app, home, creek, location) = await _ranches();
        final guards = await _savedNotYetPopped(tester, app, home, location);
        expect(guards.mayPush, isFalse, reason: 'the form closes itself');
        app.notifications.tap(_payloadFor(_homeOf(creek)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_logForm, findsNothing);
        expect(appBarText('Creek Place'), findsOneWidget);
        expect(
          await app.settings.getValue(SettingKeys.lastPropertyId),
          creek.id,
        );
        expect(await app.entries.getForYear(home.id, 2026), hasLength(1));
        expect(guards.count, 0);
        expect(guards.mayPush, isTrue, reason: 'no stale closing');
      },
    );

    testWidgets(
      'QA D05-1 (round 2): Log work saved after a wait; once the frame has '
      'popped the form, it no longer closes itself: an Agenda reminder '
      'tapped then is pushed and shows',
      (tester) async {
        final (app, home, creek, location) = await _ranches();
        final guards = await _savedNotYetPopped(tester, app, home, location);
        await tester.pump();
        expect(guards.count, 0);
        expect(guards.mayPush, isTrue, reason: 'the pop has run');
        app.notifications.tap(_payloadFor(_agendaOf(creek)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_logForm, findsNothing);
        expect(appBarText('Agenda'), findsOneWidget);
        expect(await app.entries.getForYear(home.id, 2026), hasLength(1));
      },
    );

    testWidgets(
      'QA D05-1 (round 2): Log work changed, Back and "Discard"; a Home '
      'reminder for Creek Place tapped before the frame that pops the form '
      "goes on: Creek Place's Home shows and nothing is written",
      (tester) async {
        final (app, home, creek, _) = await _ranches();
        final guards = await _discardedNotYetPopped(tester, app, home);
        expect(guards.mayPush, isFalse, reason: 'the form closes itself');
        app.notifications.tap(_payloadFor(_homeOf(creek)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_logForm, findsNothing);
        expect(appBarText('Creek Place'), findsOneWidget);
        expect(await app.entries.getForYear(home.id, 2026), isEmpty);
        expect(guards.mayPush, isTrue, reason: 'no stale closing');
      },
    );
  });

  group('QA S07-7 (round 4): the census part in the Log work form', () {
    Finder activityField() => find.byType(DropdownButtonFormField<Activity>);

    testWidgets('QA S07-7 AC4 (round 4): the kind\'s choice left by a tap '
        'outside or by Back adds nothing, and leaves the form unchanged', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.logPractice(practices[1].practiceKey));
      expect(censusRow, findsOneWidget);

      await tapShown(tester, censusRow);
      expect(kindChoice, findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(kindChoice, findsNothing);
      expect(otherSurveyPart, findsNothing);
      expect(censusRow, findsOneWidget);

      await tapShown(tester, censusRow);
      expect(kindChoice, findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(kindChoice, findsNothing);
      expect(otherSurveyPart, findsNothing);
      expect(find.byType(EntryFormScreen), findsOneWidget);

      // Nothing changed: Back leaves without asking.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(AlertDialog, DiscardTexts.title),
        findsNothing,
      );
      expect(find.byType(EntryFormScreen), findsNothing);
    });

    testWidgets('QA S07-7 AC4, AC7 (round 4): "Edit entry" of unplanned work '
        'of another activity changed to Census shows the row; its survey is '
        'saved with the entry in one Save, "What was done" kept', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, property, _) = await censusApp();
      final entry = await app.logWork(
        propertyId: property.id,
        activity: Activity.habitatControl,
        description: 'Walked the north pasture',
        date: DateTime.utc(2026, 8, 3),
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      expect(censusRow, findsNothing);

      await tapShown(tester, activityField());
      await tester.tap(find.text('Census counts').last);
      await tester.pumpAndSettle();
      expect(censusRow, findsOneWidget);
      await addOtherSurvey(tester);
      await tester.enterText(surveyNameField, 'Pasture walk');
      await tester.pumpAndSettle();
      await countSpecies(tester, 'white_tailed_deer');
      await enterCount(tester, deerBucks, '4');
      await tapSave(tester);

      expect(find.byType(EditEntryScreen), findsNothing);
      final saved = (await tester.runAsync(() => liveEntries(app)))!.single;
      expect(saved.activity, Activity.census);
      expect(saved.description, 'Walked the north pasture');
      final surveys = (await tester.runAsync(() => surveysOf(app, entry.id)))!;
      expect(surveys.single.methodName, 'Pasture walk');
      expect(await tester.runAsync(() => countsOf(app, surveys.single.id)), {
        deerBucks: 4,
      });
    });

    testWidgets('QA S07-7 AC7 (round 4): "Edit entry" of a survey with a '
        'count emptied brings its sum to 0 and keeps the others', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, property, _) = await censusApp();
      final record = await logOtherSurvey(
        app,
        property.id,
        date: DateTime.utc(2026, 8, 3),
        counts: {deerBucks: 3, deerDoes: 2},
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(otherSurveyPart, findsOneWidget);
      await enterCount(tester, deerBucks, '');
      await tapSave(tester);

      expect(find.byType(EditEntryScreen), findsNothing);
      final counts = (await tester.runAsync(
        () => countsOf(app, record.detailId),
      ))!;
      expect(counts[deerBucks] ?? 0, 0);
      expect(counts[deerDoes], 2);
    });

    testWidgets('QA S07-7 AC5 (round 4): "Survey name" counts user-perceived '
        'characters: 100 emoji are taken, 101 say "Use 100 characters or '
        'fewer"', (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.logPractice(practices[1].practiceKey));
      await addOtherSurvey(tester);

      await tester.enterText(surveyNameField, '\u{1F98C}' * 100);
      await tester.pumpAndSettle();
      expect(find.text('Use 100 characters or fewer'), findsNothing);
      await tester.enterText(surveyNameField, '\u{1F98C}' * 101);
      await tester.pumpAndSettle();
      expect(find.text('Use 100 characters or fewer'), findsOneWidget);
      await tapSave(tester);
      expect(find.byType(EntryFormScreen), findsOneWidget);
      expect(await tester.runAsync(() => liveEntries(app)), isEmpty);
    });

    testWidgets('QA S07-7 (round 4): the plain Log work form of a practice of '
        'another activity has its fields in their order before S07-7, no row '
        'and no "More details", and saves through EntryService with no '
        'survey', (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.logPractice(practices[2].practiceKey));

      expect(censusRow, findsNothing);
      expect(moreDetails, findsNothing);
      expect(find.text('Observers'), findsNothing);
      expect(find.text('Counts as'), findsNothing);
      final order = [
        find.byKey(const ValueKey('log-header')),
        find.byKey(const ValueKey('date-Date')),
        find.byKey(const ValueKey('date-range-toggle')),
        // S12-2: brush's places, in "Location on map"'s place, above the
        // acres they would give.
        placesRow,
        find.widgetWithText(TextFormField, 'Acres'),
        // 2026-12-21 (S08-4, L2): notes and photos before "More details",
        // which holds hours, cost, who did it, the location and receipts.
        find.widgetWithText(TextFormField, 'Notes'),
        find.text(photosSectionTitle),
        find.byKey(const ValueKey('more-details')),
        find.widgetWithText(TextFormField, 'Hours worked'),
        find.widgetWithText(TextFormField, 'Cost'),
        find.widgetWithText(TextFormField, 'Who did it'),
        find.text(receiptsSectionTitle),
      ];
      final tops = [
        for (final finder in order) tester.getTopLeft(finder.first).dy,
      ];
      for (var i = 1; i < tops.length; i++) {
        expect(tops[i], greaterThan(tops[i - 1]), reason: '${order[i]}');
      }
      // "Date range" still offers a start and an end.
      await tapShown(tester, find.byKey(const ValueKey('date-range-toggle')));
      expect(find.byKey(const ValueKey('date-Start date')), findsOneWidget);
      expect(find.byKey(const ValueKey('date-End date')), findsOneWidget);
      await tapShown(tester, find.byKey(const ValueKey('date-range-toggle')));

      await tester.enterText(find.widgetWithText(TextFormField, 'Acres'), '5');
      await tester.pumpAndSettle();
      await tapSave(tester);
      expect(find.byType(EntryFormScreen), findsNothing);
      final saved = (await tester.runAsync(() => liveEntries(app)))!.single;
      expect(saved.amount, 5);
      expect(saved.activity, Activity.habitatControl);
      expect(await tester.runAsync(() => surveysOf(app, saved.id)), isEmpty);
    });

    testWidgets('QA S07-7 AC7 (round 4): the row\'s Save on "Edit entry" of '
        'a saved plain entry closes the form once, back to the Entry screen '
        'with its survey; the form doesn\'t open again', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      app.now = app.now.add(const Duration(seconds: 1));
      final entry = await app.entries.add(
        EntryFields(
          propertyId: property.id,
          practiceKey: practices[1].practiceKey,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 8, 12),
          amount: 1,
          unit: practices[1].unit,
        ),
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.entry(entry.id));
      await tapShown(tester, find.byTooltip('Edit entry'));
      expect(find.byType(EditEntryScreen), findsOneWidget);
      await addOtherSurvey(tester);
      await countSpecies(tester, 'white_tailed_deer');
      await enterCount(tester, deerDoes, '3');
      await tapSave(tester);

      expect(find.byType(EditEntryScreen), findsNothing);
      expect(otherSurveyPart, findsNothing);
      expect(
        find.byKey(const ValueKey('entry-census-heading')),
        findsOneWidget,
      );
      expect(
        (await tester.runAsync(() => surveysOf(app, entry.id)))!,
        hasLength(1),
      );
    });
  });

  group('QA S07-9, S07-11 (round 6): "More details" opens for an error '
      'there', () {
    /// The fields under "More details", shown or not.
    Finder moreFields() => find.byKey(
      const ValueKey('census-more-details-fields'),
      skipOffstage: false,
    );

    bool moreOpen(WidgetTester tester) => tester
        .widget<Visibility>(
          find
              .ancestor(
                of: moreFields(),
                matching: find.byType(Visibility, skipOffstage: false),
              )
              .first,
        )
        .visible;

    Finder amountField() => find.descendant(
      of: find.widgetWithText(TextFormField, 'Counts as'),
      matching: find.byType(EditableText),
    );

    testWidgets('QA S07-9 AC1 (round 6): "Start counting" with an error in '
        '"Counts as" under a closed "More details" opens it, shows the '
        'error, saves nothing and opens no tally; fixed, it starts', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.spotlight.practiceKey));
      await tapShown(tester, moreDetails);
      await tester.enterText(amountField(), '-1');
      await tester.pumpAndSettle();
      await tapShown(tester, moreDetails);
      expect(moreOpen(tester), isFalse);

      await tapShown(tester, startCountingButton);
      expect(tally, findsNothing);
      expect(moreOpen(tester), isTrue);
      final error = tester
          .widget<TextField>(
            find.descendant(
              of: find.widgetWithText(TextFormField, 'Counts as'),
              matching: find.byType(TextField),
            ),
          )
          .decoration
          ?.errorText;
      expect(error, isNotNull);
      expect(await liveEntries(ranch.app), isEmpty);
      expect(await activeRun(ranch.app), isNull);

      await tester.enterText(amountField(), '1');
      await tester.pumpAndSettle();
      await tapShown(tester, startCountingButton);
      expect(tally, findsOneWidget);
      expect(await liveEntries(ranch.app), hasLength(1));
    });

    testWidgets('QA S07-9 AC1 (round 6): Save of a count with the same error '
        'opens "More details" too', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.spotlight.practiceKey));
      await tapShown(tester, moreDetails);
      await tester.enterText(amountField(), 'abc');
      await tester.pumpAndSettle();
      await tapShown(tester, moreDetails);
      expect(moreOpen(tester), isFalse);
      await tapSave(tester);
      expect(moreOpen(tester), isTrue);
      expect(await liveEntries(ranch.app), isEmpty);
    });

    testWidgets('QA S07-11 AC3 (round 6): a harvest\'s "Hunter" over 100 '
        'characters under a closed "More details": Save opens it, shows the '
        'error and writes nothing', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      await openMoreDetails(tester);
      await typeInto(
        tester,
        find.widgetWithText(TextFormField, 'Hunter'),
        'x' * 101,
      );
      await tapShown(tester, moreDetails);
      expect(harvestDetails, findsNothing);
      await tapSave(tester);
      expect(harvestDetails, findsOneWidget);
      expect(find.text('Use 100 characters or fewer'), findsOneWidget);
      expect(await liveEntries(ranch.app), isEmpty);
    });

    testWidgets('QA S07-11 AC3 (round 6): a harvest\'s antler field out of '
        'range under a closed "More details": Save opens it; with the field '
        'hidden by "Doe", it doesn\'t block', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      await tapShown(tester, find.byKey(const ValueKey('harvest-sex-male')));
      await openMoreDetails(tester);
      await typeInto(tester, harvestField('harvest-measure-points_left'), '99');
      await tapShown(tester, moreDetails);
      expect(harvestDetails, findsNothing);
      await tapSave(tester);
      expect(harvestDetails, findsOneWidget);
      expect(await liveEntries(ranch.app), isEmpty);

      // Hidden by "Doe", its error doesn't count and nothing of it is
      // written (S07-11 AC4).
      await tapShown(tester, find.byKey(const ValueKey('harvest-sex-female')));
      await tapSave(tester);
      final saved = await liveEntries(ranch.app);
      expect(saved, hasLength(1));
      final record = await (ranch.db.select(
        ranch.db.harvestRecords,
      )..where((r) => r.logEntryId.equals(saved.single.id))).getSingle();
      expect(record.measurements, '{}');
    });

    // D07-4 (S07-8, round 5): "Start counting" on "Edit entry" of a saved
    // count (S07-9 AC1, Q249) saves through CensusService.update with
    // `opened.featureIds: widget.featureIds` (`_saveStarted`), as the
    // census Save does, so a link another writer added while the form was
    // open is removed. Failed on the round 6 build; unskipped with the fix
    // (developer, 2026-12-16).
    testWidgets('QA S07-8 AC3 (round 6, D07-4): "Start counting" on "Edit '
        'entry" of a saved count keeps a link another writer added while '
        'the form was open', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final south = await ranch.map.feeder(ranch.property.id, 'South feeder');
      final record = await ranch.logCount(
        date: localDate(ranch.app.now),
        featureIds: {ranch.northLoop.id},
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      await settle(
        tester,
        EntryFeatureRepository(
          ranch.db,
          clock: ranch.app.clock,
          currentUserId: () async => 'other-user',
        ).setFeatures(record.entry.id, {ranch.northLoop.id, south.id}),
      );
      await tester.pumpAndSettle();
      await tapShown(tester, startCountingButton);
      expect(tally, findsOneWidget);
      expect(await linksOf(ranch, record.entry.id), {
        ranch.northLoop.id,
        south.id,
      });
      // Failed on the round 6 build: the south feeder's link was removed.
    });
  });
  group('QA S07-8 AC3 (round 7): D07-4 retested on each census Save', () {
    /// Another writer (a later sync, say) sets entry [entryId]'s links to
    /// [ids] while its "Edit entry" is open.
    Future<void> otherWriterLinks(
      WidgetTester tester,
      CountRanch ranch,
      String entryId,
      Set<String> ids,
    ) async {
      await settle(
        tester,
        EntryFeatureRepository(
          ranch.db,
          clock: ranch.app.clock,
          currentUserId: () async => 'other-user',
        ).setFeatures(entryId, ids),
      );
      await tester.pumpAndSettle();
    }

    /// Chooses exactly [ids] in "Location on map".
    Future<void> chooseLocations(
      WidgetTester tester,
      Iterable<String> ids,
    ) async {
      await tapShown(tester, find.byKey(const ValueKey('location-on-map')));
      await tester.tap(find.text('Clear all'));
      await tester.pumpAndSettle();
      for (final id in ids) {
        final box = find.byKey(ValueKey('picker-feature-$id'));
        await tester.ensureVisible(box);
        await tester.pumpAndSettle();
        await tester.tap(box);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
    }

    Future<void> typeNotes(WidgetTester tester, String text) async {
      final notes = find.descendant(
        of: find.widgetWithText(TextFormField, 'Notes'),
        matching: find.byType(EditableText),
      );
      await tester.ensureVisible(notes);
      await tester.pumpAndSettle();
      await tester.enterText(notes, text);
      await tester.pumpAndSettle();
    }

    testWidgets('QA S07-8 AC3 (round 7, D07-4): "Edit entry" of another '
        'survey: a link another writer adds while it is open stays when the '
        'user takes one link off and saves; the one taken off goes, the '
        'counts stay', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final south = await ranch.map.feeder(ranch.property.id, 'South feeder');
      ranch.app.now = ranch.app.now.add(const Duration(seconds: 1));
      final record = await censusServiceOf(ranch.app).add(
        EntryFields(
          propertyId: ranch.property.id,
          practiceKey: ranch.camera.practiceKey,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 8, 3),
          amount: 1,
          unit: ranch.camera.unit,
        ),
        const SurveyFields(
          method: CensusMethods.custom,
          methodName: 'Stand count',
        ),
        featureIds: {ranch.feeder.id, ranch.ranchRoad.id},
        counts: {deerDoes: 2},
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(otherSurveyPart, findsOneWidget);
      await otherWriterLinks(tester, ranch, record.entry.id, {
        ranch.feeder.id,
        ranch.ranchRoad.id,
        south.id,
      });
      expect(otherSurveyPart, findsOneWidget);
      // The user takes Ranch Road off and changes the notes.
      await chooseLocations(tester, [ranch.feeder.id]);
      await typeNotes(tester, 'Checked the stand');
      await tapSave(tester);

      expect(find.byType(EditEntryScreen), findsNothing);
      expect(await linksOf(ranch, record.entry.id), {
        ranch.feeder.id,
        south.id,
      });
      final survey = (await surveysOf(ranch.app, record.entry.id)).single;
      expect(survey.methodName, 'Stand count');
      expect(await countsOf(ranch.app, survey.id), {deerDoes: 2});
    });

    testWidgets('QA S07-8 AC3 (round 7, D07-4): "Start counting" on "Edit '
        'entry" of a saved count with its route changed: the new route is '
        'linked, the old one goes, the feeder stays and a link another '
        'writer added while the form was open stays', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final south = await ranch.map.feeder(ranch.property.id, 'South feeder');
      final record = await ranch.logCount(
        date: localDate(ranch.app.now),
        featureIds: {ranch.northLoop.id, ranch.feeder.id},
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      await otherWriterLinks(tester, ranch, record.entry.id, {
        ranch.northLoop.id,
        ranch.feeder.id,
        south.id,
      });
      await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
      await tapShown(tester, startCountingButton);
      expect(tally, findsOneWidget);
      expect(await linksOf(ranch, record.entry.id), {
        ranch.creekRoad.id,
        ranch.feeder.id,
        south.id,
      });
    });

    testWidgets('QA S07-8 AC3 (round 7, as built, observation 24): a plain '
        'entry\'s Save still removes a link another writer added while its '
        '"Edit entry" was open (EntryService.update writes the form\'s set '
        'whole; D07-4 fixed the census Save only)', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final south = await ranch.map.feeder(ranch.property.id, 'South feeder');
      ranch.app.now = ranch.app.now.add(const Duration(seconds: 1));
      final entry = await censusServiceOf(ranch.app).entryService.add(
        EntryFields(
          propertyId: ranch.property.id,
          practiceKey: ranch.camera.practiceKey,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 8, 3),
          amount: 1,
          unit: ranch.camera.unit,
        ),
        featureIds: [ranch.feeder.id],
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      expect(otherSurveyPart, findsNothing);
      await otherWriterLinks(tester, ranch, entry.id, {
        ranch.feeder.id,
        south.id,
      });
      await typeNotes(tester, 'Checked the cameras');
      await tapSave(tester);

      expect(find.byType(EditEntryScreen), findsNothing);
      expect(
        (await liveEntries(ranch.app)).single.notes,
        'Checked the cameras',
      );
      // As built: the south feeder's link is removed (D41 wants it kept).
      expect(await linksOf(ranch, entry.id), {ranch.feeder.id});
    });
  });

  group('QA S11-1, S11-2, S11-4 (round 1): one entry with all of it', () {
    final row = find.byKey(const ValueKey('setup-row'));
    final useThese = find.byKey(const ValueKey('last-time-use'));
    final editorSave = find.byKey(const ValueKey('item-editor-save'));
    final useEarlier = find.byKey(const ValueKey('item-use-earlier'));
    final crops = find.descendant(
      of: find.byKey(const ValueKey('detail-$cropsKey')),
      matching: find.byType(TextFormField),
    );
    Finder labeled(String label) => find.widgetWithText(TextFormField, label);
    String textOf(WidgetTester tester, Finder field) =>
        tester.widget<TextFormField>(field).controller!.text;
    String rowText(WidgetTester tester) => tester
        .widget<Text>(find.descendant(of: row, matching: find.byType(Text)))
        .data!;

    Future<void> type(WidgetTester tester, Finder field, String text) async {
      await tester.ensureVisible(field);
      await tester.enterText(field, text);
      await tester.pumpAndSettle();
    }

    Future<Map<String, String>> answersOf(ReviewWorld w, String id) async =>
        (await EntryDetailRepository(
          w.app.db,
          clock: w.app.clock,
          currentUserId: () async => 'local:test-user',
        ).forEntries([id]))[id] ??
        const {};

    /// Home Ranch with last year's planting of 7 acres, its answer and its
    /// setup, pumped at Home.
    Future<(ReviewWorld, PlannedPractice, LogEntry)> lastYear(
      WidgetTester tester,
    ) async {
      final w = ReviewWorld();
      w.ranch = await w.app.addProperty('Home Ranch');
      await w.app.setLastProperty(w.ranch.id);
      final (_, practices) = await w.app.addPlan(
        w.ranch.id,
        startYear: 2025,
        practices: foodPlotPractices,
      );
      final old = await w.app.logWork(
        propertyId: w.ranch.id,
        practice: practices.first,
        date: DateTime.utc(2025, 12, 31),
        amount: 7,
      );
      await answerJob(w.app, old.id, 'Milo, cowpeas');
      await w.answer(2025, {
        foodPlotField('size'): '7',
        foodPlotField('fenced'): 'no',
        foodPlotField('irrigated'): 'yes',
      });
      await w.pump(tester);
      return (w, practices.first, old);
    }

    testWidgets('QA S11-1, S11-2, S11-4 (round 1): Log work, then Edit entry, '
        'with last time used and the setup saved in between: each Save writes '
        'its own part only and nothing typed is lost', (tester) async {
      final (w, practice, old) = await lastYear(tester);
      await pushTo(tester, AppRoutes.logPractice(practice.practiceKey));
      expect(find.text('Same as Dec 31, 2025? Milo, cowpeas'), findsOneWidget);
      expect(find.text('List everything in the mix.'), findsOneWidget);
      expect(rowText(tester), endsWith('in 2026 · 0 of 3 answered'));
      await type(tester, labeled('Acres'), '2');
      await type(tester, labeled('Notes'), 'North plot');
      await tapShown(tester, useThese);
      await type(tester, crops, 'Milo, cowpeas, lablab');

      await tapShown(tester, row);
      await tapShown(tester, useEarlier);
      await tester.tap(editorSave);
      await tester.pumpAndSettle();
      expect(await liveEntries(w.app), hasLength(1), reason: 'not saved yet');
      expect(rowText(tester), endsWith('in 2026 · 3 of 3 answered'));
      expect(textOf(tester, labeled('Acres')), '2');
      expect(textOf(tester, labeled('Notes')), 'North plot');
      expect(textOf(tester, crops), 'Milo, cowpeas, lablab');

      await tapSave(tester);
      expect(_logForm, findsNothing);
      final added = (await liveEntries(w.app))
          .singleWhere((e) => e.id != old.id);
      expect((added.amount, added.notes), (2, 'North plot'));
      expect(await answersOf(w, added.id), {cropsKey: 'Milo, cowpeas, lablab'});
      expect(await answersOf(w, old.id), {cropsKey: 'Milo, cowpeas'});
      final setup = {
        foodPlotField('size'): ('7', 2025),
        foodPlotField('fenced'): ('no', 2025),
        foodPlotField('irrigated'): ('yes', 2025),
      };
      expect(await w.storedAnswers(2026), setup);

      // Edit entry: the setup's Save writes the setup; the entry's changes
      // are then discarded.
      await pushTo(tester, AppRoutes.editEntry(added.id));
      expect(useThese, findsNothing, reason: 'it has an answer');
      await type(tester, crops, '');
      await tapShown(tester, useThese);
      expect(textOf(tester, crops), 'Milo, cowpeas');
      await tapShown(tester, row);
      expect(useEarlier, findsNothing, reason: '2026 has answers now');
      await tapShown(
        tester,
        find.byKey(ValueKey('item-choice-${foodPlotField('fenced-yes')}')),
      );
      await tester.tap(editorSave);
      await tester.pumpAndSettle();
      expect(textOf(tester, crops), 'Milo, cowpeas');
      await pageBackDiscarding(tester);
      expect(await answersOf(w, added.id), {cropsKey: 'Milo, cowpeas, lablab'});
      expect(await w.storedAnswers(2026), {
        ...setup,
        foodPlotField('fenced'): ('yes', null),
      });
    });

    testWidgets('QA S11-1, S11-2, S11-4 (round 1): a stand count with animals '
        'typed keeps them over the setup; a nongame survey takes last time '
        'with its counts typed; each saves its own', (tester) async {
      final w = ReviewWorld();
      w.ranch = await w.app.addProperty('Home Ranch');
      await w.app.setLastProperty(w.ranch.id);
      final (_, practices) = await w.app.addPlan(
        w.ranch.id,
        startYear: 2025,
        practices: [
          censusPractice('Stand counts', catalogKey: 'stand_counts'),
          censusPractice('Songbirds', catalogKey: 'nongame_species_surveys'),
        ],
      );
      final old = await w.app.logWork(
        propertyId: w.ranch.id,
        practice: practices[1],
        date: DateTime.utc(2025, 5, 1),
        amount: 1,
      );
      await answerJob(w.app, old.id, 'Listened', key: 'nongame.method');
      await w.pump(tester);

      // The stand count.
      await pushTo(tester, AppRoutes.logPractice(practices[0].practiceKey));
      await addOtherSurvey(tester);
      if (countCell(deerDoes).evaluate().isEmpty) {
        await countSpecies(tester, deerDoes.speciesKey);
      }
      await enterCount(tester, deerDoes, '4');
      await type(tester, labeled('Notes'), 'East stand');
      await tapShown(tester, row);
      final stands = find.descendant(
        of: find.byType(Scaffold).last,
        matching: find.byType(TextFormField),
      );
      await type(tester, stands.first, '3');
      await tester.tap(editorSave);
      await tester.pumpAndSettle();
      expect(rowText(tester), endsWith('1 of 1 answered'));
      expect(find.text('East stand'), findsOneWidget);
      await tapSave(tester);
      final stand = (await liveEntries(w.app))
          .singleWhere((e) => e.practiceKey == practices[0].practiceKey);
      expect(stand.notes, 'East stand');
      final survey = (await surveysOf(w.app, stand.id)).single;
      expect(await countsOf(w.app, survey.id), {deerDoes: 4});
      expect((await w.storedAnswers(2026)).values, [('3', null)]);

      // The nongame survey.
      await pushTo(tester, AppRoutes.logPractice(practices[1].practiceKey));
      await addOtherSurvey(tester);
      if (countCell(deerDoes).evaluate().isEmpty) {
        await countSpecies(tester, deerDoes.speciesKey);
      }
      await enterCount(tester, deerDoes, '2');
      expect(row, findsNothing);
      await tapShown(tester, useThese);
      await tapSave(tester);
      final songbirds = (await liveEntries(w.app)).singleWhere(
        (e) => e.practiceKey == practices[1].practiceKey && e.id != old.id,
      );
      expect(await answersOf(w, songbirds.id), {'nongame.method': 'Listened'});
      final second = (await surveysOf(w.app, songbirds.id)).single;
      expect(await countsOf(w.app, second.id), {deerDoes: 2});
    });
  });

  group('QA S12-2, S12-3 (round 1): places on Log work', () {
    late PhotoTestApp photos;
    late FeatureTestApp map;
    late Property ranch;

    Finder field(String label) => find.widgetWithText(TextFormField, label);
    String text(WidgetTester tester, String label) =>
        tester.widget<TextFormField>(field(label)).controller!.text;

    Future<void> type(WidgetTester tester, String label, String value) async {
      await tester.ensureVisible(field(label));
      await tester.enterText(field(label), value);
      await tester.pumpAndSettle();
    }

    /// Android's Back.
    Future<void> systemBack(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    Future<void> pickDate(WidgetTester tester, DateTime day) async {
      await tapShown(tester, field('Date'));
      await enterPickerDate(tester, day);
    }

    Future<List<PlannedPractice>> start(
      WidgetTester tester,
      List<PracticeFields> practices,
    ) async {
      useTallScreen(tester);
      photos = PhotoTestApp(moreDetailsOpen: true);
      map = photos.map;
      ranch = await map.property('Home Ranch');
      final (_, added) = await map.app.addPlan(
        ranch.id,
        startYear: 2025,
        practices: practices,
      );
      await photos.pump(tester);
      return added;
    }

    PracticeFields practice(
      String catalogKey,
      Activity activity,
      PracticeUnit unit,
    ) => PracticeFields(
      activity: activity,
      description: catalogKey,
      unit: unit,
      catalogKey: catalogKey,
    );
    final boxes = practice(
      'nest_boxes',
      Activity.supplementalShelter,
      PracticeUnit.each,
    );
    final troughs = practice(
      'troughs_and_drinkers',
      Activity.supplementalWater,
      PracticeUnit.each,
    );
    final plots = practice(
      'food_plots_warm_season',
      Activity.supplementalFood,
      PracticeUnit.acres,
    );

    Future<String> point(
      String name,
      MapFeatureType type, {
      DateTime? since,
    }) async => (await map.features.addPlaced(
      ranch.id,
      MapFeatureFields(
        type: type,
        name: name,
        geometry: toGeoJson(PointGeometry(gp(30.75, -98.67))),
      ),
      since: since,
    )).id;

    /// A plot of [before], and of [after] from Jul 1, 2026.
    Future<String> grownPlot(AreaGeometry before, AreaGeometry after) async {
      final id = (await map.add(ranch.id, 'North plot', before)).id;
      await map.rawPlacement(
        'grew',
        ranch.id,
        id,
        from: '2026-07-01',
        shape: toGeoJson(after),
      );
      return id;
    }

    /// An entry as v0.8.1 left it: no mark says where its amount is from.
    Future<LogEntry> oldEntry(
      PlannedPractice practice,
      DateTime date,
      double? amount, {
      Iterable<String> places = const [],
    }) async {
      final entry = await map.app.logWork(
        propertyId: ranch.id,
        practice: practice,
        date: date,
        amount: amount,
      );
      await map.links.setFeatures(entry.id, places.toSet());
      return entry;
    }

    Future<LogEntry> stored(String id) => (map.db.select(
      map.db.logEntries,
    )..where((e) => e.id.equals(id))).getSingle();

    Future<String?> mark(String id) async =>
        (await map.db.select(map.db.entryDetails).get())
            .where((d) => d.logEntryId == id && d.detailKey == amountFromKey)
            .firstOrNull
            ?.value;

    testWidgets('QA S12-2 (round 1): an entry of v0.8.1 or earlier keeps its '
        'amount, links and lack of a mark when it is saved untouched, with only '
        'its notes changed, and with only its date changed', (tester) async {
      final [nest, food] = await start(tester, [boxes, plots]);
      final one = await point('Box 1', MapFeatureType.nestBox);
      final late = await point(
        'Box 2',
        MapFeatureType.nestBox,
        since: DateTime.utc(2026, 3, 1),
      );
      final gate = await point('Gate', MapFeatureType.gate);
      final plot = await grownPlot(squareArea(.001), squareArea(.002));
      final june = DateTime.utc(2026, 6, 1);
      final cases = [
        ('typed, no places', nest, 12.0, <String>{}),
        ('typed, two boxes and a gate', nest, 5.0, {one, late, gate}),
        ('nothing typed, one box', nest, null, {one}),
        ('acres typed, a plot of other acres', food, 1.5, {plot}),
      ];
      for (final (name, practice, amount, places) in cases) {
        final entry = await oldEntry(practice, june, amount, places: places);
        Future<void> expectKept(String when, DateTime date) async {
          final now = await stored(entry.id);
          expect((now.amount, now.startDate), (amount, date), reason: when);
          expect(await mark(entry.id), isNull, reason: when);
          expect(await map.linked(entry.id), places, reason: when);
        }

        await pushTo(tester, AppRoutes.editEntry(entry.id));
        await tapSave(tester);
        expect(_logForm, findsNothing);
        await expectKept('$name: untouched', june);
        expect((await stored(entry.id)).updatedAt, entry.updatedAt);

        await pushTo(tester, AppRoutes.editEntry(entry.id));
        await type(tester, 'Notes', 'Rain');
        await tapSave(tester);
        await expectKept('$name: notes', june);
        expect((await stored(entry.id)).notes, 'Rain');

        // To before Box 2 was put up, then to after the plot grew.
        for (final day in [
          DateTime.utc(2026, 1, 14),
          DateTime.utc(2026, 8, 9),
        ]) {
          await pushTo(tester, AppRoutes.editEntry(entry.id));
          await pickDate(tester, day);
          await tapSave(tester);
          expect(_logForm, findsNothing);
          await expectKept('$name: date', day);
        }
      }
    });

    testWidgets('QA S12-2, S12-3 (round 1): notes, answers, hours and an '
        'unsaved photo stay through the list, "Add a trough here", the cross '
        "and the feature form, each left with Android's Back, and are saved", (
      tester,
    ) async {
      final [water] = await start(tester, [troughs]);
      final trough = await point('Trough 1', MapFeatureType.waterSource);
      map.location.result = const LocationOff();
      await pushTo(tester, AppRoutes.logPractice(water.practiceKey));
      await type(tester, 'Notes', 'Float valve stuck');
      await type(tester, 'Hours worked', '3.5');
      final work = find.byKey(const ValueKey('detail-water_work.work'));
      expect(work, findsOneWidget);
      await tapShown(
        tester,
        find.byKey(const ValueKey('detail-water_work.work-row')),
      );
      await tester.tap(find.text('Put in or fixed a pump'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('detail-checklist-done')));
      await tester.pumpAndSettle();
      photos.cameraGives('IMG_0001.jpg');
      await addPhotosVia(tester, 'Take photo');
      void expectKept(String when) {
        expect(find.byType(EntryFormScreen), findsOneWidget, reason: when);
        expect(text(tester, 'Notes'), 'Float valve stuck', reason: when);
        expect(text(tester, 'Hours worked'), '3.5', reason: when);
        expect(find.text('Put in or fixed a pump'), findsOneWidget);
        expect(find.text('1 photo'), findsOneWidget, reason: when);
      }

      expectKept('typed');
      await openPlaces(tester);
      await tickPlaces(tester, [trough]);
      await donePlaces(tester);
      expect(find.text('1 trough · from the map'), findsOneWidget);

      await openPlaces(tester);
      await systemBack(tester);
      expectKept('the list');

      await openPlaces(tester);
      await tapShown(tester, addPlace);
      expect(find.byType(PlacePointScreen), findsOneWidget);
      final placePoint = find.widgetWithText(FilledButton, 'Place point');
      await tester.tap(placePoint);
      await tester.pumpAndSettle();
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      await systemBack(tester);
      expect(find.byType(PlacePointScreen), findsOneWidget);
      await systemBack(tester);
      expect(find.byType(PlacePickerScreen), findsOneWidget);
      expect(tester.widget<CheckboxListTile>(placeTile(trough)).value, isTrue);
      await systemBack(tester);
      expectKept('the cross');
      expect(placesRowTexts(tester), ['1 of 1 chosen', 'Trough 1']);

      await openPlaces(tester);
      await tapShown(tester, addPlace);
      await tester.tap(placePoint);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
      await tester.pumpAndSettle();
      await donePlaces(tester);
      expectKept('a trough added');
      expect(placesRowTexts(tester), [
        '2 of 2 chosen',
        'Trough 1 and Trough 2',
      ]);

      await systemBack(tester);
      await tester.tap(dialogButton('Keep editing'));
      await tester.pumpAndSettle();
      expectKept('Back, then "Keep editing"');
      await tapSave(tester);
      final entry = (await liveEntries(map.app)).single;
      expect(
        (entry.amount, entry.notes, entry.hours),
        (2, 'Float valve stuck', 3.5),
      );
      expect(await map.linked(entry.id), hasLength(2));
      expect(await photos.rowsOfEntry(entry.id), hasLength(1));
      final answers = {
        for (final d in await map.db.select(map.db.entryDetails).get())
          d.detailKey: d.value,
      };
      expect(answers, {
        'water_work.work': '["pump"]',
        amountFromKey: amountFromPlaces,
      });
    });

    testWidgets('QA S12-2 (round 1): the amount after a box is unticked, the '
        'date moves to before one was put up, and a number is typed and the '
        'map asked for again', (tester) async {
      final [nest] = await start(tester, [boxes]);
      final ids = [
        for (final name in ['Box 1', 'Box 2'])
          await point(name, MapFeatureType.nestBox),
        await point(
          'Box 3',
          MapFeatureType.nestBox,
          since: DateTime.utc(2026, 3, 1),
        ),
      ];
      await pushTo(tester, AppRoutes.logPractice(nest.practiceKey));
      await openPlaces(tester);
      await tickPlaces(tester, ids);
      await donePlaces(tester);
      expect(find.text('3 boxes · from the map'), findsOneWidget);
      await openPlaces(tester);
      await tickPlaces(tester, [ids.first]);
      await donePlaces(tester);
      expect(find.text('2 boxes · from the map'), findsOneWidget);

      // Counted still: the person ticked it, and is told.
      await pickDate(tester, DateTime.utc(2026, 1, 14));
      expect(find.text('2 boxes · from the map'), findsOneWidget);
      expect(find.textContaining('Box 3'), findsWidgets);

      await typeANumber(tester);
      await type(tester, 'Boxes', '7');
      expect(find.text('Use the map: 2 boxes'), findsOneWidget);
      await tapShown(tester, useMapLink);
      expect(find.text('2 boxes · from the map'), findsOneWidget);
      await tapSave(tester);
      final entry = (await liveEntries(map.app)).single;
      expect((entry.amount, entry.startDate), (2, DateTime.utc(2026, 1, 14)));
      expect(await mark(entry.id), amountFromPlaces);
      expect(await map.linked(entry.id), ids.skip(1).toSet());

      // On Edit entry, unticked again and saved.
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await openPlaces(tester);
      await tickPlaces(tester, [ids.last]);
      await donePlaces(tester);
      await tapSave(tester);
      expect((await stored(entry.id)).amount, 1);
    });

    testWidgets('QA S12-2 (round 1): a plot that grew on Jul 1 gives the acres '
        'of the day of the work: at first, and when a saved entry moves', (
      tester,
    ) async {
      final [food] = await start(tester, [plots]);
      final small = squareArea(.001);
      final large = squareArea(.002);
      final plot = await grownPlot(small, large);
      await pushTo(tester, AppRoutes.logPractice(food.practiceKey));
      await pickDate(tester, DateTime.utc(2026, 4, 12));
      await openPlaces(tester);
      await tickPlaces(tester, [plot]);
      await donePlaces(tester);
      await tapSave(tester);
      final entry = (await liveEntries(map.app)).single;
      expect(entry.amount, storedAcres(small));

      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await type(tester, 'Notes', 'Milo');
      await tapSave(tester);
      expect((await stored(entry.id)).amount, storedAcres(small));

      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await pickDate(tester, DateTime.utc(2026, 10, 3));
      await tapSave(tester);
      expect((await stored(entry.id)).amount, storedAcres(large));
      expect(await mark(entry.id), amountFromPlaces);
    });
  });
}
