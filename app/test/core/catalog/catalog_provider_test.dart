import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog_provider.dart';

void main() {
  testWidgets(
    'S01-3 AC9: catalogProvider loads the bundled catalog through rootBundle',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Consumer(
              builder: (context, ref, _) =>
                  Text(switch (ref.watch(catalogProvider)) {
                    AsyncData(:final value) =>
                      '${value.practices.length} practices',
                    AsyncError(:final error) => 'Error: $error',
                    _ => 'Loading',
                  }),
            ),
          ),
        ),
      );
      expect(find.text('Loading'), findsOneWidget);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(Consumer)),
      );
      final catalog = await tester.runAsync(
        () => container.read(catalogProvider.future),
      );
      await tester.pump();

      // S06-16: 51 practices from version 5.
      expect(catalog!.practices, hasLength(51));
      expect(find.text('51 practices'), findsOneWidget);

      // The asset bundle serves the same file as assets/catalog/practices.json,
      // which it can only do because pubspec.yaml declares assets/catalog/.
      final bundled = await tester.runAsync(
        () => rootBundle.loadString(catalogAssetPath),
      );
      expect(bundled, File('assets/catalog/practices.json').readAsStringSync());
    },
  );

  test('S01-3 AC9: pubspec.yaml declares the assets/catalog/ folder', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(
      RegExp(
        r'^\s+assets:\s*\n\s+- assets/catalog/\s*$',
        multiLine: true,
      ).hasMatch(pubspec),
      isTrue,
    );
  });
}
