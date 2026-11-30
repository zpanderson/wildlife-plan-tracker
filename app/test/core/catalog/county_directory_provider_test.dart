import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory_provider.dart';

/// Shows the provider's state in [container] as text.
Widget probe(ProviderContainer container) => UncontrolledProviderScope(
  container: container,
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: Consumer(
      builder: (context, ref, _) =>
          Text(switch (ref.watch(countyDirectoryProvider)) {
            AsyncData(:final value) => '${value.counties.length} counties',
            AsyncError(:final error) => 'Error: $error',
            _ => 'Loading',
          }),
    ),
  ),
);

void main() {
  testWidgets(
    'S02-1 AC8: countyDirectoryProvider loads the bundled file through rootBundle',
    (tester) async {
      // The file is over 50 KB, so rootBundle decodes it on another
      // isolate: start the load outside the test's fake-async zone.
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final directory = await tester.runAsync(
        () => container.read(countyDirectoryProvider.future),
      );
      await tester.pumpWidget(probe(container));

      expect(directory!.counties, hasLength(254));
      expect(find.text('254 counties'), findsOneWidget);

      // The bundle serves the file on disk, so pubspec.yaml's
      // assets/catalog/ folder includes it.
      final bundled = await tester.runAsync(
        () => rootBundle.loadString(countyDirectoryAssetPath),
      );
      expect(bundled, File('assets/catalog/counties.json').readAsStringSync());
    },
  );

  group('malformed asset', () {
    late List<String> requested;

    setUp(() {
      requested = [];
      rootBundle.clear();
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', (message) async {
            requested.add(utf8.decode(message!.buffer.asUint8List()));
            return ByteData.sublistView(
              utf8.encode(
                '{"format": 1, "version": 1, "updated": "2026-11-29"}',
              ),
            );
          });
    });

    tearDown(() {
      TestWidgetsFlutterBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', null);
      rootBundle.clear();
    });

    testWidgets(
      'S02-1 AC8: a malformed asset gives AsyncError at once, without retries',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final error = await tester.runAsync(
          () => container
              .read(countyDirectoryProvider.future)
              .then<Object?>((_) => null, onError: (Object e) => e)
              .timeout(const Duration(seconds: 2)),
        );
        await tester.pumpWidget(probe(container));

        expect(error, isA<FormatException>());
        expect(container.read(countyDirectoryProvider).hasError, isTrue);
        expect(container.read(countyDirectoryProvider).isLoading, isFalse);
        expect(find.textContaining('Error: FormatException'), findsOneWidget);

        // No retry: a second read after a pause asks for the asset no more.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        await tester.pump(const Duration(seconds: 30));
        expect(requested, [countyDirectoryAssetPath]);
        expect(container.read(countyDirectoryProvider).hasError, isTrue);
      },
    );
  });
}
