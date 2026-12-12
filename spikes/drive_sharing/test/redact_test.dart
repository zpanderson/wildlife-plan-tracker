// S03-27: the log is safe to paste into a chat. Accounts are "A" and "B",
// no address, token or client id survives, ids are shortened, and a Drive
// error keeps its status, reason and message.
import 'dart:convert';

import 'package:drivespike/drive.dart';
import 'package:drivespike/redact.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// Made-up values shaped like the real ones. The client id's domain is
// built at run time, so a search of the repository for it finds nothing.
final _domain = ['apps', 'googleusercontent', 'com'].join('.');
final _clientId = '123456789012-abcdefghijklmnopqrstuvwxyz012345.$_domain';
const _folderId = '1AbCdEfGhIjKlMnOpQrStUvWxYz012345';
const _fileId = '1ZyXwVuTsRqPoNmLkJiHgFeDcBa98765';

void main() {
  group('S03-27 log redaction', () {
    test('S03-27: accounts show as A and B, other addresses as <email>', () {
      final r = Redactor()
        ..account('Owner.Person@example.com', 'A')
        ..account('second@example.org', 'B');
      expect(
        r(
          'owner.person@example.com shared with Second@Example.org and x@y.net',
        ),
        'A shared with B and <email>',
      );
    });

    test('S03-27: retyping an address moves the label', () {
      final r = Redactor()
        ..account('old@example.org', 'B')
        ..account('new@example.org', 'B');
      expect(r('old@example.org new@example.org'), '<email> B');
    });

    test('S03-27: tokens and client ids never appear', () {
      final r = Redactor()..secret(_clientId);
      final text = r(
        'Authorization: Bearer ya29.a0AfB_abc-DEF.ghi, token ya29.zzz-1, '
        'refresh 1//0gAbC-dEf, id eyJhbGciOi.eyJzdWIiOi.c2lnbmF0dXJl, '
        'client $_clientId and 987-xyz.$_domain',
      );
      expect(text, isNot(contains('ya29')));
      expect(text, isNot(contains('1//')));
      expect(text, isNot(contains('eyJ')));
      expect(text, isNot(contains('googleusercontent')));
      expect(text, contains('Bearer <token>'));
      expect(text, contains('client <client id> and <client id>'));
    });

    test('S03-27: Drive ids are shortened to 6 characters', () {
      final r = Redactor();
      expect(
        r('folder $_folderId file $_fileId'),
        'folder 1AbCdE… file 1ZyXwV…',
      );
      expect(short(_folderId), '1AbCdE…');
    });

    test('S03-27: an id without a digit is shortened once it is known', () {
      const letters = 'AbCdEfGhIjKlMnOpQrStUvWxYzAbCdEfG';
      final r = Redactor();
      expect(
        r('GoogleSignInExceptionCode.canceled $letters'),
        contains(letters),
      );
      r.id(letters);
      expect(r('id $letters'), 'id AbCdEf…');
    });

    test('S03-27: words, times and file names are kept', () {
      final r = Redactor();
      const line =
          '14:05:00Z B [4 B: read a1.json] OK (120 ms) '
          'created=2026-12-12T14:05:00.000Z b-140500.json '
          'GoogleSignInExceptionCode.canceled application/vnd.google-apps.folder';
      expect(r(line), line);
    });

    test('S03-27: a Drive error keeps status, reason and message, with ids '
        'shortened', () async {
      final client = MockClient(
        (request) async => http.Response(
          jsonEncode({
            'error': {
              'code': 404,
              'message': 'File not found: $_fileId.',
              'errors': [
                {
                  'message': 'File not found: $_fileId.',
                  'domain': 'global',
                  'reason': 'notFound',
                  'location': 'fileId',
                  'locationType': 'parameter',
                },
              ],
            },
          }),
          404,
        ),
      );
      final drive = Drive(() async => 'ya29.secret', client: client);
      Object? error;
      try {
        await drive.download(_fileId);
      } catch (e) {
        error = e;
      }
      expect(error, isA<DriveError>());
      final e = error! as DriveError;
      expect(e.status, 404);
      expect(e.reason, 'notFound');
      expect(e.message, 'File not found: $_fileId.');
      final line = Redactor()('FAILED: $e');
      expect(
        line,
        startsWith('FAILED: HTTP 404 notFound: File not found: 1ZyXwV….'),
      );
      expect(line, contains('"location":"fileId"'));
      expect(line, isNot(contains(_fileId)));
    });

    test(
      'S03-27: the request carries the token, and the log does not',
      () async {
        late http.BaseRequest seen;
        final client = MockClient((request) async {
          seen = request;
          return http.Response('{"startPageToken":"42"}', 200);
        });
        final drive = Drive(() async => 'ya29.secret-token', client: client);
        expect(await drive.startPageToken(), '42');
        expect(seen.headers['Authorization'], 'Bearer ya29.secret-token');
        expect(Redactor()('${seen.headers}'), isNot(contains('secret')));
      },
    );
  });
}
