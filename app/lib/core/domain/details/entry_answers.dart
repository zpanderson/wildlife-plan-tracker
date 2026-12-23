/// One entry's answers together (S10-2; docs/design/log-details.md 6.2):
/// which questions show, which answers count and which a save keeps.
///
/// An entry's answers are a map from `detail_key` to the stored value, with
/// null answers left out.
library;

import 'detail_values.dart';
import 'entry_marks.dart';
import 'work_details.dart';

/// The questions of [set] that show for [answers], in order: those with no
/// condition, and those an answer reveals. A question of a kind this build
/// doesn't know never shows (D16).
List<DetailQuestion> shownQuestions(
  DetailSet set,
  Map<String, String> answers,
) => [
  for (final question in set.questions)
    if (_isShown(set, question, answers)) question,
];

/// The question of [set] that reveals [question], or null.
DetailQuestion? _controllerOf(DetailSet set, DetailQuestion question) {
  final condition = question.showWhen;
  return condition == null ? null : set.question(condition.question);
}

bool _isShown(
  DetailSet set,
  DetailQuestion question,
  Map<String, String> answers,
) {
  if (question.kind == null) return false;
  final condition = question.showWhen;
  if (condition == null) return true;
  final controller = _controllerOf(set, question);
  return controller != null &&
      _isShown(set, controller, answers) &&
      chosenOptions(
        controller,
        answers[controller.detailKey],
      ).any((option) => condition.options.contains(option.key));
}

/// What a save keeps of [answers] on a form that asks [set]: all but the
/// answers to questions that no longer show (design 6.2).
///
/// An answer this build can't judge stays (D16): one to a question it
/// doesn't know, and one whose revealing answer has a part it can't read,
/// since a newer version may show the question for it.
Map<String, String> answersToSave(DetailSet set, Map<String, String> answers) {
  bool isKept(DetailQuestion question) {
    if (question.kind == null || _isShown(set, question, answers)) return true;
    for (
      var controller = _controllerOf(set, question);
      controller != null;
      controller = _controllerOf(set, controller)
    ) {
      if (controller.kind == null ||
          hasUnreadablePart(controller, answers[controller.detailKey])) {
        return true;
      }
    }
    return false;
  }

  final dropped = {
    for (final question in set.questions)
      if (!isKept(question)) question.detailKey,
  };
  return {
    for (final MapEntry(:key, :value) in answers.entries)
      if (!dropped.contains(key)) key: value,
  };
}

/// An answer that counts: its question shows and this build can read it.
final class DetailAnswer {
  const DetailAnswer(this.question, this.value);

  final DetailQuestion question;

  /// The answer as stored.
  final String value;

  /// The answer in words ([detailAnswerText]).
  String get text => detailAnswerText(question, value)!;

  /// The options chosen ([chosenOptions]).
  List<DetailOption> get options => chosenOptions(question, value);

  /// The number ([detailNumber]).
  double? get number => detailNumber(question, value);
}

/// The [answers] that count, in the file's order. They are read by their
/// keys, whatever the entry's practice is today.
List<DetailAnswer> readAnswers(
  WorkDetails details,
  Map<String, String> answers,
) => [for (final set in details.sets) ...readSetAnswers(set, answers)];

/// [readAnswers], to the questions of [set] alone.
List<DetailAnswer> readSetAnswers(DetailSet set, Map<String, String> answers) =>
    [
      for (final question in shownQuestions(set, answers))
        if (answers[question.detailKey] case final value?
            when isDetailAnswered(question, value))
          DetailAnswer(question, value),
    ];

/// How many of the [answers] this build can't read, wholly or in part
/// ("1 answer from a newer version of the app"). A mark about the entry
/// itself ([isEntryMark]) is no answer.
int unreadableAnswerCount(WorkDetails details, Map<String, String> answers) {
  var count = 0;
  for (final MapEntry(:key, :value) in answers.entries) {
    if (isEntryMark(key)) continue;
    final question = details.questionFor(key);
    if (question == null || hasUnreadablePart(question, value)) count++;
  }
  return count;
}

/// What an entry's answers say (S11-3; design 6.9), the same on the Entry
/// screen, in the report's "Work by activity" and in the Entries CSV.
final class EntryAnswers {
  EntryAnswers._(Iterable<DetailAnswer> read, this.unread)
    : read = List.unmodifiable(read);

  /// What [answers] say, or null when there is nothing to show: no answer
  /// that counts and none this build can't read, or no [details] because
  /// the questions file couldn't be read.
  static EntryAnswers? of(WorkDetails? details, Map<String, String> answers) {
    if (details == null) return null;
    final read = readAnswers(details, answers);
    final unread = unreadableAnswerCount(details, answers);
    return read.isEmpty && unread == 0 ? null : EntryAnswers._(read, unread);
  }

  /// The answers that count, in the file's order ([readAnswers]).
  final List<DetailAnswer> read;

  /// How many this build can't read ([unreadableAnswerCount]).
  final int unread;

  /// The line for the [unread] ones; null with none.
  String? get unreadLine => switch (unread) {
    0 => null,
    1 => '1 answer from a newer version of the app',
    final count => '$count answers from a newer version of the app',
  };

  /// All of it as running text: "What did you plant? Milo, cowpeas.
  /// Herbicide: Remedy." A label that asks takes no colon after its "?".
  String get text => [
    for (final answer in read)
      _sentence(
        '${answer.question.label}'
        '${answer.question.label.endsWith('?') ? '' : ':'} ${answer.text}',
      ),
    if (unreadLine case final line?) _sentence(line),
  ].join(' ');
}

/// [text] with a period, unless it already ends as a sentence does.
String _sentence(String text) =>
    text.endsWith('.') || text.endsWith('!') || text.endsWith('?')
    ? text
    : '$text.';
