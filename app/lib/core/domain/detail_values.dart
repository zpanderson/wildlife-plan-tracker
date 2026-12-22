/// What `entry_details` holds: the shape of a question's key and of each
/// kind of answer (S10-1, D84; log details design 6.1, 6.10). The written
/// forms are a wire format (D6): they never change.
///
/// The questions themselves, and an answer's text for display, are data
/// (S10-2, D85); nothing here knows one.
library;

import 'dart:convert';

import 'text_input.dart';

/// The kinds of answer, each with one written form.
enum DetailValueKind {
  /// The text, trimmed, 1 to [maxDetailTextLength] characters.
  text,

  /// A plain decimal with a point and no unit: `2.5`.
  number,

  /// `yes` or `no`.
  yesNo,

  /// One option's key.
  choice,

  /// A JSON list of option keys, sorted, each once, never empty:
  /// `["shooting","trapping"]`.
  choices,
}

/// The most characters (as a person counts them) a `text` answer has.
const maxDetailTextLength = 200;

/// The largest `number` answer.
const maxDetailNumber = 1000000000;

/// What a `yesNo` answer holds.
const detailYesNoValues = ['yes', 'no'];

final _detailKey = RegExp(r'^[a-z][a-z0-9_]*\.[a-z][a-z0-9_]*$');
final _optionKey = RegExp(r'^[a-z][a-z0-9_]*$');
final _number = RegExp(r'^([0-9]+)(?:\.([0-9]+))?$');
final _leadingZeros = RegExp(r'^0+(?=[0-9])');
final _trailingZeros = RegExp(r'0+$');

/// Whether [key] is a question's key: a set and a question, each a
/// lowercase word, joined with a dot (`food_plot.crops`).
bool isDetailKey(String key) => _detailKey.hasMatch(key);

/// The option keys of a stored `choices` answer, or null when [value] is
/// null or isn't a list of texts (read as not answered, D16).
Set<String>? readDetailChoices(String? value) {
  if (value == null) return null;
  final Object? list;
  try {
    list = jsonDecode(value);
  } on FormatException {
    return null;
  }
  if (list is! List<Object?> || list.any((o) => o is! String)) return null;
  return list.cast<String>().toSet();
}

/// [options] in the one written form of a `choices` answer, or null (not
/// answered) for none.
String? writeDetailChoices(Set<String> options) =>
    options.isEmpty ? null : jsonEncode(options.toList()..sort());

/// [value] in [kind]'s written form: trimmed, a number without needless
/// zeros, options sorted and each once; null when it is empty. A value that
/// isn't of [kind]'s shape comes back trimmed, for [detailValueProblem] to
/// refuse.
String? cleanDetailValue(DetailValueKind kind, String? value) {
  final text = value == null ? null : trimToNull(value);
  if (text == null) return null;
  switch (kind) {
    case DetailValueKind.text ||
        DetailValueKind.yesNo ||
        DetailValueKind.choice:
      return text;
    case DetailValueKind.number:
      final match = _number.firstMatch(text);
      if (match == null) return text;
      final whole = match[1]!.replaceFirst(_leadingZeros, '');
      final fraction = (match[2] ?? '').replaceFirst(_trailingZeros, '');
      return fraction.isEmpty ? whole : '$whole.$fraction';
    case DetailValueKind.choices:
      final options = readDetailChoices(text);
      return options == null ? text : writeDetailChoices(options);
  }
}

/// Why [value], in its written form ([cleanDetailValue]), can't be stored as
/// an answer of [kind] (design 6.10), or null when it can. Null, not
/// answered, always can.
///
/// The options of [opened], the stored answer the form opened with, are
/// kept whatever they are (D16); only new ones must be well formed.
String? detailValueProblem(
  DetailValueKind kind,
  String? value, {
  String? opened,
}) {
  if (value == null) return null;
  switch (kind) {
    case DetailValueKind.text:
      return characterCount(value) > maxDetailTextLength
          ? 'has more than $maxDetailTextLength characters'
          : null;
    case DetailValueKind.number:
      final match = _number.firstMatch(value);
      if (match == null) return 'is not a plain number';
      // Compared as written: a double would round a long fraction away.
      final whole = BigInt.parse(match[1]!);
      final max = BigInt.from(maxDetailNumber);
      return whole > max || (whole == max && match[2] != null)
          ? 'is above $maxDetailNumber'
          : null;
    case DetailValueKind.yesNo:
      return detailYesNoValues.contains(value) ? null : 'is not yes or no';
    case DetailValueKind.choice:
      return _optionKey.hasMatch(value) ? null : 'is not an option key';
    case DetailValueKind.choices:
      final options = readDetailChoices(value);
      if (options == null) return 'is not a list of option keys';
      final kept = readDetailChoices(opened) ?? const {};
      return options.difference(kept).every(_optionKey.hasMatch)
          ? null
          : 'has an option that is not an option key';
  }
}

/// The `choices` answer to store when a form that opened with [opened] now
/// shows [now] and the row holds [stored]: the stored list with the options
/// the form added and removed (D16), so an option another phone added
/// meanwhile, or this build doesn't know, stays. A [stored] value that isn't
/// a list gives way to [now].
String? mergeDetailChoices({
  required String? stored,
  required String? opened,
  required String? now,
}) {
  final after = readDetailChoices(now) ?? const {};
  if (stored != null && readDetailChoices(stored) == null) {
    return writeDetailChoices(after);
  }
  final before = readDetailChoices(opened) ?? const {};
  return writeDetailChoices(
    {...?readDetailChoices(stored), ...after.difference(before)}
      ..removeAll(before.difference(after)),
  );
}
