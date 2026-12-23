// The report screen's review and the item editor (S06-8, S06-9): the app
// pumped with the bundled form and fonts read from disk, a ranch whose plan
// fills Part IV in each of the ways the review shows, the year's answers
// written through the repository, and an answer repository and a report
// service that can refuse or hold their writes.
//
// Imports only `lib/` and packages (T2).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_fonts_provider.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/report_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_answer_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/features/reports/csv_export.dart';

import 'csv_export_fakes.dart';
import 'feature_helpers.dart';
import 'forms/form_fonts.dart';
import 'test_app.dart';

/// The answer repository on [app]'s database and clock.
ReportAnswerRepository answerRepository(TestApp app) => ReportAnswerRepository(
  app.db,
  clock: app.clock,
  currentUserId: () async => 'local:test-user',
);

/// An answer repository whose saves and writes can be refused ([refuse])
/// or held until a test lets them go ([hold]); otherwise the real one.
class HeldAnswerRepository extends ReportAnswerRepository {
  HeldAnswerRepository(TestApp app)
    : super(
        app.db,
        clock: app.clock,
        currentUserId: () async => 'local:test-user',
      );

  /// When true, every save and write is refused as `invalid` (D45).
  var refuse = false;

  /// When set, a save or write waits for it first.
  Completer<void>? hold;

  /// How many saves and writes were asked for.
  var calls = 0;

  Future<void> _gate() async {
    calls++;
    if (hold case final hold?) await hold.future;
    if (refuse) {
      throw const WriteRefused(WriteRefusalReason.invalid, 'test');
    }
  }

  @override
  Future<void> saveAnswers(
    FormDefinition form, {
    required String propertyId,
    required int year,
    required Map<String, String?> opened,
    required Map<String, String?> values,
    EarlierAnswers? copied,
  }) async {
    await _gate();
    return super.saveAnswers(
      form,
      propertyId: propertyId,
      year: year,
      opened: opened,
      values: values,
      copied: copied,
    );
  }

  @override
  Future<void> writeAnswer(
    FormDefinition form, {
    required String propertyId,
    required int year,
    required String fieldKey,
    required String? value,
  }) async {
    await _gate();
    return super.writeAnswer(
      form,
      propertyId: propertyId,
      year: year,
      fieldKey: fieldKey,
      value: value,
    );
  }

  @override
  Future<void> keepAnswer(
    FormDefinition form, {
    required String propertyId,
    required int year,
    required String fieldKey,
  }) async {
    await _gate();
    return super.keepAnswer(
      form,
      propertyId: propertyId,
      year: year,
      fieldKey: fieldKey,
    );
  }
}

/// A report service whose "Start from last year" can be held ([hold]) or
/// refused ([refuse]).
class HeldReportService extends ReportService {
  HeldReportService(TestApp app, ReportAnswerRepository answers)
    : super(db: app.db, answers: answers);

  Completer<void>? hold;
  var refuse = false;

  @override
  Future<CopiedAnswers?> startFromYear(
    FormDefinition form,
    String propertyId,
    int year, {
    required AppFilledKeys appFilled,
  }) async {
    if (hold case final hold?) await hold.future;
    if (refuse) throw const WriteRefused(WriteRefusalReason.invalid, 'test');
    return super.startFromYear(form, propertyId, year, appFilled: appFilled);
  }
}

/// The world of the review's tests: [app] with [answers] and [service]
/// that tests can hold or refuse, and [csv], a fake exporter; the bundled
/// form, or the one given.
class ReviewWorld {
  ReviewWorld({DateTime? now, this.givenForm}) : map = FeatureTestApp(now: now);

  final FeatureTestApp map;
  TestApp get app => map.app;
  late final answers = HeldAnswerRepository(app);
  late final service = HeldReportService(app, answers);
  final csv = FakeCsvExporter();

  late Property ranch;
  late List<PlannedPractice> practices;

  /// The form the world was given instead of the bundled one.
  final FormDefinition? givenForm;

  /// The form the app reads: the bundled one unless the world was given
  /// another.
  FormDefinition get form => givenForm ?? bundledForm();

  List<Override> get overrides => [
    ...app.overrides,
    formDefinitionProvider.overrideWith((ref) async => form),
    formFontsProvider.overrideWith((ref) async => bundledFormFonts()),
    csvExporterProvider.overrideWithValue(csv),
    reportAnswerRepositoryProvider.overrideWithValue(answers),
    reportServiceProvider.overrideWithValue(service),
  ];

  /// Pumps the app at Home.
  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

  /// Pushes [location] and settles.
  Future<void> push(WidgetTester tester, String location) async {
    unawaited(container(tester).read(routerProvider).push(location));
    await tester.pumpAndSettle();
  }

