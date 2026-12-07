/// What a change to a place may do (S05-13; MAP-15 to MAP-18, D38, D40,
/// O49, O50, Q201 to Q203; map history design 6.1 and 6.3, "What a change
/// may do"): which answers are offered for the place shown, their dates and
/// limits, the dates each changes and the years' maps among them, and the
/// rows it leaves. The boxes and the writes (S05-9) call the same
/// functions. Today is passed in as a calendar date; nothing here reads a
/// clock (D2).
library;

import 'geojson.dart';
import 'geometry.dart';
import 'map_shown.dart';
import 'placements.dart';

/// The answers that change a place. Each is asked about the place a view
/// shows (D40). "Delete" (and the boundary's "Remove it from every year")
/// is always offered and is a soft delete with no dates (D38), so it isn't
/// here.
enum PlaceAnswer {
  /// "It moved" (a point), "It changed" (a line or an area), "The property
  /// changed" (the boundary): from a date on, on today's map.
  moved,

  /// "Fix position" or "Fix the outline": the place shown, every day of it.
  fix,

  /// "It moved later" or "It changed later", on a past year (Q201): the
  /// place shown up to the day before the move.
  movedLater,

  /// "It wasn't there yet" (Q202), or the boundary's "No boundary yet", on
  /// a past year: everything before the date.
  notThereYet,

  /// "No longer there", or the boundary's "No boundary from": from a date
  /// on.
  noLongerThere,

  /// "It's back": put back from a date on, at the place it last had.
  back,
}

/// The days an answer's date may take, both ends included. [first] is
/// null when there is no earliest day; [last] is then today.
final class DateLimits {
  const DateLimits(this.first, this.last);

  final DateTime? first;
  final DateTime last;

  /// Whether [date] is inside the limits.
  bool contains(DateTime date) {
    final day = calendarDate(date);
    final first = this.first;
    return (first == null || !day.isBefore(first)) && !day.isAfter(last);
  }

  @override
  bool operator ==(Object other) =>
      other is DateLimits && other.first == first && other.last == last;

  @override
  int get hashCode => Object.hash(first, last);

  @override
  String toString() => 'DateLimits($first, $last)';
}

/// Whether an answer is offered, and if so its date.
sealed class AnswerOffer {
  const AnswerOffer();

  bool get isOffered => this is Offered;
}

/// Offered. An answer with a date has its [defaultDate] and [limits]; one
/// without ("Fix position") has neither.
final class Offered extends AnswerOffer {
  const Offered({this.defaultDate, this.limits});

  final DateTime? defaultDate;
  final DateLimits? limits;

  @override
  bool operator ==(Object other) =>
      other is Offered &&
      other.defaultDate == defaultDate &&
      other.limits == limits;

  @override
  int get hashCode => Object.hash(defaultDate, limits);

  @override
  String toString() => 'Offered($defaultDate, $limits)';
}

/// Not offered, with [why] when the box gives a line for it (S05-13 AC3;
/// design 6.11, "When an answer isn't offered"), else null.
final class NotOffered extends AnswerOffer {
  const NotOffered([this.why]);

  final WhyNotOffered? why;

  @override
  bool operator ==(Object other) => other is NotOffered && other.why == why;

  @override
  int get hashCode => why.hashCode;

  @override
  String toString() => 'NotOffered($why)';
}

/// Why an answer isn't offered, for the one line that says so
/// (`whyNotOfferedLine`, `placement_texts.dart`).
enum WhyNotOfferedKind {
  /// "It moved later": "Feeder 4 was removed on Jun 2, 2023, so it didn't
  /// move after that." [WhyNotOffered.date] is the day it was removed.
  removedSoDidNotMoveAfter,

  /// "It wasn't there yet": "Feeder 4 was somewhere else before Jun 14,
  /// 2022, so it was already on the map." [WhyNotOffered.date] is the
  /// place shown's first day.
  somewhereElseBefore,

  /// "It wasn't there yet": "Feeder 4 was removed on Jun 2, 2023, so it
  /// was put in before that."
  removedSoPutInBefore,

  /// "No longer there": "Feeder 4 moved on Mar 3, 2024, so it was still
  /// there after 2023." [WhyNotOffered.year] is the year shown.
  movedSoStillThereAfter,

  /// "No longer there": "Feeder 4 is already marked removed from Jun 2,
  /// 2025."
  alreadyRemoved,

