import 'dart:io';

/// The app's package name, as written in `package:` imports.
const appPackage = 'wildlife_plan_tracker';

/// A directive's address, then its configurations' `if (…) 'address'`
/// (S06-15 AC4).
final _directive = RegExp(
  r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]'''
  r'''((?:\s*if\s*\([^)]*\)\s*['"][^'"]+['"])*)''',
  multiLine: true,
);

/// One configuration of a conditional import or export: its address.
final _configuration = RegExp(r'''if\s*\([^)]*\)\s*['"]([^'"]+)['"]''');

/// The `import`, `export` and `part` URIs in [source], in order: each
/// directive's address, then each `if (…)` configuration's address of a
/// conditional import or export, so a layer rule reads every file a
/// directive may bring in (S06-15 AC4; observation 17).
List<String> directiveUris(String source) => [
  for (final match in _directive.allMatches(source)) ...[
    match[1]!,
    for (final configuration in _configuration.allMatches(match[2]!))
      configuration[1]!,
  ],
];

/// The `lib/`-relative path that [uri], written in the file at the
/// `lib/`-relative path [from], points to; null for `dart:` and other
/// packages' libraries. A relative URI that climbs out of `lib/` gives a
/// path starting with `../`.
String? libTarget(String from, String uri) {
  if (uri.startsWith('dart:')) return null;
  if (uri.startsWith('package:')) {
    const own = 'package:$appPackage/';
    return uri.startsWith(own) ? uri.substring(own.length) : null;
  }
  final parts = from.split('/')..removeLast();
  for (final segment in uri.split('/')) {
    if (segment == '.' || segment.isEmpty) continue;
    if (segment == '..') {
      if (parts.isEmpty || parts.last == '..') {
        parts.add('..');
      } else {
        parts.removeLast();
      }
    } else {
      parts.add(segment);
    }
  }
  return parts.join('/');
}

/// The feature folder of the `lib/`-relative [path] (`features/<name>/…`),
/// or null when it is outside `features/`.
String? featureOf(String path) {
  final parts = path.split('/');
  return parts.length > 2 && parts.first == 'features' ? parts[1] : null;
}

/// The layer rule for features (D10, S03-24 AC1): a file under
/// `features/<a>/` imports only `core/`, its own folder, `dart:` and other
/// packages. Returns one message per directive that breaks it.
List<String> featureImportViolations(String path, String source) {
  final feature = featureOf(path);
  if (feature == null) return const [];
  return [
    for (final uri in directiveUris(source))
      if (libTarget(path, uri) case final target?)
        if (!target.startsWith('core/') && featureOf(target) != feature)
          '$path imports $uri',
  ];
}

/// The rule for `core/` (D10): nothing in it imports a feature or the
/// app's entry files. Returns one message per directive that breaks it.
List<String> coreImportViolations(String path, String source) {
  if (!path.startsWith('core/')) return const [];
  return [
    for (final uri in directiveUris(source))
      if (libTarget(path, uri) case final target?)
        if (!target.startsWith('core/')) '$path imports $uri',
  ];
}

/// The rule for `core/platform/` (D10, S04-35 AC5): its adapters import
/// nothing from `core/data/`; providers that wire an adapter to the
/// database live in `core/data/`. Returns one message per directive that
/// breaks it.
List<String> platformImportViolations(String path, String source) {
  if (!path.startsWith('core/platform/')) return const [];
  return [
    for (final uri in directiveUris(source))
      if (libTarget(path, uri) case final target?)
        if (target.startsWith('core/data/')) '$path imports $uri',
  ];
}

/// Packages the domain may not import: Flutter's (S01-2 AC13) and Drift
/// (S03-24 AC3).
final _domainBannedPackage = RegExp(
  r'^package:(flutter|flutter_test|material_ui|cupertino_ui|drift|drift_flutter)/',
);

/// Calls the domain may not make, because they read the clock or the
/// phone's time zone (D2, S03-24 AC3).
final _domainBannedCalls = {
  'toLocal()': RegExp(r'\.toLocal\s*\(\s*\)'),
  'DateTime.now()': RegExp(r'\bDateTime\s*\.\s*now\s*\('),
};

/// The domain's rules (D2, D10; S01-2 AC13, S03-24 AC3) for the file at the
/// `lib/`-relative [path]: no Flutter or Drift, no `dart:ui`, no import
/// from outside `core/domain/`, and no `toLocal()` or `DateTime.now()` in
/// its code. Returns one message per break.
List<String> domainViolations(String path, String source) => [
  for (final uri in directiveUris(source))
    if (uri == 'dart:ui' || _domainBannedPackage.hasMatch(uri))
      '$path imports $uri'
    else if (libTarget(path, uri) case final target?
        when !target.startsWith('core/domain/'))
      '$path imports $uri, outside core/domain/',
  for (final MapEntry(key: call, value: pattern) in _domainBannedCalls.entries)
    if (pattern.hasMatch(withoutComments(source))) '$path calls $call',
];

/// [source] with its `//` and `/* */` comments removed, so a rule about
/// code doesn't match a doc comment that names the call it forbids.
String withoutComments(String source) => source
    .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
    .replaceAll(RegExp(r'//.*'), '');

/// Every `.dart` file under `lib/[folder]`, other than generated ones, as
/// `lib/`-relative paths with their contents.
Map<String, String> libSources(String folder) {
  final files =
      Directory('lib/$folder')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) => !f.path.endsWith('.g.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  return {
    for (final file in files)
      file.path.replaceAll(r'\', '/').substring('lib/'.length): file
          .readAsStringSync(),
  };
}
