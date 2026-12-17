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
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart'
    show EntryFields;
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart'
    show CensusMethods;
import 'package:wildlife_plan_tracker/core/domain/attachments.dart'
    show receiptsSectionTitle;
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart'
    show DiscardTexts;
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart'
    show photosSectionTitle;
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../support/census_form_helpers.dart';
import '../../support/count_form_helpers.dart'
    show CountRanch, chooseRoute, linksOf, routeChoice;
import '../../support/harvest_helpers.dart'
    show HarvestRanch, harvestDetails, harvestField, openMoreDetails, typeInto;
import '../../support/tally_helpers.dart'
    show activeRun, startCountingButton, tally;
import '../../support/home_helpers.dart' show useTallScreen;
import '../../support/schedule_helpers.dart';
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
  await tester.tap(find.widgetWithText(TextButton, 'Save'));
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
        find.widgetWithText(SwitchListTile, 'Date range'),
        find.widgetWithText(TextFormField, 'Amount'),
        find.widgetWithText(TextFormField, 'Hours worked'),
        find.widgetWithText(TextFormField, 'Cost'),
        find.widgetWithText(TextFormField, 'Performed by'),
        find.widgetWithText(TextFormField, 'Notes'),
        find.byKey(const ValueKey('location-on-map')),
        find.text(photosSectionTitle),
        find.text(receiptsSectionTitle),
      ];
      final tops = [
        for (final finder in order) tester.getTopLeft(finder.first).dy,
      ];
      for (var i = 1; i < tops.length; i++) {
        expect(tops[i], greaterThan(tops[i - 1]), reason: '${order[i]}');
      }
      // "Date range" still offers a start and an end.
      await tapShown(tester, find.widgetWithText(SwitchListTile, 'Date range'));
      expect(find.byKey(const ValueKey('date-Start date')), findsOneWidget);
      expect(find.byKey(const ValueKey('date-End date')), findsOneWidget);
      await tapShown(tester, find.widgetWithText(SwitchListTile, 'Date range'));

      await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '5');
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

    testWidgets('QA S07-7 AC7 (round 4, as built, observation 17): '
        '"Edit entry" of a census entry stored with a date range (Aug 1 to '
        'Aug 5, from data this build\'s forms don\'t write) shows one '
        '"Date", and a Save of the notes alone writes its end date as Aug 1', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      app.now = app.now.add(const Duration(seconds: 1));
      final entry = await app.entries.add(
        EntryFields(
          propertyId: property.id,
          practiceKey: practices[1].practiceKey,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 8, 1),
          endDate: DateTime.utc(2026, 8, 5),
          amount: 1,
          unit: practices[1].unit,
        ),
      );
      await tester.runAsync(
        () => seedSurvey(app, entry.id, method: 'custom', name: 'Old range'),
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      expect(otherSurveyPart, findsOneWidget);
      expect(find.text('Date range'), findsNothing);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Notes'),
        'Checked the cameras',
      );
      await tester.pumpAndSettle();
      await tapSave(tester);

      expect(find.byType(EditEntryScreen), findsNothing);
      final saved = (await tester.runAsync(() => liveEntries(app)))!.single;
      expect(saved.notes, 'Checked the cameras');
      // As built: the form drops the range as it opens (`_setPart`), after
      // it read the values it opened with, so the end date is written.
      expect(saved.endDate, DateTime.utc(2026, 8, 1));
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
}
