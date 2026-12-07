/// The validations and advice of a change to a place (S05-13 AC6 and AC7;
/// NFR-15, D11, D38, O18; map history design 6.3, "Validations" and
/// "Advice", and 6.11). Validations block, and the forms and the
/// repositories call the same functions (D11). Advice never blocks.
library;

import '../advice.dart';
import '../entry_validation.dart' show futureDateMessage;
import '../formatting.dart';
import 'geometry.dart';
import 'placement.dart';
import 'placement_changes.dart';
import 'placements.dart';

/// Not a real date.
const chooseDateMessage = 'Choose a date';

/// "No longer there" or "Taken down on" with no date.
const chooseTakenDownMessage = 'Choose the date it was taken down';

/// "Taken down on" not after "On the property since".
const takenDownAfterSinceMessage = 'Choose a date after the day it was put in';

/// A shape of another kind than its feature's (the repository's refusal;
/// no screen can cause it).
const shapeDoesNotMatchMessage = "The shape doesn't match the feature";

/// Removing the last place with a shape (the repository's refusal; the
/// list doesn't offer it).
const onlyPlaceMessage =
    "The only place can't be removed. Delete the feature instead.";

/// A date outside its answer's limits, both ends named: "Choose a date
/// from Jan 1, 2024 to Mar 2, 2024". Limits with no first day end today,
/// so a date outside them is in the future: [futureDateMessage].
String dateOutsideLimitsMessage(DateLimits limits) {
  final first = limits.first;
  if (first == null) return futureDateMessage;
  return 'Choose a date from ${formatDate(first)} to '
      '${formatDate(limits.last)}';
}

/// A placement's date as written (`effective_from`, D2): [chooseDateMessage]
/// when [text] isn't a real date, [futureDateMessage] when it is after
/// [today]; null when it is valid. Null [text] is "from the beginning", and
/// valid.
String? workDateProblem(String? text, {required DateTime today}) {
  if (text == null) return null;
  final date = readWorkDate(text);
  if (date == null) return chooseDateMessage;
  return futureDateProblem(date, today: today);
}

/// [futureDateMessage] when [date] is after [today], else null.
String? futureDateProblem(DateTime date, {required DateTime today}) =>
    calendarDate(date).isAfter(calendarDate(today)) ? futureDateMessage : null;

/// An answer's date (S05-13 AC6): needed ([chooseTakenDownMessage] for "No
/// longer there", [chooseDateMessage] otherwise), not in the future, and
/// inside the [offer]'s limits ([dateOutsideLimitsMessage]). Null when it
/// is valid, or when [offer] has no date ("Fix position").
String? answerDateProblem(
  PlaceAnswer answer,
  Offered offer,
  DateTime? date, {
  required DateTime today,
}) {
  final limits = offer.limits;
  if (limits == null) return null;
  if (date == null) {
    return answer == PlaceAnswer.noLongerThere
        ? chooseTakenDownMessage
        : chooseDateMessage;
  }
  return futureDateProblem(date, today: today) ??
      (limits.contains(date) ? null : dateOutsideLimitsMessage(limits));
}

/// A row's new date from "Change date" (S05-6) or "On the property since"
/// (S05-5): any day up to today, or null for "from the beginning" (S05-13
/// AC6). A "not there" row needs a date ([chooseTakenDownMessage], as "No
/// longer there" does): with none it would say nothing and be ignored
/// (S05-2 AC6), so the feature would be back on the map and any rows it
/// replaced would count again (D05-3). Otherwise [futureDateProblem]; null
/// when it is valid.
String? placementDateProblem(
  Placement row,
  DateTime? date, {
  required DateTime today,
}) {
  if (date == null) return row.isNotThere ? chooseTakenDownMessage : null;
  return futureDateProblem(date, today: today);
}

