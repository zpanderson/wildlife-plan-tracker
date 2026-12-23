/// "Same as last time?" (S11-2; docs/design/log-details.md 6.7): which
/// earlier entry of a practice is "last time", and what it says that can be
/// said again. Pure, so a one-tap repeat (LOG-4) can use it too.
library;

import '../formatting.dart';
import 'detail_values.dart';
import 'entry_answers.dart';
import 'work_details.dart';

/// A live entry of a practice, as "last time" looks for it.
base class PastWork {
  const PastWork({
    required this.entryId,
    required this.date,
    required this.createdAt,
  });

  final String entryId;

  /// Its first day.
  final DateTime date;

  /// When it was logged: the order of two entries of one day.
  final DateTime createdAt;
}

/// An entry with what was said about the job.
final class AnsweredWork extends PastWork {
  const AnsweredWork({
    required super.entryId,
    required super.date,
    required super.createdAt,
    required this.answers,
  });

  /// As stored, by detail key.
  final Map<String, String> answers;
}

/// An entry with the map features it names (S12-2).
final class PlacedWork extends PastWork {
  const PlacedWork({
    required super.entryId,
    required super.date,
    required super.createdAt,
    required this.featureIds,
  });

  /// By live links, deleted features included; never empty.
  final Set<String> featureIds;
}

/// The entry a form offers to repeat.
final class LastTime {
  LastTime({required this.date, required List<DetailAnswer> answers})
    : answers = List.unmodifiable(answers);

  final DateTime date;

  /// What it says that this build can read, in the file's order; never
  /// empty.
  final List<DetailAnswer> answers;

  /// Those answers as a new entry stores them, by detail key: only what the
  /// person was shown, so an option this build doesn't know isn't copied.
  Map<String, String> get values => {
    for (final answer in answers)
      answer.question.detailKey: ?_readablePart(answer),
  };

  /// "Same as Apr 20, 2025? Milo, cowpeas"; "… Dozer, Herbicide · Remedy".
  /// A number and a yes or no say what they answer.
  String get text =>
      'Same as ${formatDate(date)}? ${[for (final answer in answers) switch (answer.question.kind) {
          DetailKind.number => '${answer.question.label}: ${answer.text}',
          DetailKind.yesNo => '${answer.question.label} ${answer.text}',
          _ => answer.text,
        }].join(' · ')}';

  static String? _readablePart(DetailAnswer answer) {
    final question = answer.question;
    if (answer.options.isEmpty) return detailFieldText(question, answer.value);
    String? value;
    for (final option in answer.options) {
      value = chosenDetail(
        question,
        stored: value,
        option: option.key,
        chosen: true,
      );
    }
    return value;
  }
}

/// Those of [work] before an entry of [date], the latest first: the one rule
/// for "last time", whatever is said again.
///
/// "Before" goes by the first day, and for one day by when each was logged:
/// a second entry of today's can repeat the first. [entryId] and
/// [createdAt] are the entry's own when it is edited, null for new work.
List<T> workBefore<T extends PastWork>(
  Iterable<T> work, {
  required DateTime date,
  String? entryId,
  DateTime? createdAt,
}) =>
    [
      for (final past in work)
        if (past.entryId != entryId &&
            (past.date.isBefore(date) ||
                past.date.isAtSameMomentAs(date) &&
                    (createdAt == null || past.createdAt.isBefore(createdAt))))
          past,
    ]..sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
    });

/// The latest of [work] before an entry of [date] ([workBefore]) that
/// answers a question of [set] in a way this build can read; null when none
/// does.
LastTime? lastTime(
  DetailSet set,
  Iterable<AnsweredWork> work, {
  required DateTime date,
  String? entryId,
  DateTime? createdAt,
}) {
  for (final past in workBefore(
    work,
    date: date,
    entryId: entryId,
    createdAt: createdAt,
  )) {
    final answers = readSetAnswers(set, past.answers);
    if (answers.isNotEmpty) return LastTime(date: past.date, answers: answers);
  }
  return null;
}

/// The places of an earlier entry that a form offers to tick (S12-2).
final class LastPlaces {
  LastPlaces({required this.date, required Set<String> featureIds})
    : featureIds = Set.unmodifiable(featureIds);

  final DateTime date;

  /// Never empty.
  final Set<String> featureIds;

  /// "Same 12 as Aug 9, 2025?"
  String get text => featureIds.length == 1
      ? 'Same place as ${formatDate(date)}?'
      : 'Same ${featureIds.length} as ${formatDate(date)}?';
}

/// The places of the latest of [work] before an entry of [date]
/// ([workBefore]) that names one of [there], the features that can be ticked
/// for that date; those alone, since a box taken down since isn't worked
/// again. Null when none does.
LastPlaces? lastPlaces(
  Iterable<PlacedWork> work, {
  required Set<String> there,
  required DateTime date,
  String? entryId,
  DateTime? createdAt,
}) {
  for (final past in workBefore(
    work,
    date: date,
    entryId: entryId,
    createdAt: createdAt,
  )) {
    final again = past.featureIds.intersection(there);
    if (again.isNotEmpty) return LastPlaces(date: past.date, featureIds: again);
  }
  return null;
}

/// The latest day of [date]'s year that each feature was worked on in
/// [work], by feature id, but for entry [entryId] itself.
Map<String, DateTime> workedThatYear(
  Iterable<PlacedWork> work, {
  required DateTime date,
  String? entryId,
}) {
  final days = <String, DateTime>{};
  for (final past in work) {
    if (past.entryId == entryId || past.date.year != date.year) continue;
    for (final id in past.featureIds) {
      final day = days[id];
      if (day == null || past.date.isAfter(day)) days[id] = past.date;
    }
  }
  return days;
}
