// S10-2: workDetailsProvider reads the bundled file, and a file of a newer
// format becomes an error at once, with no retry.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/work_details_provider.dart';

void main() {
  testWidgets('S10-2: workDetailsProvider reads the bundled file through '
      'rootBundle', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final details = await tester.runAsync(
      () => container.read(workDetailsProvider.future),
    );
    expect(details!.setFor('brush_management')!.key, 'brush');
    final bundled = await tester.runAsync(
      () => rootBundle.loadString(workDetailsAssetPath),
    );
    expect(
      bundled,
      File('assets/catalog/work_details.json').readAsStringSync(),
    );
  });

  group('S10-2: a file of format 2', () {
    late List<String> requested;

    setUp(() {
      requested = [];
      rootBundle.clear();
      final newer = jsonDecode(
        File('assets/catalog/work_details.json').readAsStringSync(),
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

    testWidgets('S10-2: is refused as an AsyncError at once, without retries', (
      tester,
    ) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final error = await tester.runAsync(
        () => container
            .read(workDetailsProvider.future)
            .then<Object?>((_) => null, onError: (Object e) => e)
            .timeout(const Duration(seconds: 5)),
      );

      expect(
        error,
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          'work_details.json: "format" is 2; this app reads format 1',
        ),
      );
      expect(container.read(workDetailsProvider).hasError, isTrue);
      expect(container.read(workDetailsProvider).isLoading, isFalse);

      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pump(const Duration(seconds: 30));
      expect(
        requested.where((key) => key == workDetailsAssetPath),
        hasLength(1),
      );
      expect(container.read(workDetailsProvider).hasError, isTrue);
    });
  });
}
