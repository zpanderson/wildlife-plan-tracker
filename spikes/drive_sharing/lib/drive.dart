// The few Drive v3 REST calls the spike makes, over plain `http`.
// `googleapis` was not used: it needs `_discoveryapis_commons` (google.dev),
// which CLAUDE.md's package policy doesn't cover (see drive-spike.md).
import 'dart:convert';

import 'package:http/http.dart' as http;

const driveFileScope = 'https://www.googleapis.com/auth/drive.file';
const folderMime = 'application/vnd.google-apps.folder';
const fileFields =
    'id,name,mimeType,createdTime,modifiedTime,ownedByMe,parents,'
    'capabilities(canEdit,canAddChildren,canShare)';

/// A failed Drive call: HTTP status, Google's reason and message, and the
/// whole response body.
class DriveError implements Exception {
  DriveError(this.status, this.reason, this.message, this.body);

  factory DriveError.from(http.Response r) {
    var reason = '';
    var message = r.reasonPhrase ?? '';
    try {
      final error = (jsonDecode(r.body) as Map)['error'] as Map;
      final errors = error['errors'] as List?;
      final first = errors == null || errors.isEmpty ? null : errors.first;
      reason =
          (first is Map ? first['reason'] : null) as String? ??
          error['status'] as String? ??
          '';
      message = error['message'] as String? ?? message;
    } catch (_) {
      // Not Google's JSON error: the body below still shows it.
    }
    return DriveError(r.statusCode, reason, message, r.body);
  }

  final int status;
  final String reason;
  final String message;
  final String body;

  @override
  String toString() =>
      'HTTP $status $reason: $message | body: ${body.replaceAll(RegExp(r'\s+'), ' ')}';
}

typedef Json = Map<String, dynamic>;

class Drive {
  Drive(this._token, {http.Client? client}) : _http = client ?? http.Client();

  /// Returns the current access token.
  final Future<String> Function() _token;
  final http.Client _http;

  static const _api = 'https://www.googleapis.com/drive/v3';
  static const _upload = 'https://www.googleapis.com/upload/drive/v3';

  Future<String> _send(
    String method,
    String url, {
    Map<String, String> query = const {},
    Object? json,
    String? body,
    String? contentType,
  }) async {
    final request = http.Request(
      method,
      Uri.parse(url).replace(queryParameters: query.isEmpty ? null : query),
    );
    request.headers['Authorization'] = 'Bearer ${await _token()}';
    if (json != null) {
      request.headers['Content-Type'] = 'application/json; charset=UTF-8';
      request.body = jsonEncode(json);
    } else if (body != null) {
      request.headers['Content-Type'] = contentType ?? 'application/json';
      request.body = body;
    }
    final response = await http.Response.fromStream(await _http.send(request));
    if (response.statusCode >= 300) throw DriveError.from(response);
    return response.body;
  }

  Future<Json> _json(
    String method,
    String url, {
    Map<String, String> query = const {},
    Object? json,
    String? body,
    String? contentType,
  }) async {
    final text = await _send(
      method,
      url,
      query: query,
      json: json,
      body: body,
      contentType: contentType,
    );
    return text.isEmpty ? <String, dynamic>{} : jsonDecode(text) as Json;
  }

  Future<Json> createFolder(String name) => _json(
    'POST',
    '$_api/files',
    query: {'fields': fileFields},
    json: {'name': name, 'mimeType': folderMime},
  );

  /// Creates [name] in [folderId] with [content] (one multipart upload).
  Future<Json> createFile(String folderId, String name, String content) {
    const boundary = 'drive-spike-boundary';
    final metadata = jsonEncode({
      'name': name,
      'parents': [folderId],
      'mimeType': 'application/json',
    });
    final body =
        '--$boundary\r\n'
        'Content-Type: application/json; charset=UTF-8\r\n\r\n'
        '$metadata\r\n'
        '--$boundary\r\n'
        'Content-Type: application/json\r\n\r\n'
        '$content\r\n'
        '--$boundary--';
    return _json(
      'POST',
      '$_upload/files',
      query: {'uploadType': 'multipart', 'fields': fileFields},
      body: body,
      contentType: 'multipart/related; boundary=$boundary',
    );
  }

  /// Replaces [id]'s content.
  Future<Json> updateContent(String id, String content) => _json(
    'PATCH',
    '$_upload/files/$id',
    query: {'uploadType': 'media', 'fields': fileFields},
    body: content,
  );

  Future<Json> get(String id) => _json(
    'GET',
    '$_api/files/$id',
    query: {'fields': '$fileFields,owners(me),shared'},
  );

  Future<String> download(String id) =>
      _send('GET', '$_api/files/$id', query: {'alt': 'media'});

  /// Every file matching [q], following pages.
  Future<List<Json>> list(String q) async {
    final files = <Json>[];
    String? page;
    do {
      final r = await _json(
        'GET',
        '$_api/files',
        query: {
          'q': q,
          'fields': 'nextPageToken,files($fileFields)',
          'pageSize': '100',
          'spaces': 'drive',
          'pageToken': ?page,
        },
      );
      files.addAll((r['files'] as List? ?? const []).cast<Json>());
      page = r['nextPageToken'] as String?;
    } while (page != null);
    return files;
  }

  Future<Json> share(String id, String email) => _json(
    'POST',
    '$_api/files/$id/permissions',
    query: {
      'sendNotificationEmail': 'true',
      'fields': 'id,type,role,pendingOwner',
    },
    json: {'type': 'user', 'role': 'writer', 'emailAddress': email},
  );

  Future<List<Json>> permissions(String id) async {
    final r = await _json(
      'GET',
      '$_api/files/$id/permissions',
      query: {'fields': 'permissions(id,type,role,emailAddress,pendingOwner)'},
    );
    return (r['permissions'] as List? ?? const []).cast<Json>();
  }

  Future<void> deletePermission(String id, String permissionId) =>
      _send('DELETE', '$_api/files/$id/permissions/$permissionId');

  Future<Json> updatePermission(
    String id,
    String permissionId,
    Json body, {
    bool transferOwnership = false,
  }) => _json(
    'PATCH',
    '$_api/files/$id/permissions/$permissionId',
    query: {
      'fields': 'id,type,role,pendingOwner',
      if (transferOwnership) 'transferOwnership': 'true',
    },
    json: body,
  );

  /// The signed-in user's permission id.
  Future<String> myPermissionId() async {
    final r = await _json(
      'GET',
      '$_api/about',
      query: {'fields': 'user(permissionId)'},
    );
    return (r['user'] as Map)['permissionId'] as String;
  }

  Future<String> startPageToken() async {
    final r = await _json('GET', '$_api/changes/startPageToken');
    return r['startPageToken'] as String;
  }

  /// Every change since [token], and the token to use next.
  Future<(List<Json>, String)> changes(String token) async {
    final changes = <Json>[];
    var page = token;
    while (true) {
      final r = await _json(
        'GET',
        '$_api/changes',
        query: {
          'pageToken': page,
          'spaces': 'drive',
          'fields':
              'nextPageToken,newStartPageToken,'
              'changes(fileId,removed,time,file(name,parents,createdTime,modifiedTime))',
        },
      );
      changes.addAll((r['changes'] as List? ?? const []).cast<Json>());
      final next = r['nextPageToken'] as String?;
      if (next == null) return (changes, r['newStartPageToken'] as String);
      page = next;
    }
  }
}
