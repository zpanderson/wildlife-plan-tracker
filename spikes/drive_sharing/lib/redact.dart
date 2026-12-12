// Makes log lines safe to paste into a chat: accounts become "A" and "B",
// emails, tokens and client ids are removed, and Drive ids are shortened.
// Every line goes through [Redactor.call] before it is shown or copied.

/// The first 6 characters of [id], then "…".
String short(String id) => id.length <= 6 ? id : '${id.substring(0, 6)}…';

class Redactor {
  /// Lowercased email address to its label ("A" or "B").
  final Map<String, String> _accounts = {};

  /// Values that are never shown, such as the web client id.
  final Set<String> _secrets = {};

  /// Ids seen in Drive's answers, always shortened.
  final Set<String> _ids = {};

  void account(String email, String label) {
    final key = email.trim().toLowerCase();
    if (key.isEmpty) return;
    _accounts.removeWhere((_, l) => l == label);
    _accounts[key] = label;
  }

  void secret(String value) {
    if (value.trim().isNotEmpty) _secrets.add(value.trim());
  }

  void id(String value) {
    if (value.length > 6) _ids.add(value);
  }

  static final _clientId = RegExp(
    r'[\w.-]*\.apps\.googleusercontent\.com',
    caseSensitive: false,
  );
  static final _bearer = RegExp(r'Bearer\s+[^\s",;]+', caseSensitive: false);
  static final _accessToken = RegExp(r'ya29\.[\w.-]+');
  static final _refreshToken = RegExp(r'1//[\w-]+');
  static final _jwt = RegExp(r'eyJ[\w-]*\.[\w-]+\.[\w-]*');
  static final _email = RegExp(r'[\w.+-]+@[\w-]+(\.[\w-]+)+');

  /// A Drive file, folder or permission id, or a Google account id: 20 or
  /// more id characters with a digit, "_" or "-" among them.
  static final _longId = RegExp(
    r'(?<![\w-])(?=[A-Za-z]*[\d_-])[\w-]{20,}(?![\w-])',
  );

  String call(String text) {
    var s = text;
    for (final secret in _secrets) {
      s = s.replaceAll(secret, '<client id>');
    }
    s = s.replaceAll(_clientId, '<client id>');
    s = s.replaceAll(_bearer, 'Bearer <token>');
    s = s.replaceAll(_accessToken, '<token>');
    s = s.replaceAll(_refreshToken, '<token>');
    s = s.replaceAll(_jwt, '<token>');
    s = s.replaceAllMapped(
      _email,
      (m) => _accounts[m[0]!.toLowerCase()] ?? '<email>',
    );
    for (final id in _ids) {
      s = s.replaceAll(id, short(id));
    }
    s = s.replaceAllMapped(_longId, (m) => short(m[0]!));
    return s;
  }
}
