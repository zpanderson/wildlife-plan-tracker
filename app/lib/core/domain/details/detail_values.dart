/// One answer as it is stored (`entry_details.value`): reading it, writing
/// it, checking it and showing it (S10-2; docs/design/log-details.md 6.1
/// "What `value` holds" and 6.10).
///
/// What each kind stores is a wire format once v0.8.0 ships (D6). A value is
/// written in one form only and read tolerantly: what this build doesn't
/// know reads as not answered and is kept (D16).
library;

import 'dart:convert';

import '../formatting.dart';
import '../number_input.dart';
import '../text_input.dart';
import 'work_details.dart';

/// The longest text answer, in characters.
const maxDetailTextLength = 200;

/// The largest number an answer takes.
const maxDetailNumber = 1000000000.0;

/// "Enter a number of 0 or more".
const detailNumberMessage = 'Enter a number of 0 or more';

/// A number as it is stored: no sign, no commas, and no zeros that add
/// nothing.
final _storedNumber = RegExp(r'^(0|[1-9][0-9]*)(\.[0-9]*[1-9])?$');

// ---------------------------------------------------------------------------
// Reading

/// The option keys chosen in [value], as stored, whether or not this build
/// knows them; null when [value] isn't of the shape of [kind], or the kind
/// has no options.
Set<String>? _chosenKeys(DetailKind? kind, String? value) {
  if (value == null) return const {};
  switch (kind) {
    case DetailKind.yesNo || DetailKind.choice:
      return isDetailKeySegment(value) ? {value} : null;
    case DetailKind.choices:
      final Object? list;
      try {
        list = jsonDecode(value);
      } on FormatException {
        return null;
      }
      if (list is! List<Object?>) return null;
      final keys = <String>{};
      for (final key in list) {
        if (key is! String || !isDetailKeySegment(key)) return null;
        keys.add(key);
      }
      return keys;
    case DetailKind.text || DetailKind.number || null:
      return null;
  }
}

/// The options of [question] chosen in the stored [value], in the file's
/// order. Options this build doesn't know are left out; empty for a text or
/// a number.
List<DetailOption> chosenOptions(DetailQuestion question, String? value) {
  final keys = _chosenKeys(question.kind, value) ?? const {};
  return [
    for (final option in question.options)
      if (keys.contains(option.key)) option,
  ];
}

/// The text in the stored [value] of a [DetailKind.text] question, trimmed;
/// null when there is none or [question] is of another kind.
String? detailText(DetailQuestion question, String? value) =>
    question.kind == DetailKind.text && value != null
    ? trimToNull(value)
    : null;

/// The number in the stored [value] of a [DetailKind.number] question; null
/// when there is none, it can't be read, or [question] is of another kind.
double? detailNumber(DetailQuestion question, String? value) {
  final digits = _numberDigits(question, value);
  return digits == null ? null : double.parse(digits);
}

/// [detailNumber] with its exact digits.
String? _numberDigits(DetailQuestion question, String? value) =>
    question.kind == DetailKind.number && value != null
    ? _canonicalNumber(value)
    : null;

/// Whether the stored [value] answers [question], as far as this build can
/// read it.
bool isDetailAnswered(DetailQuestion question, String? value) =>
    detailAnswerText(question, value) != null;

/// Whether the stored [value] has something this build can't read: a
/// question of an unknown kind, an unknown option, or another shape than the
/// kind's. It is kept as it is (D16).
bool hasUnreadablePart(DetailQuestion question, String? value) {
  if (value == null) return false;
  switch (question.kind) {
    case DetailKind.text:
      return false;
    case DetailKind.number:
      return detailNumber(question, value) == null;
    case DetailKind.yesNo || DetailKind.choice || DetailKind.choices:
      final keys = _chosenKeys(question.kind, value);
      return keys == null ||
          keys.length > chosenOptions(question, value).length;
    case null:
      return true;
  }
}

/// The stored [value] in words: "Milo, cowpeas", "1,250.5", "Yes",
/// "Dozer, Herbicide" (options in the file's order); null when there is
/// nothing this build can read.
String? detailAnswerText(DetailQuestion question, String? value) {
  switch (question.kind) {
    case DetailKind.text:
      return detailText(question, value);
    case DetailKind.number:
      // Every digit, where [formatNumber] alone would round to two places.
      final digits = _numberDigits(question, value)?.split('.');
      if (digits == null) return null;
      return [
        formatNumber(int.parse(digits.first)),
        ...digits.skip(1),
      ].join('.');
    case DetailKind.yesNo || DetailKind.choice || DetailKind.choices:
      final chosen = chosenOptions(question, value);
      return chosen.isEmpty ? null : chosen.map((o) => o.label).join(', ');
    case null:
      return null;
  }
}

// ---------------------------------------------------------------------------
// Writing

/// What a text or number field opens with for the stored [value]: empty
/// when it isn't answered or can't be read.
String detailFieldText(DetailQuestion question, String? value) =>
    detailText(question, value) ?? _numberDigits(question, value) ?? '';