  /// "It moved later", "It wasn't there yet" and "No longer there" on a
  /// past year whose place shown ends on Dec 31 because the feature moved
  /// on Jan 1 after it (S05-10 AC12; QA observation 24): "Feeder 4 moved
  /// on Jan 1, 2024, so 2023 was its last year here." [WhyNotOffered.date]
  /// is the day of the move, [WhyNotOffered.year] the year shown.
  lastYearBeforeMove,

  /// "No longer there" (or the boundary's "No boundary from") when the
  /// place shown began today, so no day after its own date is left (S05-5
  /// AC10, S05-8 AC11; QA observation 56): "Feeder 4 has been here since
  /// today, so "No longer there" can be chosen from tomorrow."
  /// [WhyNotOffered.date] is today.
  beganToday,
}

/// A reason an answer isn't offered, with its date (and year).
final class WhyNotOffered {
  const WhyNotOffered(this.kind, this.date, {this.year});

  final WhyNotOfferedKind kind;
  final DateTime date;
  final int? year;

  @override
  bool operator ==(Object other) =>
      other is WhyNotOffered &&
      other.kind == kind &&
      other.date == date &&
      other.year == year;

  @override
  int get hashCode => Object.hash(kind, date, year);

  @override
  String toString() => 'WhyNotOffered(${kind.name}, $date, $year)';
}

/// The question a box asks: the [shown] place of [history] on [view], with
/// [today]'s calendar date and, for a feature, the day it was added
/// ([addedOn], a local calendar date, D2; null for the boundary).
final class PlaceQuestion {
  PlaceQuestion({
    required this.shown,
    required this.view,
    required DateTime today,
    DateTime? addedOn,
  }) : today = calendarDate(today),
       addedOn = addedOn == null ? null : calendarDate(addedOn);

  final Place shown;
  final MapShown view;
  final DateTime today;
  final DateTime? addedOn;

  PlaceHistory get history => shown.history;

  /// The year shown when [view] is a year before today's; else null.
  int? get pastYear => switch (view) {
    YearMap(:final year) when year < today.year => year,
    _ => null,
  };

  /// Whether [view] counts as today's map for a change: today's map, or
  /// the current year (or a later one) chosen in "Filters" (design 6.1).
  bool get isTodays => switch (view) {
    TodaysMap() => true,
    YearMap(:final year) => year >= today.year,
    _ => false,
  };
}

/// Whether a change of place on [q]'s view is a fix with nothing asked
/// (S05-13 AC4; O49, the plain case): on today's view, when the place shown
/// began today or the feature was added today.
bool changeIsPlainFix(PlaceQuestion q) =>
    q.isTodays && (q.shown.firstDay == q.today || q.addedOn == q.today);

/// "It moved" / "It changed" / "The property changed": on today's view,
/// with nothing after the place shown, outside the plain case. Its date is
/// after the place's own date, up to today; today by default.
AnswerOffer offerMoved(PlaceQuestion q) {
  if (!q.isTodays || q.shown.hasNext || changeIsPlainFix(q)) {
    return const NotOffered();
  }
  return _fromDate(_dayAfter(q.shown.firstDay), q.today, q.today);
}

/// "Fix position" / "Fix the outline": in every view, with no date, for a
/// place with a shape this version can read (S05-13 AC1, S05-25 AC2), which
/// every place a view draws has. A "not there" row or a shape it can't read
/// (D16) has nothing to fix (design 6.1, "Where it's been"; D40), and no
/// screen shows such a row with its tools (S05-6 AC5), so it has no line.
AnswerOffer offerFix(PlaceQuestion q) =>
    q.shown.isDrawn ? const Offered() : const NotOffered();

/// "It moved later" / "It changed later" (Q201): on a past year, when the
/// place shown runs past Dec 31 of it. Its date is from Jan 1 of the next
/// year to the place's last day, or today; Jan 1 of the next year by
/// default. Not offered, with a line, when the place was removed in the
/// year, or when it moved on Jan 1 after it, so that it ends on Dec 31
/// (S05-10 AC12, [WhyNotOfferedKind.lastYearBeforeMove]).
AnswerOffer offerMovedLater(PlaceQuestion q) {
  final year = q.pastYear;
  if (year == null) return const NotOffered();
  if (!_runsPast(q.shown, year)) return _endsInTheYear(q, year);
  return _afterTheYear(q, year);
}

