/// What a feature's sheet says about it, and how an entry names the
/// features it is linked to (S03-10; section 1's "Linked features", O9,
/// O10, O12, D16).
library;

import '../activity.dart';
import '../advice.dart';
import '../dashboard.dart';
import '../formatting.dart';
import 'feature_form.dart';
import 'geo_point.dart';
import 'geometry.dart';
import 'map_feature.dart';
import 'map_views.dart' show defaultPlacementFor, featureHistory;
import 'placement_checks.dart' show entryNotThereAdvice;
import 'placements.dart';

/// The sheet's practice line with no practice (S03-10 AC1).
const noPracticeText = 'No practice';

/// After the description of a practice the current plan doesn't have
/// (S03-10 AC3).
const notInCurrentPlanText = 'Not in the current plan';

/// Added to a deleted feature's name wherever an entry names it (section
/// 1, Q110).
const deletedSuffix = ' (deleted)';

/// [name], with " (deleted)" when [deleted]: "Feeder 4 (deleted)".
String featureNameWithState(String name, {required bool deleted}) =>
    deleted ? '$name$deletedSuffix' : name;

/// A feature an entry is linked to: enough to name it.
final class LinkedFeature {
  const LinkedFeature({
    required this.id,
    required this.name,
    this.deleted = false,
  });

  final String id;
  final String name;
  final bool deleted;

  /// "Feeder 4", or "Feeder 4 (deleted)".
  String get label => featureNameWithState(name, deleted: deleted);

  @override
  bool operator ==(Object other) =>
      other is LinkedFeature &&
      other.id == id &&
      other.name == name &&
      other.deleted == deleted;

  @override
  int get hashCode => Object.hash(id, name, deleted);

  @override
  String toString() => 'LinkedFeature($id, "$name", deleted: $deleted)';
}

/// [features] sorted by name ignoring case, then by name, then by id, so
/// the order is the same on every phone.
List<LinkedFeature> sortLinkedFeatures(Iterable<LinkedFeature> features) =>
    [...features]..sort(compareFeatureNames);

/// Orders features by name ignoring case, then by name, then by id.
int compareFeatureNames(LinkedFeature a, LinkedFeature b) {
  final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
  if (byName != 0) return byName;
  final exact = a.name.compareTo(b.name);
  return exact != 0 ? exact : a.id.compareTo(b.id);
}

/// Section 1's "Linked features": "Feeder 4"; "Feeder 1 and Feeder 2";
/// "Feeder 1, Feeder 2 and 4 more", sorted by name ignoring case, a deleted
/// one with " (deleted)". Null when there are none (the form then reads
/// "None").
String? linkedFeaturesText(Iterable<LinkedFeature> features) {
  final sorted = sortLinkedFeatures(features);
  return switch (sorted) {
    [] => null,
    [final one] => one.label,
    [final a, final b] => '${a.label} and ${b.label}',
    [final a, final b, ...final rest] =>
      '${a.label}, ${b.label} and ${rest.length} more',
  };
}

/// The sheet's second line (S03-10 AC1, O10): "Feeder · Supplemental food",
/// or "Gate · No activity".
String featureKindLine(MapFeatureType type, Activity? activity) =>
    '${type.label} · ${activity?.label ?? noActivityLabel}';

/// Section 1's "No activity" (O10).
const noActivityLabel = 'No activity';

/// What the sheet says about a feature's shape (S03-10 AC1).
final class FeatureMeasure {
  const FeatureMeasure(this.text, {this.problem});

  /// "12.4 acres", "3.18 miles", "30.75102, -98.67541", "Can't be
  /// measured" or "Shape can't be shown in this version".
  final String text;

  /// Why an area can't be measured (S03-6 AC4), shown below [text] as
  /// advice; null otherwise.
  final String? problem;

  /// [problem] as advice: a caution Recommendation with no link (M11,
  /// O12). Never a block.
  Advice? get advice => switch (problem) {
    final problem? => Advice.recommendation(problem),
    null => null,
  };
}

