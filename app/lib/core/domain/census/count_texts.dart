/// A spotlight count's words on its form and its Entry screen (S07-8;
/// design 6.1, "The count's form"; the backlog's "Texts and labels"): the
/// fields' labels, the time, route and weather lines, and the route
/// picker's rows. Pure Dart: the form, the Entry screen and their tests
/// share one spelling.
library;

import '../formatting.dart' show formatTimeOfDay;
import 'census_kinds.dart' show runLengthMinutes;
import 'census_records.dart' show WindDirections;
import 'herd_figures.dart' show twoDecimalsText;
import 'route_rules.dart' show RunAcres;
import 'visible_acres.dart' show visibleAcresText;

abstract final class CountTexts {
  /// "Location on map" on a count (design 6.1).
  static const route = 'Route';

  /// The route picker's first row, and a count's route line with none.
  static const noRoute = 'No route';

  /// The route picker's title.
  static const chooseRoute = 'Route';

  /// A route picker's row with no measurement on the count's date.
  static const noVisibleAcres = 'No visible acres';

  /// The button beside "Acres per deer needs the route's visible acres."
  static const addVisibleAcres = 'Add visible acres';

  /// The count form's one line under a route with no visible acres, its
  /// link opening the route's "Visible acres" (S08-5, C7).
  static const noVisibleAcresYet = 'No visible acres yet.';
  static const addThem = 'Add them';

  /// A count's times, and the line under an end earlier than the start
  /// (O78).
  static const startTime = 'Start time';
  static const endTime = 'End time';
  static const endsAfterMidnight = 'Ends after midnight';

  /// The buttons that empty a time.
  static const clearStartTime = 'Clear start time';
  static const clearEndTime = 'Clear end time';

  /// A count's weather (the CSV's headers, design 6.8).
  static const weather = 'Weather';

  /// The count form's fold of TPWD's counting rules (S08-5, C2).
  static const countingRules = 'Counting rules';
  static const temperature = 'Temperature (°F)';
  static const wind = 'Wind (mph)';
  static const windDirection = 'Wind direction';
  static const cloudCover = 'Cloud cover (%)';
  static const weatherNotes = 'Weather notes';

  /// "Wind direction" with none chosen.
  static const noWindDirection = 'None';
}

/// [word], a stored `wind_direction`, as "Wind direction" offers it (Q254):
/// the eight points as stored ("N", "NE", …), "Calm" and "Variable"; a word
/// this build doesn't know as stored (D16).
String windDirectionLabel(String word) => switch (word) {
  'calm' => 'Calm',
  'variable' => 'Variable',
  _ => word,
};

/// The ten words "Wind direction" offers, in order (Q254).
const windDirectionWords = WindDirections.all;

/// A length of time in minutes as shown: "2 h 10 min", "45 min", "7 h",
/// "0 min".
String durationText(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest min';
  if (rest == 0) return '$hours h';
  return '$hours h $rest min';
}

/// A count's times on its Entry screen (the backlog's "Texts and labels"):
/// "9:42 PM to 11:52 PM (2 h 10 min)"; after midnight, "10:40 PM to 12:50
/// AM (2 h 10 min)" (O78); with only a start, "Started 9:42 PM"; with only
/// an end, "Ended 11:52 PM"; null with neither.
String? countTimeLine(int? startMinute, int? endMinute) {
  final length = runLengthMinutes(startMinute, endMinute);
  if (startMinute != null && endMinute != null && length != null) {
    return '${formatTimeOfDay(startMinute)} to ${formatTimeOfDay(endMinute)} '
        '(${durationText(length)})';
  }
  if (startMinute != null) return 'Started ${formatTimeOfDay(startMinute)}';
  if (endMinute != null) return 'Ended ${formatTimeOfDay(endMinute)}';
  return null;
}

/// Whether an end at [endMinute] is earlier than the start at
/// [startMinute]: the count ended after midnight (O78). False unless both
/// are set.
bool endsAfterMidnight(int? startMinute, int? endMinute) =>
    startMinute != null && endMinute != null && endMinute < startMinute;

/// [miles] as shown: "7.70 miles"; null when there are none to show.
String? _milesText(double? miles) =>
    miles == null || !miles.isFinite || miles < 0
    ? null
    : '${twoDecimalsText(miles)} miles';

/// A count's route on its Entry screen: "North Loop · 7.70 miles", or the
/// name alone when the run has no miles (no measurement with miles, and no
/// line on the map that day).
String countRouteLine(String name, double? miles) =>
    switch (_milesText(miles)) {
      final text? => '$name · $text',
      null => name,
    };

/// A row of the route picker, and the form's "Route" (S07-8 AC3): "North
/// Loop · 7.70 miles · 420.00 visible acres", or "North Loop · 7.70 miles ·
/// No visible acres" with no visible acres on the count's date.
String routeChoiceText(String name, RunAcres acres) {
  final visible = acres.visibleAcres;
  return [
    name,
    ?_milesText(acres.miles),
    visible == null || !visible.isFinite || visible < 0
        ? CountTexts.noVisibleAcres
        : visibleAcresText(visible),
  ].join(' · ');
}

/// A count's weather on its Entry screen: "72 °F · Wind 8 mph S · Cloud
/// cover 20%", each part left out with its " · " when not recorded; null
/// when none is. The wind's direction is its stored word: a point ("S"),
/// "calm" or "variable", or a word this build doesn't know (D16).
String? countWeatherLine({
  int? temperatureF,
  int? windMph,
  String? windDirection,
  int? cloudCoverPct,
}) {
  final wind = [
    if (windMph != null) '$windMph mph',
    if (windDirection != null && windDirection.trim().isNotEmpty) windDirection,
  ];
  final parts = [
    if (temperatureF != null) '$temperatureF °F',
    if (wind.isNotEmpty) 'Wind ${wind.join(' ')}',
    if (cloudCoverPct != null) 'Cloud cover $cloudCoverPct%',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}
