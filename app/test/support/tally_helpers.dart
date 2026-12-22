// S07-9: the tally. Finders for "Start counting", the tally's top line,
// buttons, chips, undo bar and dialogs, the banner and the chip of a count
// in progress; steps that start a count from Home and tap the tally; and
// the count's rows and `census.activeRun` as stored.
//
// Imports only `lib/`, packages and `test/support/` (T2).
import 'dart:async';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart'
    show DocumentChanges;
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_detail_repository.dart'
    show DetailChanges;
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart'
    show EntryFields;
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart'
    show PhotoChanges;
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart'
    show LoggedFix;
import 'package:wildlife_plan_tracker/features/log/census/tally_screen.dart';

import 'census_form_helpers.dart';
import 'count_form_helpers.dart';
import 'test_app.dart';
import 'test_dates.dart';

/// "Start counting" (or "Continue counting") on the count's form.
Finder get startCountingButton =>
    find.byKey(const ValueKey('count-start-counting'));

/// The tally.
Finder get tally => find.byType(TallyScreen);

/// The tally's top line, and its text.
Finder get tallyTopLine => find.byKey(const ValueKey('tally-top-line'));
String topLineText(WidgetTester tester) =>
    tester.widget<Text>(tallyTopLine).data!;

/// The button of class [classKey] (`adultMale`, `adultFemale`, `young`,
/// `unidentified`).
Finder tallyButton(String classKey) =>
    find.byKey(ValueKey('tally-button-$classKey'));

/// The number [classKey]'s button shows.
String buttonCount(WidgetTester tester, String classKey) => tester
    .widget<Text>(
      find.descendant(
        of: tallyButton(classKey),
        matching: find.byKey(const ValueKey('tally-button-count')),
      ),
    )
    .data!;

/// Buck, Doe, Fawn and Unidentified.
const buckClass = CensusClassKeys.adultMale;
const doeClass = CensusClassKeys.adultFemale;
const fawnClass = CensusClassKeys.young;
const unidentifiedClass = CensusClassKeys.unidentified;

/// The chip of species [speciesKey], and "+".
Finder tallyChip(String speciesKey) =>
    find.byKey(ValueKey('tally-chip-$speciesKey'));
Finder get addSpeciesChip => find.byKey(const ValueKey('tally-chip-add'));

/// The text a chip shows.
String chipText(WidgetTester tester, String speciesKey) => tester
    .widget<Text>(
      find.descendant(of: tallyChip(speciesKey), matching: find.byType(Text)),
    )
    .data!;

/// The undo bar, its text and its button.
Finder get undoBar => find.byKey(const ValueKey('tally-undo-bar'));
String undoText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('tally-undo-text'))).data!;
Finder get undoButton => find.byKey(const ValueKey('tally-undo'));

/// "Finish", and its question's two buttons.
Finder get finishButton => find.byKey(const ValueKey('tally-finish'));
Finder get finishConfirm => find.byKey(const ValueKey('tally-finish-confirm'));
Finder get finishKeep => find.byKey(const ValueKey('tally-finish-keep'));

/// "Set the count": its field and buttons.
Finder get setCountField => find.byKey(const ValueKey('tally-set-field'));
Finder get setCountConfirm => find.byKey(const ValueKey('tally-set-confirm'));
Finder get setCountCancel => find.byKey(const ValueKey('tally-set-cancel'));

/// The banner of a count in progress, its text and "Continue".
Finder get countBanner => find.byKey(const ValueKey('count-banner'));
String bannerText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('count-banner-text'))).data!;
Finder get bannerContinue =>
    find.byKey(const ValueKey('count-banner-continue'));

/// The tile's "In progress" chip of entry [entryId].
Finder inProgressChip(String entryId) =>
    find.byKey(ValueKey('entry-in-progress-$entryId'));

/// The Entry screen's "Continue counting".
Finder get continueCountingButton =>
    find.byKey(const ValueKey('entry-continue-counting'));

/// Taps [finder] and lets the tap's write commit: the frames run until
/// the app is idle.
Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Long-presses [finder] and settles.
Future<void> longPressAndSettle(WidgetTester tester, Finder finder) async {
  await tester.longPress(finder);
  await tester.pumpAndSettle();
}

