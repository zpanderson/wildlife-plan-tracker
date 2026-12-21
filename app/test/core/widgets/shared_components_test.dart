// S08-2: the shared components in core/widgets/ (ux-review.md 3.4, L1,
// Q289): the section card, the list row, the bottom action bar with a
// full-width Save (used by every form that had Save in its app bar), the
// advice banner in its two sizes, and "More details", remembered per phone
// in local_settings.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_theme.dart';
import 'package:wildlife_plan_tracker/core/data/more_details_store.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/widgets/action_bar.dart';
import 'package:wildlife_plan_tracker/core/widgets/advice_banner.dart';
import 'package:wildlife_plan_tracker/core/widgets/list_row.dart';
import 'package:wildlife_plan_tracker/core/widgets/more_details.dart';
import 'package:wildlife_plan_tracker/core/widgets/notice_banner.dart';
import 'package:wildlife_plan_tracker/core/widgets/section_card.dart';

import '../../support/test_app.dart' show newTestDatabase;

Future<void> pumpIn(
  WidgetTester tester,
  Widget body, {
  Brightness brightness = Brightness.light,
  List<Override> overrides = const [],
}) => tester.pumpWidget(
  ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: brightness == Brightness.light ? lightTheme : darkTheme,
      home: Scaffold(body: body),
    ),
  ),
);