/// The measurement the sheet shows for [feature] (S03-10 AC1): an area's
/// acreage, or "Can't be measured" with `areaProblem`'s message; a line's
/// length; a point's coordinates; and for a shape this version can't read,
/// "Shape can't be shown in this version" (D16).
FeatureMeasure featureMeasure(MapFeatureInfo feature) =>
    switch (feature.geometry) {
      null => const FeatureMeasure(unreadableShapeLabel),
      PointGeometry(:final point) => FeatureMeasure(formatCoordinates(point)),
      final LineGeometry line => FeatureMeasure(
        lengthLabel(lengthMeters(line)),
      ),
      final AreaGeometry area => switch (areaProblem(area)) {
        final problem? => FeatureMeasure(cantBeMeasuredLabel, problem: problem),
        null => FeatureMeasure(acresLabel(areaAcres(area))),
      },
    };

/// The sheet's practice line (S03-10 AC1, AC3).
final class FeaturePracticeLine {
  const FeaturePracticeLine(this.description, {required this.inCurrentPlan});

  /// The practice's description: the current plan's, or the latest
  /// version's that has it.
  final String description;

  /// False when the plan for today's year doesn't have the practice, so
  /// the sheet adds "Not in the current plan".
  final bool inCurrentPlan;
}

/// The practice line for [practiceKey] (S03-10 AC1, AC3), or null with no
/// practice ("No practice"). The current plan is the version in effect on
/// [today], with the practices that apply in [today]'s year, as the feature
/// form lists them (S03-9 AC5). A practice it doesn't have is named from the
/// latest version that has it, and marked not in the current plan.
FeaturePracticeLine? featurePracticeLine({
  required String? practiceKey,
  required PropertyPlans plans,
  required DateTime today,
}) {
  if (practiceKey == null) return null;
  final current = plans.forYear(today.year, today)?.practice(practiceKey);
  if (current != null) {
    return FeaturePracticeLine(current.description, inCurrentPlan: true);
  }
  return FeaturePracticeLine(
    plans.latestPractice(practiceKey)?.description ??
        unknownFeaturePracticeTitle,
    inCurrentPlan: false,
  );
}

/// The practice "Log work here" opens the form for (S03-10 AC7):
/// [practiceKey] when the plan for [today]'s year has it, else null, and
/// "Pick a practice" opens instead.
String? logWorkPracticeKey({
  required String? practiceKey,
  required PropertyPlans plans,
  required DateTime today,
}) {
  if (practiceKey == null) return null;
  return plans.forYear(today.year, today)?.practice(practiceKey) == null
      ? null
      : practiceKey;
}

/// Where a feature an entry or a photo names was over time (S05-7 AC6;
/// D37; map history design 6.3, "An entry's place"): a live feature's
/// placements ([featureHistory], which reads a feature with no live rows as
/// its [defaultPlacementFor]); a [deleted] one as one place from the
/// beginning holding its stored shape, whatever rows it has (QA
/// observations 16 and 30). So "Feeder 4 (deleted)" is never "not there".
PlaceHistory linkedFeatureHistory(
  MapFeatureInfo feature, {
  required bool deleted,
}) => deleted
    ? PlaceHistory(const [], whenEmpty: defaultPlacementFor(feature))
    : featureHistory(feature);

/// Whether a feature with [history] was on the map on [date], as an entry
/// reads it (S05-7 AC2, AC3). A history with no row at all (a feature with
/// no rows and no stored shape, which only a test or a broken row makes)
/// says nothing about the date and reads as there, so no advice states
/// what isn't known.
bool linkedFeatureThereOn(PlaceHistory history, DateTime date) =>
    history.isEmpty || history.onDate(date) != null;

/// A feature an entry names, and whether it is deleted.
typedef NamedFeature = ({MapFeatureInfo info, bool deleted});

/// The advice on an entry dated [date] for each of [named] that wasn't on
/// the map that day (S05-7 AC3; design 6.3, "Advice"): "Feeder 4 wasn't
/// on the map on Mar 3, 2021. The entry keeps it.", by name ignoring case.
/// A deleted feature, and a live one with no rows, never has it (AC6).
/// Advice never blocks the save (O18).
List<Advice> entryFeaturesAdvice(
  Iterable<NamedFeature> named, {
  required DateTime date,
}) {
  final sorted = [...named]
    ..sort(
      (a, b) => compareFeatureNames(
        LinkedFeature(id: a.info.id, name: a.info.name),
        LinkedFeature(id: b.info.id, name: b.info.name),
      ),
    );
  return [
    for (final feature in sorted)
      if (linkedFeatureHistory(feature.info, deleted: feature.deleted)
          case final history when !history.isEmpty)
        ?entryNotThereAdvice(
          featureName: feature.info.name,
          entryDate: date,
          history: history,
        ),
  ];
}

