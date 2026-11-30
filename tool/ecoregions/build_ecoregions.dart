// Builds app/assets/catalog/ecoregions.json (S02-2) from the CSVs in this
// folder, checked against the text of the Texas Comptroller's 96-354.
// Uses only `dart:` libraries.
//
// Usage, from the repository root (the folder should be outside the
// repository: the PDF is untrusted data and is never committed):
//
//   curl -o <folder>/96-354.pdf \
//     https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf
//   pdftotext -layout <folder>/96-354.pdf <folder>/96-354.txt
//   dart run tool/ecoregions/build_ecoregions.dart <folder> \
//       --retrieved-on=YYYY-MM-DD [--updated=YYYY-MM-DD] [--out=<file>]
//
// - exhibit3_ranges.csv: Exhibit 3's standard ranges, read by hand, with
//   their page. Each row must appear in the PDF's text as "<region> <min>
//   <max>", or the build stops.
// - ecoregions.csv: Q79's table: the keys, the names to show (marked
//   `recheck` until TPWD's list confirms them, Q84) and the regions each
//   ecoregion gets. Each name must appear in the PDF's text.
//
// The script only reads text; it never runs anything from the PDF. Its
// output is checked with the app's own `parseEcoregionData` before it is
// written. The file has no counties: no text source maps counties to
// ecoregions yet (Q81).
import 'dart:convert';
import 'dart:io';

import '../../app/lib/core/catalog/county_directory.dart';
import '../../app/lib/core/catalog/ecoregion_data.dart';

const comptrollerId = 'comptroller_96_354';
const comptrollerName =
    'Texas Comptroller of Public Accounts, Guidelines for Qualification of '
    'Agricultural Land in Wildlife Management Use (96-354), Exhibit 3';
const comptrollerUrl =
    'https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf';
const defaultOut = 'app/assets/catalog/ecoregions.json';
const here = 'tool/ecoregions';

