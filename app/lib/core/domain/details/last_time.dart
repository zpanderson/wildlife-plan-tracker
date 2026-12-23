/// "Same as last time?" (S11-2; docs/design/log-details.md 6.7): which
/// earlier entry of a practice is "last time", and what it says that can be
/// said again. Pure, so a one-tap repeat (LOG-4) can use it too.
library;

import '../formatting.dart';
import 'detail_values.dart';
import 'entry_answers.dart';
import 'work_details.dart';

/// A live entry of a practice, with what was said about the job.
final class AnsweredWork {
  const AnsweredWork({
    required this.entryId,
    required this.date,
    required this.createdAt,
    required this.answers,
  });

  final String entryId;

  /// Its first day.
  final DateTime date;

  /// When it was logged: the order of two entries of one day.
  final DateTime createdAt;

  /// As stored, by detail key.
  final Map<String, String> answers;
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

/// The latest of [work] before an entry of [date] that answers a question of
/// [set] in a way this build can read; null when none does.
///
/// "Before" goes by the first day, and for one day by when each was logged:
/// a second entry of today's can repeat the first. [entryId] and
/// [createdAt] are the entry's own when it is edited, null for new work.
LastTime? lastTime(
  DetailSet set,
  Iterable<AnsweredWork> work, {
  required DateTime date,
  String? entryId,
  DateTime? createdAt,
}) {
  int compare(AnsweredWork a, AnsweredWork b) {
    final byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.createdAt.compareTo(b.createdAt);
  }

  final earlier = [
    for (final past in work)
      if (past.entryId != entryId &&
          (past.date.isBefore(date) ||
              past.date.isAtSameMomentAs(date) &&
                  (createdAt == null || past.createdAt.isBefore(createdAt))))
        past,
  ]..sort((a, b) => compare(b, a));
  for (final past in earlier) {
    final answers = readSetAnswers(set, past.answers);
    if (answers.isNotEmpty) return LastTime(date: past.date, answers: answers);
  }
  return null;
}
