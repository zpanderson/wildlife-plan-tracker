// Builds app/assets/catalog/counties.json (S02-1, CAD-1) from the Texas
// Comptroller's county directory pages that fetch_counties.dart saved.
// Uses only `dart:` libraries.
//
// Usage, from the repository root:
//
//   dart run tool/counties/fetch_counties.dart <folder>
//   dart run tool/counties/build_counties.dart <folder> [--updated=YYYY-MM-DD]
//       [--retrieved-on=YYYY-MM-DD] [--out=app/assets/catalog/counties.json]
//
// `--updated` defaults to today (UTC) and `--retrieved-on` to the date in the
// folder's `retrieved-on.txt`. The pages are untrusted data: this script only
// extracts text from them with regular expressions and never runs anything
// in them. Its output is checked with the app's own `parseCountyDirectory`
// before it is written, and it stops instead of guessing when a page doesn't
// match the FIPS list.
import 'dart:convert';
import 'dart:io';

import '../../app/lib/core/catalog/county_directory.dart';
import '../../app/lib/core/catalog/data_file_checks.dart';
import 'texas_fips.dart';

const directoryUrl =
    'https://comptroller.texas.gov/taxes/property-tax/county-directory/';
const sourceName =
    'Texas Comptroller of Public Accounts, appraisal district directory';
const defaultOut = 'app/assets/catalog/counties.json';

final _countyLink = RegExp(r'<a href="([a-z]+)\.php">\s*(\d{3}) ([^<]+)</a>');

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
  if (positional.length != 1) {
    stderr.writeln(
      'Usage: dart run tool/counties/build_counties.dart <folder> '
      '[--updated=YYYY-MM-DD] [--retrieved-on=YYYY-MM-DD] [--out=<file>]',
    );
    exit(64);
  }
  final folder = positional.single;
  final today = DateTime.now().toUtc().toIso8601String().substring(0, 10);
  final updated = options['updated'] ?? today;
  final retrievedFile = File('$folder/retrieved-on.txt');
  final retrievedOn =
      options['retrieved-on'] ??
      (retrievedFile.existsSync()
          ? retrievedFile.readAsStringSync().trim()
          : '');
  final out = options['out'] ?? defaultOut;

  final report = Report();
  final index = _read('$folder/index.html');
  final links = <String, ({String slug, String code, String text})>{};
  for (final m in _countyLink.allMatches(index)) {
    final text = cleanText(m[3]!);
    links[normalizeCountyText(text)] = (slug: m[1]!, code: m[2]!, text: text);
  }
  if (links.length != 254) {
    report.stop('The directory page lists ${links.length} counties, not 254.');
  }

  // Each county page, read once, keyed by the name in its heading.
  final pages = <String, CountyPage>{};
  for (final link in links.values) {
    final page = CountyPage.parse(
      link.slug,
      _read('$folder/${link.slug}.php.html'),
      report,
    );
    if (page == null) continue;
    if (page.headingName != link.text) {
      report.note(
        'Spelling: the directory page links "${link.code} ${link.text}" '
        '(${link.slug}.php), whose own heading reads "${page.headingName}".',
      );
    }
    pages[normalizeCountyText(page.headingName)] = page;
  }

  var addedScheme = 0;
  final counties = <Map<String, Object?>>[];
  for (final (fips, name) in texasCounties) {
    final page = pages.remove(normalizeCountyText(name));
    if (page == null) {
      report.stop('No Comptroller page has the heading "$name" ($fips).');
      continue;
    }
    if (page.headingName != name) {
      report.stop(
        'The Comptroller spells $fips "${page.headingName}", '
        'the FIPS list "$name".',
      );
    }
    if (page.addedScheme) addedScheme++;
    for (final field in ['website', 'phone', 'address']) {
      if (page.district[field] == null) {
        report.missing.add('$name ($fips): no $field');
      }
    }
    counties.add({
      'fips': fips,
      'name': name,
      'appraisalDistrict': page.district,
      'sourceUrl': '$directoryUrl${page.slug}.php',
      'suggestedReportDue': null,
    });
  }
  for (final page in pages.values) {
    report.stop(
      'Page ${page.slug}.php ("${page.headingName}") has no FIPS code.',
    );
  }

  final document = {
    // D13: the file's format first; `version` is the data's revision.
    'format': supportedDataFormat,
    'version': 1,
    'updated': updated,
    'source': {
      'name': sourceName,
      'url': directoryUrl,
      'retrievedOn': retrievedOn,
    },
    'counties': counties,
  };
  final json = '${const JsonEncoder.withIndent('  ').convert(document)}\n';

  report.printSummary(counties, addedScheme);
  if (report.stops.isNotEmpty) {
    stderr.writeln('\nNot written: fix or record the problems above first.');
    exit(1);
  }
  final CountyDirectory parsed;
  try {
    parsed = parseCountyDirectory(json);
  } on FormatException catch (e) {
    stderr.writeln('\nNot written: the output fails validation: ${e.message}');
    exit(1);
  }
  File(out).writeAsStringSync(json);
  stdout.writeln(
    '\nWrote $out: ${parsed.counties.length} counties, '
    'retrieved $retrievedOn, updated $updated.',
  );
}

