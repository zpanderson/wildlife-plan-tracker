import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/references_provider.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';

void main() {
  testWidgets(
    'S02-19 AC2: referencesProvider loads the bundled file through rootBundle',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final references = await tester.runAsync(
        () => container.read(referencesProvider.future),
      );
      expect(references!.byId(ReferenceIds.threeOfSevenRule), isNotNull);
      expect(references.byId(ReferenceIds.comptroller96354), isNotNull);
      final bundled = await tester.runAsync(
        () => rootBundle.loadString(referencesAssetPath),
      );
      expect(
        bundled,
        File('assets/catalog/references.json').readAsStringSync(),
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
            final bytes = utf8.encode(
              '{"format": 1, "version": 1, "references": "none"}',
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
      'S02-19 AC2: a malformed asset gives AsyncError at once, without retries',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final error = await tester.runAsync(
          () => container
              .read(referencesProvider.future)
              .then<Object?>((_) => null, onError: (Object e) => e)
              .timeout(const Duration(seconds: 5)),
        );

        expect(error, isA<FormatException>());
        expect(container.read(referencesProvider).hasError, isTrue);
        expect(container.read(referencesProvider).isLoading, isFalse);

        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        await tester.pump(const Duration(seconds: 30));
        expect(
          requested.where((key) => key == referencesAssetPath),
          hasLength(1),
        );
        expect(container.read(referencesProvider).hasError, isTrue);
      },
    );
  });
}
