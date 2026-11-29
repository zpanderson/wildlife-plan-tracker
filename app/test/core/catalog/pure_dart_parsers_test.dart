// The build scripts under tool/ import these parsers to validate the files
// they write, and run with `dart run` outside the Flutter package, so the
// parsers may only import `dart:` libraries and other relative files that do
// the same.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _import = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''');

/// [path] and every file it imports by relative path.
Set<String> importClosure(String path, [Set<String>? seen]) {
  seen ??= {};
  if (!seen.add(File(path).absolute.path)) return seen;
  for (final line in File(path).readAsLinesSync()) {
    final uri = _import.firstMatch(line)?[1];
    if (uri == null || uri.startsWith('dart:')) continue;
    expect(uri, isNot(startsWith('package:')), reason: '$path imports $uri');
    importClosure(File(path).parent.uri.resolve(uri).toFilePath(), seen);
  }
  return seen;
}

void main() {
  test('S02-1, S02-2: the parsers imported by the build scripts use only dart: and relative imports', () {
    for (final parser in [
      'lib/core/catalog/county_directory.dart',
      'lib/core/catalog/ecoregion_data.dart',
    ]) {
      expect(importClosure(parser), isNotEmpty);
    }
  });
}
