// QA for a spotlight count's part of the Entry screen (features/log/census/
// count_view.dart; S07-8 AC4, AC6, AC7), round 5: the route's miles and
// acres on the count's own date (redrawn and measured since), "The route
// changed on …" on a count before and after the change, a count after
// midnight, and a count whose route was deleted.
//
// 2026-12-17 (developer, S07-24): the "(as built, observation 19)" test of a
// count whose route was deleted is deleted (T3); S07-24's tests in
// `count_view_test.dart` and `count_form_test.dart` take its place (the
// advice stays, "Add visible acres" goes).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';

import '../../../support/count_form_helpers.dart';
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/route_visibility_helpers.dart' show routeLine;
import '../../../support/schedule_helpers.dart' show pushTo;

const _needs = "Acres per deer needs the route's visible acres.";
const _changed =
    'The route changed on Sep 1, 2026, after its visible acres were '
    'measured. Measure again.';

/// The advice under the count's part.
// S09-6 (2026-12-21; E2): the visible acres advice and its button moved
// to the top of the count's part ('count-view-acres'); the rest stay.
Finder get _viewAdvice => find.byWidgetPredicate(
  (w) =>
      w.key == const ValueKey('count-view-advice') ||
      w.key == const ValueKey('count-view-acres'),
);
Finder _advice(String text) =>
    find.descendant(of: _viewAdvice, matching: find.text(text));

/// The text of the route's line for [featureId].
String _routeLine(WidgetTester tester, String featureId) {
  final texts = tester.widgetList<Text>(
    find.descendant(
      of: find.byKey(ValueKey('count-view-route-$featureId')),
      matching: find.byType(Text),
    ),
  );
  return texts.single.data!;
}

void main() {
  group(
    "QA S07-8 AC6, AC7 (round 5): the Entry screen on the count's date",
    () {
      testWidgets('QA S07-8 AC6, AC7 (round 5): Creek Road, redrawn and '
          'measured from Sep 1: an Aug 12 count reads its old miles and asks '
          'for visible acres with "Add visible acres"; a Nov 20 count reads '
          'the new miles and gives no acres advice', (tester) async {
        useTallScreen(tester);
        final ranch = await CountRanch.make();
        await ranch.map.rawPlacement(
          'creek-redrawn',
          ranch.property.id,
          ranch.creekRoad.id,
          from: '2026-09-01',
          shape: toGeoJson(routeLine(5, longitude: -98.3)),
        );
        await ranch.measure(
          300,
          featureId: ranch.creekRoad.id,
          from: DateTime.utc(2026, 9, 1),
        );
        final before = await ranch.logCount(
          date: DateTime.utc(2026, 8, 12),
          featureIds: {ranch.creekRoad.id},
        );
        final after = await ranch.logCount(
          date: DateTime.utc(2026, 11, 20),
          featureIds: {ranch.creekRoad.id},
        );
        await ranch.pump(tester);

        await pushTo(tester, AppRoutes.entry(before.entry.id));
        expect(
          _routeLine(tester, ranch.creekRoad.id),
          allOf(startsWith('Creek Road · 4.1'), endsWith(' miles')),
        );
        expect(_advice(_needs), findsOneWidget);
        expect(addVisibleAcres, findsOneWidget);
        // The measurement is dated on the change: no "route changed".
        expect(find.textContaining('The route changed'), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();

        await pushTo(tester, AppRoutes.entry(after.entry.id));
        expect(
          _routeLine(tester, ranch.creekRoad.id),
          allOf(startsWith('Creek Road · 5.0'), endsWith(' miles')),
        );
        expect(find.text(_needs), findsNothing);
        expect(addVisibleAcres, findsNothing);
      });

      testWidgets('QA S07-8 AC6 (round 5): North Loop, measured from the '
          'beginning and redrawn Sep 1: "The route changed on …" on a count '
          'of Sep 1 or later, not on one of Aug 31', (tester) async {
        useTallScreen(tester);
        final ranch = await CountRanch.make();
        await ranch.map.rawPlacement(
          'redrawn',
          ranch.property.id,
          ranch.northLoop.id,
          from: '2026-09-01',
          shape: toGeoJson(routeLine(8.1)),
        );
        final aug31 = await ranch.logCount(
          date: DateTime.utc(2026, 8, 31),
          featureIds: {ranch.northLoop.id},
        );
        final sep1 = await ranch.logCount(
          date: DateTime.utc(2026, 9, 1),
          featureIds: {ranch.northLoop.id},
        );
        await ranch.pump(tester);

        await pushTo(tester, AppRoutes.entry(aug31.entry.id));
        expect(find.textContaining('The route changed'), findsNothing);
        expect(
          _routeLine(tester, ranch.northLoop.id),
          'North Loop · 7.70 miles',
        );
        await tester.pageBack();
        await tester.pumpAndSettle();

        await pushTo(tester, AppRoutes.entry(sep1.entry.id));
        expect(_advice(_changed), findsOneWidget);
        // Still the measurement's miles, which the run reads (S07-3 rule 4).
        expect(
          _routeLine(tester, ranch.northLoop.id),
          'North Loop · 7.70 miles',
        );
      });
    },
  );

  group('QA S07-8 AC4, AC7 (round 5): times and a deleted route', () {
    testWidgets('QA S07-8 AC4 (round 5): a count from 11:59 PM to 12:00 AM '
        'reads "11:59 PM to 12:00 AM (1 min)" and stays on its night', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 11, 28),
        startMinute: 23 * 60 + 59,
        endMinute: 0,
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.entry(record.entry.id));
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('count-view-time'))).data,
        '11:59 PM to 12:00 AM (1 min)',
      );
      expect(record.entry.startDate, DateTime.utc(2026, 11, 28));
    });
  });
}
