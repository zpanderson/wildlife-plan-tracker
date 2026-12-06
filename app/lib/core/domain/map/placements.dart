/// Where a feature or the property boundary was over time (S05-2; MAP-17,
/// MAP-18, D35 to D37; map history design 6.3, "Reading", and 6.4).
///
/// A feature's placements (and the boundary's rows, which are read by the
/// same functions, design 6.5) are S05-1's [Placement]s: each says "from
/// this date, this shape" or "from this date, not there"; no date means from
/// the beginning. Every reader says for when it reads (D37):
/// [PlaceHistory.today], [PlaceHistory.onDate] and [PlaceHistory.inYear], or
/// [PlaceHistory.shownIn] with a [MapShown]. Dates are calendar dates (D2),
/// passed in; nothing here reads a clock. Nothing resolved is stored (D7).
library;

import 'geometry.dart';
import 'map_shown.dart';
import 'placement.dart';

export 'placement.dart' show Placement;

/// A feature's (or the boundary's) live placements, read (S05-2 AC1).
///
/// **Order.** The order S05-1's repositories and derived columns use
/// (`livePlacementsOrder`): the stored date as text, "from the beginning"
/// (null) first, then the created time, then the id. Of two or more rows
/// with the same stored date, the last in that order (created later, then
/// the higher id) counts and the others are [replaced]. So today's map (the
/// last row) and `map_features.geometry` (the latest row with a shape)
/// always agree, and the same rows give the same order on every phone.
///
/// **A stored date that isn't a real date** ([Placement.unreadableDate],
/// D16; `2026-02-30`) sorts by its text among the dated rows, as SQL sorts
/// it, and holds from the last real day whose text isn't after it (Feb 28,
/// 2026; `2026-13-01` gives Dec 31, 2026). A real date is before it exactly
/// when its text is, so the order and the days agree; a row with that same
/// last real day, sorting before it, then holds no day of its own. Text
/// that isn't a date's shape at all (no CHECK lets it in, D8) holds from
/// the previous row's day.
///
/// **No row.** A feature handed out with no live placement (the rows of a
/// test that inserts `map_features` alone, or a row lost in a merge before
/// sync repairs it) reads as [whenEmpty] when one is given: the caller
/// passes the feature's default placement, one from the beginning holding
/// its `geometry`, as `MapFeatureInfo.placements` builds it (S05-1 AC8). So
/// such a feature stays on the map rather than reading as "not there". The
/// boundary passes none: no row is no boundary.
final class PlaceHistory {
  /// [live] are the rows that aren't deleted, in any order. A row with
  /// neither a date nor a shape is ignored (S05-2 AC6). When no row is
  /// left, [whenEmpty] stands in, if given.
  factory PlaceHistory(Iterable<Placement> live, {Placement? whenEmpty}) {
    final sorted = [
      for (final row in live)
        if (!row.saysNothing) row,
    ]..sort(comparePlacements);
    if (sorted.isEmpty && whenEmpty != null && !whenEmpty.saysNothing) {
      sorted.add(whenEmpty);
    }
    final rows = <Placement>[];
    final replaced = <Placement>[];
    for (var i = 0; i < sorted.length; i++) {
      final sameDateFollows =
          i + 1 < sorted.length && dateKey(sorted[i + 1]) == dateKey(sorted[i]);
      (sameDateFollows ? replaced : rows).add(sorted[i]);
    }
    final days = <DateTime?>[];
    for (final row in rows) {
      days.add(
        row.isFromTheBeginning
            ? null
            : placementDay(row) ?? (days.isEmpty ? null : days.last) ?? _year1,
      );
    }
    return PlaceHistory._(
      List.unmodifiable(rows),
      List.unmodifiable(replaced),
      List.unmodifiable(days),
    );
  }

  PlaceHistory._(this.rows, this.replaced, this._days);

  /// The rows that count, in order: each holds from its date to the day
  /// before the next one's date, and the last until today.
  final List<Placement> rows;

  /// Rows with the same date as one later in the order, which counts
  /// instead ("Replaced: another place has the same date.").
  final List<Placement> replaced;

  /// The first day of each of [rows], null for "from the beginning".
  final List<DateTime?> _days;

  /// Whether no row counts.
  bool get isEmpty => rows.isEmpty;

  /// Every row that counts as a [Place], in order, "not there" rows
  /// included ("Where it's been", S05-6).
  List<Place> get places => [
    for (var i = 0; i < rows.length; i++) Place._(this, i),
  ];

  /// The [Place] of the row with [id], or null when no row that counts has
  /// it.
  Place? placeWithId(String id) {
    for (var i = 0; i < rows.length; i++) {
      if (rows[i].id == id) return Place._(this, i);
    }
    return null;
  }