/// `census.activeRun` as stored now.
Future<String?> activeRun(TestApp app) =>
    app.settings.getValue(SettingKeys.censusActiveRun);

/// Survey [surveyId]'s lines, deleted ones included, oldest first.
Future<List<CensusCount>> linesOf(TestApp app, String surveyId) =>
    (app.db.select(app.db.censusCounts)
          ..where((c) => c.surveyId.equals(surveyId))
          ..orderBy([(c) => OrderingTerm.asc(c.createdAt)]))
        .get();

/// The live survey of entry [entryId].
Future<CensusSurvey> liveSurveyOf(TestApp app, String entryId) async =>
    (await surveysOf(app, entryId)).singleWhere((s) => s.deletedAt == null);

/// A spotlight count logged today (the ranch's clock's local date) and
/// made this phone's count in progress (`census.activeRun`), started at
/// [startMinute] (2 PM by default: an hour before the clock's 3 PM), on
/// [featureIds], with [counts].
Future<CensusRecord> countInProgress(
  CountRanch ranch, {
  DateTime? date,
  int? startMinute = 14 * 60,
  Set<String> featureIds = const {},
  Map<CountKey, int> counts = const {},
}) async {
  final record = await ranch.logCount(
    date: date ?? localDate(ranch.app.now),
    startMinute: startMinute,
    featureIds: featureIds,
    counts: counts,
  );
  await ranch.app.settings.setValue(
    SettingKeys.censusActiveRun,
    record.entry.id,
  );
  return record;
}

/// The census write path over [app]'s database whose taps can be held
/// ([gate]) or refused ([failWith]), whose "Start" and "Set the count"
/// can be refused ([startFails], [setFails]), and whose "Set the count" can
/// be held ([setGate]).
class HeldCensus extends CensusService {
  HeldCensus(TestApp app) : this._(censusServiceOf(app));

  HeldCensus._(CensusService base)
    : super(db: base.db, entryService: base.entryService);

  /// While set, each tap waits for it before it writes.
  Completer<void>? gate;

  /// While set, each tap throws it instead of writing.
  Object? failWith;

  /// While set, "Start" throws it instead of writing.
  Object? startFails;

  /// While set, "Set the count" throws it instead of writing.
  Object? setFails;

  /// While set, "Set the count" waits for it before it writes (QA S07-26,
  /// round 8: a tap made while a set is on its way).
  Completer<void>? setGate;

  /// How many taps were asked for.
  var taps = 0;

  @override
  Future<String> addTap(String surveyId, CountKey key, {String? lineId}) async {
    taps++;
    final wait = gate;
    if (wait != null) await wait.future;
    if (failWith case final error?) throw error;
    return super.addTap(surveyId, key, lineId: lineId);
  }

  @override
  Future<void> setCount(String surveyId, CountKey key, int count) async {
    final wait = setGate;
    if (wait != null) await wait.future;
    if (setFails case final error?) throw error;
    return super.setCount(surveyId, key, count);
  }

  @override
  Future<CensusRecord> start(
    EntryFields entry,
    SurveyFields survey, {
    Iterable<String> featureIds = const [],
    Map<CountKey, int> counts = const {},
    PhotoChanges photoChanges = PhotoChanges.none,
    DocumentChanges documentChanges = DocumentChanges.none,
    DetailChanges detailChanges = DetailChanges.none,
    LoggedFix? loggedPosition,
  }) async {
    if (startFails case final error?) throw error;
    return super.start(
      entry,
      survey,
      featureIds: featureIds,
      counts: counts,
      photoChanges: photoChanges,
      documentChanges: documentChanges,
      detailChanges: detailChanges,
      loggedPosition: loggedPosition,
    );
  }
}

/// Records Flutter's haptic feedback calls on the platform channel
/// (`HapticFeedback.vibrate`) while a test runs.
List<String> recordHaptics(WidgetTester tester) {
  final calls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        calls.add('${call.arguments}');
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return calls;
}
