import 'dart:convert';

import 'data_file_checks.dart';

// Pure Dart with only `dart:` and relative imports, like the other bundled
// data parsers.

/// A published source that advice cites (S02-19, NFR-15): a law, a
/// guideline or a data source, from `assets/catalog/references.json`.
final class Reference {
  const Reference({
    required this.id,
    required this.title,
    required this.url,
    required this.publisher,
    required this.retrievedOn,
  });

  /// Stable id, e.g. `three_of_seven_rule`, matching [referenceIdPattern].
  final String id;

  /// The title shown in "Source: <title>", at most [maxReferenceTitle]
  /// characters.
  final String title;

  /// An `https://` address; a PDF may end in `#page=<n>`.
  final String url;

  /// Who publishes it, e.g. "Texas Comptroller of Public Accounts".
  final String publisher;

  /// The date the source was read (date-only UTC).
  final DateTime retrievedOn;

  Uri get uri => Uri.parse(url);

  @override
  String toString() => 'Reference($id)';
}

/// The bundled references file.
final class References {
  References({
    this.format = supportedDataFormat,
    required this.version,
    required this.updated,
    required List<Reference> references,
  }) : references = List.unmodifiable(references),
       _byId = {for (final r in references) r.id: r};

  /// The file's format (D13): always [supportedDataFormat], since the
  /// parser refuses any other.
  final int format;

  /// The file's data revision (D13), which only goes up.
  final int version;

  /// The date the file was last updated (date-only UTC).
  final DateTime updated;

  /// In file order.
  final List<Reference> references;

  final Map<String, Reference> _byId;

  /// The reference [id], or null when the file has none.
  Reference? byId(String id) => _byId[id];
}

/// The longest a reference title may be, in characters.
const maxReferenceTitle = 150;

/// What a reference id looks like: lowercase words joined by `_`.
final referenceIdPattern = RegExp(r'^[a-z][a-z0-9_]*$');

const _referenceKeys = {'id', 'title', 'url', 'publisher', 'retrievedOn'};

/// Parses `references.json` (S02-19 AC1).
///
/// Throws a [FormatException] for anything but a format 1 file (D13) with
/// a positive integer `version` (its data revision) whose references each have a unique id, a trimmed title of at most
/// [maxReferenceTitle] characters, an `https://` url with no spaces, a
/// trimmed publisher and a real `retrievedOn` date no later than `updated`.
/// The message names the reference's id, or its index when the id is
/// missing or malformed.
References parseReferences(String json) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException catch (e) {
    throw FormatException('references.json is not valid JSON: ${e.message}');
  }
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('references.json must be a JSON object');
  }
  final format = checkDataFormat(decoded, 'references.json');
  final version = decoded['version'];
  if (version is! int || version < 1) {
    throw FormatException(
      'references.json "version" must be a positive integer, not $version',
    );
  }
  final updatedText = decoded['updated'];
  final updated = updatedText is String ? parseIsoDate(updatedText) : null;
  if (updated == null) {
    throw const FormatException(
      'references.json "updated" must be a real date (YYYY-MM-DD)',
    );
  }
  final list = decoded['references'];
  if (list is! List<Object?>) {
    throw const FormatException('references.json "references" must be a list');
  }
  final ids = <String>{};
  final references = <Reference>[];
  for (var i = 0; i < list.length; i++) {
    final reference = _parseReference(list[i], i, updated);
    if (!ids.add(reference.id)) {
      throw FormatException('Reference ${reference.id}: the id is repeated');
    }
    references.add(reference);
  }
  return References(
    format: format,
    version: version,
    updated: updated,
    references: references,
  );
}

Reference _parseReference(Object? raw, int index, DateTime updated) {
  if (raw is! Map<String, Object?>) {
    throw FormatException('Reference $index: must be an object');
  }
  final id = raw['id'];
  if (id is! String || !referenceIdPattern.hasMatch(id)) {
    throw FormatException(
      'Reference $index: "id" must match ${referenceIdPattern.pattern}',
    );
  }
  Never fail(String problem) =>
      throw FormatException('Reference $id: $problem');

  final unknown = raw.keys.where((k) => !_referenceKeys.contains(k)).toList();
  if (unknown.isNotEmpty) fail('unknown field "${unknown.first}"');

  String trimmedText(String key) {
    final value = raw[key];
    if (value is! String || value.isEmpty || value.trim() != value) {
      fail('"$key" must be non-empty text with no surrounding spaces');
    }
    return value;
  }

  final title = trimmedText('title');
  if (title.runes.length > maxReferenceTitle) {
    fail('"title" is longer than $maxReferenceTitle characters');
  }
  final url = raw['url'];
  final uri = url is String ? Uri.tryParse(url) : null;
  if (url is! String ||
      !url.startsWith('https://') ||
      url.contains(RegExp(r'\s')) ||
      uri == null ||
      uri.host.isEmpty) {
    fail('"url" must be an https:// address with no spaces');
  }
  final publisher = trimmedText('publisher');
  final retrievedText = raw['retrievedOn'];
  final retrievedOn = retrievedText is String
      ? parseIsoDate(retrievedText)
      : null;
  if (retrievedOn == null) {
    fail('"retrievedOn" must be a real date (YYYY-MM-DD)');
  }
  if (retrievedOn.isAfter(updated)) {
    fail('"retrievedOn" is later than the file\'s "updated" date');
  }
  return Reference(
    id: id,
    title: title,
    url: url,
    publisher: publisher,
    retrievedOn: retrievedOn,
  );
}
