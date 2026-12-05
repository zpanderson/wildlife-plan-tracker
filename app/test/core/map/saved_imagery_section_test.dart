import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/saved_imagery.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/core/map/saved_imagery_section.dart';

import '../../support/fake_map_surface.dart';

Future<void> pumpSection(
  WidgetTester tester,
  FakeSavedImagery store, {
  Brightness brightness = Brightness.light,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [savedImageryProvider.overrideWithValue(store)],
      child: MaterialApp(
        theme: ThemeData(brightness: brightness),
        home: const Scaffold(body: SavedImagerySection()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('S03-8 AC13: Saved imagery', () {
    testWidgets('S03-8 AC13: the section shows the size, says the store is '
        'shared, and has "Clear saved imagery"', (tester) async {
      final store = FakeSavedImagery(38200000);
      await pumpSection(tester, store);

      expect(find.text('Saved imagery'), findsOneWidget);
      expect(find.text('Saved imagery: 38.2 MB'), findsOneWidget);
      expect(
        find.text('Imagery for all properties on this phone.'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(OutlinedButton, 'Clear saved imagery'),
        findsOneWidget,
      );
    });

    testWidgets('S03-8 AC13: Clear asks first; Cancel keeps the imagery', (
      tester,
    ) async {
      final store = FakeSavedImagery(38200000);
      await pumpSection(tester, store);

      await tester.tap(find.text('Clear saved imagery'));
      await tester.pumpAndSettle();
      expect(find.text('Clear saved imagery?'), findsOneWidget);
      expect(
        find.text(
          "Map imagery will load again when you're online. Your map features "
          "aren't affected.",
        ),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextButton, 'Cancel'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Clear'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(store.clears, 0);
      expect(find.text('Saved imagery: 38.2 MB'), findsOneWidget);
    });

    testWidgets('S03-8 AC13: Clear empties the store, and the line then reads '
        '"Saved imagery: <0.1 MB"', (tester) async {
      final store = FakeSavedImagery(38200000);
      await pumpSection(tester, store);

      await tester.tap(find.text('Clear saved imagery'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Clear'));
      await tester.pumpAndSettle();

      expect(store.clears, 1);
      expect(find.text('Clear saved imagery?'), findsNothing);
      expect(find.text('Saved imagery: <0.1 MB'), findsOneWidget);
    });

    for (final brightness in Brightness.values) {
      testWidgets('S03-8 AC13: the section passes the tap-target and '
          'contrast guidelines (${brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpSection(
          tester,
          FakeSavedImagery(1200),
          brightness: brightness,
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  });

  group('S03-8 AC13: sizes as in S01-8', () {
    test(
      'S03-8 AC13: "<0.1 MB", MB with one decimal, and from 1,000 MB, GB',
      () {
        expect(savedImageryLabel(38200000), 'Saved imagery: 38.2 MB');
        expect(savedImageryLabel(0), 'Saved imagery: <0.1 MB');
        expect(formatStorageSize(99999), '<0.1 MB');
        expect(formatStorageSize(100000), '0.1 MB');
        expect(formatStorageSize(999940000), '999.9 MB');
        expect(formatStorageSize(999950000), '1.0 GB');
        expect(formatStorageSize(1000000000), '1.0 GB');
        expect(formatStorageSize(1200000000), '1.2 GB');
        expect(formatStorageSize(12345000000), '12.3 GB');
      },
    );
  });
}
