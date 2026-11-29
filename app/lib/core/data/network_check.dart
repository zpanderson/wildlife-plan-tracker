import 'dart:async';
import 'dart:io';

/// Tells whether a link's host can be reached before the app opens it
/// (NFR-2: the app says when a link can't open). Widget tests use a fake.
abstract interface class NetworkCheck {
  /// Whether [url]'s host answers at all.
  Future<bool> isOnline(Uri url);
}

/// [NetworkCheck] on `dart:io` (Q43): one HTTP `HEAD` request to the URL's
/// origin. Any HTTP response, even an error status, means online; a
/// connection error or no response within [timeout] means offline.
///
/// It sends nothing but that request, only when a link is tapped, and only to
/// the link's own host (NFR-7: no analytics).
class HttpNetworkCheck implements NetworkCheck {
  const HttpNetworkCheck({this.timeout = const Duration(seconds: 5)});

  /// How long the whole check may take.
  final Duration timeout;

  @override
  Future<bool> isOnline(Uri url) async {
    // Only web links can be checked this way; anything else (mailto:,
    // tel:, ftp:) counts as offline rather than throwing.
    if (!const {'http', 'https'}.contains(url.scheme.toLowerCase()) ||
        url.host.isEmpty) {
      return false;
    }
    final origin = Uri(
      scheme: url.scheme,
      host: url.host,
      port: url.hasPort ? url.port : null,
      path: '/',
    );
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      return await _head(client, origin).timeout(timeout);
    } on Exception {
      // SocketException, HandshakeException, HttpException, TimeoutException.
      return false;
    } finally {
      client.close(force: true);
    }
  }

  Future<bool> _head(HttpClient client, Uri origin) async {
    final request = await client.openUrl('HEAD', origin);
    request.followRedirects = false;
    final response = await request.close();
    await response.drain<void>();
    return true;
  }
}
