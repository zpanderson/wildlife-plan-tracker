// Downloads TPWD pages and PDFs for the starter catalog review (S02-3) and
// the ecoregion names check (Q84) into a folder, for extract_tpwd.dart to
// read. Uses only `dart:` libraries.
//
// Usage, from the repository root (the folder should be outside the
// repository, since the files are untrusted data and are never committed):
//
//   dart run tool/catalog/fetch_tpwd.dart <folder> [<url> ...]
//
// With no URLs it downloads the list in tool/catalog/tpwd_sources.txt (one
// URL per line; `#` starts a comment). Only https://tpwd.texas.gov/
// addresses are fetched. Redirects are not followed: a redirect is recorded
// with its target, so the caller can fetch the final address instead. Each
// download is saved under a name made from its URL (never from the server),
// at most 80 MB, and listed in `index.tsv` (url, status, content type, file,
// bytes). Today's UTC date goes in `retrieved-on.txt`. Nothing downloaded is
// ever run.
import 'dart:async';
import 'dart:io';

const tpwdOrigin = 'https://tpwd.texas.gov/';
const defaultList = 'tool/catalog/tpwd_sources.txt';
const maxBytes = 80 * 1000 * 1000;

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln(
      'Usage: dart run tool/catalog/fetch_tpwd.dart <folder> [<url> ...]',
    );
    exit(64);
  }
  final folder = Directory(args.first)..createSync(recursive: true);
  final urls = args.length > 1 ? args.sublist(1) : _readList(defaultList);
  for (final url in urls) {
    if (!url.startsWith(tpwdOrigin) || url.contains(RegExp(r'\s'))) {
      stderr.writeln('Not a TPWD address: $url');
      exit(64);
    }
  }
  final index = File('${folder.path}/index.tsv');
  final known = index.existsSync()
      ? {for (final line in index.readAsLinesSync()) line.split('\t').first}
      : <String>{};
  final client = HttpClient()
    ..findProxy = HttpClient.findProxyFromEnvironment
    ..userAgent = 'wildlife-plan-tracker-catalog-review (dart:io)'
    ..connectionTimeout = const Duration(seconds: 20);
  var failures = 0;
  try {
    for (final url in urls) {
      if (known.contains(url)) continue;
      final row = await _download(client, Uri.parse(url), folder);
      if (row.status != 200) failures++;
      index.writeAsStringSync(
        '${[url, row.status, row.contentType, row.file, row.bytes].join('\t')}'
        '\n',
        mode: FileMode.append,
      );
      stdout.writeln(
        '${row.status} ${row.contentType} ${row.bytes} $url'
        '${row.location == null ? '' : ' -> ${row.location}'}',
      );
      // Be gentle with TPWD's server.
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
  } finally {
    client.close(force: true);
  }
  final today = DateTime.now().toUtc().toIso8601String().substring(0, 10);
  File('${folder.path}/retrieved-on.txt').writeAsStringSync('$today\n');
  stdout.writeln('Done ($today), $failures not 200.');
}

List<String> _readList(String path) => [
  for (final line in File(path).readAsLinesSync())
    if (line.trim().isNotEmpty && !line.trim().startsWith('#')) line.trim(),
];

typedef _Row = ({
  int status,
  String contentType,
  String file,
  int bytes,
  String? location,
});

/// A file name for [url] from its path alone: letters, digits, `.`, `-` and
/// `_`, at most 120 characters.
String fileNameFor(Uri url) {
  final path = url.path.replaceAll(RegExp(r'^/+|/+$'), '');
  final base = (path.isEmpty ? 'index' : path)
      .replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_')
      .replaceAll(RegExp(r'_+'), '_');
  final trimmed = base.length > 120 ? base.substring(base.length - 120) : base;
  return trimmed.startsWith('.') ? 'x$trimmed' : trimmed;
}

Future<_Row> _download(HttpClient client, Uri url, Directory folder) async {
  try {
    final request = await client.getUrl(url);
    request.followRedirects = false;
    final response = await request.close().timeout(const Duration(seconds: 30));
    final type = response.headers.contentType?.mimeType ?? '';
    final location = response.headers.value(HttpHeaders.locationHeader);
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      return (
        status: response.statusCode,
        contentType: type,
        file: '',
        bytes: 0,
        location: location,
      );
    }
    final extension = type == 'application/pdf'
        ? '.pdf'
        : type.contains('html')
        ? '.html'
        : '.bin';
    var name = fileNameFor(url);
    if (!name.toLowerCase().endsWith(extension)) name = '$name$extension';
    final file = File('${folder.path}/$name');
    final sink = file.openWrite();
    var bytes = 0;
    try {
      await for (final chunk in response.timeout(const Duration(seconds: 60))) {
        bytes += chunk.length;
        if (bytes > maxBytes) throw const FileSystemException('too large');
        sink.add(chunk);
      }
      await sink.close();
    } catch (_) {
      await sink.close();
      if (file.existsSync()) file.deleteSync();
      rethrow;
    }
    return (
      status: 200,
      contentType: type,
      file: name,
      bytes: bytes,
      location: null,
    );
  } on Exception catch (e) {
    stderr.writeln('Failed: $url: $e');
    return (status: 0, contentType: '', file: '', bytes: 0, location: null);
  }
}
