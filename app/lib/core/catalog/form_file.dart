// The parser of TPWD's form file, `assets/forms/pwd_888.json` (S06-2;
// design 6.4; D13, D16, D39, D49). Pure Dart with only `dart:` and relative
// imports, so the form's layout generator under `tool/` can import it.
import 'dart:convert';

import '../domain/activity.dart';
import '../domain/report/form_definition.dart';
import '../domain/report/form_page_spec.dart';
import 'data_file_checks.dart';
import 'form_page_file.dart';

export '../domain/report/form_definition.dart' show isWellFormedFormKey;

/// A key segment: lowercase letters, digits, `_` and `-`.
final _segment = RegExp(r'^[a-z0-9_-]+$');

final _sha256 = RegExp(r'^[0-9a-f]{64}$');

/// Parses the form file's JSON text (D13).
///
/// Throws a [FormatException] naming what is wrong when the file isn't
/// one this build can read: a `format` other than [supportedDataFormat], a
/// missing or malformed required entry, a malformed or repeated key, a part
/// or item key reserved for the answers (`item_for`, S06-4). What
/// this build doesn't know is read, not refused (D16): a field of an
/// unknown kind is kept as its label, an unknown fill rule fills nothing,
/// and entries it doesn't read are left alone. A file with no `logo` entry
/// has no logo, and one with no `layout` has none; a `layout` is read with
/// design 6.4's tolerance (`form_page_file.dart`).
///
/// [rules] are the fill rules this build knows: all of them by default. A
/// test gives an older build's list to read a newer file as that build
/// does (S07-14 AC3).
FormDefinition parseFormDefinition(String json, {Set<FillRuleName>? rules}) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException catch (e) {
    throw FormatException('Form file is not valid JSON: ${e.message}');
  }
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Form file must be a JSON object');
  }
  final format = checkDataFormat(decoded, 'form file');
  final version = decoded['version'];
  if (version is! int || version < 1) {
    throw const FormatException(
      'Form file "version" must be a positive integer',
    );
  }
  final form = _string(decoded, 'form', 'form file');
  if (!_segment.hasMatch(form)) {
    throw FormatException('Form file "form" is not a key segment: $form');
  }
  final parser = _Parser(form, rules ?? FillRuleName.values.toSet());
  final parts = _list(decoded, 'parts', 'form file');
  return FormDefinition(
    format: format,
    version: version,
    form: form,
    number: _string(decoded, 'number', 'form file'),
    revision: _string(decoded, 'revision', 'form file'),
    source: _source(_map(decoded, 'source', 'form file')),
    logo: decoded['logo'] == null
        ? null
        : _logo(_map(decoded, 'logo', 'form file')),
    catalogNotOnForm: decoded['catalogNotOnForm'] == null
        ? const []
        : _strings(decoded, 'catalogNotOnForm', 'form file'),
    parts: [
      for (final (i, part) in parts.indexed)
        parser.part(_asMap(part, 'part $i')),
    ],
    layout: _layout(decoded),
  );
}

/// The file's `layout` (S06-10 AC14), read by `form_page_file.dart`; null
/// when the file has none.
FormPageSpec? _layout(Map<String, Object?> decoded) =>
    decoded['layout'] == null ? null : parseFormPageSpec(decoded['layout']);

FormSource _source(Map<String, Object?> json) {
  const where = 'source';
  final retrievedText = _string(json, 'retrieved', where);
  final retrieved = parseIsoDate(retrievedText);
  if (retrieved == null) {
    throw FormatException('$where "retrieved" is not a date: $retrievedText');
  }
  return FormSource(
    name: _string(json, 'name', where),
    publisher: _string(json, 'publisher', where),
    title: _string(json, 'title', where),
    code: _string(json, 'code', where),
    url: _string(json, 'url', where),
    sha256: _hash(json, where),
    retrieved: retrieved,
    credit: _string(json, 'credit', where),
    terms: _string(json, 'terms', where),
  );
}

FormLogo _logo(Map<String, Object?> json) {
  const where = 'logo';
  final pixels = json['pixels'];
  if (pixels is! List<Object?> ||
      pixels.length != 2 ||
      pixels.any((p) => p is! int || p < 1)) {
    throw const FormatException('logo "pixels" must be [width, height]');
  }
  return FormLogo(
    asset: _string(json, 'asset', where),
    sha256: _hash(json, where),
    width: pixels[0]! as int,
    height: pixels[1]! as int,
    from: _string(json, 'from', where),
    credit: _string(json, 'credit', where),
  );
}

final class _Parser {
  _Parser(this.form, this.rules);

  final String form;

  /// The fill rules this build knows.
  final Set<FillRuleName> rules;
  final _seen = <String>{};
  final _partKeys = <String>{};

