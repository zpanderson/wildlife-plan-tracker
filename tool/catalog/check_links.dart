// Checks every TPWD reference link in the starter catalog (S02-3 AC9): one
// GET per distinct URL, without its `#...` part and without following
// redirects, printing each status. Uses only `dart:` libraries. Keep it for
// the yearly check against TPWD.
//
// Usage, from the repository root (needs network access):
//
//   dart run tool/catalog/check_links.dart [app/assets/catalog/practices.json]
//
// Exits 0 only when every URL answers 200 without a redirect, so the URLs in
// the file are the final addresses.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

const defaultCatalog = 'app/assets/catalog/practices.json';

Future<void> main(List<String> args) async {
  final path = args.isEmpty ? defaultCatalog : args.single;
  final catalog =
      jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
  final practices = (catalog['practices']! as List<Object?>)
      .cast<Map<String, Object?>>();

  // Distinct URLs without their fragment, with the practices that use them.
  final users = <String, List<String>>{};
  for (final practice in practices) {
    final references = practice['references'] as List<Object?>? ?? const [];
    for (final reference in references.cast<Map<String, Object?>>()) {
      final url = Uri.parse(reference['url']! as String).removeFragment();
      users.putIfAbsent('$url', () => []).add(practice['key']! as String);
    }
  }
  if (users.isEmpty) {
    stderr.writeln('No reference URLs in $path.');
    exit(1);
  }

  final client = HttpClient()
    ..findProxy = HttpClient.findProxyFromEnvironment
    ..userAgent = 'wildlife-plan-tracker-link-check (dart:io)'
    ..connectionTimeout = const Duration(seconds: 20);
  var failures = 0;
  try {
    for (final MapEntry(key: url, value: keys) in users.entries) {
      final status = await _status(client, Uri.parse(url));
      final ok = status == '200';
      if (!ok) failures++;
      stdout.writeln(
        '${ok ? 'OK  ' : 'FAIL'} $status $url (${keys.length} practices)',
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
  } finally {
    client.close(force: true);
  }
  final today = DateTime.now().toUtc().toIso8601String().substring(0, 10);
  stdout.writeln(
    '\n$today: ${users.length} URLs, ${users.length - failures} OK, '
    '$failures failed.',
  );
  exit(failures == 0 ? 0 : 1);
}

/// The HTTP status of a GET to [url] without redirects, with the target for
/// a redirect, or the error.
Future<String> _status(HttpClient client, Uri url) async {
  try {
    final request = await client.getUrl(url);
    request.followRedirects = false;
    final response = await request.close().timeout(const Duration(seconds: 30));
    await response.drain<void>().timeout(const Duration(seconds: 60));
    final location = response.headers.value(HttpHeaders.locationHeader);
    return location == null
        ? '${response.statusCode}'
        : '${response.statusCode} -> $location';
  } on Exception catch (e) {
    return 'error: $e';
  }
}
