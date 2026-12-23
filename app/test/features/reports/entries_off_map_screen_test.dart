// S13-5 (B5): the review's line on entries that aren't tied to the map, and
// the page "Choose places" opens (entries_off_map_screen.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/report/entries_off_map.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/reports/entries_off_map_screen.dart';

import '../../support/food_plot_year.dart';
import '../../support/report_review_helpers.dart';
import '../../support/test_dates.dart';

void main() {
  late ReviewWorld w;
  late LogEntry warm;
  late LogEntry cool;

  setUp(() async {
    w = ReviewWorld(now: localMoment(2026, 12, 22, 9));
    final year = await seedFoodPlots(w.app);
    w.ranch = year.ranch;
    (warm, cool) = (year.warm, year.cool);
  });

  Future<void> openReport(WidgetTester tester) async {
    await w.pump(tester);
    await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
  }

  Finder row(LogEntry entry) =>
      find.byKey(ValueKey('entry-off-map-${entry.id}'));
  final choosePlaces = find.text(choosePlacesLabel);

  Future<void> tie(LogEntry entry) async {
    final place = await w.map.feeder(w.ranch.id, 'Place ${entry.id}');
    await w.map.links.setFeatures(entry.id, [place.id]);
  }

  testWidgets('S13-5: the line opens the list; each row opens its entry, and '
      'leaves once a place is linked; with none left the line is gone; '
      '"Build PDF" is on throughout', (tester) async {
    void canBuild() => expect(
      tester
          .widget<ButtonStyleButton>(find.byKey(const ValueKey('build-pdf')))
          .enabled,
      isTrue,
    );
    await openReport(tester);
    expect(
      find.text("2 entries aren't tied to places on the map."),
      findsOneWidget,
    );
    await showInReview(tester, find.byKey(const ValueKey('build-pdf')));
    canBuild();
    await tapInReview(tester, choosePlaces);
    expect(find.byType(EntriesOffMapScreen), findsOneWidget);
    expect(find.text(entriesOffMapLine), findsOneWidget);
    expect(textsIn(tester, row(warm)), [
      'Apr 12 · Warm-season food plots · 2 acres',
      'Choose food plots',
    ]);
    expect(
      tester.getTopLeft(row(warm)).dy,
      lessThan(tester.getTopLeft(row(cool)).dy),
    );

    await tester.tap(row(warm));
    await tester.pumpAndSettle();
    expect(find.byType(EditEntryScreen), findsOneWidget);
    await tie(warm);
    w.container(tester).read(routerProvider).pop();
    await tester.pumpAndSettle();
    expect(row(warm), findsNothing);
    expect(row(cool), findsOneWidget);

    await tie(cool);
    await tester.pumpAndSettle();
    expect(find.text(noEntriesOffMapText), findsOneWidget);
    w.container(tester).read(routerProvider).pop();
    await tester.pumpAndSettle();
    expect(find.textContaining('tied to'), findsNothing);
    expect(choosePlaces, findsNothing);
    await showInReview(tester, find.byKey(const ValueKey('build-pdf')));
    canBuild();
  });

  testWidgets('S13-5: with no year, the page is not found', (tester) async {
    await w.pump(tester);
    await w.push(tester, '/properties/${w.ranch.id}/annual-report/not-on-map');
    expect(find.byType(EntriesOffMapScreen), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets('S13-5: at 320 dp and 200% text, ${brightness.name}: nothing '
        'overflows, every target is at least 48 dp and the text stands '
        'out', (tester) async {
      tester.view.physicalSize = const Size(640, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      Future<void> check(String where) async {
        expect(tester.takeException(), isNull, reason: where);
        await expectReviewGuidelines(tester, where);
        final handle = tester.ensureSemantics();
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      }

      await openReport(tester);
      await tester.scrollUntilVisible(
        choosePlaces,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await check('the line');
      await tester.tap(choosePlaces);
      await tester.pumpAndSettle();
      await check('the page');
    });
  }
}
