// The owner's 2026 food plots (log details design 6.6; S10-6): 2 acres of
// warm-season plots on Apr 12 and 2 acres of cool-season plots on Oct 3,
// logged without details, as v0.7.3 leaves them. With it, a job's answers
// saved through the repository, as Edit entry saves them.
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_detail_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import 'test_app.dart';

/// The detail key of "What did you plant?".
const cropsKey = 'food_plot.crops';

/// The full key of the food plots item's field [key].
String foodPlotField(String key) => 'pwd888.food.food_plots.$key';

/// The plan's two food plot practices.
final foodPlotPractices = [
  PracticeFields(
    activity: Activity.supplementalFood,
    description: 'Warm-season food plots',
    unit: PracticeUnit.acres,
    catalogKey: 'food_plots_warm_season',
  ),
  PracticeFields(
    activity: Activity.supplementalFood,
    description: 'Cool-season food plots',
    unit: PracticeUnit.acres,
    catalogKey: 'food_plots_cool_season',
  ),
];

/// "Home Ranch" (current) with a plan of [foodPlotPractices], and its two
/// entries of 2026. [app]'s clock should be after Oct 3, 2026.
Future<({Property ranch, LogEntry warm, LogEntry cool})> seedFoodPlots(
  TestApp app,
) async {
  final ranch = await app.addProperty(
    'Home Ranch',
    county: 'Llano',
    owners: ['Pat Smith'],
    accountNumbers: ['R-0001'],
  );
  await app.setLastProperty(ranch.id);
  final (_, practices) = await app.addPlan(
    ranch.id,
    practices: foodPlotPractices,
  );
  Future<LogEntry> plant(PlannedPractice practice, int month, int day) =>
      app.logWork(
        propertyId: ranch.id,
        practice: practice,
        date: DateTime.utc(2026, month, day),
        amount: 2,
      );
  return (
    ranch: ranch,
    warm: await plant(practices[0], 4, 12),
    cool: await plant(practices[1], 10, 3),
  );
}

/// Saves [text] as entry [entryId]'s answer to the text question [key], as
/// a form that opened with what is stored does; a blank one clears it.
Future<void> answerJob(
  TestApp app,
  String entryId,
  String text, {
  String key = cropsKey,
}) async {
  final details = EntryDetailRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => 'local:test-user',
  );
  await details.applyChanges(
    entryId,
    DetailChanges(
      opened: (await details.forEntries([entryId]))[entryId]!,
      now: {key: text},
      kinds: {key: DetailValueKind.text},
    ),
  );
}
