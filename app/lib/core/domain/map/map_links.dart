/// What a Map route that names a feature opens (S05-12; MAP-5, MAP-17, D37;
/// map history design 6.1, "On a date" and "What an entry's link opens").
/// Pure: today's date is passed in, and nothing reads a clock (D2).
///
/// One rule, here alone, so an entry's "Location on map" (S05-7) and every
/// later link open the same way: the link adds only the date.
library;

import 'map_feature.dart';
import 'map_shown.dart';
import 'map_views.dart';
import 'placement.dart' show readWorkDate;
import 'placements.dart';

/// The date of a Map route ([text], `YYYY-MM-DD`; S05-12 AC1), or null
/// when there is none: no text, text that isn't a real date
/// (`2023-02-30`), or a date after [today], a calendar date. Never throws.
DateTime? readMapLinkDate(String? text, {required DateTime today}) {
  if (text == null) return null;
  final date = readWorkDate(text);
  if (date == null || date.isAfter(calendarDate(today))) return null;
  return date;
}

/// What a link to a feature opens (S05-12 AC2): the [place] the camera goes
/// to and the sheet shows, the [visit] the Map tab shows it in (null for
/// the saved view, with no card), and the date for "It wasn't on the map on
/// Mar 3, 2021." when the feature wasn't there on the link's date.
final class FeatureLinkOpening {
  const FeatureLinkOpening({required this.place, this.visit, this.notThereOn});

  /// The place shown: the camera goes to its shape. Null only for a
  /// feature that never had a place with a shape.
  final Place? place;

  /// The date the Map tab visits; null for the saved view.
  final MapOnDate? visit;

  /// The link's date, when the feature wasn't on the map that day.
  final DateTime? notThereOn;

  @override
  bool operator ==(Object other) =>
      other is FeatureLinkOpening &&
      other.place?.id == place?.id &&
      other.visit == visit &&
      other.notThereOn == notThereOn;

  @override
  int get hashCode => Object.hash(place?.id, visit, notThereOn);

  @override
  String toString() =>
      'FeatureLinkOpening(${place?.id}, visit: $visit, '
      'notThereOn: $notThereOn)';
}

/// What a link to [feature] (a live feature of the property) on [date]
/// opens, where [saved] is the view the Map tab shows with no visit:
/// today's map, or the year chosen in "Filters" (design 6.1, "What an
/// entry's link opens"; S05-12 AC2). [today] is today's calendar date.
///
/// - (a) It was there on [date], at the place [saved] has it: the saved
///   view, with no visit and no card.
/// - (b) It was there at another place, or [saved] hasn't it: a visit to
///   [date], at that day's place.
/// - (c) It wasn't there on [date]: its latest place with a shape, in the
///   saved view when [saved] has it at that place, else as a visit to that
///   place's last day ([today] for a place that holds until today); with
///   [FeatureLinkOpening.notThereOn].
///
/// With no [date] (a route without one, or one that reads as none: S05-12
/// AC1), the saved view when it has the feature, as (a); else as (c), at
/// its latest place with a shape, with no [FeatureLinkOpening.notThereOn],
/// since there is no date to name (S05-27 AC1; QA observation 40). So a
/// sheet only ever opens over a view that has its feature (design 6.1). A
/// feature with no place with a shape opens in the saved view at no place
/// (S05-12's reading 8). A deleted feature, or another property's, opens
/// nothing: the caller has no live feature to pass.
FeatureLinkOpening featureLinkOpens(
  MapFeatureInfo feature, {
  required DateTime? date,
  required MapShown saved,
  required DateTime today,
}) {
  final history = featureHistory(feature);
  final inSaved = history.shownIn(saved);
  final day = date == null ? null : calendarDate(date);
  if (day == null) {
    // (a) with no date: the saved view has it.
    if (inSaved != null) return FeatureLinkOpening(place: inSaved);
  } else if (history.onDate(day) case final thatDay?) {
    if (inSaved?.id == thatDay.id) return FeatureLinkOpening(place: thatDay);
    return FeatureLinkOpening(place: thatDay, visit: MapOnDate(day));
  }
  // (c): not there on the date, or no date and not in the saved view.
  final latest = lastStood(history);
  if (latest == null || inSaved?.id == latest.id) {
    return FeatureLinkOpening(place: latest ?? inSaved, notThereOn: day);
  }
  return FeatureLinkOpening(
    place: latest,
    visit: MapOnDate(latest.lastDay ?? calendarDate(today)),
    notThereOn: day,
  );
}

/// What "Show" on a row of "Where it's been" opens for [place] (S05-6 AC1;
/// design 6.1, "Where it's been"): the same step as a link (S05-12), with
/// the place named. [onScreen] is the view the Map tab shows now (a visit
/// included), [saved] the view it shows with no visit, [today] today's
/// calendar date. [place] is one with a shape (a row with "Show").
///
/// - The view on screen has the feature at [place]: that view, a visit
///   kept, so nothing else changes.
/// - Else the saved view has it there: the saved view, a visit ended. For
///   the current place on today's map that is today's map, with no visit
///   and no card (Q211).
/// - Else a visit to [place]'s last day ([today] for a place that holds
///   until today, when the saved year is a past one).
///
/// "Fix position", "Fix the outline" (AC4) and "Add an earlier place"
/// (AC2) show their place the same way before their tool starts.
FeatureLinkOpening placeShowOpens(
  Place place, {
  required MapShown onScreen,
  required MapShown saved,
  required DateTime today,
}) {
  final history = place.history;
  if (history.shownIn(onScreen)?.id == place.id) {
    return FeatureLinkOpening(
      place: place,
      visit: onScreen is MapOnDate ? onScreen : null,
    );
  }
  if (history.shownIn(saved)?.id == place.id) {
    return FeatureLinkOpening(place: place);
  }
  return FeatureLinkOpening(
    place: place,
    visit: MapOnDate(place.lastDay ?? calendarDate(today)),
  );
}