  /// Today's map (S05-2 AC3): the last row, or null when it is "not
  /// there" or there is none. No clock is read: no date can be in the
  /// future (S05-13's validations), so the last row is today's.
  Place? get today {
    if (rows.isEmpty || rows.last.isNotThere) return null;
    return Place._(this, rows.length - 1);
  }

  /// The place on [date] (S05-2 AC2): the last row whose date is on or
  /// before it. Null before the first dated row ("not there yet") and when
  /// that row is "not there".
  Place? onDate(DateTime date) {
    final day = calendarDate(date);
    int? found;
    for (var i = 0; i < rows.length; i++) {
      final from = _days[i];
      if (from != null && from.isAfter(day)) break;
      found = i;
    }
    if (found == null || rows[found].isNotThere) return null;
    return Place._(this, found);
  }

  /// The place on [year]'s map (S05-2 AC4): of the places with a shape
  /// that held on some day of the year, the last; null when none did. So
  /// a feature moved in June shows at its new place, one taken down in
  /// June shows with its "Removed" date, and the year reads as it stood at
  /// its end (as `versionForYear` reads a plan). The current year is
  /// today's map plus what was taken down this year, and a later year
  /// reads as today's map, since no row is dated after today.
  Place? inYear(int year) {
    final start = DateTime.utc(year);
    final end = DateTime.utc(year, 12, 31);
    for (var i = rows.length - 1; i >= 0; i--) {
      final place = Place._(this, i);
      if (place.isNotThere || place.holdsNoDay) continue;
      if (place.startsAfter(end)) continue;
      if (place.endsBefore(start)) return null;
      return place;
    }
    return null;
  }

  /// The place on the map [view] shows: [today], [inYear] or [onDate].
  /// Throws an [ArgumentError] for a view these rules don't know.
  Place? shownIn(MapShown view) => switch (view) {
    TodaysMap() => today,
    YearMap(:final year) => inYear(year),
    MapOnDate(:final date) => onDate(date),
    _ => throw ArgumentError.value(view, 'view', 'not a view the map has'),
  };

  @override
  String toString() => 'PlaceHistory($rows, replaced: $replaced)';
}

/// A row that counts, with its dates and what comes after it: the place
/// shown (S05-2 AC5; design 6.3, "The place shown"). The screens' questions
/// are asked about it (D40).
final class Place {
  Place._(this.history, this.index);

  /// The history it is read from.
  final PlaceHistory history;

  /// Its position in [PlaceHistory.rows].
  final int index;

  /// The row.
  Placement get placement => history.rows[index];

  /// The placement's id.
  String get id => placement.id;

  /// Its first day, or null for "from the beginning".
  DateTime? get firstDay => history._days[index];

  /// Whether its stored date isn't a real date ([firstDay] is then the day
  /// it is read as, see [PlaceHistory]).
  bool get dateUnreadable => placement.unreadableDate != null;

  /// Its last day, the day before the next row's first day, or null for
  /// "until today" (no end is stored, D7).
  DateTime? get lastDay {
    if (index + 1 >= history.rows.length) return null;
    final nextDay = history._days[index + 1];
    return nextDay == null ? _year1 : addDays(nextDay, -1);
  }

  /// Whether it holds no day: the next row has the same first day (only a
  /// stored date that isn't a real date can make that, see [PlaceHistory]).
  bool get holdsNoDay {
    final first = firstDay;
    final last = lastDay;
    return last != null && first != null && last.isBefore(first);
  }

  /// The shape drawn, or null when it can't be read or the row is "not
  /// there".
  Geometry? get shape => placement.geometry;

  /// Whether the map can draw it: a place whose shape this version can't
  /// read is listed and not drawn (S05-2 AC6, D16).
  bool get isDrawn => shape != null;

  /// Whether the row is "not there".
  bool get isNotThere => placement.isNotThere;

  /// Whether no row with a shape comes before it: the feature's first
  /// place.
  bool get isFirst {
    for (var i = 0; i < index; i++) {
      if (history.rows[i].hasShape) return false;
    }
    return true;
  }

  /// The row after it, or null when it holds until today.
  Placement? get next =>
      index + 1 < history.rows.length ? history.rows[index + 1] : null;

  /// The next row's first day, or null when nothing comes after it.
  DateTime? get nextDay =>
      index + 1 < history.rows.length ? history._days[index + 1] : null;

  /// Whether anything comes after it.
  bool get hasNext => next != null;

  /// Whether the row after it is "not there": the feature was taken down
  /// on [removedOn].
  bool get followedByNotThere => next?.isNotThere ?? false;

  /// The day it was taken down, when [followedByNotThere]; else null.
  DateTime? get removedOn => followedByNotThere ? nextDay : null;

