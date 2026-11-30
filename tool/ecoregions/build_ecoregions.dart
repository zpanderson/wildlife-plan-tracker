// Builds app/assets/catalog/ecoregions.json (S02-2) from the CSVs in this
// folder, checked against the text of the Texas Comptroller's 96-354 and of
// TPWD's planning guidelines (Q84). Uses only `dart:` libraries.
//
// Usage, from the repository root (the folders should be outside the
// repository: the PDFs are untrusted data and are never committed):
//
//   curl -o <folder>/96-354.pdf \
//     https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf
//   pdftotext -layout <folder>/96-354.pdf <folder>/96-354.txt
//   dart run tool/catalog/fetch_tpwd.dart <tpwd-folder>
//   dart run tool/catalog/extract_tpwd.dart <tpwd-folder>
//   dart run tool/ecoregions/build_ecoregions.dart <folder> \
//       --retrieved-on=YYYY-MM-DD --tpwd=<tpwd-folder> \
//       [--updated=YYYY-MM-DD] [--out=<file>]
//
// - exhibit3_ranges.csv: Exhibit 3's standard ranges, read by hand, with
//   their page. Each row must appear in the PDF's text as "<region> <min>
//   <max>", starting a line or after a space, or the build stops.
// - ecoregions.csv: Q79's table: the keys, the names to show and the
//   regions each ecoregion gets. A name read in TPWD's guidelines
//   (tpwd_guidelines.csv) must appear on the given page of that guideline's
//   text and gets `recheck` false and the guideline page as its
//   `guidelinesUrl`. A name read in 96-354 must appear in its text and gets
//   `recheck` true.
//
// It also refuses a `part` other than S02-2 AC3's four (or one that doesn't
// fit the number of ranges), a region given to two ecoregions or to none,
// and a value it can't read, listing every problem before it stops.
//
// The script only reads text; it never runs anything from the PDFs. Its
// output is checked with the app's own `parseEcoregionData` before it is
// written. The file has no counties: no text source maps counties to
// ecoregions yet (Q81).
import 'dart:convert';
import 'dart:io';

import '../../app/lib/core/catalog/county_directory.dart';
import '../../app/lib/core/catalog/data_file_checks.dart';
import '../../app/lib/core/catalog/ecoregion_data.dart';
import '../catalog/fetch_tpwd.dart' show fileNameFor;

const comptrollerId = 'comptroller_96_354';
const comptrollerName =
    'Texas Comptroller of Public Accounts, Guidelines for Qualification of '
    'Agricultural Land in Wildlife Management Use (96-354), Exhibit 3';
const comptrollerUrl =
    'https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf';
const defaultOut = 'app/assets/catalog/ecoregions.json';
const here = 'tool/ecoregions';

