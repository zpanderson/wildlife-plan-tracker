// QA tests for S02-4, "Learn more" links. Written before S02-3 gave the
// bundled catalog its links, so most use fixture links on the bundled
// practices, through TestApp's catalog override. Links open through the real BrowserLinkOpener
// on TestApp's fake network check and fake launcher.
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart' show MethodCall, SystemChannels;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode;
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import '../../support/test_app.dart';

const offlineText =
    "You're offline. Connect to the internet to open this link.";

const fireGuide = CatalogReference(
  title: 'Prescribed Burning (QA fixture)',
  url: 'https://tpwd.texas.gov/landwater/land/habitats/fire/',
);
const plateauGuide = CatalogReference(
  title: 'Edwards Plateau planning guidelines (QA fixture)',
  url: 'https://tpwd.texas.gov/publications/pwdpubs/media/guide.pdf#page=14',
);
const burnPlanGuide = CatalogReference(
  title: 'Prescribed burn plan template (QA fixture)',
  url: 'https://tpwd.texas.gov/publications/pwdpubs/media/burn_plan.pdf',
);
const brushGuide = CatalogReference(
  title: 'Brush management (QA fixture)',
  url: 'https://tpwd.texas.gov/landwater/land/habitats/brush/',
);

/// The bundled catalog with [links] by practice key, and [names] replacing
/// practice names.
Catalog catalogWith(
  Map<String, List<CatalogReference>> links, {
  Map<String, String> names = const {},
}) {
  final disk = diskCatalog();
  return Catalog(
    version: disk.version,
    updated: disk.updated,
    source: disk.source,
    practices: [
      for (final p in disk.practices)
        CatalogPractice(
          key: p.key,
          activity: p.activity,
          name: names[p.key] ?? p.name,
          defaultUnit: p.defaultUnit,
          defaultWindow: p.defaultWindow,
          defaultFrequency: p.defaultFrequency,
          tpwdRef: p.tpwdRef,
          references: links[p.key] ?? const [],
        ),
    ],
  );
}

/// Prescribed burning with three links, brush management with one.
Catalog threeLinkCatalog() => catalogWith({
  'prescribed_burning': [fireGuide, plateauGuide, burnPlanGuide],
  'brush_management': [brushGuide],
});

