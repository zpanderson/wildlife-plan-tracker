// The parser of TPWD's plan form file, `assets/forms/pwd_885.json` (S14-1;
// plan-reading design 6.3; D13, D16, D97, D99), which
// `tool/forms/measure_pwd885.py` writes. Pure Dart with only `dart:` and
// relative imports.
import 'dart:convert';

import '../domain/activity.dart';
import '../domain/plan_reading/plan_form.dart';
import '../domain/practice_unit.dart';
import '../domain/report/form_definition.dart' show isWellFormedFormKey;
import 'data_file_checks.dart';

/// Parses the plan form file's JSON text.
///
/// Throws a [FormatException] naming what is wrong when the file isn't one
/// this build can read: a `format` other than [supportedDataFormat], a
/// missing or malformed entry, a repeated key, a field out of its order, or
/// a box or blank with no anchor, side or place. A target naming a field
/// this build doesn't have fills nothing, so the field is read with no
/// target (D16).
PlanForm parsePlanForm(String json) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException catch (e) {
    throw FormatException('Plan form file is not valid JSON: ${e.message}');
  }
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Plan form file must be a JSON object');
  }
  checkDataFormat(decoded, 'plan form file');
  final file = _Entry(decoded, 'plan form file');
  final form = file.entry('form');
  final parts = [
    for (final part in file.entries('parts'))
      PlanFormPart(key: part.key(), title: part.text('title')),
  ];
  final partKeys = _unique(parts.map((p) => p.key), 'part');
  final items = [
    for (final item in file.entries('items')) _item(item, partKeys),
  ];
  _unique(items.map((i) => i.key), 'item');
  final anchors = [
    for (final (i, anchor) in file.entries('anchors').indexed)
      _anchor(anchor, i + 1),
  ];
  final itemsByKey = {for (final item in items) item.key: item};
  final fields = [
    for (final (i, field) in file.entries('fields').indexed)
      _field(field, i + 1, partKeys, itemsByKey, anchors),
  ];
  _unique(fields.map((f) => f.key), 'field');
  final shape = file.entry('shape');
  final wording = shape.texts('wording', empty: true);
  if (shape.integer('fields') != fields.length ||
      wording.length != fields.length + 1) {
    throw FormatException(
      'The shape is not of ${fields.length} fields: '
      '${shape.integer('fields')} and ${wording.length} wordings',
    );
  }
  return PlanForm(
    version: file.integer('version'),
    id: form.text('id'),
    number: form.text('number'),
    edition: form.text('edition'),
    code: form.text('code'),
    name: form.text('name'),
    publisher: form.text('publisher'),
    title: form.texts('title'),
    footer: form.text('footer'),
    pages: form.integer('pages'),
    width: form.number('width'),
    height: form.number('height'),
    sources: [
      for (final source in form.entries('files'))
        PlanFormSource(
          name: source.text('name'),
          url: source.text('url'),
          sha256: source.hash('sha256'),
          retrieved:
              parseIsoDate(source.text('retrieved')) ??
              source.fail('retrieved', 'a date'),
        ),
    ],
    credit: form.text('credit'),
    terms: form.text('terms'),
    parts: List.unmodifiable(parts),
    items: List.unmodifiable(items),
    anchors: List.unmodifiable(anchors),
    fields: List.unmodifiable(fields),
    shape: PlanFormShape(sha256: shape.hash('sha256'), wording: wording),
  );
}

Set<String> _unique(Iterable<String> keys, String what) {
  final seen = <String>{};
  for (final key in keys) {
    if (!seen.add(key)) throw FormatException('The $what $key is repeated');
  }
  return seen;
}

PlanFormItem _item(_Entry json, Set<String> parts) {
  final part = json.text('part');
  return PlanFormItem(
    key: json.key(),
    part: parts.contains(part) ? part : json.fail('part', 'a part'),
    activity:
        Activity.values.asNameMap()[json.text('activity')] ??
        json.fail('activity', 'an activity'),
    title: json.text('title'),
    note: json.optionalText('note'),
    catalogKeys: json.texts('catalogKeys'),
  );
}

PlanFormAnchor _anchor(_Entry json, int id) => PlanFormAnchor(
  id: json.integer('id') == id ? id : json.fail('id', '$id, its place'),
  page: json.integer('page'),
  text: json.text('text'),
  place: json.rect('place'),
);

