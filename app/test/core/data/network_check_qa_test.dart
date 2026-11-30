// QA tests for S02-4 AC5 and AC6: the dart:io network check and the
// providers the app uses. Every server here is a local socket.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode;
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/platform/link_opener.dart';
import 'package:wildlife_plan_tracker/core/platform/network_check.dart';

/// A local socket that accepts connections and never answers.
Future<ServerSocket> silentServer() async {
  final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final accepted = <Socket>[];
  socket.listen(accepted.add);
  addTearDown(() async {
    for (final s in accepted) {
      s.destroy();
    }
    await socket.close();
  });
  return socket;
}

void main() {
  test('QA S02-4 AC6: with the default limit, a host that never answers is offline after about 5 seconds', () async {
    final socket = await silentServer();
    final watch = Stopwatch()..start();
    final online = await const HttpNetworkCheck().isOnline(
      Uri.parse('http://127.0.0.1:${socket.port}/guide.pdf'),
    );
    watch.stop();

    expect(online, isFalse);
    expect(watch.elapsed, greaterThanOrEqualTo(const Duration(seconds: 5)));
    expect(watch.elapsed, lessThan(const Duration(milliseconds: 6500)));
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('QA S02-4 AC6: with the default limit, an answer after 4 seconds still means online', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      await Future<void>.delayed(const Duration(seconds: 4));
      request.response.statusCode = HttpStatus.ok;
      await request.response.close();
    });

    expect(
      await const HttpNetworkCheck().isOnline(
        Uri.parse('http://127.0.0.1:${server.port}/'),
      ),
      isTrue,
    );
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('QA S02-4 AC6: a host that drops the connection without answering is offline', () async {
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(socket.close);
    var connections = 0;
    socket.listen((s) {
      connections++;
      s.destroy();
    });

    final watch = Stopwatch()..start();
    final online = await const HttpNetworkCheck().isOnline(
      Uri.parse('http://127.0.0.1:${socket.port}/'),
    );

    expect(online, isFalse);
    expect(connections, 1);
    // A connection error, not the timeout.
    expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
  });

  test('QA S02-4 AC6: a TLS failure (https to a plain HTTP server) is offline, not an exception', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) {
      request.response.close();
    });

    expect(
      await const HttpNetworkCheck(timeout: Duration(seconds: 2))
          .isOnline(Uri.parse('https://127.0.0.1:${server.port}/guide.pdf')),
      isFalse,
    );
  });

  test('QA S02-4 AC6 (NFR-7): only the origin is sent: no path, query, fragment or user info', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final seen = <String>[];
    server.listen((request) {
      seen
        ..add('${request.method} ${request.uri}')
        ..add('host ${request.headers.host}:${request.headers.port}')
        ..add('auth ${request.headers.value(HttpHeaders.authorizationHeader)}')
        ..add('cookie ${request.headers.value(HttpHeaders.cookieHeader)}')
        ..add(request.contentLength <= 0 ? 'no body' : 'a body');
      request.response.close();
    });

    final online = await const HttpNetworkCheck().isOnline(
      Uri.parse(
        'http://jane:secret@127.0.0.1:${server.port}'
        '/landwater/land/habitats/fire/?ref=plan&user=jane#page=14',
      ),
    );

    expect(online, isTrue);
    expect(seen, [
      'HEAD /',
      'host 127.0.0.1:${server.port}',
      'auth null',
      'cookie null',
      'no body',
    ]);
  });

  test('QA S02-4 AC6: each check sends exactly one request, and checks do not share state', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    var requests = 0;
    server.listen((request) {
      requests++;
      request.response.close();
    });
    final url = Uri.parse('http://127.0.0.1:$port/a');
    const check = HttpNetworkCheck(timeout: Duration(seconds: 2));

    expect(await check.isOnline(url), isTrue);
    expect(requests, 1);
    await server.close(force: true);
    // The same check object after the host went away: offline.
    expect(await check.isOnline(url), isFalse);
    expect(requests, 1);
  });

  test('QA S02-4 AC5 AC6: the app opens links with HttpNetworkCheck (5 s) and launchUrl in an external app', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final check = container.read(networkCheckProvider);
    expect(check, isA<HttpNetworkCheck>());
    expect((check as HttpNetworkCheck).timeout, const Duration(seconds: 5));
    final opener = container.read(linkOpenerProvider);
    expect(opener, isA<BrowserLinkOpener>());
    expect((opener as BrowserLinkOpener).networkCheck, same(check));
    expect(opener.launch, same(container.read(urlLauncherProvider)));

    // Overriding the launcher reaches the opener, with externalApplication.
    final calls = <(Uri, LaunchMode)>[];
    final online = _AlwaysOnline();
    final overridden = ProviderContainer(
      overrides: [
        networkCheckProvider.overrideWithValue(online),
        urlLauncherProvider.overrideWithValue((
          Uri url, {
          LaunchMode mode = LaunchMode.platformDefault,
        }) async {
          calls.add((url, mode));
          return true;
        }),
      ],
    );
    addTearDown(overridden.dispose);
    final url = Uri.parse('https://tpwd.texas.gov/landwater/');
    expect(
      await overridden.read(linkOpenerProvider).open(url),
      LinkOpenResult.opened,
    );
    expect(online.checked, [url]);
    expect(calls, [(url, LaunchMode.externalApplication)]);
  });
}

class _AlwaysOnline implements NetworkCheck {
  final checked = <Uri>[];

  @override
  Future<bool> isOnline(Uri url) async {
    checked.add(url);
    return true;
  }
}