String _read(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    stderr.writeln('Missing $path. Run fetch_counties.dart first.');
    exit(66);
  }
  return utf8.decode(file.readAsBytesSync(), allowMalformed: true);
}

/// What one county page says about its appraisal district.
class CountyPage {
  CountyPage._(this.slug, this.headingName, this.district, this.addedScheme);

  final String slug;

  /// The county's name in the page heading ("Llano - 150").
  final String headingName;

  /// `name`, `website`, `phone` and `address`, null where the page has none.
  final Map<String, String?> district;

  /// Whether the website had no scheme, so `https://` was added.
  final bool addedScheme;

  static CountyPage? parse(String slug, String html, Report report) {
    final heading = RegExp(r'<h1>(.*?)</h1>', dotAll: true).firstMatch(html);
    final headingMatch = RegExp(r'^(.*?)\s*-?\s*\d{3}$')
        .firstMatch(cleanText(heading?[1] ?? ''));
    if (headingMatch == null) {
      report.stop('$slug.php: no "<name> - <number>" heading.');
      return null;
    }
    final headingName = headingMatch[1]!;
    // The district is the first column of the main content; the second is
    // headed "Tax Assessor/Collector".
    final section = RegExp(
      r'start main content(.*?)<h3>\s*Tax Assessor',
      dotAll: true,
    ).firstMatch(html)?[1];
    if (section == null || !section.contains('Chief Appraiser')) {
      report.stop('$slug.php: no appraisal district column.');
      return null;
    }
    if (!RegExp(r'<h3>\s*Appraisal District\s*</h3>').hasMatch(section)) {
      report.note(
        '$headingName: the district column has no "Appraisal District" '
        'heading; read it as the first column, before "Tax '
        'Assessor/Collector".',
      );
    }

    // The district's name: the page's description reads "<name> Appraisal
    // District information." The pages show no other name for it.
    final description = RegExp(r'<meta name="description" content="([^"]*)"')
        .firstMatch(html)?[1];
    final described = RegExp(r'^(.*\S)\s+information\.?$')
        .firstMatch(cleanText(description ?? ''))?[1];
    String name;
    if (described != null && described != 'Appraisal District') {
      name = described;
      if (described != '$headingName Appraisal District') {
        report.note('$headingName: the page names its district "$described".');
      }
    } else {
      name = '$headingName Appraisal District';
      report.note(
        '$headingName: the page description gives no district name '
        '("${description ?? ''}"); used the heading and section title: '
        '"$name".',
      );
    }

    final phoneText = _labelled(section, r'Phone');
    final phone = phoneText == null ? null : normalizePhone(phoneText);
    if (phoneText != null && phoneText.isNotEmpty && phone == null) {
      report.stop('$headingName: phone "$phoneText" is not a 10-digit number.');
    }

    final websiteHtml = RegExp(
      r'<strong>\s*Web\s?site:\s*</strong>(.*?)(?:<br|</p>|<h4)',
      dotAll: true,
      caseSensitive: false,
    ).firstMatch(section)?[1];
    final href = RegExp(r'href="([^"]*)"').firstMatch(websiteHtml ?? '')?[1];
    final shownWebsite = cleanText(websiteHtml ?? '');
    var website = cleanText(href ?? shownWebsite);
    var addedScheme = false;
    if (website.isEmpty || isPlaceholderText(website)) {
      website = '';
    } else if (!RegExp(r'^https?://', caseSensitive: false).hasMatch(website)) {
      website = 'https://$website';
      addedScheme = true;
    }
    if (website.contains(' ')) {
      report.stop('$headingName: website "$website" contains a space.');
    }
    if (href != null && shownWebsite.isNotEmpty) {
      final linked = _host(href);
      final shown = _host(shownWebsite);
      if (linked != shown) {
        report.note(
          '$headingName: the website link goes to "$href" but reads '
          '"$shownWebsite".',
        );
      }
    }

    final mailing = RegExp(
      r'<h4>\s*Mailing Address\s*</h4>\s*<p>(.*?)</p>',
      dotAll: true,
    ).firstMatch(section)?[1];
    final address = [
      for (final line in (mailing ?? '').split(RegExp(r'<br\s*/?\s*>')))
        if (cleanText(line).isNotEmpty) cleanText(line),
    ].join(', ');

    final lastUpdated = RegExp(r'Last Updated:\s*([0-9/]+)')
        .firstMatch(section)?[1];
    if (lastUpdated != null) report.lastUpdated[headingName] = lastUpdated;

    return CountyPage._(slug, headingName, {
      'name': name,
      'website': website.isEmpty ? null : website,
      'phone': phone,
      'address': address.isEmpty || isPlaceholderText(address) ? null : address,
    }, addedScheme);
  }

