/// The form's lines filled from what entries say about their work (S10-3;
/// D85, D86; docs/design/log-details.md 6.3, 6.4): the rules
/// `detailChecked`, `detailText`, `detailChoice`, `detailSum`,
/// `detailEach` and `amountWhere`.
///
/// Each reads the entries in its scope, which `form_values.dart` gives in
/// date order. Entries that disagree are both true: none is dropped, and an
/// entry that doesn't say adds nothing. Pure.
library;

import '../details/entry_answers.dart';
import '../entry_rules.dart';
import '../formatting.dart';
import '../practice_unit.dart';
import 'answer_rules.dart';
import 'form_definition.dart';

/// One of the year's entries with its answers that count (`readAnswers`),
/// by detail key.
final class DetailedEntry {
  const DetailedEntry(this.entry, this.answers);

  final EntryInfo entry;
  final Map<String, DetailAnswer> answers;

  /// Whether the answer under [detail] has one of [options].
  bool hasOption(String detail, Iterable<String> options) =>
      answers[detail]?.options.any((o) => options.contains(o.key)) ?? false;
}

/// The entries whose answer meets [condition]; all of them with none.
List<DetailedEntry> entriesWhere(
  Iterable<DetailedEntry> entries,
  FillCondition? condition,
) => [
  for (final entry in entries)
    if (condition == null ||
        entry.hasOption(condition.detail, condition.options))
      entry,
];

/// `detailChecked`: whether an entry chose one of [options] in one of
/// [details]; with no options, whether one has an answer at all.
bool detailIsChecked(
  Iterable<DetailedEntry> entries,
  List<String> details,
  List<String> options,
) => entries.any(
  (entry) => details.any(
    (detail) => options.isEmpty
        ? entry.answers.containsKey(detail)
        : entry.hasOption(detail, options),
  ),
);

/// `detailText`: each different answer once, in date order: "Milo; Wheat,
/// oats". Empty with none.
String detailListText(Iterable<DetailedEntry> entries, List<String> details) =>
    {
      for (final entry in entries)
        for (final detail in details) ?entry.answers[detail]?.text,
    }.join('; ');

/// `detailChoice`: `yes` when an entry says yes, else `no` when one says
/// no, else empty.
String detailYesNo(Iterable<DetailedEntry> entries, String detail) {
  for (final value in [answerYes, answerNo]) {
    if (entries.any((entry) => entry.hasOption(detail, [value]))) return value;
  }
  return '';
}

/// `detailSum`: the numbers added, as a plain number; empty with none.
String detailSumText(Iterable<DetailedEntry> entries, String detail) {
  final numbers = [for (final entry in entries) ?entry.answers[detail]?.number];
  return numbers.isEmpty
      ? ''
      : formatNumber(numbers.reduce((sum, number) => sum + number));
}

/// `detailEach`: one phrase for each entry that says, with its amount and
/// its date in brackets when asked: "Milo, cowpeas (2 acres, Apr 12)". The
/// form is one year's, so the date has none.
String detailEachText(
  Iterable<DetailedEntry> entries,
  String detail, {
  required bool withAmount,
  required bool withDate,
}) => [
  for (final DetailedEntry(:entry, :answers) in entries)
    if (answers[detail]?.text case final text?)
      _withFacts(text, [
        if (withAmount)
          if (entry.amount case final amount? when amount != 0)
            formatAmount(amount, entry.unit),
        if (withDate) _days(entry),
      ]),
].join('; ');

String _withFacts(String text, List<String> facts) =>
    facts.isEmpty ? text : '$text (${facts.join(', ')})';

/// "Apr 12", or "Apr 12 to Apr 14".
String _days(EntryInfo entry) {
  final start = formatMonthDay(entry.startDate);
  final end = formatMonthDay(entry.endDate);
  return start == end ? start : '$start to $end';
}

/// `amountWhere`: what the [entries] add to the year in [unit]
/// (`countedOnce`), as a plain number; empty with none.
String amountWhereText(Iterable<DetailedEntry> entries, PracticeUnit unit) {
  var sum = 0.0;
  for (final DetailedEntry(:entry) in entries) {
    if (entry.unit == unit) sum += entry.yearAmount ?? 0;
  }
  return sum == 0 ? '' : formatNumber(sum);
}