/// "On the property since" (blank allowed) and, when "Still there today"
/// is off ([stillThere] false), "Taken down on" (S05-13 AC6): neither in
/// the future, "Taken down on" needed and after "since". The two fields'
/// errors; each null where valid. Both dates are read by their own fields
/// (D2), so a local date from a form is that day in any time zone (D05-2).
({String? since, String? takenDown}) whenThereProblems({
  required DateTime? since,
  required bool stillThere,
  required DateTime? takenDown,
  required DateTime today,
}) {
  final sinceProblem = since == null
      ? null
      : futureDateProblem(since, today: today);
  String? takenDownProblem;
  if (!stillThere) {
    if (takenDown == null) {
      takenDownProblem = chooseTakenDownMessage;
    } else {
      takenDownProblem =
          futureDateProblem(takenDown, today: today) ??
          (since != null &&
                  !calendarDate(takenDown).isAfter(calendarDate(since))
              ? takenDownAfterSinceMessage
              : null);
    }
  }
  return (since: sinceProblem, takenDown: takenDownProblem);
}

/// A placement's shape (S05-13 AC6): [shapeDoesNotMatchMessage] when it
/// isn't of the feature's [kind]; otherwise today's rules (S03-6 AC3 for a
/// line, AC4 for an area, and the point limit), with their messages. Null
/// when it is valid.
String? placementShapeProblem(Geometry shape, GeometryKind kind) {
  if (shape.kind != kind) return shapeDoesNotMatchMessage;
  return switch (shape) {
    PointGeometry() => null,
    LineGeometry(:final points) => validateLine(points),
    AreaGeometry() => areaPointCountProblem(shape) ?? areaProblem(shape),
  };
}

/// Removing the placement [id] of a feature's [live] placements (S05-13
/// AC6): [onlyPlaceMessage] when, without it, no row that counts has a
/// shape, else null. A replaced row (`PlaceHistory.replaced`) isn't a
/// place, so it doesn't count; one that would count once [id] is gone does
/// (QA observation 27, fixed in S05-9's batch).
String? removePlacementProblem(Iterable<Placement> live, String id) =>
    PlaceHistory([
      for (final row in live)
        if (row.id != id) row,
    ]).rows.any((row) => row.hasShape)
    ? null
    : onlyPlaceMessage;

/// Advice on an entry dated [entryDate] that names [featureName], when the
/// feature wasn't on the map that day by [history] (S05-13 AC7): "Feeder 4
/// wasn't on the map on Mar 3, 2021. The entry keeps it." Null when it
/// was.
Advice? entryNotThereAdvice({
  required String featureName,
  required DateTime entryDate,
  required PlaceHistory history,
}) {
  if (history.onDate(entryDate) != null) return null;
  return Advice.note(
    "$featureName wasn't on the map on ${formatDate(entryDate)}. "
    'The entry keeps it.',
  );
}

/// How many of [entryDates] fall on the side of [date] that [answer]
/// takes the feature off: before it for "It wasn't there yet", on or after
/// it for "No longer there"; 0 for any other answer.
int entriesOtherSide(
  PlaceAnswer answer,
  DateTime date,
  Iterable<DateTime> entryDates,
) {
  final day = calendarDate(date);
  return switch (answer) {
    PlaceAnswer.notThereYet =>
      entryDates.where((d) => calendarDate(d).isBefore(day)).length,
    PlaceAnswer.noLongerThere =>
      entryDates.where((d) => !calendarDate(d).isBefore(day)).length,
    _ => 0,
  };
}

/// Advice on a "No longer there" or "It wasn't there yet" [date] with
/// entries naming [featureName] on the other side of it (S05-13 AC7): "3
/// entries before Jan 1, 2024 name Feeder 4. They keep it.", "after" for
/// "No longer there". Null with none.
Advice? entriesOtherSideAdvice({
  required PlaceAnswer answer,
  required DateTime date,
  required String featureName,
  required Iterable<DateTime> entryDates,
}) {
  final count = entriesOtherSide(answer, date, entryDates);
  if (count == 0) return null;
  final side = answer == PlaceAnswer.notThereYet ? 'before' : 'after';
  final day = formatDate(date);
  return Advice.note(
    count == 1
        ? '1 entry $side $day names $featureName. The entry keeps it.'
        : '$count entries $side $day name $featureName. They keep it.',
  );
}