void useScreen(
  WidgetTester tester, {
  double width = 540,
  double height = 1200,
}) {
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// "Home Ranch" with a step 4 draft for Habitat control holding [practices].
Future<(TestApp, PlanVersion)> appWithDraft({
  List<PracticeFields> practices = const [],
  FutureOr<Catalog> Function()? catalog,
}) async {
  final app = TestApp(catalog: catalog ?? threeLinkCatalog);
  final property = await app.addProperty('Home Ranch', county: 'Llano');
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  await app.plans.updateDraft(
    draft.id,
    const PlanVersionsCompanion(
      startYear: Value(2026),
      activities: Value([Activity.habitatControl]),
      importStep: Value(4),
    ),
  );
  for (final fields in practices) {
    await app.plans.addPractice(draft.id, fields);
  }
  return (app, draft);
}

PracticeFields practice(String description, {String? catalogKey}) =>
    PracticeFields(
      activity: Activity.habitatControl,
      description: description,
      unit: PracticeUnit.acres,
      catalogKey: catalogKey,
      window: TimingWindow(12, 3),
    );

Future<void> openStep4(TestApp app, WidgetTester tester) async {
  await app.pump(tester);
  await tapVisible(tester, find.text('Continue'));
  expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
}

Future<void> openPicker(TestApp app, WidgetTester tester) async {
  await openStep4(app, tester);
  await tapVisible(tester, find.text('Add from catalog'));
  expect(appBarText('Add from catalog'), findsOneWidget);
}

Finder catalogRow(String name) => find.widgetWithText(ListTile, name);

Finder learnMoreButton(String name) => find.byTooltip('Learn more about $name');

Finder linkRow(String title) => find.widgetWithText(ListTile, title);

Finder sheet() => find.byType(BottomSheet);

/// Records what the app copies to the clipboard.
List<String> mockClipboard(WidgetTester tester) {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (MethodCall call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add(
          (call.arguments as Map<Object?, Object?>)['text']! as String,
        );
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return copied;
}

Future<void> expectGuidelines(WidgetTester tester, String screen) async {
  final handle = tester.ensureSemantics();
  try {
    await expectLater(
      tester,
      meetsGuideline(androidTapTargetGuideline),
      reason: '$screen: tap target',
    );
    await expectLater(
      tester,
      meetsGuideline(textContrastGuideline),
      reason: '$screen: text contrast',
    );
  } finally {
    handle.dispose();
  }
}

void main() {
  // S02-3 gives every bundled practice its TPWD links, so this test (which
  // checked that the bundled catalog had none yet) now checks that they
  // show, with nothing opened until a link is tapped.
  testWidgets(
    'QA S02-4 (bundled data since S02-3): every practice has links, so each picker row has an info button and the editor shows "Learn more"',
    (tester) async {
      useScreen(tester);
      final bundled = diskCatalog();
      expect(bundled.practices.where((p) => p.references.isEmpty), isEmpty);
      final (app, _) = await appWithDraft(
        catalog: diskCatalog,
        practices: [
          practice('Burn the north pasture', catalogKey: 'prescribed_burning'),
        ],
      );
      await openPicker(app, tester);
      expect(
        find.byTooltip('Learn more about Brush management'),
        findsOneWidget,
      );
      expect(find.text('Added'), findsOneWidget);

      await tapVisible(tester, find.text('Brush management'));
      expect(appBarText('Add practice'), findsOneWidget);
      expect(find.text('Learn more'), findsOneWidget);
      for (final reference in bundled.byKey('brush_management')!.references) {
        expect(find.text(reference.title), findsOneWidget);
      }
      expect(app.network.checked, isEmpty);
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'QA S02-4 AC1 AC7: a long practice name and 100-character link titles fit the picker and the sheet at 320 dp and the editor at 400 dp (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        useScreen(tester, width: 320, height: 1400);
        final longName =
            'Prescribed burning of native grassland pastures on a '
            'rotation of three to five years';
        final titles = [
          'A' * 100,
          'Comprehensive Wildlife Management Planning Guidelines for the '
              'Edwards Plateau and Cross Timbers',
          'Prescribed burning',
        ];
        expect(titles[0].length, maxReferenceTitleLength);
        expect(titles[1].length, lessThanOrEqualTo(maxReferenceTitleLength));
        final links = [
          for (var i = 0; i < titles.length; i++)
            CatalogReference(
              title: titles[i],
              url: 'https://tpwd.texas.gov/qa/$i/',
            ),
        ];
        final (app, _) = await appWithDraft(
          catalog: () => catalogWith(
            {'prescribed_burning': links},
            names: {'prescribed_burning': longName},
          ),
          practices: [
            practice(
              'Burn the north pasture',
              catalogKey: 'prescribed_burning',
            ),
          ],
        );
        await openPicker(app, tester);
        expect(tester.takeException(), isNull);

        // The row: the long name, "Added", then the button, all on screen.
        final row = catalogRow(longName);
        final button = learnMoreButton(longName);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        // The IconButton with its tap-target padding (the tooltip wraps only
        // the 40 dp visual button).
        final buttonBox = tester.getRect(
          find.ancestor(of: button, matching: find.byType(IconButton)),
        );
        expect(buttonBox.width, greaterThanOrEqualTo(48));
        expect(buttonBox.height, greaterThanOrEqualTo(48));
        expect(buttonBox.right, lessThanOrEqualTo(320));
        expect(tester.getRect(row).contains(buttonBox.center), isTrue);
        final added = find.descendant(of: row, matching: find.text('Added'));
        expect(tester.getRect(added).right, lessThanOrEqualTo(buttonBox.left));
        expect(
          tester.getRect(find.text(longName)).right,
          lessThanOrEqualTo(tester.getRect(added).left),
        );
        await expectGuidelines(tester, 'Catalog picker at 320 dp');

        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(sheet(), findsOneWidget);
        expect(
          find.descendant(
            of: sheet(),
            matching: find.text('Learn more about $longName'),
          ),
          findsOneWidget,
        );
        for (final title in titles) {
          final linkRows = find.descendant(
            of: sheet(),
            matching: linkRow(title),
          );
          expect(linkRows, findsOneWidget, reason: title);
          expect(tester.getRect(linkRows).right, lessThanOrEqualTo(320));
          expect(tester.getRect(linkRows).height, greaterThanOrEqualTo(48));
        }
        await expectGuidelines(tester, 'Links sheet at 320 dp');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(sheet(), findsNothing);
        expect(app.launcher.calls, isEmpty);

        // The editor at 400 dp: in the test font every glyph is 1 em wide,
        // so S01-9's Frequency dropdown ("Set number of times") overflows
        // below about 400 dp whatever the links are (a test-font artifact,
        // observation in the QA report). The links still wrap at 100
        // characters.
        tester.view.physicalSize = const Size(800, 2800);
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text(longName));
        expect(appBarText('Add practice'), findsOneWidget);
        await tester.ensureVisible(find.text('Learn more'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final title in titles) {
          final rowBox = tester.getRect(linkRow(title));
          expect(rowBox.right, lessThanOrEqualTo(400), reason: title);
          expect(rowBox.height, greaterThanOrEqualTo(48), reason: title);
        }
        // The 100-character title wraps onto several lines.
        expect(
          tester.getRect(find.text(titles[0])).height,
          greaterThan(tester.getRect(find.text(titles[2])).height * 2),
        );
        await expectGuidelines(tester, 'Practice editor at 400 dp');
      },
    );
  }

  testWidgets(
    'QA S02-4 AC2: three links are listed in file order; Back and a tap outside close the sheet and open nothing',
    (tester) async {
      useScreen(tester);
      final (app, _) = await appWithDraft();
      await openPicker(app, tester);

      await tapVisible(tester, learnMoreButton('Prescribed burning'));
      final tops = [
        for (final r in [fireGuide, plateauGuide, burnPlanGuide])
          tester
              .getTopLeft(
                find.descendant(of: sheet(), matching: linkRow(r.title)),
              )
              .dy,
      ];
      expect(tops[0], lessThan(tops[1]));
      expect(tops[1], lessThan(tops[2]));
      expect(
        find.descendant(of: sheet(), matching: find.text('tpwd.texas.gov')),
        findsNWidgets(3),
      );

      // System back.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(sheet(), findsNothing);
      expect(appBarText('Add from catalog'), findsOneWidget);

      // A tap on the barrier.
      await tapVisible(tester, learnMoreButton('Prescribed burning'));
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(sheet(), findsNothing);
      expect(appBarText('Add from catalog'), findsOneWidget);

      expect(app.network.checked, isEmpty);
      expect(app.launcher.calls, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    },
  );

  testWidgets(
    'QA S02-4 AC1: the info button of an "Added" practice opens neither the editor nor a second copy',
    (tester) async {
      useScreen(tester);
      final (app, draft) = await appWithDraft(
        practices: [
          practice('Brush the west side', catalogKey: 'brush_management'),
        ],
      );
      await openPicker(app, tester);
      expect(
        find.descendant(
          of: catalogRow('Brush management'),
          matching: find.text('Added'),
        ),
        findsOneWidget,
      );

      await tapVisible(tester, learnMoreButton('Brush management'));

      expect(app.launcher.calls, [
        (url: brushGuide.uri, mode: LaunchMode.externalApplication),
      ]);
      expect(appBarText('Add from catalog'), findsOneWidget);
      expect(appBarText('Add practice'), findsNothing);
      final stored = await app.plans.getPractices(draft.id);
      expect(stored.map((p) => p.description), ['Brush the west side']);
    },
  );

  testWidgets(
    'QA S02-4 AC3: tapping a link in the editor keeps the unsaved form, stays on the editor and saves nothing',
    (tester) async {
      useScreen(tester);
      final (app, draft) = await appWithDraft();
      await openPicker(app, tester);
      await tapVisible(tester, find.text('Prescribed burning'));
      expect(appBarText('Add practice'), findsOneWidget);

      await tester.enterText(field('Description'), 'Burn the creek pasture');
      await tester.enterText(field("In the plan's words"), 'Creek pasture');
      await tester.pumpAndSettle();
      await tapVisible(tester, linkRow(plateauGuide.title));

      expect(app.launcher.calls, [
        (url: plateauGuide.uri, mode: LaunchMode.externalApplication),
      ]);
      expect(appBarText('Add practice'), findsOneWidget);
      expect(find.text('Burn the creek pasture'), findsOneWidget);
      expect(find.text('Creek pasture'), findsOneWidget);
      expect(await app.plans.getPractices(draft.id), isEmpty);

      // The form still saves as usual afterwards.
      await tapVisible(tester, find.text('Save'));
      final stored = await app.plans.getPractices(draft.id);
      expect(stored.map((p) => (p.description, p.catalogKey)), [
        ('Burn the creek pasture', 'prescribed_burning'),
      ]);
    },
  );

  testWidgets(
    'QA S02-4 AC4: offline in the editor, "Copy link" copies the full URL with its #page part',
    (tester) async {
      useScreen(tester);
      final copied = mockClipboard(tester);
      final (app, _) = await appWithDraft(
        practices: [
          practice('Burn the north pasture', catalogKey: 'prescribed_burning'),
        ],
      );
      app.network.online = false;
      await openStep4(app, tester);
      await tapVisible(tester, find.text('Burn the north pasture'));
      expect(appBarText('Edit practice'), findsOneWidget);

      await tapVisible(tester, linkRow(plateauGuide.title));

      expect(app.network.checked, [plateauGuide.uri]);
      expect(app.launcher.calls, isEmpty);
      expect(find.text(offlineText), findsOneWidget);
      await tester.tap(find.widgetWithText(SnackBarAction, 'Copy link'));
      await tester.pumpAndSettle();

      expect(copied, [
        'https://tpwd.texas.gov/publications/pwdpubs/media/guide.pdf#page=14',
      ]);
      expect(find.text('Link copied'), findsOneWidget);
      expect(find.text(offlineText), findsNothing);
      expect(appBarText('Edit practice'), findsOneWidget);
      expect(app.launcher.calls, isEmpty);
    },
  );

  testWidgets(
    'QA S02-4 AC4 AC5: the check runs on every tap: offline twice shows one message, and back online the link opens',
    (tester) async {
      useScreen(tester);
      final (app, _) = await appWithDraft();
      app.network.online = false;
      await openPicker(app, tester);

      await tapVisible(tester, learnMoreButton('Brush management'));
      await tapVisible(tester, learnMoreButton('Brush management'));
      expect(app.network.checked, [brushGuide.uri, brushGuide.uri]);
      expect(find.text(offlineText), findsOneWidget);
      expect(app.launcher.calls, isEmpty);

      app.network.online = true;
      await tapVisible(tester, learnMoreButton('Brush management'));
      expect(app.network.checked, hasLength(3));
      expect(app.launcher.calls, [
        (url: brushGuide.uri, mode: LaunchMode.externalApplication),
      ]);
      // Opening the link clears nothing else and shows no message of its own.
      expect(find.textContaining('No app on this phone'), findsNothing);
    },
  );

  testWidgets(
    'QA S02-4 AC5: online, a link from the sheet launches once in an external app, after the sheet closes',
    (tester) async {
      useScreen(tester);
      final (app, _) = await appWithDraft();
      await openPicker(app, tester);

      await tapVisible(tester, learnMoreButton('Prescribed burning'));
      await tester.tap(linkRow(burnPlanGuide.title));
      await tester.pumpAndSettle();

      expect(sheet(), findsNothing);
      expect(app.network.checked, [burnPlanGuide.uri]);
      expect(app.launcher.calls, [
        (url: burnPlanGuide.uri, mode: LaunchMode.externalApplication),
      ]);

      // No app: the message shows on the picker, with no sheet over it.
      app.launcher.result = false;
      await tapVisible(tester, learnMoreButton('Prescribed burning'));
      await tester.tap(linkRow(fireGuide.title));
      await tester.pumpAndSettle();
      expect(sheet(), findsNothing);
      expect(
        find.text('No app on this phone can open web links.'),
        findsOneWidget,
      );
      expect(appBarText('Add from catalog'), findsOneWidget);
    },
  );
}
