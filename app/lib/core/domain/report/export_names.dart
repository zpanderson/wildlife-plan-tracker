/// The names of the files the report screen hands to the share sheet
/// (S06-7 AC2 to AC4; reports design 6.8, 6.9): "2026 entries - Home
/// Ranch.csv" and "2026 Annual Report - Home Ranch.pdf", with the
/// property's name made safe for a file name by one function.
library;

import 'dart:convert' show utf8;

import 'package:characters/characters.dart';

/// The longest file name, in UTF-8 bytes, that Android's file systems
/// take.
const maxFileNameBytes = 255;

/// What a property's name becomes when nothing of it is left.
const fallbackFileNamePart = 'Property';

/// The characters a file name can't hold on the phone or on a computer it
/// is shared to.
const _unsafeCharacters = r'/\:*?"<>|';

/// Whether [rune] is a control character (C0, DEL or C1).
bool _isControl(int rune) => rune < 0x20 || (rune >= 0x7F && rune <= 0x9F);

/// [name] made safe to stand in a file name between [prefix] and [suffix]
/// (S06-7 AC3): each of `/ \ : * ? " < > |` and each control character
/// becomes "-", dots and spaces at either end go, an empty result is
/// "Property", and the name is cut, by whole user-perceived characters,
/// so that the whole file name fits in [maxFileNameBytes] bytes of UTF-8.
String safeFileNamePart(String name, {String prefix = '', String suffix = ''}) {
  final replaced = String.fromCharCodes([
    for (final rune in name.runes)
      if (_isControl(rune) ||
          (rune < 0x80 &&
              _unsafeCharacters.contains(String.fromCharCode(rune))))
        0x2D
      else
        rune,
  ]);
  final room =
      maxFileNameBytes -
      utf8.encode(prefix).length -
      utf8.encode(suffix).length;
  var part = _trimEnds(replaced);
  if (part.isEmpty) part = fallbackFileNamePart;
  if (utf8.encode(part).length <= room) return part;
  // Cut by whole characters, then trim the ends the cut may have opened.
  final kept = StringBuffer();
  var bytes = 0;
  for (final character in part.characters) {
    final size = utf8.encode(character).length;
    if (bytes + size > room) break;
    kept.write(character);
    bytes += size;
  }
  final cut = _trimEnds(kept.toString());
  return cut.isEmpty ? fallbackFileNamePart : cut;
}

/// [text] without dots or spaces at either end.
String _trimEnds(String text) =>
    text.replaceAll(RegExp(r'^[. ]+'), '').replaceAll(RegExp(r'[. ]+$'), '');

/// The CSV export's file name for [year] and [propertyName] (S06-7 AC2;
/// design 6.9): "2026 entries - Home Ranch.csv".
String csvExportFileName(int year, String propertyName) {
  final prefix = '$year entries - ';
  const suffix = '.csv';
  return '$prefix${safeFileNamePart(propertyName, prefix: prefix, suffix: suffix)}'
      '$suffix';
}

/// The census counts' file name (S07-15 AC6; census design 6.8): "2026
/// census counts - Home Ranch.csv".
String censusCountsFileName(int year, String propertyName) {
  final prefix = '$year census counts - ';
  const suffix = '.csv';
  return '$prefix${safeFileNamePart(propertyName, prefix: prefix, suffix: suffix)}'
      '$suffix';
}

/// The harvest records' file name (S07-15 AC6; census design 6.8): "2026
/// harvest records - Home Ranch.csv".
String harvestRecordsFileName(int year, String propertyName) {
  final prefix = '$year harvest records - ';
  const suffix = '.csv';
  return '$prefix${safeFileNamePart(propertyName, prefix: prefix, suffix: suffix)}'
      '$suffix';
}

/// The nest box checks' file name (S17-8): "2026 nest box checks - Home
/// Ranch.csv".
String nestBoxChecksFileName(int year, String propertyName) {
  final prefix = '$year nest box checks - ';
  const suffix = '.csv';
  return '$prefix${safeFileNamePart(propertyName, prefix: prefix, suffix: suffix)}'
      '$suffix';
}

/// Whether [name] is a CSV export's file name, of any year and property
/// (S06-7 AC4; S07-15; S17-8): "`<year>` entries - `<name>`.csv", or the
/// same with "census counts", "harvest records" or "nest box checks". The
/// next export deletes those from the cache folder, and nothing else.
bool isCsvExportFileName(String name) => RegExp(
  r'^\d{4} (entries|census counts|harvest records|nest box checks) - .+\.csv$',
  dotAll: true,
).hasMatch(name);

/// A built report's share name for [year] and [propertyName] (S06-13 AC5;
/// design 6.8): "2026 Annual Report - Home Ranch.pdf", with the property's
/// name made safe as the CSV's is (S06-7 AC3).
String reportShareFileName(int year, String propertyName) {
  final prefix = '$year Annual Report - ';
  const suffix = '.pdf';
  return '$prefix${safeFileNamePart(propertyName, prefix: prefix, suffix: suffix)}'
      '$suffix';
}

/// Whether [name] is a built report's share name, of any year and property
/// (S06-13 AC5; design 6.8): "`<year>` Annual Report - `<name>`.pdf". The
/// next "Share" deletes those from the cache folder, and nothing else: a
/// CSV export or a backup zip stays.
bool isReportShareFileName(String name) =>
    RegExp(r'^\d{4} Annual Report - .+\.pdf$', dotAll: true).hasMatch(name);
