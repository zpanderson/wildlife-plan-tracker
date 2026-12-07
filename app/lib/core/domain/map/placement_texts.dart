/// The texts of a change to a place (S05-13 AC3 and AC8; map history
/// design 6.11; `sprint-05.md`, "Texts and labels"): the sentence that
/// names the dates, the message after a fix, the maps that change, and the
/// lines when an answer isn't offered.
library;

import '../formatting.dart';
import 'geometry.dart';
import 'placement_changes.dart';
import 'placements.dart' show calendarDate;

/// What a change is to: a feature, by its name and kind, or the property
/// boundary.
sealed class PlaceSubject {
  const PlaceSubject();
}

/// A feature named [name], a point, line or area.
final class FeatureSubject extends PlaceSubject {
  const FeatureSubject(this.name, this.kind);

  final String name;
  final GeometryKind kind;
}

/// The property boundary.
final class BoundarySubject extends PlaceSubject {
  const BoundarySubject();
}

/// The sentences' ⟨what⟩: "where Feeder 4 was" (a point), "the shape of
/// Food plot 2" (a line or an area), "the property boundary".
String changeWhat(PlaceSubject subject) => switch (subject) {
  FeatureSubject(:final name, kind: GeometryKind.point) => 'where $name was',
  FeatureSubject(:final name) => 'the shape of $name',
  BoundarySubject() => 'the property boundary',
};

/// The sentences' ⟨when⟩ for [dates]: "from Jun 14, 2022 to Mar 2, 2024",
/// "from Jun 14, 2022 until today", "up to Mar 2, 2024" (from the
/// beginning), or "in every year, today's map included" (the only place).
String changeWhen(ChangedDates dates) {
  final first = dates.first;
  final last = dates.last;
  if (first == null) {
    return last == null
        ? "in every year, today's map included"
        : 'up to ${formatDate(last)}';
  }
  return last == null
      ? 'from ${formatDate(first)} until today'
      : 'from ${formatDate(first)} to ${formatDate(last)}';
}

/// "This changes ⟨what⟩ ⟨when⟩." (S05-13 AC8), followed by "Today's map
/// changes too." for a first day until today: "This changes where Feeder 4
/// was from Jun 14, 2022 to Mar 2, 2024."
String changesSentence(PlaceSubject subject, ChangedDates dates) {
  final sentence = 'This changes ${changeWhat(subject)} ${changeWhen(dates)}.';
  return dates.first != null && dates.last == null
      ? "$sentence Today's map changes too."
      : sentence;
}

/// The message after a fix: "Fixed ⟨what⟩ ⟨when⟩.", as "Fixed where Feeder
/// 4 was from Jun 14, 2022 to Mar 2, 2024."
String fixedMessage(PlaceSubject subject, ChangedDates dates) =>
    'Fixed ${changeWhat(subject)} ${changeWhen(dates)}.';

/// The sentence under "It moved later" and "It changed later" (S05-10 AC2;
/// design 6.1, 6.11): [changesSentence] for the [dates] it changes, then
/// that nothing changes from [from], the day of the move: "This changes
/// where Feeder 4 was up to Dec 31, 2023. From Jan 1, 2024 nothing
/// changes." With a first day, "from Jun 14, 2022 to Dec 31, 2023".
String laterUnchangedSentence(
  PlaceSubject subject,
  ChangedDates dates, {
  required DateTime from,
}) =>
    '${changesSentence(subject, dates)} From ${formatDate(from)} nothing '
    'changes.';

/// The message after "It moved later" or "It changed later" (S05-10 AC7;
/// design 6.11): "Feeder 4 was here until Dec 31, 2023." or "Food plot 2
/// had this shape until Dec 31, 2023.", [lastDay] being the day before the
/// move.
String changedLaterMessage(FeatureSubject subject, DateTime lastDay) {
  final until = formatDate(lastDay);
  return subject.kind == GeometryKind.point
      ? '${subject.name} was here until $until.'
      : '${subject.name} had this shape until $until.';
}

/// The maps that change (S05-13 AC8): "Maps that change: 2023.", "Maps
/// that change: 2022 to 2023.", "Maps that change: 2023 and earlier.",
/// any of them ending ", and today's." when today's map changes too,
/// "Maps that change: every year, and today's." and "No year's map
/// changes.".
///
/// A change that alters today's map and no year's (a "No longer there"
/// dated after Jan 1 of this year, which keeps the feature on this year's
/// map) has no form in design 6.11; it reads "Maps that change: today's."
String mapsThatChangeLine(MapYears maps) {
  final first = maps.first;
  final last = maps.last;
  final today = maps.today ? ", and today's." : '.';
  if (last == null) {
    return maps.today ? "Maps that change: today's." : "No year's map changes.";
  }
  if (first == null) {
    return maps.today
        ? "Maps that change: every year, and today's."
        : 'Maps that change: $last and earlier.';
  }
  return first == last
      ? 'Maps that change: $last$today'
      : 'Maps that change: $first to $last$today';
}