/// "It wasn't there yet" / "No boundary yet" (Q202): on a past year, when
/// the place shown is the first and runs past Dec 31 of it. Its date has
/// the limits of [offerMovedLater].
AnswerOffer offerNotThereYet(PlaceQuestion q) {
  final year = q.pastYear;
  if (year == null) return const NotOffered();
  if (!q.shown.isFirst) {
    return _notOffered(WhyNotOfferedKind.somewhereElseBefore, q.shown.firstDay);
  }
  if (!_runsPast(q.shown, year)) {
    return _endsInTheYear(
      q,
      year,
      removed: WhyNotOfferedKind.removedSoPutInBefore,
    );
  }
  return _afterTheYear(q, year);
}

/// "No longer there" / "No boundary from": when nothing comes after the
/// place shown. Its date is after the place's own date, up to today; on a
/// past year it starts at Jan 1 of that year, or the day after the place
/// began if that is later (design 6.1), which is also its default; today
/// by default elsewhere. Not offered, with a line, when the place shown
/// began today, since no day is left ([WhyNotOfferedKind.beganToday]).
AnswerOffer offerNoLongerThere(PlaceQuestion q) {
  final next = q.shown.next;
  final year = q.pastYear;
  if (next != null) {
    if (next.isNotThere) {
      return _notOffered(WhyNotOfferedKind.alreadyRemoved, q.shown.nextDay);
    }
    // Only a past year names the year in its line (S05-13's reading 7).
    if (year == null) return const NotOffered();
    // A move on Jan 1 after the year ends the place on Dec 31: it wasn't
    // still there after the year, and the line says 2023 was its last year
    // there (S05-10 AC12).
    if (!_runsPast(q.shown, year)) return _endsInTheYear(q, year);
    return _notOffered(
      WhyNotOfferedKind.movedSoStillThereAfter,
      q.shown.nextDay,
      year: year,
    );
  }
  var first = _dayAfter(q.shown.firstDay);
  if (year != null) {
    final january = DateTime.utc(year);
    if (first == null || first.isBefore(january)) first = january;
    return _fromDate(first, q.today, first);
  }
  if (q.shown.firstDay == q.today) {
    return _notOffered(WhyNotOfferedKind.beganToday, q.today);
  }
  return _fromDate(first, q.today, q.today);
}

/// "It's back", in any view: when the place shown is followed by "not
/// there" and nothing else. Its date is after the "not there" date, up to
/// today; today by default.
AnswerOffer offerBack(PlaceQuestion q) {
  if (!q.shown.followedOnlyByNotThere) return const NotOffered();
  return _fromDate(_dayAfter(q.shown.removedOn), q.today, q.today);
}

/// [answer]'s offer: [offerMoved], [offerFix] and so on.
AnswerOffer offerFor(PlaceAnswer answer, PlaceQuestion q) => switch (answer) {
  PlaceAnswer.moved => offerMoved(q),
  PlaceAnswer.fix => offerFix(q),
  PlaceAnswer.movedLater => offerMovedLater(q),
  PlaceAnswer.notThereYet => offerNotThereYet(q),
  PlaceAnswer.noLongerThere => offerNoLongerThere(q),
  PlaceAnswer.back => offerBack(q),
};

/// A past year's "Add" for a feature (Q203): the form's "When was it
/// there?" dates.
final class PastYearAdd {
  PastYearAdd(this.year, DateTime today) : today = calendarDate(today);

  /// The year shown.
  final int year;

  final DateTime today;

  /// "On the property since": Jan 1 of the year.
  DateTime get sinceDefault => DateTime.utc(year);

  /// "On the property since": any day up to today, or blank.
  DateLimits get sinceLimits => DateLimits(null, today);

  /// "Taken down on", once "Still there today" is turned off: Jan 1 of the
  /// next year.
  DateTime get takenDownDefault => DateTime.utc(year + 1);

  /// "Taken down on": after [since] (any day when it is blank), up to
  /// today.
  DateLimits takenDownLimits(DateTime? since) =>
      DateLimits(_dayAfter(since), today);

  @override
  bool operator ==(Object other) =>
      other is PastYearAdd && other.year == year && other.today == today;

  @override
  int get hashCode => Object.hash(year, today);
}

