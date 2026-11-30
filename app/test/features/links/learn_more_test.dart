import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart'
    show MethodCall, PlatformException, SystemChannels;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode;
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';
import 'package:wildlife_plan_tracker/core/platform/link_opener.dart';

import '../../support/test_app.dart';

// Fixture links (not the bundled data): prescribed burning has two, brush
// management one, and every other practice none.
const fireGuide = CatalogReference(
  title: 'Prescribed Burning (fixture)',
  url: 'https://tpwd.texas.gov/landwater/land/habitats/fire/',
);
const plateauGuide = CatalogReference(
  title: 'Edwards Plateau planning guidelines (fixture)',
  url: 'https://tpwd.texas.gov/publications/pwdpubs/media/guide.pdf#page=14',
);
const brushGuide = CatalogReference(
  title: 'Brush management (fixture)',
  url: 'https://tpwd.texas.gov/landwater/land/habitats/brush/',
);

/// The bundled catalog with only the fixture links.
Catalog fixtureCatalog() {
  const links = {
    'prescribed_burning': [fireGuide, plateauGuide],
    'brush_management': [brushGuide],
  };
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
          name: p.name,
          defaultUnit: p.defaultUnit,
          defaultWindow: p.defaultWindow,
          defaultFrequency: p.defaultFrequency,
          tpwdRef: p.tpwdRef,
          references: links[p.key] ?? const [],
        ),
    ],
  );
}

/// A 540 x 1200 screen, so the catalog list is built in full.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// "Home Ranch" with a step 4 draft for Habitat control holding [practices].
Future<(TestApp, PlanVersion)> appWithDraft({
  List<PracticeFields> practices = const [],
  FutureOr<Catalog> Function()? catalog,
  LinkOpener? linkOpener,
}) async {
  final app = TestApp(
    catalog: catalog ?? fixtureCatalog,
    linkOpener: linkOpener,
  );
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
  useTallScreen(tester);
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
  for (final (name, guideline) in [
    ('tap target', androidTapTargetGuideline),
    ('text contrast', textContrastGuideline),
  ]) {
    final handle = tester.ensureSemantics();
    try {
      await expectLater(
        tester,
        meetsGuideline(guideline),
        reason: '$screen: $name',
      );
    } finally {
      handle.dispose();
    }
  }
}