void main() {
  group('S08-2 section card', () {
    testWidgets('S08-2 3.4: outlined, 12 radius, 16 inside, its heading in '
        'the section style with one trailing action', (tester) async {
      await pumpIn(
        tester,
        SectionCard(
          title: 'Photos',
          action: TextButton(onPressed: () {}, child: const Text('Edit')),
          children: const [Text('Two photos', key: ValueKey('body'))],
        ),
      );
      final card = tester.widget<Card>(find.byType(Card));
      expect(card.color, isNull, reason: "the theme's white card");
      final theme = Theme.of(tester.element(find.byType(Card)));
      expect(theme.cardTheme.color, Colors.white);
      final title = tester.widget<Text>(find.text('Photos'));
      expect(title.style, theme.sectionText);
      final cardRect = tester.getRect(find.byType(Card));
      final bodyRect = tester.getRect(find.byKey(const ValueKey('body')));
      expect(bodyRect.left - cardRect.left, 16);
      expect(
        tester.getRect(find.text('Edit')).right,
        lessThanOrEqualTo(cardRect.right - 16),
      );
    });
  });

  group('S08-2 list row', () {
    testWidgets('S08-2 3.4: title, one secondary line, a trailing chip, and '
        'a chevron only when it opens something; the whole row is the '
        'target', (tester) async {
      var taps = 0;
      await pumpIn(
        tester,
        Column(
          children: [
            ListRow(
              key: const ValueKey('opens'),
              title: 'Brush management',
              subtitle: '30 of 40 acres',
              trailing: const Text('Done'),
              onTap: () => taps++,
            ),
            const ListRow(
              key: ValueKey('still'),
              title: 'Census',
              trailing: Text('Not started'),
            ),
          ],
        ),
      );
      Finder chevronIn(String key) => find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byKey(const ValueKey('list-row-chevron')),
      );
      expect(chevronIn('opens'), findsOneWidget);
      expect(chevronIn('still'), findsNothing);
      final theme = Theme.of(tester.element(find.text('Census')));
      expect(
        tester.widget<Text>(find.text('Brush management')).style,
        theme.rowTitleText,
      );
      expect(
        tester.widget<Text>(find.text('30 of 40 acres')).style,
        theme.secondaryText,
      );
      final row = tester.getRect(find.byKey(const ValueKey('opens')));
      expect(row.height, greaterThanOrEqualTo(56));
      // A tap near the row's left edge, away from the words, still opens.
      await tester.tapAt(Offset(row.left + 4, row.center.dy));
      expect(taps, 1);
    });
  });

  group('S08-2 bottom action bar (L1)', () {
    Widget form({VoidCallback? onSave, String label = 'Save'}) => Scaffold(
      appBar: AppBar(title: const Text('Log work')),
      bottomNavigationBar: BottomActionBar(label: label, onPressed: onSave),
      body: ListView(
        children: [
          for (var i = 0; i < 20; i++)
            TextField(decoration: InputDecoration(labelText: 'Field $i')),
        ],
      ),
    );

    testWidgets('S08-2 L1: one filled, full-width Save, 56 dp tall, inside '
        "the screen's 16 dp edges and below the form", (tester) async {
      var saves = 0;
      await tester.pumpWidget(MaterialApp(home: form(onSave: () => saves++)));
      final save = find.widgetWithText(FilledButton, 'Save');
      expect(save, findsOneWidget);
      final rect = tester.getRect(save);
      final width =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      expect(rect.left, 16);
      expect(rect.right, width - 16);
      expect(rect.height, greaterThanOrEqualTo(56));
      expect(
        find.descendant(of: find.byType(AppBar), matching: save),
        findsNothing,
      );
      await tester.tap(save);
      expect(saves, 1);
    });

    testWidgets('S08-2 L1: no handler disables it', (tester) async {
      await tester.pumpWidget(MaterialApp(home: form()));
      final save = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(save.onPressed, isNull);
    });

    testWidgets('S08-2 L1: it stays above the keyboard', (tester) async {
      tester.view.physicalSize = const Size(393 * 3, 851 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: form(onSave: () {})));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
      await tester.pumpAndSettle();
      final rect = tester.getRect(find.byType(FilledButton));
      expect(rect.bottom, lessThanOrEqualTo(851 - 300));
      expect(tester.takeException(), isNull);
    });

    testWidgets('S08-2 L1: a snack bar shows above it, never over Save', (
      tester,
    ) async {
      await tester.pumpWidget(MaterialApp(home: form(onSave: () {})));
      final context = tester.element(find.byType(ListView));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("The entry couldn't be saved.")),
      );
      await tester.pumpAndSettle();
      final snack = tester.getRect(find.byType(SnackBar));
      final save = tester.getRect(find.byType(FilledButton));
      expect(snack.bottom, lessThanOrEqualTo(save.top));
      await tester.tap(find.byType(FilledButton));
    });

    testWidgets("S08-2 L1: it keeps clear of Android's navigation bar", (
      tester,
    ) async {
      tester.view.physicalSize = const Size(393 * 3, 851 * 3);
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(bottom: 48 * 3);
      tester.view.viewPadding = const FakeViewPadding(bottom: 48 * 3);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: form(onSave: () {})));
      final rect = tester.getRect(find.byType(FilledButton));
      expect(rect.bottom, lessThanOrEqualTo(851 - 48));
    });

    testWidgets('S08-2 L1: a long label shrinks to one line on a 320 dp '
        'phone at 200% text rather than overflow', (tester) async {
      tester.view.physicalSize = const Size(320 * 3, 640 * 3);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        MaterialApp(
          home: form(onSave: () {}, label: 'Finding your position…'),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Finding your position…'), findsOneWidget);
    });

    test('S08-2 L1: every form that had Save in its app bar puts it in the '
        'bottom action bar', () {
      const forms = [
        'features/log/entry_form_screen.dart',
        'features/schedule/chore_editor.dart',
        'features/map/feature_form_screen.dart',
        'features/map/measurement_editor.dart',
        'features/properties/property_form_screen.dart',
        'features/import/practice_editor_screen.dart',
        'features/reports/item_editor_screen.dart',
      ];
      for (final path in forms) {
        final source = File('lib/$path').readAsStringSync();
        expect(source, contains('BottomActionBar('), reason: path);
        expect(
          source,
          matches(
            RegExp(
              r'bottomNavigationBar: (BottomActionBar\(|ListenableBuilder\('
              r'[^;]*?BottomActionBar\()',
            ),
          ),
          reason: path,
        );
      }
    });
  });

  group('S08-2 advice banner', () {
    for (final brightness in Brightness.values) {
      testWidgets('S08-2 3.4: the card is the amber box with an "i", its '
          'title, text, source and action (${brightness.name})', (
        tester,
      ) async {
        await pumpIn(
          tester,
          AdviceBanner.card(
            title: 'Recommendation',
            text: 'Count after the first frost.',
            source: const Text('Source'),
            action: TextButton(onPressed: () {}, child: const Text('Fix it')),
          ),
          brightness: brightness,
        );
        final banner = tester.widget<NoticeBanner>(find.byType(NoticeBanner));
        expect(banner.tone, NoticeTone.caution);
        expect(banner.icon, adviceCautionIcon);
        final scheme = Theme.of(tester.element(find.byType(NoticeBanner)))
            .colorScheme;
        final box = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(NoticeBanner),
                matching: find.byType(Container),
              )
              .first,
        );
        expect(
          (box.decoration! as BoxDecoration).color,
          scheme.tertiaryContainer,
        );
        expect(scheme.tertiaryContainer, isNot(scheme.errorContainer));
        for (final text in [
          'Recommendation',
          'Count after the first frost.',
          'Source',
          'Fix it',
        ]) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
      });
    }

    testWidgets('S08-2 3.4: the line is the icon in amber, the sentence and '
        'the source, with no box', (tester) async {
      await pumpIn(
        tester,
        const AdviceBanner.line(
          text: 'No visible acres yet.',
          source: Text('Source'),
        ),
      );
      final scheme = Theme.of(tester.element(find.byType(AdviceBanner)))
          .colorScheme;
      final icon = tester.widget<Icon>(find.byIcon(adviceCautionIcon));
      expect(icon.color, scheme.tertiary);
      expect(find.byType(NoticeBanner), findsNothing);
      expect(find.text('No visible acres yet.'), findsOneWidget);
      expect(find.text('Source'), findsOneWidget);
    });
  });

  group('S08-2 "More details" (Q289)', () {
    late LocalSettingsRepository settings;

    setUp(() {
      settings = LocalSettingsRepository(
        newTestDatabase(),
        clock: () => DateTime.utc(2026, 12, 21),
      );
    });

    Future<void> pumpFold(
      WidgetTester tester, {
      String form = 'logWork',
      bool forceOpen = false,
      Key? key,
    }) async {
      await pumpIn(
        tester,
        RememberedMoreDetails(
          key: key,
          form: form,
          forceOpen: forceOpen,
          children: const [TextField(key: ValueKey('hours'))],
        ),
        overrides: [
          moreDetailsStoreProvider.overrideWithValue(
            MoreDetailsStore(settings),
          ),
        ],
      );
      await tester.pumpAndSettle();
    }

    bool shown(WidgetTester tester) => tester
        .widget<Visibility>(
          find.ancestor(
            of: find.byKey(
              const ValueKey('more-details-fields'),
              skipOffstage: false,
            ),
            matching: find.byType(Visibility, skipOffstage: false),
          ),
        )
        .visible;

    testWidgets('S08-2 Q289: closed by default, its fields still built; a tap '
        'opens it and the phone remembers; the next form opens as it was '
        'left', (tester) async {
      await pumpFold(tester);
      expect(shown(tester), isFalse);
      expect(
        find.byKey(const ValueKey('hours'), skipOffstage: false),
        findsOneWidget,
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('more-details'))).height,
        greaterThanOrEqualTo(48),
      );
      await tester.tap(find.text('More details'));
      await tester.pumpAndSettle();
      expect(shown(tester), isTrue);
      expect(await settings.getValue('moreDetails.logWork'), 'true');

      // Another form of the same kind, later.
      await pumpFold(tester, key: const ValueKey('again'));
      expect(shown(tester), isTrue);

      await tester.tap(find.text('More details'));
      await tester.pumpAndSettle();
      expect(shown(tester), isFalse);
      expect(await settings.getValue('moreDetails.logWork'), 'false');
      // Another form's fold is its own.
      await pumpFold(tester, form: 'count', key: const ValueKey('count'));
      expect(shown(tester), isFalse);
      expect(
        MoreDetailsStore.keyOf('count'),
        '${SettingKeys.moreDetailsPrefix}count',
      );
    });

    testWidgets('S08-2 Q289: a filled field under it keeps it open, whatever '
        'was remembered', (tester) async {
      await settings.setValue('moreDetails.logWork', 'false');
      await pumpFold(tester, forceOpen: true);
      expect(shown(tester), isTrue);
    });

    test('S08-2 Q289: the setting is a preference: a restore keeps it', () {
      expect(SettingKeys.clearedByRestore, isNot(contains(startsWith('more'))));
      expect(MoreDetailsStore.openFrom('true'), isTrue);
      expect(MoreDetailsStore.openFrom(null), isFalse);
      expect(MoreDetailsStore.openFrom('yes'), isFalse);
    });
  });
}
