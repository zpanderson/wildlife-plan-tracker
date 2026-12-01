/// The feature form's rules (S03-9): a GPS point's accuracy line and its
/// warning, and the practices the form's "Practice" field offers.
library;

import '../activity.dart';
import '../dashboard.dart';
import '../formatting.dart';
import '../plan_rules.dart';
import 'geometry.dart';
import 'logged_site.dart';

/// Worse than this, a GPS point gets a warning (S03-9 AC2): 100 ft, the
/// same threshold as "Logged on site" (Q75).
const roughPositionMetres = onSiteAccuracyMetres;

/// [metres] in whole feet with the number format: 8 gives "26".
String accuracyFeet(double metres) =>
    formatNumber((metres * feetPerMetre).round());

/// Section 1's Position accuracy: "Accurate to about 26 ft".
String accuracyLabel(double metres) =>
    'Accurate to about ${accuracyFeet(metres)} ft';

/// The warning for a GPS point accurate to worse than 100 ft (S03-9 AC2),
/// or null. It never blocks saving.
String? roughPositionWarning(double metres) => metres > roughPositionMetres
    ? 'Your position is only accurate to about ${accuracyFeet(metres)} ft. '
          'Long-press the map to place the point exactly, or save it here '
          'anyway.'
    : null;

/// The form's name for a feature's stored practice that no saved version
/// has (a row from another phone, for instance).
const unknownFeaturePracticeTitle = 'A practice no longer in any plan';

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