  /// "Home Ranch" (current; owner Pat Smith; account R-0001; Llano County)
  /// with a plan from 2025 of [reviewPractices], work in 2026 for brush
  /// management (12.5 acres on Mar 1) and feral hogs (4 head on Feb 3, its
  /// target),
  /// unplanned census work (Apr 1), and one feeder on the map.
  Future<void> seedRanch() async {
    ranch = await app.seedProperty(
      const PropertyFields(name: 'Home Ranch', county: 'Llano'),
      owners: ['Pat Smith'],
      accountNumbers: ['R-0001'],
    );
    await app.setLastProperty(ranch.id);
    final (_, added) = await app.addPlan(
      ranch.id,
      startYear: 2025,
      practices: reviewPractices,
    );
    practices = added;
    await app.logWork(
      propertyId: ranch.id,
      practice: practices[0],
      date: DateTime.utc(2026, 3, 1),
      amount: 12.5,
    );
    await app.logWork(
      propertyId: ranch.id,
      practice: practices[3],
      date: DateTime.utc(2026, 2, 3),
      amount: 4,
    );
    await app.logWork(
      propertyId: ranch.id,
      activity: Activity.census,
      date: DateTime.utc(2026, 4, 1),
      description: 'Counted turkeys',
    );
    await map.feeder(ranch.id, 'North feeder');
  }

  /// Writes [values] as the answers of [year] for the ranch, through the
  /// repository (not held).
  Future<void> answer(int year, Map<String, String?> values) =>
      answerRepository(app).saveAnswers(
        form,
        propertyId: ranch.id,
        year: year,
        opened: const {},
        values: values,
      );

  /// The ranch's live answers of [year], by key: (value, copied from).
  Future<Map<String, (String?, int?)>> storedAnswers(int year) async => {
    for (final row in await answerRepository(app).getYear(ranch.id, year))
      row.fieldKey: (row.value, row.copiedFromYear),
  };
}

/// The ranch's plan: brush management (one item), riparian and wetland
/// management (two candidate items), forest management (no item on the
/// form), feral hog control (one item), and a practice in the plan's own
/// words.
final reviewPractices = [
  PracticeFields(
    activity: Activity.habitatControl,
    description: 'Brush management',
    unit: PracticeUnit.acres,
    targetAmount: 60,
    catalogKey: 'brush_management',
  ),
  PracticeFields(
    activity: Activity.habitatControl,
    description: 'Riparian and wetland management',
    unit: PracticeUnit.acres,
    catalogKey: 'riparian_wetland_management',
  ),
  PracticeFields(
    activity: Activity.habitatControl,
    description: 'Forest management',
    unit: PracticeUnit.acres,
    catalogKey: 'forest_management',
  ),
  PracticeFields(
    activity: Activity.predatorControl,
    description: 'Feral hog control',
    unit: PracticeUnit.head,
    targetAmount: 4,
    catalogKey: 'feral_hog_control',
  ),
  PracticeFields(
    activity: Activity.supplementalShelter,
    description: 'Rock piles for quail',
    unit: PracticeUnit.each,
  ),
];

/// Opens every closed part of "The form" (S08-11 A4, 2026-12-21: the parts
/// are closed rows until tapped).
Future<void> openFormParts(WidgetTester tester) async {
  final review = find.byKey(const ValueKey('form-review'));
  final scrollable = find.byType(Scrollable).first;
  if (review.evaluate().isEmpty) {
    await tester.scrollUntilVisible(review, 300, scrollable: scrollable);
    await tester.pumpAndSettle();
  }
  final tiles = find.descendant(
    of: review,
    matching: find.byWidgetPredicate(
      (w) =>
          w is ExpansionTile &&
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('report-part-tile-'),
    ),
  );
  for (final tile in tester.widgetList<ExpansionTile>(tiles).toList()) {
    final key = (tile.key! as ValueKey<String>).value.substring(
      'report-part-tile-'.length,
    );
    if (find.byKey(ValueKey('report-part-view-$key')).evaluate().isNotEmpty) {
      continue;
    }
    final title = find.byKey(ValueKey('report-part-$key'));
    await tester.ensureVisible(title);
    await tester.pumpAndSettle();
    await tester.tap(title);
    await tester.pumpAndSettle();
  }
}

/// Scrolls the report screen until [finder] is built and in view, opening
/// the form's parts first when it isn't built (S08-11 A4).
Future<void> showInReview(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await openFormParts(tester);
    // Then from the top, as before the parts were closed rows.
    final scrollable = find.byType(Scrollable).first;
    tester.state<ScrollableState>(scrollable).position.jumpTo(0);
    await tester.pumpAndSettle();
  }
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
    // The open parts make the screen long.
    maxScrolls: 200,
  );
  await tester.pumpAndSettle();
}

/// Scrolls [finder] into view on the report screen and taps it.
Future<void> tapInReview(WidgetTester tester, Finder finder) async {
  await showInReview(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The review's row of the field with full key [key].
Finder reviewField(String key) => find.byKey(ValueKey('report-field-$key'));

/// The texts inside [finder], in order.
List<String> textsIn(WidgetTester tester, Finder finder) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: finder, matching: find.byType(Text)),
  ))
    text.data ?? text.textSpan?.toPlainText() ?? '',
];

/// The tap target guidelines (S06-8 AC9, S06-9 AC8): every target at least
/// 48 by 48 dp, and labeled.
Future<void> expectReviewGuidelines(WidgetTester tester, String where) async {
  for (final (name, guideline) in [
    ('tap target', androidTapTargetGuideline),
    ('labeled tap target', labeledTapTargetGuideline),
  ]) {
    final handle = tester.ensureSemantics();
    try {
      await expectLater(
        tester,
        meetsGuideline(guideline),
        reason: '$where: $name',
      );
    } finally {
      handle.dispose();
    }
  }
}
