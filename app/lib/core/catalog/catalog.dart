import 'dart:convert';

import '../domain/activity.dart';
import '../domain/count_word.dart';
import '../domain/frequency.dart';
import '../domain/map/map_feature.dart';
import '../domain/map/practice_places.dart';
import '../domain/practice_unit.dart';
import '../domain/timing_window.dart';
import 'data_file_checks.dart';

export '../domain/map/practice_places.dart' show PlaceMeasure, PracticePlaces;

/// A link to TPWD material about a catalog practice ("Learn more", IMP-10).
final class CatalogReference {
  const CatalogReference({required this.title, required this.url});

  /// TPWD's title for the page or document, at most
  /// [maxReferenceTitleLength] characters.
  final String title;

  /// An address on [tpwdOrigin]; a PDF may end in `#page=<n>`.
  final String url;

  Uri get uri => Uri.parse(url);

  @override
  bool operator ==(Object other) =>
      other is CatalogReference && other.title == title && other.url == url;

  @override
  int get hashCode => Object.hash(title, url);

  @override
  String toString() => 'CatalogReference($title, $url)';
}

/// The address every reference URL must start with.
const tpwdOrigin = 'https://tpwd.texas.gov/';

/// The longest a reference title may be.
const maxReferenceTitleLength = 100;

/// One entry of the starter practice catalog: the defaults offered when a
/// practice is added to a plan (SCH-2, IMP-3).
///
/// [key] identifies the catalog entry. It is not a planned practice's
/// `practiceKey`, which is a UUID made when the practice is added to a plan.
final class CatalogPractice {
  const CatalogPractice({
    required this.key,
    required this.activity,
    required this.name,
    required this.defaultUnit,
    required this.defaultWindow,
    required this.defaultFrequency,
    this.guidance,
    this.tpwdRef,
    this.references = const [],
    this.countWord,
    this.amountHelp,
    this.places,
  });

  final String key;
  final Activity activity;
  final String name;
  final PracticeUnit defaultUnit;
  final TimingWindow defaultWindow;
  final Frequency defaultFrequency;

  /// Optional help text; none is shipped yet.
  final String? guidance;

  /// Where TPWD's guidelines cover this practice, e.g. "Edwards Plateau
  /// guidelines, p. 14"; null when no TPWD source was found (S02-3).
  final String? tpwdRef;

  /// TPWD links about this practice, in file order; empty when the file
  /// gives none.
  final List<CatalogReference> references;

  /// What the practice counts when its unit is `each`, "box" and "boxes"
  /// (S08-9, Q283): the file's optional `countWord`. Absent, or not two
  /// non-empty words, it is null and amounts read "done".
  final CountWord? countWord;

  /// What an entry's amount counts, in [defaultUnit] (S11-4): the file's
  /// optional `amountHelp`, "How many ponds you built or repaired."
  final String? amountHelp;

  /// What it picks on the map (S12-1, D89): the file's optional `places`.
  /// Null when it picks nothing. Read it with [placesFor], which knows the
  /// plan's unit.
  final PracticePlaces? places;

  @override
  String toString() => 'CatalogPractice($key)';
}

/// What a plan's practice picks on the map, and what the map measures for
/// it (S12-1; docs/design/map-work.md 3): from its catalog [entry] and its
/// [unit] in the plan. Null when it picks nothing.
///
/// `measure` is null when the places only say where, and when [unit] isn't
/// the measure's. A null [entry], a practice in the plan's own words, goes
/// by its unit ([ownWordsPlaces]).
PracticePlaces? placesFor(CatalogPractice? entry, PracticeUnit? unit) =>
    entry == null ? ownWordsPlaces(unit) : entry.places?.inUnit(unit);

/// The starter practice catalog, loaded from `assets/catalog/practices.json`.
final class Catalog {
  Catalog({
    this.format = supportedDataFormat,
    required this.version,
    required this.updated,
    required this.source,
    required List<CatalogPractice> practices,
  }) : practices = List.unmodifiable(practices),
       _byKey = {for (final p in practices) p.key: p};

