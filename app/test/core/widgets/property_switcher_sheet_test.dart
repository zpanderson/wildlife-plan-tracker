// Home's "Switch property" sheet (S04-5; S05-20 AC3, AC4; D05-5): while
// S05-20's question about a map tool waits inside `select`, a tapped
// reminder may close the sheet (`closeRootPopups`). The sheet then pops
// nothing after the wait, so the app keeps its pages. QA's two repro
// tests from round 9, on the same fixture: Home Ranch (current) with a
// drawing with one point on the Map tab, and Creek Place.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/widgets/property_title.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart'
    show addLabel;

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/schedule_helpers.dart' show locationOf;
import '../../support/test_app.dart' show appBarText;

/// The drawing's one point.
final _point = gp(30.002, -97.998);

class _Ranch {
  _Ranch._(this.map, this.home, this.creek);

  final FeatureTestApp map;
  final Property home;
  final Property creek;

  static Future<_Ranch> make() async {
    final map = FeatureTestApp();
    final home = await map.property('Home Ranch');
    final creek = await map.app.addProperty('Creek Place');
    return _Ranch._(map, home, creek);
  }

  /// Pumps the app, opens the Map tab and draws a line with one point.
  Future<void> openDrawing(WidgetTester tester) async {
    await map.pump(tester);
    await openMapTab(tester);
    await tester.tap(find.text(addLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AddSheetTexts.line));
    await tester.pumpAndSettle();
    map.surface.tap(_point);
    await tester.pumpAndSettle();
    expect(_drawingBar, findsOneWidget);
  }

  Future<String?> current() =>
      map.app.settings.getValue(SettingKeys.lastPropertyId);

  /// Taps a reminder whose route is [propertyId]'s Home.
  void tapReminder(String propertyId) => map.app.notifications.tap(
    notificationPayload(
      route: '/home?propertyId=$propertyId',
      fireAt: DateTime.utc(2026, 12, 10, 8),
    ),
  );
}

Finder get _drawingBar => find.byKey(const ValueKey('drawing-bar'));

/// Home's "Switch property", choosing [name].
Future<void> _chooseOnHome(WidgetTester tester, String name) async {
  await tester.tap(navTab('Home'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(PropertyTitle),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find.ancestor(
      of: find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(name),
      ),
      matching: find.byType(ListTile),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('D05-5: the sheet closed by a reminder while S05-20\'s question '
      'shows', () {
    // QA round 9's repro (qa-s05-round9-d05-5-repro), committed once D05-5
    // was fixed on 2026-12-06: before the fix each popped the app's last
    // page, and go_router asserted.
    testWidgets('QA S05-20 (round 9): Home\'s picker asks, and a reminder for '
        'Creek Place that comes while the question shows shares it: one '
        'dialog; "Discard" makes Creek Place current once and ends the '
        'drawing', (tester) async {
      final r = await _Ranch.make();
      await r.openDrawing(tester);
      await _chooseOnHome(tester, 'Creek Place');
      expect(toolDiscardDialog, findsOneWidget);
      r.tapReminder(r.creek.id);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget, reason: 'shared');
      await answerToolQuestion(tester, discard: true);
      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
      expect(locationOf(tester), startsWith(AppRoutes.home));
      expect(await r.current(), r.creek.id);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      await openMapTab(tester);
      expect(_drawingBar, findsNothing);
    });

    testWidgets('QA S05-20 AC4 (round 9): a reminder for Home Ranch itself '
        'while the question for Creek Place shows closes it as "Keep '
        'editing": Home shows Home Ranch, and the drawing is kept', (
      tester,
    ) async {
      final r = await _Ranch.make();
      await r.openDrawing(tester);
      await _chooseOnHome(tester, 'Creek Place');
      expect(toolDiscardDialog, findsOneWidget);
      r.tapReminder(r.home.id);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
      expect(await r.current(), r.home.id);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      await openMapTab(tester);
      expect(_drawingBar, findsOneWidget);
      expect(r.map.surface.scene.sketch!.points, [_point]);
    });

    testWidgets('D05-5: with nothing asked, choosing a property still closes '
        'the sheet', (tester) async {
      final r = await _Ranch.make();
      await r.map.pump(tester);
      await _chooseOnHome(tester, 'Creek Place');
      expect(find.byType(BottomSheet), findsNothing);
      expect(await r.current(), r.creek.id);
      expect(appBarText('Creek Place'), findsOneWidget);
    });
  });

  group('QA S05-20 (round 11): the D05-5 retest', () {
    testWidgets('QA S05-20 AC3 (round 11, D05-5): the picker chooses Creek '
        'Place and a reminder for a third property shares the question; '
        '"Discard": no page is popped, the reminder\'s property is current '
        'and Home shows it with its tabs', (tester) async {
      final r = await _Ranch.make();
      final mesa = await r.map.app.addProperty('Mesa Tract');
      await r.openDrawing(tester);
      await _chooseOnHome(tester, 'Creek Place');
      expect(toolDiscardDialog, findsOneWidget);
      r.tapReminder(mesa.id);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget, reason: 'shared');
      await answerToolQuestion(tester, discard: true);
      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(locationOf(tester), startsWith(AppRoutes.home));
      // The reminder was tapped last, and its route replaces the stack
      // (D31): its property is the one shown.
      expect(await r.current(), mesa.id);
      expect(appBarText('Mesa Tract'), findsOneWidget);
      await openMapTab(tester);
      expect(_drawingBar, findsNothing);
    });

    testWidgets('QA S05-20 AC2 (round 11, D05-5): "Keep editing" on the '
        'picker\'s question alone still closes the sheet once, and Home '
        'Ranch stays current with the drawing', (tester) async {
      final r = await _Ranch.make();
      await r.openDrawing(tester);
      await _chooseOnHome(tester, 'Creek Place');
      expect(toolDiscardDialog, findsOneWidget);
      await answerToolQuestion(tester, discard: false);
      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(await r.current(), r.home.id);
      expect(appBarText('Home Ranch'), findsOneWidget);
      await openMapTab(tester);
      expect(_drawingBar, findsOneWidget);
    });
  });
}