/// A past year's "Add" on [view], or null when [view] isn't a year before
/// [today]'s.
PastYearAdd? offerPastYearAdd(MapShown view, DateTime today) => switch (view) {
  YearMap(:final year) when year < today.year => PastYearAdd(year, today),
  _ => null,
};

/// "Add to the 2023 map?" for a boundary drawn on a past year that has
/// none (design 6.5): the new row's date, [from].
final class YearAdd {
  const YearAdd(this.from);

  /// Null (from the beginning) when no row holds on Jan 1 of the year:
  /// every year when the property has no boundary at all, or up to the day
  /// before the first outline when one begins later; Jan 1 of the year
  /// when it was removed before.
  final DateTime? from;

  @override
  bool operator ==(Object other) => other is YearAdd && other.from == from;

  @override
  int get hashCode => from.hashCode;

  @override
  String toString() => 'YearAdd($from)';
}

/// The boundary's "Add to the 2023 map?" on [view], or null when [view]
/// isn't a past year or the year already has a boundary.
YearAdd? offerYearAdd(PlaceHistory history, MapShown view, DateTime today) {
  if (view is! YearMap || view.year >= calendarDate(today).year) return null;
  return yearAddOn(history, view.year);
}

/// What "Add to the [year] map?" adds on [history]'s rows, whatever year
/// today is: null when [year] already has a boundary. [offerYearAdd]
/// offers it on a past year only. The write compares it with the add the
/// box showed before it checks the shape and the year, so a stale box is
/// refused as changed whatever else is wrong with it (S05-25 AC4).
YearAdd? yearAddOn(PlaceHistory history, int year) {
  if (history.inYear(year) != null) return null;
  final january = DateTime.utc(year);
  final heldOnJanuary1 = history.places.any(
    (place) => !place.startsAfter(january),
  );
  return YearAdd(heldOnJanuary1 ? january : null);
}

/// The years whose maps a change alters, and whether today's map is among
/// them (design 6.3 and 6.11, "The maps that change"): a run with no gap
/// from [first] (null: every year before too) to [last], or no year when
/// [last] is null.
final class MapYears {
  const MapYears({this.first, this.last, required this.today});

  /// No year's map; [today] says whether today's map changes.
  const MapYears.none({required this.today}) : first = null, last = null;

  final int? first;
  final int? last;

  /// Whether today's map changes.
  final bool today;

  /// Whether any year's map changes.
  bool get hasYears => last != null;

  /// Whether [year]'s map changes.
  bool contains(int year) {
    final last = this.last;
    final first = this.first;
    return last != null && year <= last && (first == null || year >= first);
  }

  @override
  bool operator ==(Object other) =>
      other is MapYears &&
      other.first == first &&
      other.last == last &&
      other.today == today;

  @override
  int get hashCode => Object.hash(first, last, today);

  @override
  String toString() => 'MapYears($first to $last, today: $today)';
}

/// The dates a change alters (S05-13 AC5; D40): from [first] (null: from
/// the beginning) to [last] (null: until today, so today's map changes
/// too), and the years' maps among them.
final class ChangedDates {
  const ChangedDates({this.first, this.last, required this.maps});

  final DateTime? first;
  final DateTime? last;

  /// The years whose map draws the changed place: their maps change.
  final MapYears maps;

  /// Whether today's map is among the dates.
  bool get includesToday => last == null;

  /// Whether [day] is among the dates.
  bool contains(DateTime day) {
    final date = calendarDate(day);
    final first = this.first;
    final last = this.last;
    return (first == null || !date.isBefore(first)) &&
        (last == null || !date.isAfter(last));
  }

  @override
  bool operator ==(Object other) =>
      other is ChangedDates &&
      other.first == first &&
      other.last == last &&
      other.maps == maps;

  @override
  int get hashCode => Object.hash(first, last, maps);

  @override
  String toString() => 'ChangedDates($first to $last, $maps)';
}

