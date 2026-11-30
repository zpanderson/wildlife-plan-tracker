import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/platform/network_check.dart';

void main() {
  test('S02-4 AC6: the check gives up after 5 seconds by default', () {
    expect(const HttpNetworkCheck().timeout, const Duration(seconds: 5));
  });

  test('S02-4 AC6: any HTTP response from the host means online, with one HEAD to its origin', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final requests = <String>[];
    server.listen((request) {
      requests.add('${request.method} ${request.uri}');
      request.response
        ..statusCode = HttpStatus.notFound
        ..close();
    });

    final online = await const HttpNetworkCheck().isOnline(
      Uri.parse(
        'http://127.0.0.1:${server.port}/publications/guide.pdf?x=1#page=14',
      ),
    );

    expect(online, isTrue);
    expect(requests, ['HEAD /']);
  });

  test('S02-4 AC6: a server error or a redirect still means online', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var count = 0;
    server.listen((request) {
      count++;
      if (count == 1) {
        request.response.statusCode = HttpStatus.serviceUnavailable;
      } else {
        request.response
          ..statusCode = HttpStatus.movedPermanently
          ..headers.set(HttpHeaders.locationHeader, 'http://127.0.0.1:1/');
      }
      request.response.close();
    });
    final url = Uri.parse('http://127.0.0.1:${server.port}/');

    expect(await const HttpNetworkCheck().isOnline(url), isTrue);
    expect(await const HttpNetworkCheck().isOnline(url), isTrue);
    // The redirect isn't followed.
    expect(count, 2);
  });

  test(
    'S02-4 AC6: a response that comes before the timeout means online',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        await request.response.close();
      });

      expect(
        await const HttpNetworkCheck(timeout: Duration(seconds: 2))
            .isOnline(Uri.parse('http://127.0.0.1:${server.port}/')),
        isTrue,
      );
    },
  );

  test('S02-4 AC6: a closed port means offline', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    await server.close(force: true);

    expect(
      await const HttpNetworkCheck().isOnline(
        Uri.parse('http://127.0.0.1:$port/page'),
      ),
      isFalse,
    );
  });

  test('S02-4 AC6: no response within the timeout means offline', () async {
    // Accepts the connection but never answers.
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final accepted = <Socket>[];
    socket.listen(accepted.add);
    addTearDown(() async {
      for (final s in accepted) {
        s.destroy();
      }
      await socket.close();
    });

    final watch = Stopwatch()..start();
    final online = await const HttpNetworkCheck(
      timeout: Duration(milliseconds: 300),
    ).isOnline(Uri.parse('http://127.0.0.1:${socket.port}/'));
    watch.stop();

    expect(online, isFalse);
    expect(accepted, isNotEmpty);
    expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
  });

  test(
    'S02-4 AC6: a URL without a host is offline, without a request',
    () async {
      expect(
        await const HttpNetworkCheck().isOnline(Uri.parse('page')),
        isFalse,
      );
    },
  );

  test(
    'S02-4 AC6: a URL that isn\'t http or https is offline, without throwing',
    () async {
      for (final url in [
        'ftp://127.0.0.1/file.pdf',
        'mailto:info@example.com',
        'tel:+13252473065',
        'file:///tmp/plan.pdf',
      ]) {
        expect(
          await const HttpNetworkCheck().isOnline(Uri.parse(url)),
          isFalse,
          reason: url,
        );
      }
    },
  );
}
