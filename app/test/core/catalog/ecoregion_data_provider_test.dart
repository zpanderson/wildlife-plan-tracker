import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data_provider.dart';

void main() {
  testWidgets(
    'S02-2 AC9: ecoregionDataProvider loads the bundled file through rootBundle',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      // The county directory it waits for is over 50 KB and is decoded on
      // another isolate, so the load runs outside the fake-async zone.
      final data = await tester.runAsync(
        () => container.read(ecoregionDataProvider.future),
      );
      expect(data!.ecoregions, hasLength(10));
      expect(data.highestMinimumAcresMax, 100);
      final bundled = await tester.runAsync(
        () => rootBundle.loadString(ecoregionDataAssetPath),
      );
      expect(
        bundled,
        File('assets/catalog/ecoregions.json').readAsStringSync(),
      );
    },
  );

  group('malformed asset', () {
    late List<String> requested;

    setUp(() {
      requested = [];
      rootBundle.clear();
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', (message) async {
            final key = utf8.decode(message!.buffer.asUint8List());
            requested.add(key);
            final bytes = key == countyDirectoryAssetPath
                ? File('assets/catalog/counties.json').readAsBytesSync()
                : utf8.encode(
                    '{"format": 1, "version": 1, "ecoregions": "none"}',
                  );
            return ByteData.sublistView(Uint8List.fromList(bytes));
          });
    });

    tearDown(() {
      TestWidgetsFlutterBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', null);
      rootBundle.clear();
    });

    testWidgets(
      'S02-2 AC9: a malformed asset gives AsyncError at once, without retries',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        // The county file is over 50 KB and is decoded on another isolate,
        // so the load runs outside the test's fake-async zone.
        final error = await tester.runAsync(
          () => container
              .read(ecoregionDataProvider.future)
              .then<Object?>((_) => null, onError: (Object e) => e)
              .timeout(const Duration(seconds: 5)),
        );

        expect(error, isA<FormatException>());
        expect(container.read(ecoregionDataProvider).hasError, isTrue);
        expect(container.read(ecoregionDataProvider).isLoading, isFalse);

        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        await tester.pump(const Duration(seconds: 30));
        expect(
          requested.where((key) => key == ecoregionDataAssetPath),
          hasLength(1),
        );
      },
    );
  });
}
