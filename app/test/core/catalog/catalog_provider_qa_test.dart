// QA probes for S01-3 AC9: what catalogProvider does when the bundled catalog
// is malformed. Kept in its own file so rootBundle's string cache starts empty
// for each test (each test clears it), and run in real time (plain `test`),
// because Riverpod's retry timers do not advance inside `testWidgets`.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog_provider.dart';

const brokenCatalog =
    '{"version": 1, "updated": "2026-11-28", "source": "QA", '
    '"practices": [{"key": "bad_practice", "name": "Bad practice", '
    '"activity": "water"}]}';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late List<String> requested;

  setUp(() {
    requested = [];
    rootBundle.clear();
    binding.defaultBinaryMessenger.setMockMessageHandler('flutter/assets', (
      message,
    ) async {
      requested.add(utf8.decode(message!.buffer.asUint8List()));
      return ByteData.sublistView(utf8.encode(brokenCatalog));
    });
  });

  tearDown(() {
    binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      null,
    );
    rootBundle.clear();
  });

  test('QA S01-3 AC9: a malformed bundled catalog surfaces as a FormatException naming the practice', () async {
    // Retry is turned off here so the parse error itself is checked; the
    // default retry behaviour is D01-1 (below).
    final container = ProviderContainer(retry: (_, _) => null);
    addTearDown(container.dispose);

    await expectLater(
      container.read(catalogProvider.future),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          allOf(contains('bad_practice'), contains('activity')),
        ),
      ),
    );
    expect(requested, [catalogAssetPath]);
    expect(container.read(catalogProvider).hasError, isTrue);
    expect(container.read(catalogProvider).isLoading, isFalse);
  });

  test(
    'QA S01-3 D01-1: with default settings a malformed bundled catalog errors within 2 seconds',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Today this takes about 38 s: Riverpod 3 retries the FormatException
      // 10 times (200 ms doubling to 6.4 s) and the provider stays in
      // AsyncLoading meanwhile. Re-reading the same bundled asset cannot fix
      // a parse error, so the provider should not retry.
      await expectLater(
        container
            .read(catalogProvider.future)
            .timeout(const Duration(seconds: 2)),
        throwsA(isA<FormatException>()),
      );
      expect(container.read(catalogProvider).isLoading, isFalse);
    },
    skip:
        'D01-1 (minor): catalogProvider retries a deterministic parse error '
        'for ~38 s. Un-skip when fixed.',
  );
}