  /// Whether a "not there" row follows it and nothing else ("It's back").
  bool get followedOnlyByNotThere =>
      followedByNotThere && index + 2 == history.rows.length;

  /// Whether it holds on [day].
  bool holdsOn(DateTime day) {
    final date = calendarDate(day);
    return !holdsNoDay && !startsAfter(date) && !endsBefore(date);
  }

  /// Whether its first day is after [day].
  bool startsAfter(DateTime day) {
    final first = firstDay;
    return first != null && first.isAfter(day);
  }

  /// Whether its last day is before [day].
  bool endsBefore(DateTime day) {
    final last = lastDay;
    return last != null && last.isBefore(day);
  }

  @override
  bool operator ==(Object other) =>
      other is Place &&
      other.placement == placement &&
      other.firstDay == firstDay &&
      other.lastDay == lastDay &&
      other.isFirst == isFirst &&
      other.hasNext == hasNext &&
      other.followedByNotThere == followedByNotThere;

  @override
  int get hashCode => Object.hash(
    placement,
    firstDay,
    lastDay,
    isFirst,
    hasNext,
    followedByNotThere,
  );

  @override
  String toString() =>
      'Place($id, ${_day(firstDay)} to '
      '${lastDay == null ? 'today' : _day(lastDay)}'
      '${isFirst ? ', first' : ''}'
      '${followedByNotThere ? ', removed ${_day(removedOn)}' : ''})';
}

/// One of [items] with the place [view] shows for it.
final class PlaceShown<T> {
  const PlaceShown(this.item, this.place);

  final T item;
  final Place place;

  @override
  String toString() => 'PlaceShown($item, $place)';
}

/// The items on the map [view] shows, each with its place (S05-2 AC5), in
/// the order given; one with no place in the view is left out. A place
/// whose shape can't be read is kept: it is listed and not drawn (AC6).
/// This is the one call that resolves a list before the filter and the
/// scene see it (design 6.4).
List<PlaceShown<T>> placesShown<T>(
  Iterable<T> items, {
  required PlaceHistory Function(T item) historyOf,
  required MapShown view,
}) => [
  for (final item in items)
    if (historyOf(item).shownIn(view) case final place?)
      PlaceShown(item, place),
];

/// The order of S05-1's `livePlacementsOrder`: [dateKey] with null first,
/// then the created time (none first), then the id.
int comparePlacements(Placement a, Placement b) {
  final aKey = dateKey(a);
  final bKey = dateKey(b);
  if (aKey != bKey) {
    if (aKey == null) return -1;
    if (bKey == null) return 1;
    return aKey.compareTo(bKey);
  }
  final aCreated = a.createdAt;
  final bCreated = b.createdAt;
  if (aCreated != bCreated) {
    if (aCreated == null) return -1;
    if (bCreated == null) return 1;
    final created = aCreated.compareTo(bCreated);
    if (created != 0) return created;
  }
  return a.id.compareTo(b.id);
}

/// [row]'s date as stored (`effective_from`): `YYYY-MM-DD`, the text of a
/// date that isn't a real date, or null for "from the beginning".
String? dateKey(Placement row) {
  final from = row.effectiveFrom;
  return from == null ? row.unreadableDate : workDateText(from);
}

/// [date] as a work date, `YYYY-MM-DD` (D2).
String workDateText(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// The day [row] holds from: its date; for a stored date that isn't a real
/// date, the last real day whose text isn't after it ("2026-02-30" gives
/// Feb 28, 2026; "2026-13-01" Dec 31, 2026; "2026-00-10" Dec 31, 2025);
/// null from the beginning, or for text that isn't a date's shape.
DateTime? placementDay(Placement row) {
  final from = row.effectiveFrom;
  if (from != null) return from;
  final text = row.unreadableDate;
  if (text == null) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
  if (match == null) return null;
  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  if (month < 1) return DateTime.utc(year - 1, 12, 31);
  if (month > 12) return DateTime.utc(year, 12, 31);
  if (day < 1) return DateTime.utc(year, month, 0);
  final lastOfMonth = DateTime.utc(year, month + 1, 0);
  return day > lastOfMonth.day ? lastOfMonth : DateTime.utc(year, month, day);
}

/// [value]'s calendar date as a date-only UTC value, read from its own
/// year, month and day fields (D2).
DateTime calendarDate(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day);

/// The calendar date [days] after [date] (before, when negative).
DateTime addDays(DateTime date, int days) =>
    DateTime.utc(date.year, date.month, date.day + days);

/// The earliest day the rules name: what a row whose date can't be placed
/// at all holds from.
final _year1 = DateTime.utc(1);

String _day(DateTime? date) =>
    date == null ? 'the beginning' : workDateText(date);
