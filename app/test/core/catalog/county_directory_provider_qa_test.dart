// QA tests for S02-1 AC8: countyDirectoryProvider in a widget tree.
//
// counties.json is over 50 KB, so rootBundle decodes it on another isolate:
// every load here starts inside tester.runAsync (the developer's warning).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory_provider.dart';

const countiesPath = 'assets/catalog/counties.json';

/// Shows the directory's state, as a screen would.
class DirectoryProbe extends ConsumerWidget {
  const DirectoryProbe({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Directionality(
    textDirection: TextDirection.ltr,
    child: Text(switch (ref.watch(countyDirectoryProvider)) {
      AsyncData(:final value) =>
        '${value.counties.length} counties; '
            '${value.matchCounty('llano')!.displayName}; '
            '${value.search('san').length} San',
      AsyncError(:final error) => 'Error: $error',
      _ => 'Loading',
    }),
  );
}

/// Serves [body] for every asset request and records the requested keys.
List<String> serveAsset(String body) {
  final requested = <String>[];
  rootBundle.clear();
  TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
      .setMockMessageHandler('flutter/assets', (message) async {
        requested.add(utf8.decode(message!.buffer.asUint8List()));
        return ByteData.sublistView(utf8.encode(body));
      });
  addTearDown(() {
    TestWidgetsFlutterBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', null);
    rootBundle.clear();
  });
  return requested;
}

/// Pumps [DirectoryProbe] under a [ProviderScope], loads the directory in
/// real async, and returns the error (or null) and the scope's container.
///
/// The scope is pumped first with an empty child, so nothing watches the
/// provider inside the fake-async zone; the load starts in real async, and
/// then the probe is pumped into the same scope (the same container).
Future<(Object?, ProviderContainer)> pumpAndLoad(WidgetTester tester) async {
  await tester.pumpWidget(const ProviderScope(child: SizedBox()));
  final container = ProviderScope.containerOf(
    tester.element(find.byType(SizedBox)),
  );
  final error = await tester.runAsync(
    () => container
        .read(countyDirectoryProvider.future)
        .timeout(const Duration(seconds: 5))
        .then<Object?>((_) => null, onError: (Object e) => e),
  );
  await tester.pumpWidget(const ProviderScope(child: DirectoryProbe()));
  expect(
    ProviderScope.containerOf(tester.element(find.byType(DirectoryProbe))),
    same(container),
  );
  return (error, container);
}

void main() {
  testWidgets(
    'QA S02-1 AC8: under a ProviderScope the bundled directory loads and a screen sees 254 counties',
    (tester) async {
      final (error, container) = await pumpAndLoad(tester);

      expect(error, isNull);
      expect(find.text('254 counties; Llano County; 4 San'), findsOneWidget);
      final directory = container.read(countyDirectoryProvider).value!;
      // The same data as parsing the file on disk.
      final disk = parseCountyDirectory(File(countiesPath).readAsStringSync());
      expect(
        [for (final c in directory.counties) '${c.fips} ${c.name}'],
        [for (final c in disk.counties) '${c.fips} ${c.name}'],
      );
      expect(directory.updated, disk.updated);
    },
  );

  testWidgets(
    'QA S02-1 AC8: a full-size asset with one bad county far down the file errors at once, naming it, with one request',
    (tester) async {
      final doc = jsonDecode(
        File(countiesPath).readAsStringSync(),
      ) as Map<String, Object?>;
      final last = (doc['counties']! as List<Object?>).last as Map;
      (last['appraisalDistrict'] as Map)['phone'] = '830-374-5848';
      final body = const JsonEncoder.withIndent('  ').convert(doc);
      expect(body.length, greaterThan(50 * 1024));
      final requested = serveAsset(body);

      final watch = Stopwatch()..start();
      final (error, container) = await pumpAndLoad(tester);
      watch.stop();

      expect(
        error,
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          allOf(contains('"48507"'), contains('index 253'), contains('phone')),
        ),
      );
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
      expect(container.read(countyDirectoryProvider).hasError, isTrue);
      expect(container.read(countyDirectoryProvider).isLoading, isFalse);
      expect(find.textContaining('Error: FormatException'), findsOneWidget);

      // No retry, in real time and in fake time.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 800)),
      );
      await tester.pump(const Duration(minutes: 1));
      expect(requested, [countyDirectoryAssetPath]);
      expect(container.read(countyDirectoryProvider).hasError, isTrue);
    },
  );

  testWidgets(
    'QA S02-1 AC8: a truncated asset (not JSON) gives AsyncError with a FormatException',
    (tester) async {
      final text = File(countiesPath).readAsStringSync();
      final requested = serveAsset(text.substring(0, text.length ~/ 2));

      final (error, container) = await pumpAndLoad(tester);

      expect(
        error,
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('not valid JSON'),
        ),
      );
      expect(container.read(countyDirectoryProvider).hasError, isTrue);
      expect(requested, [countyDirectoryAssetPath]);
    },
  );
}
