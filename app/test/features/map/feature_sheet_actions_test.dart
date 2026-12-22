// S09-2 (ux-review.md M2, M3): the feature sheet. "Log work here" full
// width, then one row of icon-and-word buttons, "Edit", "Move" (or "Edit
// shape") and "History"; "Remove" is inside "Edit". No "No practice"; a
// point's coordinates are small and gray at the sheet's foot, with a copy
// button.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/place_list.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../support/feature_helpers.dart';
import '../../support/route_visibility_helpers.dart' show routeLine;

Finder get _sheet => find.byType(FeatureSheet);
Finder _inSheet(Finder finder) => find.descendant(of: _sheet, matching: finder);
Finder _action(String label) => _inSheet(
  find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  ),
);

Future<(FeatureTestApp, String)> _feeder(WidgetTester tester) async {
  final f = FeatureTestApp(zoomButtons: false);
  final property = await f.property('Rocking R');
  final feeder = await f.feeder(
    property.id,
    'North feeder',
    at: gp(30.75102, -98.67541),
  );
  await f.pump(tester);
  await openMapTab(tester);
  f.surface.tapFeature(feeder.id);
  await tester.pumpAndSettle();
  return (f, feeder.id);
}

void main() {
  testWidgets('S09-2 M2: "Log work here" is full width; under it one row of '
      '"Edit", "Move" and "History", each at least 48 dp; no "Remove" or '
      '"Where it\'s been" button on the sheet', (tester) async {
    await _feeder(tester);
    final logWork = tester.getRect(
      _inSheet(
        find.widgetWithText(FilledButton, FeatureSheetTexts.logWorkHere),
      ),
    );
    final sheet = tester.getRect(_sheet);
    expect(logWork.width, closeTo(sheet.width - 48, 0.5));
    final row = [
      FeatureSheetTexts.edit,
      FeatureSheetTexts.move,
      FeatureSheetTexts.history,
    ];
    final tops = <double>{};
    double? lastRight;
    for (final label in row) {
      final rect = tester.getRect(_action(label));
      expect(rect.height, greaterThanOrEqualTo(48), reason: label);
      expect(rect.width, greaterThanOrEqualTo(48), reason: label);
      expect(rect.top, greaterThan(logWork.bottom), reason: label);
      tops.add(rect.top);
      if (lastRight != null) {
        expect(rect.left, greaterThanOrEqualTo(lastRight - 0.01));
      }
      lastRight = rect.right;
      expect(
        find.descendant(of: _action(label), matching: find.byType(Icon)),
        findsOneWidget,
        reason: label,
      );
    }
    expect(tops, hasLength(1), reason: 'one row');
    expect(_action(RemoveTexts.remove), findsNothing);
    expect(_inSheet(find.text(PlaceListTexts.title)), findsNothing);

    await tester.tap(_action(FeatureSheetTexts.history));
    await tester.pumpAndSettle();
    expect(find.text(PlaceListTexts.title), findsWidgets);
  });

  testWidgets('S09-2 M2: "Remove" is inside "Edit": it closes the form and '
      'asks "Remove North feeder?"', (tester) async {
    await _feeder(tester);
    await tester.tap(_action(FeatureSheetTexts.edit));
    await tester.pumpAndSettle();
    expect(find.byType(FeatureFormScreen), findsOneWidget);
    final remove = find.byKey(const ValueKey('feature-form-remove'));
    await tester.ensureVisible(remove);
    await tester.pumpAndSettle();
    expect(tester.getSize(remove).height, greaterThanOrEqualTo(48));
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(find.byType(FeatureFormScreen), findsNothing);
    expect(find.text(RemoveTexts.title('North feeder')), findsOneWidget);
  });

  testWidgets('S09-2 M3: no "No practice" line; the coordinates are small and '
      'gray at the foot, and the copy button copies them', (tester) async {
    await _feeder(tester);
    // Set after the app has started, as the Plan screen's copy test does.
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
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
    expect(_inSheet(find.text(noPracticeText)), findsNothing);
    expect(find.byKey(const ValueKey('feature-sheet-measure')), findsNothing);
    final foot = find.byKey(const ValueKey('feature-sheet-coordinates'));
    // The sheet's end: the first drag opens the sheet full, the second
    // scrolls it.
    for (var i = 0; i < 2; i++) {
      await tester.drag(
        _inSheet(find.byType(Scrollable)).first,
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();
    }
    final text = tester.widget<Text>(
      find.descendant(of: foot, matching: find.text('30.75102, -98.67541')),
    );
    final theme = Theme.of(tester.element(foot));
    expect(text.style?.fontSize, 14);
    expect(text.style?.color, theme.colorScheme.onSurfaceVariant);
    // After the log entries: the sheet's foot.
    expect(
      tester.getTopLeft(foot).dy,
      greaterThan(
        tester.getTopLeft(_inSheet(find.text(FeatureSheetTexts.logEntries))).dy,
      ),
    );
    final copy = find.byTooltip(FeatureSheetTexts.copyCoordinates);
    expect(
      tester
          .getSize(find.byKey(const ValueKey('feature-sheet-copy-coordinates')))
          .height,
      greaterThanOrEqualTo(48),
    );
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(copied, ['30.75102, -98.67541']);
    expect(find.text(FeatureSheetTexts.coordinatesCopied), findsOneWidget);
  });

  testWidgets('S09-2 M2, M3: a line has "Edit", "Edit shape" and "History", '
      'keeps its length line, and has no coordinates', (tester) async {
    final f = FeatureTestApp(zoomButtons: false);
    final property = await f.property('Rocking R');
    final line = await f.add(property.id, 'North Loop', routeLine(2));
    await f.pump(tester);
    await openMapTab(tester);
    f.surface.tapFeature(line.id);
    await tester.pumpAndSettle();
    for (final label in [
      FeatureSheetTexts.edit,
      FeatureSheetTexts.editShape,
      FeatureSheetTexts.history,
    ]) {
      expect(_action(label), findsOneWidget, reason: label);
    }
    expect(_action(FeatureSheetTexts.move), findsNothing);
    expect(find.byKey(const ValueKey('feature-sheet-measure')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('feature-sheet-coordinates')),
      findsNothing,
    );
  });
}