  FormPart part(Map<String, Object?> json) {
    final key = _formKey(json, 'part');
    // A part key used twice is refused, as a repeated field key is
    // (S06-4 AC7; D06-1).
    if (!_partKeys.add(key)) {
      throw FormatException('Part key $key is repeated');
    }
    final where = 'part $key';
    final activityName = json['activity'];
    if (activityName != null && activityName is! String) {
      throw FormatException('$where "activity" must be a string');
    }
    return FormPart(
      key: key,
      title: _string(json, 'title', where),
      activity: activityName == null
          ? null
          : _activity(activityName as String, where),
      note: _optionalString(json, 'note', where),
      items: [
        for (final (i, item) in _list(json, 'items', where).indexed)
          this.item(_asMap(item, '$where item $i')),
      ],
    );
  }

  FormItem item(Map<String, Object?> json) {
    final key = _formKey(json, 'item');
    final where = 'item $key';
    final prefix = '$form.$key';
    return FormItem(
      key: key,
      title: _string(json, 'title', where),
      note: _optionalString(json, 'note', where),
      catalogKeys: json['catalogKeys'] == null
          ? const []
          : _strings(json, 'catalogKeys', where),
      placeBy: json['placeBy'] == null
          ? null
          : _placeBy(_map(json, 'placeBy', where), '$where "placeBy"'),
      fields: _fields(json, prefix, where),
    );
  }

  ItemPlace _placeBy(Map<String, Object?> json, String where) => ItemPlace(
    detail: _string(json, 'detail', where),
    option: _string(json, 'option', where),
  );

  List<FormFieldDef> _fields(
    Map<String, Object?> json,
    String prefix,
    String where,
  ) {
    if (json['fields'] == null) return const [];
    return [
      for (final (i, field) in _list(json, 'fields', where).indexed)
        this.field(_asMap(field, '$where field $i'), prefix),
    ];
  }

  FormFieldDef field(Map<String, Object?> json, String prefix) {
    final key = _string(json, 'key', 'field under $prefix');
    if (!_segment.hasMatch(key)) {
      throw FormatException('Field key "$key" under $prefix is malformed');
    }
    final fullKey = '$prefix.$key';
    if (!_seen.add(fullKey)) {
      throw FormatException('Field key $fullKey is repeated');
    }
    final where = 'field $fullKey';
    final kindName = _string(json, 'kind', where);
    final kind = FormFieldKind.fromName(kindName);
    final carry = json['carry'];
    if (carry != null && carry is! bool) {
      throw FormatException('$where "carry" must be true or false');
    }
    final options = kind == FormFieldKind.choice
        ? _options(json, where)
        : const <FormOption>[];
    return FormFieldDef(
      key: key,
      fullKey: fullKey,
      kind: kind,
      kindName: kindName,
      label: _optionalString(json, 'label', where),
      group: _optionalString(json, 'group', where),
      wordField: _optionalPositiveInt(json, 'wordField', where),
      options: options,
      carry: carry == true,
      fill: json['fill'] == null
          ? null
          : _fill(_map(json, 'fill', where), rules),
      fields: _fields(json, fullKey, where),
    );
  }

  List<FormOption> _options(Map<String, Object?> json, String where) {
    final raw = _list(json, 'options', where);
    if (raw.isEmpty) throw FormatException('$where has no options');
    final keys = <String>{};
    return [
      for (final (i, option) in raw.indexed)
        () {
          final map = _asMap(option, '$where option $i');
          final key = _string(map, 'key', '$where option $i');
          if (!_segment.hasMatch(key) || !keys.add(key)) {
            throw FormatException('$where option "$key" is malformed');
          }
          final wordField = _optionalPositiveInt(map, 'wordField', where);
          if (wordField == null) {
            throw FormatException('$where option $key has no "wordField"');
          }
          return FormOption(
            key: key,
            label: _string(map, 'label', '$where option $key'),
            wordField: wordField,
          );
        }(),
    ];
  }

  String _formKey(Map<String, Object?> json, String what) {
    final key = _string(json, 'key', what);
    if (!isWellFormedFormKey(key)) {
      throw FormatException('The $what key "$key" is malformed');
    }
    // `item_for` is the answers' (S06-4; design 6.4, 6.6, Q228).
    if (isReservedFormKey(key)) {
      throw FormatException('The $what key "$key" is reserved');
    }
    return key;
  }
}