/// The dates [answer] with [date] changes for [q]'s place shown, and the
/// years' maps among them (S05-13 AC5). [date] is required for every
/// answer but [PlaceAnswer.fix]; an [ArgumentError] otherwise.
ChangedDates changedDates(
  PlaceQuestion q,
  PlaceAnswer answer, {
  DateTime? date,
}) {
  final shown = q.shown;
  final today = q.today;
  if (answer == PlaceAnswer.fix) {
    final last = shown.lastDay;
    return ChangedDates(
      first: shown.firstDay,
      last: last,
      maps: _yearsDrawing(
        first: shown.firstDay,
        last: last,
        today: today,
        laterShapeBeginsInLastYear:
            last != null &&
            q.history.places
                .skip(shown.index + 1)
                .any(
                  (place) =>
                      !place.isNotThere && place.firstDay!.year == last.year,
                ),
      ),
    );
  }
  if (date == null) {
    throw ArgumentError.value(date, 'date', '${answer.name} needs a date');
  }
  final day = calendarDate(date);
  final dayBefore = addDays(day, -1);
  switch (answer) {
    case PlaceAnswer.moved || PlaceAnswer.back:
      // A new place from the date, until today.
      return ChangedDates(
        first: day,
        maps: MapYears(first: day.year, last: today.year, today: true),
      );
    case PlaceAnswer.movedLater || PlaceAnswer.notThereYet:
      // The place shown, up to the day before the date. The place shown,
      // from the date, is drawn by the date's year and later.
      final first = shown.firstDay;
      final lastYear = day.year - 1;
      return ChangedDates(
        first: first,
        last: dayBefore,
        maps: first != null && first.year > lastYear
            ? const MapYears.none(today: false)
            : MapYears(first: first?.year, last: lastYear, today: false),
      );
    case PlaceAnswer.noLongerThere:
      // The years after the one the place now ends in, and today's.
      final firstYear = dayBefore.year + 1;
      return ChangedDates(
        first: day,
        maps: firstYear > today.year
            ? const MapYears.none(today: true)
            : MapYears(first: firstYear, last: today.year, today: true),
      );
    case PlaceAnswer.fix:
      throw StateError('handled above');
  }
}

/// The dates the boundary's [add] changes on [history]: the new row's,
/// from its date to the day before the next row's, or until today.
ChangedDates yearAddDates(PlaceHistory history, YearAdd add, DateTime today) {
  final from = add.from;
  final laterPlaces = [
    for (final place in history.places)
      if (place.firstDay case final day? when from == null || day.isAfter(from))
        place,
  ];
  final last = laterPlaces.isEmpty
      ? null
      : addDays(laterPlaces.first.firstDay!, -1);
  return ChangedDates(
    first: from,
    last: last,
    maps: _yearsDrawing(
      first: from,
      last: last,
      today: calendarDate(today),
      laterShapeBeginsInLastYear:
          last != null &&
          laterPlaces.any(
            (place) => !place.isNotThere && place.firstDay!.year == last.year,
          ),
    ),
  );
}

/// The dates a past year's "Add" gives a new feature: from [since] (null:
/// from the beginning) to the day before [takenDown], or until today.
ChangedDates addedDates({
  required DateTime? since,
  required DateTime? takenDown,
  required DateTime today,
}) {
  final first = since == null ? null : calendarDate(since);
  final last = takenDown == null ? null : addDays(takenDown, -1);
  return ChangedDates(
    first: first,
    last: last,
    maps: _yearsDrawing(
      first: first,
      last: last,
      today: calendarDate(today),
      laterShapeBeginsInLastYear: false,
    ),
  );
}

