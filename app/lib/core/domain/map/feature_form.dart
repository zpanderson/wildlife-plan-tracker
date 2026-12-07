/// The feature form's rules (S03-9): a GPS point's accuracy line and its
/// warning, the practices the form's "Practice" field offers, and the past
/// year its route names (S05-11).
library;

import '../activity.dart';
import '../dashboard.dart';
import '../formatting.dart';
import '../plan_rules.dart';
import 'geometry.dart';
import 'logged_site.dart';

/// Worse than this, a GPS point gets a warning (S03-9 AC2): 100 ft, the
/// same threshold as "Logged on site" (Q75).
const roughPositionMeters = onSiteAccuracyMeters;

/// The largest accuracy shown, in meters (100 km; S04-30 AC3, D04-9,
/// S04-37). No phone reports a larger one, and larger values overflow the
/// feet [accuracyFeet] shows: 1e308 m throws, 1e300 m shows a 19-digit
/// number.
const maxReadAccuracyMeters = 100000.0;

/// An accuracy as it may be shown (S04-37 AC1): [meters] when it is finite,
/// 0 or more and at most [maxReadAccuracyMeters], else null (none, `NaN`,
/// an infinity, a negative number or one over the limit). Null shows as a
/// fix with no accuracy does (S03-9's choice 3). Only what is shown
/// changes: a stored accuracy keeps its value, and a status worked out
/// from it (Logged on site) still reads the stored value.
double? shownAccuracyMeters(double? meters) =>
    meters == null ||
        !meters.isFinite ||
        meters < 0 ||
        meters > maxReadAccuracyMeters
    ? null
    : meters;

/// The new-feature route's `accuracy` (S04-30 AC3): a finite number from 0
/// to [maxReadAccuracyMeters], in meters ([shownAccuracyMeters]). Anything
/// else (none, text, `NaN`, `Infinity`, `-Infinity`, a negative number or
/// one over the limit, from a hand-made link) is null, as a fix with no
/// accuracy is (S03-9's choice 3).
double? readAccuracyMeters(String? text) =>
    shownAccuracyMeters(double.tryParse(text ?? ''));

/// The feature form routes' `year` (S05-11 AC6; design 6.10): the past
/// year in view when "Add" or "Edit" opened the form. Only a past year the
/// Map tab can show counts: four digits, as a saved filter's year reads
/// (`MapFilter.fromJson`), before [today]'s year. Anything else (none,
/// text, a sign, a fraction, the current year or a later one, from a
/// hand-made link) is null, and the form is today's, as S04-30 reads a bad
/// `accuracy`.
int? readFormYear(String? text, {required DateTime today}) {
  if (text == null || !_fourDigits.hasMatch(text)) return null;
  final year = int.parse(text);
  return year >= 1000 && year < today.year ? year : null;
}

final _fourDigits = RegExp(r'^[0-9]{4}$');

/// [meters] in whole feet with the number format: 8 gives "26". Only for an
/// accuracy [shownAccuracyMeters] keeps: the texts below, Move's warning,
/// an entry's "Logged on site" line and a photo's location line pass
/// theirs through it first (S04-37; a test lists every caller).
String accuracyFeet(double meters) =>
    formatNumber((meters * feetPerMeter).round());

/// Section 1's Position accuracy: "Accurate to about 26 ft", or null for an
/// accuracy that isn't shown ([shownAccuracyMeters], S04-37).
String? accuracyLabel(double? meters) {
  final shown = shownAccuracyMeters(meters);
  return shown == null ? null : 'Accurate to about ${accuracyFeet(shown)} ft';
}

/// The warning for a GPS point accurate to worse than 100 ft (S03-9 AC2),
/// or null, also for an accuracy that isn't shown (S04-37). It never
/// blocks saving.
String? roughPositionWarning(double? meters) {
  final shown = shownAccuracyMeters(meters);
  return shown != null && shown > roughPositionMeters
      ? 'Your position is only accurate to about ${accuracyFeet(shown)} ft. '
            'Long-press the map to place the point exactly, or save it here '
            'anyway.'
      : null;
}