PlanFormField _field(
  _Entry json,
  int number,
  Set<String> parts,
  Map<String, PlanFormItem> items,
  List<PlanFormAnchor> anchors,
) {
  if (json.integer('n') != number) json.fail('n', '$number, its place');
  final kind =
      PlanFormFieldKind.values.asNameMap()[json.text('kind')] ??
      json.fail('kind', 'a kind of field');
  final itemKey = json.optionalText('item');
  final item = itemKey == null
      ? null
      : items[itemKey] ?? json.fail('item', 'an item');
  final part = item?.part ?? json.text('part');
  if (!parts.contains(part)) json.fail('part', 'a part');
  final printed = kind != PlanFormFieldKind.hidden;
  final anchor = printed ? json.integer('anchor') : 0;
  if (printed && anchor > anchors.length) json.fail('anchor', 'an anchor');
  return PlanFormField(
    number: number,
    kind: kind,
    part: part,
    item: item,
    key: json.key(),
    label: json.text('label'),
    group: json.optionalText('group'),
    target: json.has('target') ? _target(json.entry('target')) : null,
    anchor: printed ? anchors[anchor - 1] : null,
    side: printed
        ? AnchorSide.values.asNameMap()[json.text('side')] ??
              json.fail('side', 'a side')
        : null,
    place: printed ? json.rect('place') : null,
  );
}

/// The target; null when it names something this build doesn't know (D16).
PlanFormTarget? _target(_Entry json) {
  final fill = json.has('fill') ? json.texts('fill') : const <String>[];
  final fields = [for (final name in fill) ?PlanField.fromColumn(name)];
  final beside = PracticeWords.values
      .asNameMap()[json.optionalText('beside') ?? ''];
  final unitName = json.optionalText('unit');
  final unit = PracticeUnit.values.asNameMap()[unitName ?? ''];
  if (fields.length != fill.length ||
      fields.isEmpty == (beside == null) ||
      (unitName != null && unit == null)) {
    return null;
  }
  return PlanFormTarget(
    fill: List.unmodifiable(fields),
    option: json.optionalText('option'),
    unit: unit,
    unitOnForm: json.flag('unitOnForm', otherwise: true),
    beside: beside,
    catalogKeys: json.has('catalogKeys') ? json.texts('catalogKeys') : const [],
  );
}

final _sha256 = RegExp(r'^[0-9a-f]{64}$');

/// A JSON object of the file, with where it is for its errors.
final class _Entry {
  const _Entry(this._json, this._where);

  final Map<String, Object?> _json;
  final String _where;

  Never fail(String name, String wanted) => throw FormatException(
    '$_where "$name" must be $wanted, not ${jsonEncode(_json[name])}',
  );

  bool has(String name) => _json[name] != null;

  _Entry entry(String name) {
    final value = _json[name];
    if (value is! Map<String, Object?>) fail(name, 'an object');
    return _Entry(value, '$_where $name');
  }

  Iterable<_Entry> entries(String name) sync* {
    final value = _json[name];
    if (value is! List<Object?>) fail(name, 'a list');
    for (final (i, entry) in value.indexed) {
      if (entry is! Map<String, Object?>) {
        throw FormatException('$_where $name $i must be an object');
      }
      yield _Entry(entry, '$_where $name $i');
    }
  }

  String text(String name) {
    final value = _json[name];
    if (value is! String || value.trim().isEmpty) fail(name, 'a text');
    return value;
  }

  String? optionalText(String name) => has(name) ? text(name) : null;

  List<String> texts(String name, {bool empty = false}) {
    final value = _json[name];
    if (value is! List<Object?> ||
        !value.every((v) => v is String && (empty || v.isNotEmpty))) {
      fail(name, 'a list of texts');
    }
    return List.unmodifiable(value.cast<String>());
  }

  String key() {
    final value = text('key');
    return isWellFormedFormKey(value) ? value : fail('key', 'a key');
  }

  String hash(String name) {
    final value = text(name);
    return _sha256.hasMatch(value) ? value : fail(name, 'a SHA-256');
  }

  int integer(String name) {
    final value = _json[name];
    return value is int && value > 0 ? value : fail(name, 'a whole number');
  }

  double number(String name) {
    final value = _json[name];
    return value is num ? value.toDouble() : fail(name, 'a number');
  }

  bool flag(String name, {required bool otherwise}) {
    final value = _json[name] ?? otherwise;
    return value is bool ? value : fail(name, 'true or false');
  }

  FormRect rect(String name) {
    final value = _json[name];
    if (value is! List<Object?> ||
        value.length != 4 ||
        !value.every((v) => v is num)) {
      fail(name, 'left, top, right, bottom');
    }
    final [left, top, right, bottom] = [
      for (final v in value.cast<num>()) v.toDouble(),
    ];
    if (left >= right || top >= bottom) fail(name, 'a rectangle');
    return FormRect(left, top, right, bottom);
  }
}
