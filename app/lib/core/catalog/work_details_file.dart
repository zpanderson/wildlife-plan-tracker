import 'dart:convert';

import '../domain/details/entry_marks.dart' show entryMarkSet;
import '../domain/details/work_details.dart';
import '../domain/report/form_definition.dart' show isWellFormedFormKey;
import 'data_file_checks.dart';

export '../domain/details/work_details.dart';

// Pure Dart with only `dart:` and relative imports, like the other bundled
// data parsers.

const _file = 'work_details.json';

/// Parses `work_details.json`, what Log work asks about a job (S10-2; D85;
/// docs/design/log-details.md 6.2).
///
/// Throws a [FormatException] naming what is wrong for a file that isn't
/// used: a `format` other than [supportedDataFormat] (D13), a missing or
/// malformed entry, a set, question or option key that is malformed or
/// repeated, the reserved set name `entry` (D90), a practice in two sets, and a `showWhen` that names no earlier
/// question of its set or an option that question hasn't got.
///
/// What this build doesn't know is read, not refused (D16): an unknown
/// property is ignored, a question of an unknown kind is kept but never
/// asked, and an unknown `ask` reads as "more". Whether the practices and
/// the form's fields exist is not checked here.
WorkDetails parseWorkDetails(String json) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException catch (e) {
    throw FormatException('$_file is not valid JSON: ${e.message}');
  }
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('$_file must be a JSON object');
  }
  final format = checkDataFormat(decoded, _file);
  final version = decoded['version'];
  if (version is! int || version < 1) {
    throw FormatException(
      '$_file "version" must be a positive integer, not $version',
    );
  }
  final updated = parseIsoDate(_text(decoded, 'updated', 'the file'));
  if (updated == null) _fail('"updated" must be a real date (YYYY-MM-DD)');
  final form = _text(decoded, 'form', 'the file');
  if (!isWellFormedFormKey(form)) _fail('"form" is malformed: $form');

  final sets = <DetailSet>[];
  final setKeys = <String>{};
  final catalogKeys = <String>{};
  for (final raw in _maps(decoded, 'sets', 'the file')) {
    final set = _set(raw, form);
    if (!setKeys.add(set.key)) _fail('the set ${set.key} is repeated');
    // D90: what the app says about an entry itself.
    if (set.key == entryMarkSet) {
      _fail('the set name $entryMarkSet is reserved');
    }
    for (final key in set.catalogKeys) {
      if (!catalogKeys.add(key)) _fail('$key is named twice in "catalogKeys"');
    }
    sets.add(set);
  }
  return WorkDetails(
    format: format,
    version: version,
    updated: updated,
    form: form,
    sets: sets,
  );
}

DetailSet _set(Map<String, Object?> json, String form) {
  final key = _segment(json, 'a set');
  final where = 'the set $key';
  final questions = <String, DetailQuestion>{};
  for (final raw in _maps(json, 'questions', where)) {
    final question = _question(raw, key, questions);
    if (questions.containsKey(question.key)) {
      _fail('the question ${question.detailKey} is repeated');
    }
    questions[question.key] = question;
  }
  final yearFirst = [
    if (json['yearFirst'] != null)
      for (final raw in _maps(json, 'yearFirst', where))
        YearLines(
          label: _optionalText(raw, 'label', where),
          fields: [
            for (final field in _texts(raw, 'fields', where))
              if (isWellFormedFormKey(field))
                '$form.$field'
              else
                _fail('$where names the malformed field $field'),
          ],
        ),
  ];
  final about = _optionalText(json, 'about', where);
  if (yearFirst.isNotEmpty && about == null) {
    _fail('$where has "yearFirst" and no "about"');
  }
  return DetailSet(
    key: key,
    catalogKeys: _texts(json, 'catalogKeys', where),
    about: about,
    questions: questions.values.toList(),
    yearFirst: yearFirst,
  );
}

/// The question [json] of the set [setKey]; [earlier] are the set's
/// questions before it.
DetailQuestion _question(
  Map<String, Object?> json,
  String setKey,
  Map<String, DetailQuestion> earlier,
) {
  final key = _segment(json, 'a question of the set $setKey');
  final where = 'the question $setKey.$key';
  final kind = DetailKind.fromName(_text(json, 'kind', where));
  final DetailCondition? showWhen;
  final DetailAsk ask;
  if (json['showWhen'] == null) {
    showWhen = null;
    ask = _text(json, 'ask', where) == DetailAsk.first.name
        ? DetailAsk.first
        : DetailAsk.more;
  } else {
    final condition = _map(json['showWhen'], '"showWhen" of $where');
    showWhen = DetailCondition(
      question: _text(condition, 'question', where),
      options: _texts(condition, 'options', where).toSet(),
    );
    final controller = earlier[showWhen.question];
    if (controller == null) {
      _fail('$where shows for ${showWhen.question}, no earlier question');
    }
    final known = {for (final option in controller.options) option.key};
    final unknown = showWhen.options.difference(known);
    if (controller.kind != null && unknown.isNotEmpty) {
      _fail(
        '$where shows for options that ${controller.detailKey} lacks: '
        '${unknown.join(', ')}',
      );
    }
    ask = controller.ask;
  }
  return DetailQuestion(
    setKey: setKey,
    key: key,
    kind: kind,
    label: _text(json, 'label', where),
    ask: ask,
    hint: _optionalText(json, 'hint', where),
    help: readHelp(json['help']),
    options: kind == DetailKind.choice || kind == DetailKind.choices
        ? _options(json, where)
        : const [],
    showWhen: showWhen,
  );
}

List<DetailOption> _options(Map<String, Object?> json, String where) {
  final options = <String, DetailOption>{};
  for (final raw in _maps(json, 'options', where)) {
    final key = _segment(raw, 'an option of $where');
    if (options.containsKey(key)) _fail('$where repeats the option $key');
    options[key] = DetailOption(
      key: key,
      label: _text(raw, 'label', 'the option $key of $where'),
    );
  }
  if (options.isEmpty) _fail('$where has no options');
  return options.values.toList();
}

Never _fail(String reason) => throw FormatException('$_file: $reason');

String _segment(Map<String, Object?> json, String where) {
  final key = _text(json, 'key', where);
  if (!isDetailKeySegment(key)) _fail('the key "$key" of $where is malformed');
  return key;
}

String _text(Map<String, Object?> json, String name, String where) =>
    _optionalText(json, name, where) ?? _fail('$where has no "$name"');

String? _optionalText(Map<String, Object?> json, String name, String where) {
  final value = json[name];
  if (value == null) return null;
  if (value is! String || !isCleanText(value)) {
    _fail('"$name" of $where must be text');
  }
  return value;
}

Map<String, Object?> _map(Object? value, String where) =>
    value is Map<String, Object?> ? value : _fail('$where must be an object');

List<Object?> _list(Map<String, Object?> json, String name, String where) {
  final value = json[name];
  return value is List<Object?>
      ? value
      : _fail('"$name" of $where must be a list');
}

List<Map<String, Object?>> _maps(
  Map<String, Object?> json,
  String name,
  String where,
) => [
  for (final value in _list(json, name, where))
    _map(value, 'each of "$name" of $where'),
];

/// A list of at least one text.
List<String> _texts(Map<String, Object?> json, String name, String where) {
  final values = [
    for (final value in _list(json, name, where))
      if (value is String && isCleanText(value))
        value
      else
        _fail('"$name" of $where must hold texts'),
  ];
  if (values.isEmpty) _fail('"$name" of $where is empty');
  return values;
}