/// The warning under the drawing bar for a point from "Add my position"
/// less accurate than 100 ft (S04-30 AC4), or null, also for an accuracy
/// that isn't shown (S04-37). Nothing is saved while drawing, so it
/// doesn't speak of saving as [roughPositionWarning] does. It never
/// blocks: the point is added.
String? drawingRoughPositionWarning(double? meters) {
  final shown = shownAccuracyMeters(meters);
  return shown != null && shown > roughPositionMeters
      ? 'Your position is only accurate to about ${accuracyFeet(shown)} ft. '
            'Tap the map or use "Add point" to place this point exactly, or '
            'keep it.'
      : null;
}

/// The form's name for a feature's stored practice that no saved version
/// has (a row from another phone, for instance).
const unknownFeaturePracticeTitle = 'A practice no longer in any plan';

/// The activities the feature form's Activity list offers (S04-7, O26): the
/// plan's first, then the others behind "Show all activities".
final class FeatureActivityChoices {
  FeatureActivityChoices({
    required List<Activity> planned,
    required this.hasPlan,
    this.outsidePlan,
  }) : planned = List.unmodifiable(planned),
       listed = List.unmodifiable([
         for (final activity in Activity.values)
           if (planned.contains(activity) || activity == outsidePlan) activity,
       ]),
       others = List.unmodifiable([
         for (final activity in Activity.values)
           if (!planned.contains(activity) && activity != outsidePlan) activity,
       ]);

  /// The activities of this year's plan: those of its practices that apply
  /// this year, each once, in the activities' order. Empty with no plan.
  final List<Activity> planned;

  /// Whether a plan is in effect today with a practice that applies this
  /// year. Without one, the list offers every activity and no button.
  final bool hasPlan;

  /// The selected activity when it isn't in this year's plan (an edited
  /// feature's stored activity, or the one a type presets), else null.
  /// Never set without a plan.
  final Activity? outsidePlan;

  /// What the list shows first: [planned], with [outsidePlan], in the
  /// activities' order.
  final List<Activity> listed;

  /// The rest, in the activities' order: behind "Show all activities" when
  /// there is a plan.
  final List<Activity> others;

  /// Whether "Show all activities" is offered: a plan that doesn't cover
  /// every activity.
  bool get offersShowAll => hasPlan && others.isNotEmpty;
}

/// The Activity list's label for [activity] outside this year's plan
/// (S04-7 AC4): "Supplemental food (not in this year's plan)". Advice by
/// wording only; it never blocks a save (NFR-15, O18).
String outsidePlanActivityLabel(Activity activity) =>
    "${activity.label} (not in this year's plan)";

/// The activities the feature form offers (S04-7 AC1, O26), read from the
/// plan [featurePracticeChoices] reads: `plans.forYear(today.year, today)`,
/// the version in effect on [today] and its practices that apply this
/// year. [selected] is the form's current activity: when it isn't in that
/// plan, it is listed with the plan's and marked as outside it.
FeatureActivityChoices featureActivityChoices(
  PropertyPlans plans,
  DateTime today, {
  required Activity? selected,
}) {
  final practices = plans.forYear(today.year, today)?.practices ?? const [];
  final covered = {for (final practice in practices) practice.activity};
  final planned = [
    for (final activity in Activity.values)
      if (covered.contains(activity)) activity,
  ];
  final hasPlan = planned.isNotEmpty;
  return FeatureActivityChoices(
    planned: planned,
    hasPlan: hasPlan,
    outsidePlan: hasPlan && selected != null && !covered.contains(selected)
        ? selected
        : null,
  );
}

/// The practices the feature form offers under [activity] (S03-9 AC5): those
/// of the version in effect on [today] that apply in [today]'s year and sit
/// under [activity], in plan order. None with no activity (O10) or no plan
/// in effect.
List<PlannedPracticeInfo> featurePracticeChoices(
  PropertyPlans plans,
  Activity? activity,
  DateTime today,
) {
  if (activity == null) return const [];
  final plan = plans.forYear(today.year, today);
  if (plan == null) return const [];
  return [
    for (final practice in plan.practices)
      if (practice.activity == activity) practice,
  ];
}
