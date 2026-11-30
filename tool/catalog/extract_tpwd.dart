// Turns the TPWD files fetch_tpwd.dart saved into plain text for the
// catalog review (S02-3) and the ecoregion names check (Q84). Uses only
// `dart:` libraries, plus the `pdftotext` program (poppler-utils) for PDFs.
//
// Usage, from the repository root:
//
//   dart run tool/catalog/extract_tpwd.dart <folder>
//
// For each HTML file listed in `<folder>/index.tsv` it writes `<file>.txt`
// (the page title, then the text without scripts, styles or tags) and
// `<file>.links.tsv` (each link's absolute address and text). For each PDF
// it writes `<file>.txt`, with a `=== page <n> ===` line before each page,
// using `pdftotext -layout` as a separate process with the file as an
// argument (no shell). The downloads are untrusted: they are only read, and
// nothing in them is run.
import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln('Usage: dart run tool/catalog/extract_tpwd.dart <folder>');
    exit(64);
  }
  final folder = args.single;
  final index = File('$folder/index.tsv');
  if (!index.existsSync()) {
    stderr.writeln('No index.tsv in $folder; run fetch_tpwd.dart first.');
    exit(66);
  }
  for (final line in index.readAsLinesSync()) {
    final [url, status, type, name, ...] = line.split('\t');
    if (status != '200' || name.isEmpty || name.contains('/')) continue;
    final file = File('$folder/$name');
    if (!file.existsSync()) continue;
    if (type == 'application/pdf') {
      await _pdf(file);
    } else if (type.contains('html')) {
      _html(file, Uri.parse(url));
    }
    stdout.writeln('Extracted $name');
  }
}

Future<void> _pdf(File file) async {
  final result = await Process.run('pdftotext', [
    '-layout',
    '-enc',
    'UTF-8',
    file.path,
    '-',
  ], stdoutEncoding: utf8);
  if (result.exitCode != 0) {
    stderr.writeln('pdftotext failed for ${file.path}: ${result.stderr}');
    return;
  }
  final pages = (result.stdout as String).split('\f');
  final out = StringBuffer();
  for (var i = 0; i < pages.length; i++) {
    if (i == pages.length - 1 && pages[i].trim().isEmpty) break;
    out
      ..writeln('=== page ${i + 1} ===')
      ..writeln(pages[i]);
  }
  File('${file.path}.txt').writeAsStringSync(out.toString());
}

final _comments = RegExp(r'<!--.*?-->', dotAll: true);
final _blocks = RegExp(
  r'<(script|style|noscript|svg)\b.*?</\1\s*>',
  dotAll: true,
  caseSensitive: false,
);
final _breaks = RegExp(
  r'<(br|/p|/div|/li|/h[1-6]|/tr|/td|/th|/dt|/dd|/title)\b[^>]*>',
  caseSensitive: false,
);
final _tags = RegExp(r'<[^>]*>', dotAll: true);
final _links = RegExp(
  r'''<a\b[^>]*?\bhref\s*=\s*["']([^"']*)["'][^>]*>(.*?)</a\s*>''',
  dotAll: true,
  caseSensitive: false,
);
final _title = RegExp(
  r'<title[^>]*>(.*?)</title\s*>',
  dotAll: true,
  caseSensitive: false,
);

void _html(File file, Uri base) {
  final html = file.readAsStringSync();
  final body = html.replaceAll(_comments, '').replaceAll(_blocks, ' ');
  final title = _clean(_title.firstMatch(html)?.group(1) ?? '');
  final text = _decode(
    body.replaceAll(_breaks, '\n').replaceAll(_tags, ' '),
  ).split('\n').map((l) => l.replaceAll(RegExp(r'\s+'), ' ').trim());
  final lines = [
    for (final line in text)
      if (line.isNotEmpty) line,
  ];
  File('${file.path}.txt').writeAsStringSync(
    'TITLE: $title\n\n${lines.join('\n')}\n',
  );
  final links = StringBuffer();
  for (final m in _links.allMatches(body)) {
    final href = _decode(m.group(1)!.trim());
    final Uri resolved;
    try {
      resolved = base.resolve(href);
    } on FormatException {
      continue;
    }
    links.writeln('$resolved\t${_clean(m.group(2)!)}');
  }
  File('${file.path}.links.tsv').writeAsStringSync(links.toString());
}

String _clean(String html) => _decode(
  html.replaceAll(_tags, ' '),
).replaceAll(RegExp(r'\s+'), ' ').trim();

String _decode(String text) => text
    .replaceAllMapped(
      RegExp(r'&#(\d+);'),
      (m) => String.fromCharCode(int.parse(m[1]!)),
    )
    .replaceAllMapped(
      RegExp(r'&#x([0-9a-fA-F]+);'),
      (m) => String.fromCharCode(int.parse(m[1]!, radix: 16)),
    )
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&rsquo;', "'")
    .replaceAll('&lsquo;', "'")
    .replaceAll('&ldquo;', '"')
    .replaceAll('&rdquo;', '"')
    .replaceAll('&ndash;', '–')
    .replaceAll('&mdash;', '—')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&');