/// S02-2 AC3's four values of `part`.
const allowedParts = {
  'in the eastern part',
  'in the western part',
  'on the upper coast',
  'on the lower coast',
};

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
      '--retrieved-on=YYYY-MM-DD --tpwd=<tpwd-folder> '
      '[--updated=YYYY-MM-DD] [--out=<file>]',
    );
    exit(64);
  }
  final today = DateTime.now().toUtc().toIso8601String().substring(0, 10);
  final updated = options['updated'] ?? today;
  final out = options['out'] ?? defaultOut;
  final problems = <String>[];

  final textFile = File('${positional.single}/96-354.txt');
  if (!textFile.existsSync()) {
    stderr.writeln('Missing ${textFile.path}: run pdftotext -layout first.');
    exit(66);
  }
  final pdfText = _lines(textFile);

  // TPWD's guidelines, for the names read there.
  final guidelines = {
    for (final row in readCsv('$here/tpwd_guidelines.csv')) row['id']!: row,
  };
  final tpwdFolder = options['tpwd'];
  String? tpwdRetrievedOn;
  if (tpwdFolder != null) {
    final dateFile = File('$tpwdFolder/retrieved-on.txt');
    tpwdRetrievedOn = dateFile.existsSync()
        ? dateFile.readAsStringSync().trim()
        : null;
    if (tpwdRetrievedOn == null || parseIsoDate(tpwdRetrievedOn) == null) {
      problems.add('$tpwdFolder has no valid retrieved-on.txt.');
    }
  }
  final guidelinePages = <String, List<String>?>{};
  List<String>? pagesOf(String id) => guidelinePages.putIfAbsent(id, () {
    final row = guidelines[id];
    if (row == null || tpwdFolder == null) return null;
    final file = File(
      '$tpwdFolder/${fileNameFor(Uri.parse(row['pdf_url']!))}.txt',
    );
    if (!file.existsSync()) return null;
    // One string per page, whitespace collapsed, so a name broken across
    // cover lines still reads as one.
    return utf8
        .decode(file.readAsBytesSync(), allowMalformed: true)
        .split(RegExp(r'=== page \d+ ===\n'))
        .skip(1)
        .map((page) => page.replaceAll(RegExp(r'\s+'), ' ').trim())
        .toList();
  });

  // Exhibit 3's ranges, each checked against the PDF's text.
  final rangeRows = readCsv('$here/exhibit3_ranges.csv');
  final knownRegions = {for (final row in rangeRows) row['region'] ?? ''};
  final ranges = <String, ({double min, double max, String page})>{};
  for (final row in rangeRows) {
    final region = row['region'] ?? '';
    final min = double.tryParse(row['min'] ?? '');
    final max = double.tryParse(row['max'] ?? '');
    if (region.isEmpty || min == null || max == null) {
      problems.add(
        'exhibit3_ranges.csv: unreadable row "${row.values.join(',')}".',
      );
      continue;
    }
    if (!_inExhibit(pdfText, region, row['min']!, row['max']!, knownRegions)) {
      problems.add(
        'Exhibit 3 has no row "$region ${row['min']} ${row['max']}".',
      );
    }
    if (ranges.containsKey(region)) {
      problems.add('exhibit3_ranges.csv lists "$region" twice.');
    }
    ranges[region] = (
      min: min,
      max: max,
      page: 'PDF p. ${row['pdf_page']}, printed p. ${row['printed_page']}',
    );
  }

  // Q79's table: one ecoregion per key, with its regions in table order.
  final ecoregions = <Map<String, Object?>>[];
  final used = <String, String>{};
  final sourcesUsed = <String>{};
  for (final row in readCsv('$here/ecoregions.csv')) {
    final key = row['key'] ?? '';
    if (key.isNotEmpty) {
      final name = row['name'] ?? '';
      final nameSource = row['name_source'] ?? '';
      final page = int.tryParse(row['name_pdf_page'] ?? '');
      String? guidelinesUrl;
      if (page == null || page < 1) {
        problems.add('$key: unreadable name_pdf_page.');
      }
      if (nameSource == comptrollerId) {
        if (!pdfText.any((line) => line.contains(name))) {
          problems.add('$key: the name "$name" isn\'t in 96-354\'s text.');
        }
      } else if (guidelines.containsKey(nameSource)) {
        final pages = pagesOf(nameSource);
        if (pages == null) {
          problems.add(
            '$key: no text for $nameSource; pass --tpwd=<folder> after '
            'fetch_tpwd.dart and extract_tpwd.dart.',
          );
        } else if (page != null &&
            (page > pages.length || !pages[page - 1].contains(name))) {
          problems.add(
            '$key: the name "$name" isn\'t on page $page of $nameSource.',
          );
        }
        guidelinesUrl = guidelines[nameSource]!['page_url'];
        sourcesUsed.add(nameSource);
      } else {
        problems.add('$key: unknown name source "$nameSource".');
      }
      ecoregions.add({
        'key': key,
        'name': name,
        'source': nameSource,
        'recheck': nameSource == comptrollerId,
        'guidelinesUrl': guidelinesUrl,
        'minimumAcresRanges': <Map<String, Object?>>[],
        '_namePage': '$nameSource, PDF p. ${row['name_pdf_page']}',
      });
    }
    if (ecoregions.isEmpty) {
      problems.add('ecoregions.csv starts with a continuation row.');
      continue;
    }
    final region = row['region'] ?? '';
    if (region.isEmpty) continue;
    final range = ranges[region];
    final current = ecoregions.last['key']! as String;
    if (range == null) {
      problems.add('$current: no Exhibit 3 region "$region".');
      continue;
    }
    if (used[region] case final other?) {
      problems.add('"$region" is given to both $other and $current.');
    }
    used[region] = current;
    final part = row['part'] ?? '';
    if (part.isNotEmpty && !allowedParts.contains(part)) {
      problems.add(
        '$current: part "$part" isn\'t one of ${allowedParts.join(', ')}.',
      );
    }
    (ecoregions.last['minimumAcresRanges']! as List<Map<String, Object?>>).add({
      'region': region,
      'part': part.isEmpty ? null : part,
      'min': range.min,
      'max': range.max,
      'source': comptrollerId,
    });
  }
  for (final region in ranges.keys.where((r) => !used.containsKey(r))) {
    problems.add('Exhibit 3 region "$region" isn\'t mapped to an ecoregion.');
  }
  for (final e in ecoregions) {
    final list = e['minimumAcresRanges']! as List<Map<String, Object?>>;
    final parts = [for (final r in list) r['part']];
    final fits = list.length < 2
        ? parts.every((p) => p == null)
        : parts.every((p) => p != null) && parts.toSet().length == parts.length;
    if (!fits) {
      problems.add(
        '${e['key']}: one range has no part, and two or more each have '
        'their own.',
      );
    }
  }

  ecoregions.sort(
    (a, b) => (a['name']! as String).toLowerCase().compareTo(
      (b['name']! as String).toLowerCase(),
    ),
  );

  // The handoff's lists (S02-2 AC6).
  stdout.writeln('Ecoregions (${ecoregions.length}):');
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
      '  ${e['key']}: "${e['name']}" (${e['_namePage']}'
      '${e['recheck'] == true ? ', to re-check' : ''}) – $rangeText',
    );
  }
  for (final e in ecoregions) {
    e.remove('_namePage');
  }

  final document = {
    // D13: the file's format first; `version` is the data's revision.
    'format': supportedDataFormat,
    'version': 1,
    'updated': updated,
    'sources': [
      {
        'id': comptrollerId,
        'name': comptrollerName,
        'url': comptrollerUrl,
        'retrievedOn': retrievedOn,
      },
      for (final id in guidelines.keys)
        if (sourcesUsed.contains(id))
          {
            'id': id,
            'name': guidelines[id]!['name'],
            'url': guidelines[id]!['pdf_url'],
            'retrievedOn': tpwdRetrievedOn,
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
    '\nWrote $out: ${ecoregions.length} ecoregions, retrieved $retrievedOn'
    '${tpwdRetrievedOn == null ? '' : ' (TPWD $tpwdRetrievedOn)'}, '
    'updated $updated.',
  );
}

/// The lines of a text file, whitespace collapsed, so table columns read as
/// "<region> <min> <max>".
List<String> _lines(File file) => utf8
    .decode(file.readAsBytesSync(), allowMalformed: true)
    .split('\n')
    .map((line) => line.replaceAll(RegExp(r'\s+'), ' ').trim())
    .toList();

/// Whether a line of [pdfText] reads "<region> <min> <max>" with nothing
/// after it but a space or the line's end. Exhibit 3's lines can start with
/// the map legend's text, so the text before the region must be empty, end
/// with ")" or end with one of [knownRegions]. A region name cut short at
/// its start ("Texas Plains" in "South Texas Plains 25 50") doesn't count.
bool _inExhibit(
  List<String> pdfText,
  String region,
  String min,
  String max,
  Set<String> knownRegions,
) {
  final pattern = RegExp(
    '(?:^| )${RegExp.escape(region)} ${RegExp.escape(min)} '
    '${RegExp.escape(max)}(?: |\$)',
  );
  for (final line in pdfText) {
    for (final match in pattern.allMatches(line)) {
      final before = line.substring(0, match.start).trimRight();
      if (before.isEmpty ||
          before.endsWith(')') ||
          knownRegions.any((r) => before == r || before.endsWith(' $r'))) {
        return true;
      }
    }
  }
  return false;
}

/// The rows of a simple CSV, skipping `#` comments. A field may be quoted
/// ("a, b") to hold commas.
List<Map<String, String>> readCsv(String path) {
  final lines = File(path)
      .readAsLinesSync()
      .where((line) => line.trim().isNotEmpty && !line.startsWith('#'))
      .toList();
  final header = _fields(lines.first);
  return [
    for (final line in lines.skip(1))
      {
        for (final (i, cell) in _fields(line).indexed)
          if (i < header.length) header[i]: cell.trim(),
      },
  ];
}

List<String> _fields(String line) {
  final fields = <String>[];
  final field = StringBuffer();
  var quoted = false;
  for (var i = 0; i < line.length; i++) {
    final c = line[i];
    if (c == '"') {
      if (quoted && i + 1 < line.length && line[i + 1] == '"') {
        field.write('"');
        i++;
      } else {
        quoted = !quoted;
      }
    } else if (c == ',' && !quoted) {
      fields.add(field.toString());
      field.clear();
    } else {
      field.write(c);
    }
  }
  fields.add(field.toString());
  return fields;
}

/// "12.5", "100": a number without trailing zeros.
String _n(Object value) {
  final number = value as double;
  return number == number.roundToDouble()
      ? number.toStringAsFixed(0)
      : '$number';
}