/// [live] with [answer] applied to [shown] (S05-13 AC5; design 6.1's
/// "What is stored"), as the writes store it (S05-9). A new row has
/// [newId] and [now] as its created time, and a new shape is stored as
/// `toGeoJson` writes it:
/// - [PlaceAnswer.fix]: the place shown gets [shape];
/// - [PlaceAnswer.moved]: a new row from [date] with [shape];
/// - [PlaceAnswer.movedLater]: a new row with [shape] and the place
///   shown's date as stored, and the place shown gets [date];
/// - [PlaceAnswer.notThereYet]: the place shown gets [date], as
///   [applyDate] gives it (the rows it replaced go with it);
/// - [PlaceAnswer.noLongerThere]: a new "not there" row from [date];
/// - [PlaceAnswer.back]: a new row from [date] with the place shown's
///   shape, as stored (one this version can't read included, D16).
///
/// An [ArgumentError] when [date] or [shape] is missing where it is used.
/// The dates aren't checked here: see `answerDateProblem`.
List<Placement> applyAnswer(
  Iterable<Placement> live, {
  required PlaceAnswer answer,
  required Place shown,
  DateTime? date,
  Geometry? shape,
  required String newId,
  required DateTime now,
}) {
  DateTime needDate() =>
      date ?? (throw ArgumentError.value(date, 'date', 'is required'));
  Geometry needShape() =>
      shape ?? (throw ArgumentError.value(shape, 'shape', 'is required'));
  final id = shown.id;
  final rows = [...live];
  int indexOfShown() {
    final index = rows.indexWhere((row) => row.id == id);
    if (index < 0) throw ArgumentError.value(id, 'shown', 'not in the rows');
    return index;
  }

  switch (answer) {
    case PlaceAnswer.fix:
      final index = indexOfShown();
      rows[index] = _withShape(rows[index], needShape());
    case PlaceAnswer.moved:
      rows.add(_shaped(newId, needDate(), needShape(), now));
    case PlaceAnswer.movedLater:
      final index = indexOfShown();
      final old = rows[index];
      rows[index] = _withDate(old, needDate());
      rows.add(
        Placement(
          id: newId,
          effectiveFrom: old.effectiveFrom,
          unreadableDate: old.unreadableDate,
          shapeText: toGeoJson(needShape()),
          geometry: shape,
          createdAt: now,
        ),
      );
    case PlaceAnswer.notThereYet:
      indexOfShown();
      return applyDate(rows, id: id, date: needDate());
    case PlaceAnswer.noLongerThere:
      rows.add(
        Placement(
          id: newId,
          effectiveFrom: calendarDate(needDate()),
          createdAt: now,
        ),
      );
    case PlaceAnswer.back:
      final row = rows[indexOfShown()];
      rows.add(
        Placement(
          id: newId,
          effectiveFrom: calendarDate(needDate()),
          shapeText: row.shapeText,
          geometry: row.geometry,
          unreadableReason: row.unreadableReason,
          createdAt: now,
        ),
      );
  }
  return rows;
}

/// [live] with the row [id] from [date] instead (null: from the beginning):
/// "It wasn't there yet", "On the property since" and "Change date" (S05-9
/// AC1). A date that couldn't be read is replaced.
///
/// When the row counts, the rows it replaced (the same stored date, before
/// it in the order, `PlaceHistory.replaced`) take [date] with it, so they
/// stay replaced and never count again because of this change: the place
/// changes on exactly the dates the box named (D40; QA observation 27, fixed
/// in S05-9's batch). When the row is itself replaced, it alone moves. A
/// row that says nothing is left as it is.
///
/// An [ArgumentError] when no row of [live] has [id].
List<Placement> applyDate(
  Iterable<Placement> live, {
  required String id,
  required DateTime? date,
}) {
  final rows = [...live];
  final index = rows.indexWhere((row) => row.id == id);
  if (index < 0) throw ArgumentError.value(id, 'id', 'not in the rows');
  final moving = rowsReplacedBy(rows, id).map((row) => row.id).toSet()..add(id);
  return [
    for (final row in rows)
      moving.contains(row.id) ? _withDate(row, date) : row,
  ];
}

/// The rows of [live] that the row [id] replaces: those with its stored
/// date that come before it in the order (`comparePlacements`), when it is
/// the last of them and so counts; none when it is itself replaced, says
/// nothing, or isn't in [live].
List<Placement> rowsReplacedBy(Iterable<Placement> live, String id) {
  final sameDate = <Placement>[];
  Placement? row;
  for (final candidate in live) {
    if (candidate.id == id) row = candidate;
  }
  if (row == null || row.saysNothing) return const [];
  final key = dateKey(row);
  for (final candidate in live) {
    if (!candidate.saysNothing && dateKey(candidate) == key) {
      sameDate.add(candidate);
    }
  }
  sameDate.sort(comparePlacements);
  if (sameDate.last.id != id) return const [];
  return [
    for (final candidate in sameDate)
      if (candidate.id != id) candidate,
  ];
}

/// [live] with the boundary's [add] applied: a new row from its date with
/// [shape], [newId] and created at [now].
List<Placement> applyYearAdd(
  Iterable<Placement> live,
  YearAdd add, {
  required Geometry shape,
  required String newId,
  required DateTime now,
}) => [...live, _shaped(newId, add.from, shape, now)];