/// A `fill` entry: a rule this build doesn't know (not among [rules]), or
/// whose parameters it can't read, is kept by name and fills nothing
/// (design 6.4, D16).
FillRule _fill(Map<String, Object?> json, Set<FillRuleName> rules) {
  final name = json['rule'];
  if (name is! String || name.isEmpty) {
    throw const FormatException('A "fill" entry has no "rule"');
  }
  var known = FillRuleName.fromName(name);
  if (!rules.contains(known)) known = null;
  final unit = json['unit'];
  final number = json['number'];
  final featureType = json['featureType'];
  final activityName = json['activity'];
  final catalogKeys = json['catalogKeys'];
  final scope = json['scope'];
  final from = json['from'];
  final what = json['what'];
  final activity = activityName is String
      ? Activity.values.asNameMap()[activityName]
      : null;
  final keys = catalogKeys is List<Object?>
      ? [for (final k in catalogKeys) ?(k is String ? k : null)]
      : const <String>[];
  // One `detail` reads as a list of one.
  final detail = json['detail'];
  final details = detail == null ? _keys(json['details']) : _keys([detail]);
  final options = json['options'] == null
      ? const <String>[]
      : _keys(json['options']);
  final when = _condition(json['when']);
  // Without its condition a rule would read too many entries.
  final badCondition = json['when'] != null && when == null;
  final parts = json['with'];
  final unreadable = switch (known) {
    FillRuleName.loggedAmount || FillRuleName.largestAmount => unit is! String,
    FillRuleName.amountWhere => unit is! String || badCondition,
    FillRuleName.detailChecked =>
      details == null || options == null || badCondition,
    FillRuleName.detailText => details == null || badCondition,
    FillRuleName.detailChoice ||
    FillRuleName.detailSum ||
    FillRuleName.detailEach => details?.length != 1 || badCondition,
    FillRuleName.workDate => number is! int || number < 1,
    FillRuleName.featureCount ||
    FillRuleName.featureAny => featureType is! String,
    // One or the other: what it adds up, or what it counts.
    FillRuleName.placesAmount => (unit is String) == (featureType is String),
    FillRuleName.anyChecked => activity == null,
    FillRuleName.observedFrom => from is! String || from.isEmpty,
    FillRuleName.harvestHas => what is! String || what.isEmpty,
    _ => false,
  };
  if (unreadable) known = null;
  return FillRule(
    name: name,
    known: known,
    unit: unit is String ? unit : null,
    number: number is int ? number : null,
    featureType: featureType is String ? featureType : null,
    activity: activity,
    catalogKeys: List.unmodifiable(keys),
    scope: scope is String ? scope : null,
    from: from is String ? from : null,
    what: what is String ? what : null,
    details: details ?? const [],
    options: options ?? const [],
    when: when,
    withAmount: parts is List<Object?> && parts.contains('amount'),
    withDate: parts is List<Object?> && parts.contains('date'),
    withNestBoxChecks:
        parts is List<Object?> && parts.contains('nestBoxChecks'),
  );
}

/// [value] as a list of one or more keys; null for anything else.
List<String>? _keys(Object? value) =>
    value is List<Object?> &&
        value.isNotEmpty &&
        value.every((key) => key is String && key.isNotEmpty)
    ? List.unmodifiable(value.cast<String>())
    : null;

/// A rule's `when`; null for none, or for one this build can't read.
FillCondition? _condition(Object? value) {
  if (value is! Map<String, Object?>) return null;
  final detail = value['detail'];
  final options = _keys(value['options']);
  return detail is String && options != null
      ? FillCondition(detail: detail, options: options)
      : null;
}

Activity _activity(String name, String where) {
  final activity = Activity.values.asNameMap()[name];
  if (activity == null) {
    throw FormatException('$where "activity" is unknown: $name');
  }
  return activity;
}

Map<String, Object?> _asMap(Object? value, String where) {
  if (value is! Map<String, Object?>) {
    throw FormatException('$where must be a JSON object');
  }
  return value;
}

Map<String, Object?> _map(Map<String, Object?> json, String key, String where) {
  final value = json[key];
  if (value is! Map<String, Object?>) {
    throw FormatException('$where "$key" must be a JSON object');
  }
  return value;
}

List<Object?> _list(Map<String, Object?> json, String key, String where) {
  final value = json[key];
  if (value is! List<Object?>) {
    throw FormatException('$where "$key" must be a list');
  }
  return value;
}

List<String> _strings(Map<String, Object?> json, String key, String where) => [
  for (final value in _list(json, key, where))
    if (value is String && value.isNotEmpty)
      value
    else
      throw FormatException('$where "$key" must hold strings'),
];

String _string(Map<String, Object?> json, String key, String where) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$where "$key" must be a non-empty string');
  }
  return value;
}

String? _optionalString(Map<String, Object?> json, String key, String where) {
  if (json[key] == null) return null;
  return _string(json, key, where);
}

int? _optionalPositiveInt(Map<String, Object?> json, String key, String where) {
  final value = json[key];
  if (value == null) return null;
  if (value is! int || value < 1) {
    throw FormatException('$where "$key" must be a positive integer');
  }
  return value;
}

String _hash(Map<String, Object?> json, String where) {
  final value = _string(json, 'sha256', where);
  if (!_sha256.hasMatch(value)) {
    throw FormatException('$where "sha256" is not a SHA-256: $value');
  }
  return value;
}
