// Downloads the Texas Comptroller's county directory into a folder, for
// build_counties.dart to read. Uses only `dart:` libraries.
//
// Usage, from the repository root (the folder should be outside the
// repository, since the pages are untrusted data and are never committed):
//
//   dart run tool/counties/fetch_counties.dart <folder>
//
// It saves the directory page as `index.html`, each county page linked from
// it as `<slug>.php.html`, and today's UTC date as `retrieved-on.txt`. It
// only downloads pages under the directory's own address, and never runs
// anything it downloads.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

const directoryUrl =
    'https://comptroller.texas.gov/taxes/property-tax/county-directory/';

/// A county link on the directory page: `<a href="llano.php">150 Llano</a>`.
final countyLink = RegExp(r'<a href="([a-z]+)\.php">\s*\d{3} [^<]+</a>');

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln(
      'Usage: dart run tool/counties/fetch_counties.dart <folder>',
    );
    exit(64);
  }
  final folder = Directory(args.single)..createSync(recursive: true);
  final client = HttpClient()
    ..findProxy = HttpClient.findProxyFromEnvironment
    ..userAgent = 'wildlife-plan-tracker-data-build (dart:io)';
  try {
    final index = await _get(client, Uri.parse(directoryUrl));
    File('${folder.path}/index.html').writeAsStringSync(index);
    final slugs = {for (final m in countyLink.allMatches(index)) m[1]!};
    stdout.writeln('Directory page lists ${slugs.length} counties.');
    var done = 0;
    for (final slug in slugs) {
      final page = await _get(client, Uri.parse('$directoryUrl$slug.php'));
      File('${folder.path}/$slug.php.html').writeAsStringSync(page);
      done++;
      if (done % 25 == 0) stdout.writeln('  $done of ${slugs.length}');
      // Be gentle with the Comptroller's server.
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    final today = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    File('${folder.path}/retrieved-on.txt').writeAsStringSync('$today\n');
    stdout.writeln('Saved $done county pages to ${folder.path} ($today).');
  } finally {
    client.close();
  }
}

/// GETs [url] without following redirects, retrying twice on errors.
Future<String> _get(HttpClient client, Uri url) async {
  for (var attempt = 1; ; attempt++) {
    try {
      final request = await client.getUrl(url);
      request.followRedirects = false;
      final response = await request.close().timeout(
        const Duration(seconds: 30),
      );
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 60));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode}', uri: url);
      }
      return body;
    } on Exception catch (e) {
      if (attempt == 3) {
        stderr.writeln('Failed to download $url: $e');
        rethrow;
      }
      await Future<void>.delayed(Duration(seconds: 2 * attempt));
    }
  }
}