/// The location picker's groups (S03-10 AC8, S05-7 AC2), each sorted by
/// name ignoring case: the features there on the entry's date [under] the
/// entry's activity, then the rest of them as [other] (features with no
/// activity included); the features not there that day as [notThere]
/// ("Not there on that date"), still choosable; and [deleted] features the
/// entry is already linked to.
typedef PickerGroups = ({
  List<MapFeatureInfo> under,
  List<MapFeatureInfo> other,
  List<MapFeatureInfo> notThere,
  List<MapFeatureInfo> deleted,
});

/// Splits [live] features and the [deletedLinked] ones into the picker's
/// groups for an entry under [activity] dated [date] (S03-10 AC8, S05-7
/// AC2). A live feature is there when it was on the map on [date]
/// ([linkedFeatureThereOn]); a deleted one is never "not there" (AC6).
PickerGroups pickerGroups({
  required Activity activity,
  required DateTime date,
  required Iterable<MapFeatureInfo> live,
  Iterable<MapFeatureInfo> deletedLinked = const [],
}) {
  int byName(MapFeatureInfo a, MapFeatureInfo b) => compareFeatureNames(
    LinkedFeature(id: a.id, name: a.name),
    LinkedFeature(id: b.id, name: b.name),
  );
  final there = <MapFeatureInfo>[];
  final notThere = <MapFeatureInfo>[];
  for (final f in live) {
    final history = linkedFeatureHistory(f, deleted: false);
    (linkedFeatureThereOn(history, date) ? there : notThere).add(f);
  }
  return (
    under: [
      for (final f in there)
        if (f.activity == activity) f,
    ]..sort(byName),
    other: [
      for (final f in there)
        if (f.activity != activity) f,
    ]..sort(byName),
    notThere: notThere..sort(byName),
    deleted: [...deletedLinked]..sort(byName),
  );
}

/// The delete dialog's message (S03-10 AC6): "It will be removed from the
/// map.", and "Its 3 log entries are kept." when it has linked entries.
String deleteFeatureMessage(int linkedEntries) {
  const removed = 'It will be removed from the map.';
  return switch (linkedEntries) {
    <= 0 => removed,
    1 => '$removed Its 1 log entry is kept.',
    final n => '$removed Its $n log entries are kept.',
  };
}

/// The point a "Move" saves, as the dialog names it (S03-10 AC5).
String moveFeatureTitle(String name) => 'Move $name here?';

/// "Edit shape"'s Save box, its title (S05-4 AC3; design 6.11): "Save the
/// new shape of Food plot 2?"
String saveShapeTitle(String name) => 'Save the new shape of $name?';

/// The question asked before a map tool's unsaved work is dropped because
/// another property is about to become current, or the view shown is
/// about to change (S05-20 AC1, AC9; D43): its title, by tool, naming the
/// property the tool runs on. Its text and buttons are the forms' own
/// (`DiscardTexts`).
abstract final class ToolDiscardTexts {
  /// A drawing: "Discard your drawing on Home Ranch?"
  static String drawing(String property) =>
      'Discard your drawing on $property?';

  /// "Move": "Discard the move of Feeder 4 on Home Ranch?"
  static String move(String feature, String property) =>
      'Discard the move of $feature on $property?';

  /// A feature's "Edit shape": "Discard changes to the shape of Food plot 2
  /// on Home Ranch?"
  static String shape(String feature, String property) =>
      'Discard changes to the shape of $feature on $property?';

  /// The boundary's "Edit shape": "Discard changes to the property
  /// boundary on Home Ranch?"
  static String boundary(String property) =>
      'Discard changes to the property boundary on $property?';
}

/// The warning in "Move Feeder 4 here?" for a fix less accurate than 100 ft
/// (S03-10 AC5, D03-151), or null: "Your position is only accurate to about
/// 160 ft. Drag the point to place it exactly, or move it here anyway."
/// S03-9 AC2's wording asks for a long-press, which does nothing while a
/// point is moved, and says "save" where the button says "Move". Null also
/// for an accuracy that isn't shown ([shownAccuracyMeters], S04-37).
String? moveRoughPositionWarning(double? meters) {
  final shown = shownAccuracyMeters(meters);
  return shown != null && shown > roughPositionMeters
      ? 'Your position is only accurate to about ${accuracyFeet(shown)} ft. '
            'Drag the point to place it exactly, or move it here anyway.'
      : null;
}