  /// The text after `<strong>[label]:</strong>` up to the line break.
  static String? _labelled(String section, String label) {
    final match = RegExp(
      '<strong>\\s*$label:\\s*</strong>(.*?)<br',
      dotAll: true,
    ).firstMatch(section);
    return match == null ? null : cleanText(match[1]!);
  }

  static String _host(String url) => url
      .trim()
      .toLowerCase()
      .replaceFirst(RegExp(r'^https?://'), '')
      .replaceFirst(RegExp(r'^www\.'), '')
      .replaceFirst(RegExp(r'/.*$'), '');
}

/// "(ddd) ddd-dddd" from a 10-digit number in any common format, keeping an
/// extension as " ext. <digits>"; null when it isn't one.
String? normalizePhone(String text) {
  if (text.isEmpty) return null;
  final match = RegExp(
    r'^\+?1?[\s.-]*\(?(\d{3})\)?[\s.-]*(\d{3})[\s.-]*(\d{4})'
    r'(?:\s*(?:ext\.?|x)\s*(\d{1,5}))?$',
    caseSensitive: false,
  ).firstMatch(text.trim());
  if (match == null) return null;
  final extension = match[4] == null ? '' : ' ext. ${match[4]}';
  return '(${match[1]}) ${match[2]}-${match[3]}$extension';
}

bool isPlaceholderText(String text) => const {
  'n/a',
  'na',
  'none',
  'unknown',
  'tbd',
  '-',
}.contains(text.toLowerCase());

/// Text without tags or entities, with whitespace collapsed and trimmed.
String cleanText(String html) => decodeEntities(
  html
      .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), ' ')
      .replaceAll(RegExp(r'<[^>]*>'), ' '),
).replaceAll(RegExp(r'[\s ]+'), ' ').trim();

String decodeEntities(String text) =>
    text.replaceAllMapped(RegExp(r'&(#x[0-9a-fA-F]+|#\d+|[a-zA-Z]+);'), (m) {
      final entity = m[1]!;
      if (entity.startsWith('#x') || entity.startsWith('#X')) {
        return String.fromCharCode(int.parse(entity.substring(2), radix: 16));
      }
      if (entity.startsWith('#')) {
        return String.fromCharCode(int.parse(entity.substring(1)));
      }
      return const {
            'amp': '&',
            'lt': '<',
            'gt': '>',
            'quot': '"',
            'apos': "'",
            'nbsp': ' ',
            'rsquo': '’',
            'lsquo': '‘',
            'ndash': '–',
            'mdash': '—',
          }[entity] ??
          m[0]!;
    });

/// Problems that stop the build, and notes for the handoff.
class Report {
  final stops = <String>[];
  final notes = <String>[];
  final missing = <String>[];
  final lastUpdated = <String, String>{};

  void stop(String message) => stops.add(message);
  void note(String message) => notes.add(message);

  void printSummary(List<Map<String, Object?>> counties, int addedScheme) {
    Map<String, String?> districtOf(Map<String, Object?> c) =>
        (c['appraisalDistrict']! as Map).cast<String, String?>();
    final websites = [for (final c in counties) ?districtOf(c)['website']];
    stdout.writeln('Counties: ${counties.length}');
    stdout.writeln(
      'Websites: ${websites.length} '
      '(${websites.where((w) => w.startsWith('http://')).length} http, '
      '${websites.where((w) => w.startsWith('https://')).length} https; '
      '$addedScheme needed https:// added)',
    );
    stdout.writeln('Missing fields (${missing.length}):');
    for (final line in missing) {
      stdout.writeln('  $line');
    }

    // Details that more than one county shares.
    for (final field in ['website', 'phone', 'address']) {
      final byValue = <String, List<String>>{};
      for (final c in counties) {
        final value = districtOf(c)[field];
        if (value != null) {
          byValue.putIfAbsent(value, () => []).add(c['name']! as String);
        }
      }
      for (final MapEntry(:key, :value) in byValue.entries) {
        if (value.length > 1) {
          stdout.writeln('Shared $field: ${value.join(', ')} ($key)');
        }
      }
    }

    if (lastUpdated.isNotEmpty) {
      final years = <String, int>{};
      for (final date in lastUpdated.values) {
        final year = RegExp(r'(\d{2,4})$').firstMatch(date)?[1] ?? '?';
        final full = year.length == 2 ? '20$year' : year;
        years[full] = (years[full] ?? 0) + 1;
      }
      final sorted = years.keys.toList()..sort();
      stdout.writeln(
        'District sections "Last Updated", by year: '
        '${[for (final y in sorted) '$y: ${years[y]}'].join(', ')}',
      );
    }
    stdout.writeln('Notes (${notes.length}):');
    for (final line in notes) {
      stdout.writeln('  $line');
    }
    if (stops.isNotEmpty) {
      stderr.writeln('Problems (${stops.length}):');
      for (final line in stops) {
        stderr.writeln('  $line');
      }
    }
  }
}
