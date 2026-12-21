/// The details of a failed PDF build, for the owner to copy and send
/// (D07-7): the app's version, the step, the error and where it happened,
/// with every file path cut to the app's own folder and nothing else of
/// the phone's.
library;

/// The longest error text kept, in characters.
const failureErrorMaxLength = 1000;

/// The most stack trace lines kept.
const failureStackMaxLines = 40;

/// The app's own folder: the one named by its application id (the debug
/// build's included), wherever Android keeps it.
final _appFolder = RegExp(r'^.*?/com\.wildlifeplantracker\.app(?:\.debug)?/');

/// A quoted absolute path, which may hold spaces: `'/data/…/My file.pdf'`,
/// as `FileSystemException` quotes it.
final _quotedPath = RegExp(r"""(['"])(/[^'"\n]*)\1""");

/// An unquoted absolute path: a `/` that doesn't follow a letter, a digit,
/// `:`, `.`, `-`, `>` or another `/`, up to white space or punctuation. So
/// a `package:` or `dart:` address stays, and so does a path already cut
/// to `<app>/…`.
final _absolutePath = RegExp(r"""(?<![\w:./\->])/[^\s'"(),;<>]+""");

/// A `file://` address, read as its path.
final _fileUri = RegExp('file://(?=/)');

/// [text] with each file path cut to the app's own folder, or `<path>`.
String withSafePaths(String text) => text
    .replaceAll(_fileUri, '')
    .replaceAllMapped(
      _quotedPath,
      (match) => '${match[1]}${_safePath(match[2]!)}${match[1]}',
    )
    .replaceAllMapped(_absolutePath, (match) => _safePath(match[0]!));

/// [path] as the details show it: from the app's own folder on, as
/// `<app>/cache/report-builds/….pdf`, or `<path>` for any other place.
String _safePath(String path) {
  final inApp = _appFolder.firstMatch(path);
  return inApp == null ? '<path>' : '<app>/${path.substring(inApp.end)}';
}

/// The details of a build that failed at [step] (null when unknown), with
/// [error] and [stackTrace]'s text, in app version [appVersion]. Paths are
/// cut by [withSafePaths]; the error is cut to [failureErrorMaxLength]
/// characters and the stack trace to [failureStackMaxLines] lines.
String buildFailureDetails({
  required String appVersion,
  String? step,
  bool timedOut = false,
  String? error,
  String? stackTrace,
}) {
  final lines = <String>[
    'Wildlife Plan Tracker $appVersion',
    'Step: ${step ?? 'unknown'}',
    if (timedOut) 'Ended by the time limit',
    'Error: ${_cut(withSafePaths(error?.trim() ?? 'none given'))}',
  ];
  final stack = [
    for (final line in (stackTrace ?? '').split('\n'))
      if (line.trim().isNotEmpty) withSafePaths(line.trimRight()),
  ];
  if (stack.isNotEmpty) {
    lines
      ..add('Stack:')
      ..addAll(stack.take(failureStackMaxLines));
    if (stack.length > failureStackMaxLines) {
      lines.add('(${stack.length - failureStackMaxLines} more lines)');
    }
  }
  return lines.join('\n');
}

String _cut(String text) => text.length <= failureErrorMaxLength
    ? text
    : '${text.substring(0, failureErrorMaxLength)}…';