  /// The file's format (D13): always [supportedDataFormat], since the
  /// parser refuses any other.
  final int format;

  /// The catalog's data revision (D13), which only goes up.
  final int version;

  /// Date the catalog was last updated, as written in the file (YYYY-MM-DD).
  final String updated;

  /// Where the catalog comes from and how far it can be trusted.
  final String source;

  /// All practices, in file order.
  final List<CatalogPractice> practices;

  final Map<String, CatalogPractice> _byKey;

  /// The practices under [activity], in file order.
  List<CatalogPractice> forActivity(Activity activity) => [
    for (final practice in practices)
      if (practice.activity == activity) practice,
  ];

  /// The practice with catalog [key], or null.
  CatalogPractice? byKey(String key) => _byKey[key];

  /// What the practice with catalog [key] counts (S08-9), or null: no key
  /// (a custom practice), a key the catalog doesn't have, or no word.
  CountWord? countWordOf(String? key) =>
      key == null ? null : _byKey[key]?.countWord;

  /// The help under the amount of an entry for the practice with catalog
  /// [key], counted in [unit] (S11-4). Null as for [countWordOf], and when
  /// the plan counts it in another unit than the help speaks of.
  String? amountHelpOf(String? key, PracticeUnit? unit) {
    final practice = key == null ? null : _byKey[key];
    return practice?.defaultUnit == unit ? practice?.amountHelp : null;
  }
}

final _keyPattern = RegExp(r'^[a-z][a-z0-9_]*$');
final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// Parses the catalog file's JSON text.
///
/// Throws a [FormatException] when the file is malformed. Errors in a practice
/// name the practice's key, or its index when the key is missing.
Catalog parseCatalog(String json) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException catch (e) {
    throw FormatException('Catalog is not valid JSON: ${e.message}');
  }
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Catalog must be a JSON object');
  }
  final format = checkDataFormat(decoded, 'practices.json');

  final version = decoded['version'];
  if (version is! int || version < 1) {
    throw const FormatException('Catalog "version" must be a positive integer');
  }
  final updated = decoded['updated'];
  if (updated is! String || !_datePattern.hasMatch(updated)) {
    throw const FormatException('Catalog "updated" must be a YYYY-MM-DD date');
  }
  final source = decoded['source'];
  if (source is! String || source.trim().isEmpty) {
    throw const FormatException('Catalog "source" must be a non-empty string');
  }
  final rawPractices = decoded['practices'];
  if (rawPractices is! List<Object?>) {
    throw const FormatException('Catalog "practices" must be a list');
  }

  final seenKeys = <String>{};
  final practices = [
    for (var i = 0; i < rawPractices.length; i++)
      _parsePractice(rawPractices[i], i, seenKeys),
  ];
  return Catalog(
    format: format,
    version: version,
    updated: updated,
    source: source,
    practices: practices,
  );
}

CatalogPractice _parsePractice(Object? raw, int index, Set<String> seenKeys) {
  if (raw is! Map<String, Object?>) {
    throw FormatException('Catalog practice at index $index is not an object');
  }
  final key = raw['key'];
  if (key is! String || key.isEmpty) {
    throw FormatException(
      'Catalog practice at index $index has no "key" string',
    );
  }
  final where = 'Catalog practice "$key" (index $index)';
  if (!_keyPattern.hasMatch(key)) {
    throw FormatException(
      '$where: key must be lowercase letters, digits and underscores, '
      'starting with a letter',
    );
  }
  if (!seenKeys.add(key)) {
    throw FormatException('$where: duplicate key');
  }

  T field<T>(String name, T Function(Object? value) parse) {
    try {
      return parse(raw[name]);
    } on FormatException catch (e) {
      throw FormatException('$where: invalid "$name": ${e.message}');
    }
  }

  String requireString(Object? value) => value is String && value.isNotEmpty
      ? value
      : throw const FormatException('missing or not a non-empty string');

  Map<String, Object?> requireObject(Object? value) =>
      value is Map<String, Object?>
      ? value
      : throw const FormatException('missing or not an object');

  final name = field('name', requireString);
  if (name.trim() != name) {
    throw FormatException('$where: "name" has leading or trailing spaces');
  }
  return CatalogPractice(
    key: key,
    activity: field('activity', (v) => Activity.fromName(requireString(v))),
    name: name,
    defaultUnit: field(
      'defaultUnit',
      (v) => PracticeUnit.fromName(requireString(v)),
    ),
    defaultWindow: field(
      'defaultWindow',
      (v) => TimingWindow.fromJson(requireObject(v)),
    ),
    defaultFrequency: field(
      'defaultFrequency',
      (v) => Frequency.fromJson(requireObject(v)),
    ),
    guidance: field('guidance', (v) => v == null ? null : requireString(v)),
    tpwdRef: raw.containsKey('tpwdRef')
        ? field('tpwdRef', _requireTrimmedString)
        : null,
    references: raw.containsKey('references')
        ? field('references', _parseReferences)
        : const [],
    countWord: _readCountWord(raw['countWord']),
    amountHelp: readHelp(raw['amountHelp']),
    places: _readPlaces(raw['places']),
  );
}