/// The delete dialog's title (S03-10 AC6).
String deleteFeatureTitle(String name) => 'Delete $name?';

/// The texts of "Remove" and "It's back" (S05-5 on today's map, S05-14 on
/// a past year and on a date; MAP-16, D38, O49 questions 5 and 6, Q202;
/// `sprint-05.md`, "Texts and labels"; design 6.1 and 6.11). "Delete" then
/// opens today's "Delete Feeder 4?" dialog, [deleteFeatureTitle] and
/// [deleteFeatureMessage], unchanged (design 6.1, "Delete" still asks
/// twice). A past year's box is titled "Change the 2023 map?"
/// (`ChangeBoxTexts.pastYearTitle`); its answers' second lines are
/// `notThereYetSecondLine` and `noLongerThereSecondLine` (S05-14 AC8),
/// which the boundary's past year box shares.
abstract final class RemoveTexts {
  /// The feature sheet's button, replacing "Delete" (S05-5 AC1).
  static const remove = 'Remove';

  /// "Remove"'s box, its title: "Remove Feeder 4?"
  static String title(String name) => 'Remove $name?';

  /// The box's first answer.
  static const noLongerThere = 'No longer there';

  /// The line under "No longer there": "From today. It stays on earlier
  /// years' maps with its entries and photos." After "Change date",
  /// "today" reads as the date chosen, as under "It moved": "From Nov 20,
  /// 2026. It stays on …".
  static String noLongerThereLine(DateTime date, {required DateTime today}) =>
      'From ${_fromDay(date, today)}. It stays on earlier years\' maps with '
      'its entries and photos.';

  /// "No longer there" on a past year, its first line (S05-14 AC1): "It
  /// was taken down on Jan 1, 2023.", with the date chosen.
  static String takenDownLine(DateTime date) =>
      'It was taken down on ${formatDate(calendarDate(date))}.';

  /// A past year's first answer (S05-14 AC1, Q202).
  static const notThereYet = "It wasn't there yet";

  /// Its first line: "It was put in on Jan 1, 2024.", with the date chosen.
  static String notThereYetLine(DateTime date) =>
      'It was put in on ${formatDate(calendarDate(date))}.';

  // Its second line is `notThereYetSecondLine` (`placement_texts.dart`),
  // the boundary's "No boundary yet"'s too.

  /// The box's second answer, which opens today's dialog.
  static const delete = 'Delete';

  /// The line under "Delete" (design 6.1: the dialog says what happens to
  /// the entries and photos).
  static const deleteLine = 'It was a mistake. It goes from every year.';

  /// The removed feature's button, beside "Removed Jun 2, 2026" (S05-5
  /// AC5).
  static const itsBack = "It's back";

  /// "It's back"'s box, its title: "Put Feeder 4 back on the map?"
  static String backTitle(String name) => 'Put $name back on the map?';

  /// Its one line: "From today. Earlier dates don't change."; after
  /// "Change date", "From Nov 20, 2026. Earlier dates don't change."
  static String backLine(DateTime date, {required DateTime today}) =>
      "From ${_fromDay(date, today)}. Earlier dates don't change.";

  /// Its button.
  static const putItBack = 'Put it back';

  /// The message after "No longer there", in any view: "Feeder 4 is off
  /// the map from Jan 1, 2023."
  static String offTheMap(String name, DateTime date) =>
      '$name is off the map from ${formatDate(calendarDate(date))}.';

  /// The message after "It wasn't there yet" (S05-14 AC2): "Feeder 4 is on
  /// the map from Jan 1, 2024."
  static String onTheMapFrom(String name, DateTime date) =>
      '$name is on the map from ${formatDate(calendarDate(date))}.';

  /// The message after "It's back": "Feeder 4 is back from Dec 5, 2026."
  static String isBack(String name, DateTime date) =>
      '$name is back from ${formatDate(calendarDate(date))}.';

  /// "today" when [date] is [today]'s calendar date, else the date.
  static String _fromDay(DateTime date, DateTime today) =>
      calendarDate(date) == calendarDate(today)
      ? 'today'
      : formatDate(calendarDate(date));
}
