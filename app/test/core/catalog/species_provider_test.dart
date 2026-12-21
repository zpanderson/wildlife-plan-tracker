// S07-2 AC6: speciesCatalogProvider reads the bundled file, and a file of a
// newer format becomes an error at once, with no retry.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/species_provider.dart';

void main() {
  testWidgets(
    'S07-2 AC6: speciesCatalogProvider reads the bundled file through '
    'rootBundle',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final catalog = await tester.runAsync(
        () => container.read(speciesCatalogProvider.future),
      );
      expect(catalog!.species, hasLength(49));
      expect(catalog.speciesByKey('white_tailed_deer')!.group, 'deer');
      final bundled = await tester.runAsync(
        () => rootBundle.loadString(speciesAssetPath),
      );
      expect(bundled, File('assets/catalog/species.json').readAsStringSync());
    },
  );

  group('S07-2 AC6: a file of format 2', () {
    late List<String> requested;

    setUp(() {
      requested = [];
      rootBundle.clear();
      final newer = jsonDecode(
        File('assets/catalog/species.json').readAsStringSync(),
      ) as Map<String, Object?>;
      newer['format'] = 2;
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', (message) async {
            final key = utf8.decode(message!.buffer.asUint8List());
            requested.add(key);
            final bytes = utf8.encode(jsonEncode(newer));
            return ByteData.sublistView(Uint8List.fromList(bytes));
          });
    });

    tearDown(() {
      TestWidgetsFlutterBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', null);
      rootBundle.clear();
    });

    testWidgets(
      'S07-2 AC6: is refused as an AsyncError at once, without retries',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final error = await tester.runAsync(
          () => container
              .read(speciesCatalogProvider.future)
              .then<Object?>((_) => null, onError: (Object e) => e)
              .timeout(const Duration(seconds: 5)),
        );

        expect(
          error,
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'species.json: "format" is 2; this app reads format 1',
          ),
        );
        expect(container.read(speciesCatalogProvider).hasError, isTrue);
        expect(container.read(speciesCatalogProvider).isLoading, isFalse);

        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        await tester.pump(const Duration(seconds: 30));
        expect(requested.where((key) => key == speciesAssetPath), hasLength(1));
        expect(container.read(speciesCatalogProvider).hasError, isTrue);
      },
    );
  });
}