/// The optional `countWord` (S08-9): `{"one": "box", "other": "boxes"}`.
/// Anything else, missing or malformed, reads as absent, so a file with
/// a bad word still loads and its amounts read "done".
CountWord? _readCountWord(Object? value) {
  if (value is! Map<String, Object?>) return null;
  String? word(Object? w) =>
      w is String && w.trim().isNotEmpty && w.trim() == w ? w : null;
  final one = word(value['one']);
  final other = word(value['other']);
  if (one == null || other == null) return null;
  return CountWord(one: one, other: other);
}

/// The optional `places` (S12-1): `{"types": ["nestBox"], "measure":
/// "count"}`, the types by their stored names. A type or measure this build
/// doesn't know is left out (D16); with no type left, or another shape, it
/// reads as absent.
PracticePlaces? _readPlaces(Object? value) {
  if (value is! Map<String, Object?>) return null;
  final names = value['types'];
  if (names is! List<Object?>) return null;
  final known = MapFeatureType.values.asNameMap();
  final types = {for (final name in names) ?known[name]};
  if (types.isEmpty) return null;
  final measure = value['measure'];
  return PracticePlaces(
    types: types,
    measure: measure is String ? PlaceMeasure.fromName(measure) : null,
  );
}

String _requireTrimmedString(Object? value) {
  if (value is! String || value.trim().isEmpty) {
    throw const FormatException('must be a non-empty string');
  }
  if (value.trim() != value) {
    throw const FormatException('has leading or trailing spaces');
  }
  return value;
}

final _whitespace = RegExp(r'\s');

List<CatalogReference> _parseReferences(Object? value) {
  if (value is! List<Object?> || value.isEmpty) {
    throw const FormatException('must be a non-empty list of links');
  }
  final urls = <String>{};
  return List.unmodifiable([
    for (var i = 0; i < value.length; i++) _parseReference(value[i], i, urls),
  ]);
}

CatalogReference _parseReference(Object? raw, int index, Set<String> urls) {
  final at = 'link ${index + 1}';
  if (raw is! Map<String, Object?>) {
    throw FormatException('$at is not an object');
  }
  final title = raw['title'];
  if (title is! String || title.trim().isEmpty) {
    throw FormatException('$at has no "title" string');
  }
  if (title.trim() != title) {
    throw FormatException('$at "title" has leading or trailing spaces');
  }
  if (title.runes.length > maxReferenceTitleLength) {
    throw FormatException(
      '$at "title" is longer than $maxReferenceTitleLength characters',
    );
  }
  final url = raw['url'];
  if (url is! String ||
      !url.startsWith(tpwdOrigin) ||
      url.contains(_whitespace)) {
    throw FormatException(
      '$at "url" must start with $tpwdOrigin and have no spaces',
    );
  }
  if (!urls.add(url)) {
    throw FormatException('$at repeats the URL $url');
  }
  return CatalogReference(title: title, url: url);
}
