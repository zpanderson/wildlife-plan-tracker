import 'dart:convert';

import '../domain/census/census_records.dart' show CensusClassKeys;
import '../domain/census/species.dart';
import 'data_file_checks.dart';

export '../domain/census/species.dart';

// Pure Dart with only `dart:` and relative imports, like the other bundled
// data parsers.

/// Parses `species.json` (S07-2 AC6; D13, D16, D17).
///
/// **Strict about the file:** a `format` other than 1 is refused (D13), as
/// are a `version` that isn't a positive integer, an `updated` that isn't a
/// real date, a `source` without a `name`, an `https://` `url` and a real
/// `retrievedOn` no later than `updated` (as `counties.json`'s), the three
/// lists missing, and a file with no usable `other` group (where unknown
/// groups read) or `count` label set. Each throws a [FormatException]
/// naming the file.
///
/// **Tolerant about its entries,** so a newer file within format 1 still
/// reads (D16, D17): a species whose group isn't in the file reads as group
/// `other`; an unknown field is ignored; of two entries with one key the
/// first is kept; an entry this build can't use (no key of
/// [speciesFileReadKeyPattern]'s shape, no name or label) is skipped, as is
/// a class whose `class` isn't one of [CensusClassKeys.all]. A group whose
/// `labels` names no set in the file counts with `count`, and a fact that
/// is absent is false. A word left out reads as one given: a species'
/// `singular` and `plural` as its name, a class's as its `plural` and
/// `label`. No code puts a file word in lower case.
SpeciesCatalog parseSpeciesCatalog(String json) {
  final Object? raw;
  try {
    raw = jsonDecode(json);
  } on FormatException catch (e) {
    throw FormatException('species.json is not valid JSON: ${e.message}');
  }
  if (raw is! Map<String, Object?>) {
    throw const FormatException('species.json must be a JSON object');
  }
  final decoded = raw;
  final format = checkDataFormat(decoded, 'species.json');
  final version = decoded['version'];
  if (version is! int || version < 1) {
    throw FormatException(
      'species.json "version" must be a positive integer, not $version',
    );
  }
  final updatedText = decoded['updated'];
  final updated = updatedText is String ? parseIsoDate(updatedText) : null;
  if (updated == null) {
    throw const FormatException(
      'species.json "updated" must be a real date (YYYY-MM-DD)',
    );
  }
  final source = decoded['source'];
  Never sourceFails(String reason) =>
      throw FormatException('species.json "source": $reason');
  if (source is! Map<String, Object?>) sourceFails('must be an object');
  final sourceName = _text(source['name']);
  if (sourceName == null) sourceFails('"name" must be non-empty text');
  final sourceUrl = source['url'];
  if (sourceUrl is! String ||
      !sourceUrl.startsWith('https://') ||
      sourceUrl.contains(RegExp(r'\s'))) {
    sourceFails('"url" must be an https:// address with no spaces');
  }
  final retrievedText = source['retrievedOn'];
  final retrievedOn = retrievedText is String
      ? parseIsoDate(retrievedText)
      : null;
  if (retrievedOn == null) {
    sourceFails('"retrievedOn" must be a real date (YYYY-MM-DD)');
  }
  if (retrievedOn.isAfter(updated)) {
    sourceFails('"retrievedOn" must be no later than "updated"');
  }
  List<Object?> list(String name) {
    final value = decoded[name];
    if (value is! List<Object?>) {
      throw FormatException('species.json "$name" must be a list');
    }
    return value;
  }

  final labelSets = _firstByKey([
    for (final raw in list('classLabels')) _readLabels(raw),
  ], (l) => l.key);
  final labelKeys = {for (final l in labelSets) l.key};
  if (!labelKeys.contains(_countLabels)) {
    throw const FormatException(
      'species.json has no usable "count" label set, which a group with '
      'unknown labels counts with',
    );
  }
  final groups = _firstByKey([
    for (final raw in list('groups')) _readGroup(raw, labelKeys),
  ], (g) => g.key);
  if (!groups.any((g) => g.key == SpeciesGroups.other)) {
    throw const FormatException(
      'species.json has no usable "other" group, where unknown groups read',
    );
  }
  final groupKeys = {for (final g in groups) g.key};
  final species = _firstByKey([
    for (final raw in list('species')) _readSpecies(raw, groupKeys),
  ], (s) => s.key);
  return SpeciesCatalog(
    format: format,
    version: version,
    updated: updated,
    sourceName: sourceName,
    sourceUrl: sourceUrl,
    retrievedOn: retrievedOn,
    classLabels: labelSets,
    groups: groups,
    species: species,
  );
}

/// [items] without nulls, keeping the first of each key (D17).
List<T> _firstByKey<T>(List<T?> items, String Function(T item) key) {
  final seen = <String>{};
  return [
    for (final item in items)
      if (item != null && seen.add(key(item))) item,
  ];
}

String? _key(Map<String, Object?> raw) {
  final key = raw['key'];
  return key is String && speciesFileReadKeyPattern.hasMatch(key) ? key : null;
}

String? _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

ClassLabels? _readLabels(Object? raw) {
  if (raw is! Map<String, Object?>) return null;
  final key = _key(raw);
  final rawClasses = raw['classes'];
  if (key == null || rawClasses is! List<Object?>) return null;
  final classes = _firstByKey([
    for (final c in rawClasses) _readClass(c),
  ], (c) => c.key);
  if (classes.isEmpty) return null;
  return ClassLabels(key: key, classes: classes);
}

ClassLabel? _readClass(Object? raw) {
  if (raw is! Map<String, Object?>) return null;
  final key = raw['class'];
  final label = _text(raw['label']);
  if (key is! String || !CensusClassKeys.all.contains(key) || label == null) {
    return null;
  }
  final plural = _text(raw['plural']) ?? label;
  return ClassLabel(
    key: key,
    label: label,
    singular: _text(raw['singular']) ?? plural,
    plural: plural,
  );
}

/// The label set a group with unknown `labels` counts with.
const _countLabels = 'count';

SpeciesGroup? _readGroup(Object? raw, Set<String> labelKeys) {
  if (raw is! Map<String, Object?>) return null;
  final key = _key(raw);
  final name = _text(raw['name']);
  final labels = raw['labels'];
  if (key == null || name == null) return null;
  bool fact(String field) => raw[field] == true;
  return SpeciesGroup(
    key: key,
    name: name,
    labels: labelKeys.contains(labels) ? labels! as String : _countLabels,
    herdFigures: fact('herdFigures'),
    antlers: fact('antlers'),
    lactation: fact('lactation'),
    formBox: _text(raw['formBox']),
  );
}

CatalogSpecies? _readSpecies(Object? raw, Set<String> groupKeys) {
  if (raw is! Map<String, Object?>) return null;
  final key = _key(raw);
  final name = _text(raw['name']);
  if (key == null || name == null) return null;
  final group = raw['group'];
  return CatalogSpecies(
    key: key,
    name: name,
    singular: _text(raw['singular']) ?? name,
    plural: _text(raw['plural']) ?? name,
    group: groupKeys.contains(group) ? group! as String : SpeciesGroups.other,
    listed: raw['listed'] == true,
    nestBox: raw['nestBox'] == true,
    unprotectedBird: raw['unprotectedBird'] == true,
  );
}