/// The second line under "No longer there" on a past year (S05-14 AC8),
/// and under the boundary's "No boundary from" there (S05-8 AC5; QA
/// observation 29), from the years [maps] whose maps the change alters
/// (`changedDates` for `PlaceAnswer.noLongerThere`): "It comes off the 2023
/// map and every later one, today's included. Earlier maps keep it.",
/// naming the first of them, which is the year after the date's when the
/// date is after Jan 1 (that year's map keeps it, marked "Removed"); and
/// when no year's map changes (a date after Jan 1 of this year), "It comes
/// off today's map. Earlier maps keep it."
String noLongerThereSecondLine(MapYears maps) {
  final first = maps.first;
  if (!maps.hasYears || first == null) {
    return "It comes off today's map. Earlier maps keep it.";
  }
  return "It comes off the $first map and every later one, today's "
      'included. Earlier maps keep it.';
}

/// The second line under "It wasn't there yet" on a past year (S05-14
/// AC1), and under the boundary's "No boundary yet" there (S05-8 AC5): "It
/// comes off the 2023 map and earlier ones. From Jan 1, 2024 nothing
/// changes." [year] is the last year whose map loses the place (the last
/// of `changedDates`' maps for `PlaceAnswer.notThereYet`): the year shown
/// for Jan 1 after it, a later one for a later date; [from] is the day it
/// begins.
String notThereYetSecondLine(int year, DateTime from) =>
    'It comes off the $year map and earlier ones. From '
    '${formatDate(calendarDate(from))} nothing changes.';

/// The line of a past year's "Add to the 2023 map?" for a new feature
/// (S05-11 AC1, AC3; design 6.1, 6.11), from the [dates] it will hold
/// (`addedDates`), with [who] as its subject: the feature's name in the
/// box, "It" under the form's "When was it there?". "Feeder 9 will be on
/// the map from Jan 1, 2023 to Dec 31, 2023: the 2023 map only."; "Feeder
/// 9 will be on the map from Jan 1, 2023 until today: the maps of 2023 to
/// 2026, and today's." The forms design 6.11 doesn't give for a feature
/// ("On the property since" cleared) follow the boundary's line
/// (`boundaryYearAddLine`): "… up to Dec 31, 2022: the maps of 2022 and
/// earlier." and "… in every year, today's included."
String yearAddLine(String who, ChangedDates dates) {
  final first = dates.first;
  final last = dates.last;
  if (first == null && last == null) {
    return "$who will be on the map in every year, today's included.";
  }
  final when = first == null
      ? 'up to ${formatDate(last!)}'
      : last == null
      ? 'from ${formatDate(first)} until today'
      : 'from ${formatDate(first)} to ${formatDate(last)}';
  final maps = dates.maps;
  final firstYear = maps.first;
  final lastYear = maps.last;
  if (lastYear == null) return '$who will be on the map $when.';
  final which = firstYear == null
      ? 'the maps of $lastYear and earlier'
      : firstYear == lastYear
      ? (maps.today ? 'the $lastYear map' : 'the $lastYear map only')
      : 'the maps of $firstYear to $lastYear';
  final today = maps.today ? ", and today's" : '';
  return '$who will be on the map $when: $which$today.';
}

/// The one line that says why an answer isn't offered (S05-13 AC3, and
/// S05-10 AC12's "Feeder 4 moved on Jan 1, 2024, so 2023 was its last year
/// here."; S05-5 AC10's "Feeder 4 has been here since today, so "No longer
/// there" can be chosen from tomorrow."), for the feature [name] of
/// [kind]; for a line or an area "moved" reads "changed".
String whyNotOfferedLine(
  WhyNotOffered why, {
  required String name,
  required GeometryKind kind,
}) {
  final date = formatDate(why.date);
  final moved = kind == GeometryKind.point ? 'moved' : 'changed';
  final move = kind == GeometryKind.point ? 'move' : 'change';
  final since = kind == GeometryKind.point
      ? 'has been here'
      : 'has had this shape';
  return switch (why.kind) {
    WhyNotOfferedKind.removedSoDidNotMoveAfter =>
      "$name was removed on $date, so it didn't $move after that.",
    WhyNotOfferedKind.somewhereElseBefore =>
      '$name was somewhere else before $date, so it was already on the map.',
    WhyNotOfferedKind.removedSoPutInBefore =>
      '$name was removed on $date, so it was put in before that.',
    WhyNotOfferedKind.movedSoStillThereAfter =>
      '$name $moved on $date, so it was still there after ${why.year}.',
    WhyNotOfferedKind.alreadyRemoved =>
      '$name is already marked removed from $date.',
    WhyNotOfferedKind.lastYearBeforeMove =>
      kind == GeometryKind.point
          ? '$name moved on $date, so ${why.year} was its last year here.'
          : '$name changed on $date, so ${why.year} was its last year with '
                'this shape.',
    WhyNotOfferedKind.beganToday =>
      '$name $since since today, so "No longer there" can be chosen from '
          'tomorrow.',
  };
}

/// The closing line, once after the lines of [whyNotOfferedLines].
const useWhereItsBeenLine = 'To change that, use "Where it\'s been".';

/// The lines for the answers [offers] doesn't offer with a reason, in
/// order, each once, then [useWhereItsBeenLine] once; none when every
/// answer is offered or has no line.
List<String> whyNotOfferedLines(
  Iterable<AnswerOffer> offers, {
  required String name,
  required GeometryKind kind,
}) {
  final lines = <String>[
    for (final offer in offers)
      if (offer case NotOffered(:final why?))
        whyNotOfferedLine(why, name: name, kind: kind),
  ];
  final unique = lines.toSet().toList();
  return unique.isEmpty ? const [] : [...unique, useWhereItsBeenLine];
}