/// How many of [entryDates] are among [dates].
int entriesInDates(ChangedDates dates, Iterable<DateTime> entryDates) =>
    entryDates.where(dates.contains).length;

/// Advice under "It moved", "It moved later" and "Fix position" (and
/// "It changed", "It changed later", "Fix the outline"): how many entries
/// in the changed [dates] will show the feature at the new place (S05-13
/// AC7). "1 entry from these dates will show Feeder 4 here." / "3 entries
/// from these dates will show Feeder 4 here."; for a line or an area "…
/// will show Food plot 2 with this shape."; null with no entry.
Advice? entriesFollowAdvice({
  required String featureName,
  required GeometryKind kind,
  required ChangedDates dates,
  required Iterable<DateTime> entryDates,
}) {
  final count = entriesInDates(dates, entryDates);
  if (count == 0) return null;
  final entries = count == 1 ? '1 entry' : '$count entries';
  final shown = kind == GeometryKind.point
      ? '$featureName here'
      : '$featureName with this shape';
  return Advice.note('$entries from these dates will show $shown.');
}

/// Advice on a new [date] for the row [id] of [history] ("Change date" in
/// "Where it's been", or "On the property since" for the first place) that
/// passes or equals another row's date (S05-13 AC7): "Another place has
/// the same date. One of the two will show as replaced." when it equals
/// one; "That is before the place from Jun 14, 2022, so the order of
/// places changes." when it moves before a row that was before it (the
/// nearest row passed), and "That is after …" when it moves after one.
/// A "not there" row passed is named as the removal it is (S05-5 AC9, QA
/// observation 22): "That is after the removal on Jun 2, 2025, so the
/// order of places changes." Null [date] is "from the beginning". Null
/// when the order stays.
Advice? dateOrderAdvice({
  required PlaceHistory history,
  required String id,
  required DateTime? date,
}) {
  final rows = [...history.rows, ...history.replaced];
  final index = rows.indexWhere((row) => row.id == id);
  if (index < 0) return null;
  final old = placementDay(rows[index]);
  final day = date == null ? null : calendarDate(date);
  final others = [
    for (final row in rows)
      if (row.id != id) (day: placementDay(row), row: row),
  ];
  if (others.any((other) => other.day == day)) {
    return const Advice.note(
      'Another place has the same date. One of the two will show as '
      'replaced.',
    );
  }
  // Rows strictly between the old date and the new one are passed. A row
  // that counts comes before a replaced one of its date, so the row named
  // for a date is the one that counts there.
  final passed = [
    for (final other in others)
      if (_between(other.day, old, day)) (day: other.day!, row: other.row),
  ];
  if (passed.isEmpty) return null;
  final earlier = _before(day, old);
  var named = passed.first;
  for (final other in passed.skip(1)) {
    final further = earlier
        ? other.day.isBefore(named.day)
        : other.day.isAfter(named.day);
    if (further) named = other;
  }
  final what = named.row.isNotThere
      ? 'the removal on ${formatDate(named.day)}'
      : 'the place from ${formatDate(named.day)}';
  return Advice.note(
    'That is ${earlier ? 'before' : 'after'} $what, so the order of places '
    'changes.',
  );
}

/// Advice on a past year's "Add" whose dates keep the feature off [year]'s
/// map (S05-13 AC7): "With these dates it won't be on the 2023 map." Null
/// when it is on it.
Advice? addOffYearAdvice({
  required int year,
  required DateTime? since,
  required DateTime? takenDown,
  required DateTime today,
}) {
  final maps = addedDates(since: since, takenDown: takenDown, today: today);
  if (maps.maps.contains(year)) return null;
  return Advice.note("With these dates it won't be on the $year map.");
}

/// Whether [a] is before [b], null being the beginning.
bool _before(DateTime? a, DateTime? b) {
  if (a == b) return false;
  if (a == null) return true;
  if (b == null) return false;
  return a.isBefore(b);
}

/// Whether [x] is strictly between [a] and [b], in either order.
bool _between(DateTime? x, DateTime? a, DateTime? b) =>
    (_before(a, x) && _before(x, b)) || (_before(b, x) && _before(x, a));
