import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('S01-2 AC13: lib/core/domain has no Flutter imports', () {
    final files = Directory('lib/core/domain')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);
    final banned = RegExp(
      r'''package:(flutter|material_ui|cupertino_ui)|['"]dart:ui['"]''',
    );
    final offenders = [
      for (final file in files)
        if (banned.hasMatch(file.readAsStringSync())) file.path,
    ];
    expect(offenders, isEmpty);
  });
}