/// A new feature's rows from a past year's "Add" (design 6.1): its first
/// placement from [since] (null: from the beginning) with [shape], and a
/// "not there" row from [takenDown] when it was taken down. Both are
/// created at [now].
List<Placement> addedPlacements({
  required DateTime? since,
  required DateTime? takenDown,
  required Geometry shape,
  required String firstId,
  required String notThereId,
  required DateTime now,
}) => [
  _shaped(firstId, since, shape, now),
  if (takenDown != null)
    Placement(
      id: notThereId,
      effectiveFrom: calendarDate(takenDown),
      createdAt: now,
    ),
];

/// A new row [id] from [from] with [shape], created at [now].
Placement _shaped(String id, DateTime? from, Geometry shape, DateTime now) =>
    Placement(
      id: id,
      effectiveFrom: from == null ? null : calendarDate(from),
      shapeText: toGeoJson(shape),
      geometry: shape,
      createdAt: now,
    );

/// [row] from [date] instead (null: from the beginning); a date that
/// couldn't be read is replaced.
Placement _withDate(Placement row, DateTime? date) => Placement(
  id: row.id,
  effectiveFrom: date == null ? null : calendarDate(date),
  shapeText: row.shapeText,
  geometry: row.geometry,
  unreadableReason: row.unreadableReason,
  createdAt: row.createdAt,
);

/// [row] with [shape] instead, as `toGeoJson` writes it.
Placement _withShape(Placement row, Geometry shape) => Placement(
  id: row.id,
  effectiveFrom: row.effectiveFrom,
  unreadableDate: row.unreadableDate,
  shapeText: toGeoJson(shape),
  geometry: shape,
  createdAt: row.createdAt,
);

/// The years whose map draws a place from [first] to [last] (null: until
/// today): the year it began to the year before the one it ended in, and
/// that last year too when no later place with a shape began in it
/// (design 6.11).
MapYears _yearsDrawing({
  required DateTime? first,
  required DateTime? last,
  required DateTime today,
  required bool laterShapeBeginsInLastYear,
}) {
  final lastYear = last == null
      ? today.year
      : (laterShapeBeginsInLastYear ? last.year - 1 : last.year);
  final firstYear = first?.year;
  if (firstYear != null && firstYear > lastYear) {
    return MapYears.none(today: last == null);
  }
  return MapYears(first: firstYear, last: lastYear, today: last == null);
}

/// Whether [place] runs past Dec 31 of [year].
bool _runsPast(Place place, int year) {
  final last = place.lastDay;
  return last == null || last.year > year;
}

/// Not offered, on [year]'s map, for a place shown that ends inside the
/// year: taken down that year ([removed]'s line, "Feeder 4 was removed on
/// Jun 2, 2023, …"), or followed by a place from Jan 1 after it, the only
/// other way a place the year's map draws ends in the year
/// ([WhyNotOfferedKind.lastYearBeforeMove], S05-10 AC12). Anything else
/// (only stored dates that aren't real dates can make it, D16) has no line.
AnswerOffer _endsInTheYear(
  PlaceQuestion q,
  int year, {
  WhyNotOfferedKind removed = WhyNotOfferedKind.removedSoDidNotMoveAfter,
}) {
  final shown = q.shown;
  if (shown.followedByNotThere) return _notOffered(removed, shown.removedOn);
  final moved = shown.nextDay;
  if (moved != DateTime.utc(year + 1)) return const NotOffered();
  return _notOffered(WhyNotOfferedKind.lastYearBeforeMove, moved, year: year);
}

/// [_fromDate]'s offer for a date from Jan 1 after [year] to the place's
/// last day, or today.
AnswerOffer _afterTheYear(PlaceQuestion q, int year) {
  final january = DateTime.utc(year + 1);
  return _fromDate(january, q.shown.lastDay ?? q.today, january);
}

/// Offered with a date from [first] to [last], [initial] by default; not
/// offered when no day is left.
AnswerOffer _fromDate(DateTime? first, DateTime last, DateTime initial) {
  if (first != null && first.isAfter(last)) return const NotOffered();
  return Offered(defaultDate: initial, limits: DateLimits(first, last));
}

AnswerOffer _notOffered(WhyNotOfferedKind kind, DateTime? date, {int? year}) =>
    date == null
    ? const NotOffered()
    : NotOffered(WhyNotOffered(kind, date, year: year));

DateTime? _dayAfter(DateTime? date) => date == null ? null : addDays(date, 1);