void main(List<String> args) {
  final options = <String, String>{};
  final positional = <String>[];
  for (final arg in args) {
    final option = RegExp(r'^--([a-z-]+)=(.*)$').firstMatch(arg);
    if (option != null) {
      options[option[1]!] = option[2]!;
    } else {
      positional.add(arg);
    }
  }
  final retrievedOn = options['retrieved-on'];
  if (positional.length != 1 || retrievedOn == null) {
    stderr.writeln(
      'Usage: dart run tool/ecoregions/build_ecoregions.dart <folder> '
      '--retrieved-on=YYYY-MM-DD [--updated=YYYY-MM-DD] [--out=<file>]',
    );
    exit(64);
  }
  final today = DateTime.now().toUtc().toIso8601String().substring(0, 10);
  final updated = options['updated'] ?? today;
  final out = options['out'] ?? defaultOut;

  final textFile = File('${positional.single}/96-354.txt');
  if (!textFile.existsSync()) {
    stderr.writeln('Missing ${textFile.path}: run pdftotext -layout first.');
    exit(66);
  }
  // Whitespace collapsed, so table columns read as "<region> <min> <max>".
  final pdfText = utf8
      .decode(textFile.readAsBytesSync(), allowMalformed: true)
      .split('\n')
      .map((line) => line.replaceAll(RegExp(r'\s+'), ' ').trim())
      .toList();
  final problems = <String>[];

  // Exhibit 3's ranges, each checked against the PDF's text.
  final ranges = <String, ({double min, double max, String page})>{};
  for (final row in readCsv('$here/exhibit3_ranges.csv')) {
    final region = row['region']!;
    final min = double.parse(row['min']!);
    final max = double.parse(row['max']!);
    final pattern = RegExp(
      '${RegExp.escape(region)} ${RegExp.escape(row['min']!)} '
      '${RegExp.escape(row['max']!)}(?: |\$)',
    );
    if (!pdfText.any(pattern.hasMatch)) {
      problems.add(
        'Exhibit 3 has no row "$region ${row['min']} ${row['max']}".',
      );
    }
    ranges[region] = (
      min: min,
      max: max,
      page: 'PDF p. ${row['pdf_page']}, printed p. ${row['printed_page']}',
    );
  }

  // Q79's table: one ecoregion per key, with its regions in table order.
  final ecoregions = <Map<String, Object?>>[];
  final used = <String>{};
  for (final row in readCsv('$here/ecoregions.csv')) {
    final key = row['key']!;
    if (key.isNotEmpty) {
      final name = row['name']!;
      if (row['name_source'] != comptrollerId) {
        problems.add('$key: unknown name source "${row['name_source']}".');
      }
      if (!pdfText.any((line) => line.contains(name))) {
        problems.add('$key: the name "$name" isn\'t in the PDF\'s text.');
      }
      ecoregions.add({
        'key': key,
        'name': name,
        'source': comptrollerId,
        'recheck': true,
        'guidelinesUrl': null,
        'minimumAcresRanges': <Map<String, Object?>>[],
        '_namePage': row['name_pdf_page'],
      });
    }
    if (ecoregions.isEmpty) {
      problems.add('ecoregions.csv starts with a continuation row.');
      continue;
    }
    final region = row['region']!;
    if (region.isEmpty) continue;
    final range = ranges[region];
    if (range == null) {
      problems.add('${ecoregions.last['key']}: no Exhibit 3 region "$region".');
      continue;
    }
    used.add(region);
    final part = row['part']!;
    (ecoregions.last['minimumAcresRanges']! as List<Map<String, Object?>>).add({
      'region': region,
      'part': part.isEmpty ? null : part,
      'min': range.min,
      'max': range.max,
      'source': comptrollerId,
    });
  }
  final unmapped = ranges.keys.where((r) => !used.contains(r)).toList();
  for (final region in unmapped) {
    problems.add('Exhibit 3 region "$region" isn\'t mapped to an ecoregion.');
  }

  ecoregions.sort(
    (a, b) => (a['name']! as String).toLowerCase().compareTo(
      (b['name']! as String).toLowerCase(),
    ),
  );

  // The handoff's lists (S02-2 AC6).
  stdout.writeln('Ecoregions (${ecoregions.length}), names to re-check:');
  for (final e in ecoregions) {
    final list = e['minimumAcresRanges']! as List<Map<String, Object?>>;
    final rangeText = list.isEmpty
        ? 'no range'
        : list
              .map(
                (r) =>
                    '${r['region']} ${_n(r['min']!)}–${_n(r['max']!)}'
                    '${r['part'] == null ? '' : ' (${r['part']})'}',
              )
              .join('; ');
    stdout.writeln(
      '  ${e['key']}: "${e['name']}" (96-354, PDF p. ${e['_namePage']}) – '
      '$rangeText',
    );
  }
  for (final e in ecoregions) {
    e.remove('_namePage');
  }

  final document = {
    'version': 1,
    'updated': updated,
    'sources': [
      {
        'id': comptrollerId,
        'name': comptrollerName,
        'url': comptrollerUrl,
        'retrievedOn': retrievedOn,
      },
    ],
    'ecoregions': ecoregions,
  };
  final json = '${const JsonEncoder.withIndent('  ').convert(document)}\n';

  if (problems.isNotEmpty) {
    stderr.writeln('\nNot written:');
    for (final problem in problems) {
      stderr.writeln('  $problem');
    }
    exit(1);
  }
  final knownFips = [
    for (final c in parseCountyDirectory(
      File('app/assets/catalog/counties.json').readAsStringSync(),
    ).counties)
      c.fips,
  ];
  try {
    parseEcoregionData(json, knownFips: knownFips);
  } on FormatException catch (e) {
    stderr.writeln('\nNot written: the output fails validation: ${e.message}');
    exit(1);
  }
  File(out).writeAsStringSync(json);
  stdout.writeln(
    '\nWrote $out: ${ecoregions.length} ecoregions, retrieved $retrievedOn, '
    'updated $updated.',
  );
}

/// The rows of a simple CSV (no quoted commas), skipping `#` comments.
List<Map<String, String>> readCsv(String path) {
  final lines = File(path)
      .readAsLinesSync()
      .where((line) => line.trim().isNotEmpty && !line.startsWith('#'))
      .toList();
  final header = lines.first.split(',');
  return [
    for (final line in lines.skip(1))
      {
        for (final (i, cell) in line.split(',').indexed)
          if (i < header.length) header[i]: cell.trim(),
      },
  ];
}

/// "12.5", "100": a number without trailing zeros.
String _n(Object value) {
  final number = value as double;
  return number == number.roundToDouble()
      ? number.toStringAsFixed(0)
      : '$number';
}