/// What to store when the text or number field of [question] holds [typed]
/// and [stored] is what it opened with: null for an empty field. [stored] is
/// given back as it is while the field still says the same, so a value this
/// build can't read is kept. Text that [detailInputError] refuses comes back
/// as typed, so the form still counts as changed; the save is blocked on it.
String? typedDetail(
  DetailQuestion question, {
  required String? stored,
  required String typed,
}) {
  final text = typed.trim();
  if (text == detailFieldText(question, stored)) return stored;
  final number = question.kind == DetailKind.number
      ? _canonicalNumber(text)
      : null;
  return number ?? trimToNull(text);
}

/// What to store when [option] is chosen, or no longer [chosen], in an
/// answer now [stored]: null when nothing is left. A [DetailKind.choices]
/// answer keeps its other options, those this build doesn't know too (D16).
String? chosenDetail(
  DetailQuestion question, {
  required String? stored,
  required String option,
  required bool chosen,
}) {
  if (question.kind != DetailKind.choices) {
    if (chosen) return option;
    return stored == option ? null : stored;
  }
  final keys = {...?_chosenKeys(question.kind, stored)};
  chosen ? keys.add(option) : keys.remove(option);
  return _choicesValue(keys);
}

/// [value] in the one written form of [kind], for the write path to store
/// and to compare (S10-1): trimmed, a number and a list of options as
/// [typedDetail] and [chosenDetail] write them; null when it is empty. A
/// value not of [kind]'s shape comes back trimmed, for
/// [isStoredDetailValue] to refuse.
String? storedDetailValue(DetailKind kind, String? value) {
  final text = value == null ? null : trimToNull(value);
  if (text == null) return null;
  switch (kind) {
    case DetailKind.text || DetailKind.yesNo || DetailKind.choice:
      return text;
    case DetailKind.number:
      return _canonicalNumber(text) ?? text;
    case DetailKind.choices:
      final keys = _chosenKeys(kind, text);
      return keys == null ? text : _choicesValue(keys);
  }
}

/// The [DetailKind.choices] answer to store when a form that opened with
/// [opened] now shows [now] and the row holds [stored] (S10-1): the stored
/// list with the options the form added and removed (D16, D41), so an option
/// another phone added meanwhile, or this build doesn't know, stays. A
/// [stored] value that can't be read as a list gives way to [now].
String? mergeDetailChoices({
  required String? stored,
  required String? opened,
  required String? now,
}) {
  Set<String>? keys(String? value) => _chosenKeys(DetailKind.choices, value);
  final after = keys(now) ?? const {};
  final before = keys(opened) ?? const {};
  final kept = keys(stored);
  if (kept == null) return _choicesValue(after);
  return _choicesValue(
    {...kept, ...after.difference(before)}..removeAll(before.difference(after)),
  );
}

/// The one written form of a [DetailKind.choices] answer: sorted, each once,
/// null when empty.
String? _choicesValue(Set<String> keys) =>
    keys.isEmpty ? null : jsonEncode(keys.toList()..sort());

/// [text] as a number is stored: "1,250.50" as "1250.5"; null when it isn't
/// a number from 0 to [maxDetailNumber].
String? _canonicalNumber(String text) {
  final number = readDecimal(text);
  if (number == null || !isWithinMax(number.value, maxDetailNumber)) {
    return null;
  }
  final digits = text.replaceAll(',', '').trim().split('.');
  final whole = digits.first.replaceFirst(RegExp('^0+'), '');
  final fraction = digits.length == 1
      ? ''
      : digits.last.replaceFirst(RegExp(r'0+$'), '');
  return '${whole.isEmpty ? '0' : whole}${fraction.isEmpty ? '' : '.$fraction'}';
}

// ---------------------------------------------------------------------------
// Checking (6.10): a value's own shape blocks a save, and nothing else does

/// What is wrong with [typed] in the text or number field of [question], or
/// null. An empty field is never wrong.
String? detailInputError(DetailQuestion question, String typed) {
  switch (question.kind) {
    case DetailKind.text:
      return maxLengthError(typed, maxDetailTextLength);
    case DetailKind.number:
      if (typed.trim().isEmpty) return null;
      final number = readDecimal(typed);
      if (number == null) return detailNumberMessage;
      return isWithinMax(number.value, maxDetailNumber)
          ? null
          : tooLargeMessage(maxDetailNumber);
    case DetailKind.yesNo || DetailKind.choice || DetailKind.choices || null:
      return null;
  }
}

/// Whether [value] is written as an answer of [kind] is stored, for the
/// write path to refuse any other (D11). An option key is checked for its
/// shape only, since one this build doesn't know is kept.
bool isStoredDetailValue(DetailKind kind, String value) {
  switch (kind) {
    case DetailKind.text:
      return trimToNull(value) == value &&
          characterCount(value) <= maxDetailTextLength;
    case DetailKind.number:
      return _storedNumber.hasMatch(value) &&
          isWithinMax(double.parse(value), maxDetailNumber);
    case DetailKind.yesNo:
      return yesNoOptions.any((option) => option.key == value);
    case DetailKind.choice:
      return isDetailKeySegment(value);
    case DetailKind.choices:
      final keys = _chosenKeys(kind, value);
      return keys != null && _choicesValue(keys) == value;
  }
}