void main() {
  group('Catalog picker', () {
    testWidgets(
      'S02-4 AC1: practices with links have an info button "Learn more about <name>", beside "Added"',
      (tester) async {
        final (app, _) = await appWithDraft(
          practices: [
            practice('Prescribed burning', catalogKey: 'prescribed_burning'),
          ],
        );
        await openPicker(app, tester);

        for (final name in ['Prescribed burning', 'Brush management']) {
          final button = find.descendant(
            of: catalogRow(name),
            matching: learnMoreButton(name),
          );
          expect(button, findsOneWidget, reason: name);
          expect(
            find.descendant(
              of: button,
              matching: find.byIcon(Icons.info_outline),
            ),
            findsOneWidget,
          );
        }
        // No links, no button.
        expect(find.byIcon(Icons.info_outline), findsNWidgets(2));
        expect(
          find.descendant(
            of: catalogRow('Grazing management'),
            matching: find.byType(IconButton),
          ),
          findsNothing,
        );

        // Beside "Added": the label first, then the button.
        final burnRow = catalogRow('Prescribed burning');
        final added = find.descendant(
          of: burnRow,
          matching: find.text('Added'),
        );
        expect(added, findsOneWidget);
        expect(
          tester.getCenter(learnMoreButton('Prescribed burning')).dx,
          greaterThan(tester.getCenter(added).dx),
        );
        expect(
          find.descendant(
            of: catalogRow('Brush management'),
            matching: find.text('Added'),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'S02-4 AC1, AC2: one link opens at once, and the editor doesn\'t open',
      (tester) async {
        final opener = FakeLinkOpener();
        final (app, _) = await appWithDraft(linkOpener: opener);
        await openPicker(app, tester);

        await tapVisible(tester, learnMoreButton('Brush management'));

        expect(opener.opened, [Uri.parse(brushGuide.url)]);
        expect(appBarText('Add from catalog'), findsOneWidget);
        expect(appBarText('Add practice'), findsNothing);
        expect(find.byType(BottomSheet), findsNothing);
      },
    );

    testWidgets(
      'S02-4 AC2: two links show a sheet "Learn more about <name>"; tapping one opens it',
      (tester) async {
        final opener = FakeLinkOpener();
        final (app, _) = await appWithDraft(linkOpener: opener);
        await openPicker(app, tester);

        await tapVisible(tester, learnMoreButton('Prescribed burning'));

        final sheet = find.byType(BottomSheet);
        expect(sheet, findsOneWidget);
        expect(opener.opened, isEmpty);
        expect(
          find.descendant(
            of: sheet,
            matching: find.text('Learn more about Prescribed burning'),
          ),
          findsOneWidget,
        );
        for (final reference in [fireGuide, plateauGuide]) {
          final row = find.descendant(
            of: sheet,
            matching: linkRow(reference.title),
          );
          expect(row, findsOneWidget);
          expect(
            find.descendant(of: row, matching: find.text('tpwd.texas.gov')),
            findsOneWidget,
          );
        }
        final top = tester.getTopLeft(linkRow(fireGuide.title)).dy;
        expect(
          tester.getTopLeft(linkRow(plateauGuide.title)).dy,
          greaterThan(top),
        );

        await tester.tap(linkRow(plateauGuide.title));
        await tester.pumpAndSettle();

        expect(opener.opened, [Uri.parse(plateauGuide.url)]);
        expect(find.byType(BottomSheet), findsNothing);
        expect(appBarText('Add from catalog'), findsOneWidget);
      },
    );
  });

  group('Practice editor', () {
    testWidgets(
      'S02-4 AC3: a new practice from the catalog lists its links under "Learn more"',
      (tester) async {
        final opener = FakeLinkOpener();
        final (app, _) = await appWithDraft(linkOpener: opener);
        await openPicker(app, tester);
        await tapVisible(tester, find.text('Prescribed burning'));
        expect(appBarText('Add practice'), findsOneWidget);

        expect(find.text('Learn more'), findsOneWidget);
        for (final reference in [fireGuide, plateauGuide]) {
          final row = linkRow(reference.title);
          expect(row, findsOneWidget);
          expect(
            find.descendant(of: row, matching: find.byIcon(Icons.open_in_new)),
            findsOneWidget,
          );
        }

        await tapVisible(tester, linkRow(fireGuide.title));
        expect(opener.opened, [Uri.parse(fireGuide.url)]);
        expect(appBarText('Add practice'), findsOneWidget);
      },
    );

    testWidgets(
      'S02-4 AC3: a saved catalog practice shows "Learn more" above "Delete practice"',
      (tester) async {
        final (app, _) = await appWithDraft(
          practices: [
            practice(
              'Burn the north pasture',
              catalogKey: 'prescribed_burning',
            ),
          ],
        );
        await openStep4(app, tester);
        await tapVisible(tester, find.text('Burn the north pasture'));
        expect(appBarText('Edit practice'), findsOneWidget);

        final heading = find.text('Learn more');
        expect(heading, findsOneWidget);
        expect(linkRow(fireGuide.title), findsOneWidget);
        expect(linkRow(plateauGuide.title), findsOneWidget);
        final delete = find.text('Delete practice');
        await tester.ensureVisible(delete);
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(linkRow(plateauGuide.title)).dy,
          lessThan(tester.getTopLeft(delete).dy),
        );
        expect(
          tester.getTopLeft(heading).dy,
          lessThan(tester.getTopLeft(linkRow(fireGuide.title)).dy),
        );
      },
    );

    testWidgets(
      'S02-4 AC3: a custom practice, or a key the catalog doesn\'t have, shows no section',
      (tester) async {
        final (app, _) = await appWithDraft(
          practices: [
            practice('Our own practice'),
            practice(
              'Old catalog practice',
              catalogKey: 'no_longer_in_catalog',
            ),
            practice('Grazing plan', catalogKey: 'grazing_management'),
          ],
        );
        await openStep4(app, tester);

        for (final description in [
          'Our own practice',
          'Old catalog practice',
          'Grazing plan',
        ]) {
          await tapVisible(tester, find.text(description));
          expect(appBarText('Edit practice'), findsOneWidget);
          expect(find.text('Learn more'), findsNothing, reason: description);
          expect(find.byIcon(Icons.open_in_new), findsNothing);
          expect(find.text('Delete practice'), findsOneWidget);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }

        await tapVisible(tester, find.text('Add custom practice'));
        expect(appBarText('Add practice'), findsOneWidget);
        expect(find.text('Learn more'), findsNothing);
      },
    );

    testWidgets(
      'S02-4 AC3: while the catalog is loading or has failed, the section is hidden',
      (tester) async {
        final loading = Completer<Catalog>();
        for (final catalog in <FutureOr<Catalog> Function()>[
          () => loading.future,
          () => Future.error(const FormatException('broken catalog')),
        ]) {
          final (app, _) = await appWithDraft(
            catalog: catalog,
            practices: [
              practice(
                'Burn the north pasture',
                catalogKey: 'prescribed_burning',
              ),
            ],
          );
          await openStep4(app, tester);
          await tapVisible(tester, find.text('Burn the north pasture'));

          expect(appBarText('Edit practice'), findsOneWidget);
          expect(find.text('Learn more'), findsNothing);
          expect(find.text('Delete practice'), findsOneWidget);
          await tester.pumpWidget(const SizedBox());
        }
      },
    );
  });

  group('Opening a link', () {
    testWidgets(
      'S02-4 AC4: offline, nothing is launched; "Copy link" copies the URL',
      (tester) async {
        final copied = mockClipboard(tester);
        final (app, _) = await appWithDraft();
        app.network.online = false;
        await openPicker(app, tester);

        await tapVisible(tester, learnMoreButton('Brush management'));

        expect(app.network.checked, [Uri.parse(brushGuide.url)]);
        expect(app.launcher.calls, isEmpty);
        expect(
          find.text(
            "You're offline. Connect to the internet to open this link.",
          ),
          findsOneWidget,
        );
        final action = find.widgetWithText(SnackBarAction, 'Copy link');
        expect(action, findsOneWidget);

        await tester.tap(action);
        await tester.pumpAndSettle();

        expect(copied, [brushGuide.url]);
        expect(find.text('Link copied'), findsOneWidget);
        expect(app.launcher.calls, isEmpty);
      },
    );

    testWidgets(
      'S02-4 AC4: offline from the editor and the sheet shows the same message',
      (tester) async {
        final (app, _) = await appWithDraft();
        app.network.online = false;
        await openPicker(app, tester);

        await tapVisible(tester, learnMoreButton('Prescribed burning'));
        await tester.tap(linkRow(fireGuide.title));
        await tester.pumpAndSettle();
        expect(
          find.text(
            "You're offline. Connect to the internet to open this link.",
          ),
          findsOneWidget,
        );

        await tapVisible(tester, find.text('Prescribed burning'));
        await tapVisible(tester, linkRow(plateauGuide.title));
        expect(
          find.text(
            "You're offline. Connect to the internet to open this link.",
          ),
          findsOneWidget,
        );
        expect(app.launcher.calls, isEmpty);
      },
    );

    testWidgets(
      'S02-4 AC5: online, the link opens in the browser (externalApplication)',
      (tester) async {
        final (app, _) = await appWithDraft();
        await openPicker(app, tester);

        await tapVisible(tester, learnMoreButton('Brush management'));

        expect(app.launcher.calls, [
          (
            url: Uri.parse(brushGuide.url),
            mode: LaunchMode.externalApplication,
          ),
        ]);
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets(
      'S02-4 AC5: a link no app can launch says "No app on this phone can open web links."',
      (tester) async {
        final (app, _) = await appWithDraft();
        app.launcher.result = false;
        await openPicker(app, tester);

        await tapVisible(tester, learnMoreButton('Brush management'));
        expect(
          find.text('No app on this phone can open web links.'),
          findsOneWidget,
        );

        // The same when the launcher throws.
        ScaffoldMessenger.of(tester.element(find.byType(ListView).first))
            .removeCurrentSnackBar();
        await tester.pumpAndSettle();
        app.launcher.error = PlatformException(code: 'ACTIVITY_NOT_FOUND');
        await tapVisible(tester, learnMoreButton('Brush management'));
        expect(
          find.text('No app on this phone can open web links.'),
          findsOneWidget,
        );
        expect(app.launcher.calls, hasLength(2));
      },
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'S02-4 AC7: the picker, the links sheet and the editor with links meet the tap-target and contrast guidelines (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final (app, _) = await appWithDraft(
          practices: [
            practice('Prescribed burning', catalogKey: 'prescribed_burning'),
          ],
        );
        await openPicker(app, tester);
        await expectGuidelines(tester, 'Catalog picker');

        await tapVisible(tester, learnMoreButton('Prescribed burning'));
        await expectGuidelines(tester, 'Links sheet');
        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsNothing);

        await tapVisible(tester, find.text('Brush management'));
        expect(appBarText('Add practice'), findsOneWidget);
        await tester.ensureVisible(find.text('Learn more'));
        await tester.pumpAndSettle();
        await expectGuidelines(tester, 'Practice editor');
      },
    );
  }
}
