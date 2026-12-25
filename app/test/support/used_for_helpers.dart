// The feature form's "Used for" (S15-5): its field, and ticking practices
// in its list.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/features/map/used_for_screen.dart';

final usedForField = find.byKey(const ValueKey('feature-used-for'));

/// What the field reads: "No practice", or the practices' names.
String usedForText(WidgetTester tester) => tester
    .widget<Text>(
      find
          .descendant(of: usedForField, matching: find.byType(Text))
          .evaluate()
          .map((e) => find.byWidget(e.widget))
          .firstWhere(
            (text) =>
                (text.evaluate().single.widget as Text).data !=
                UsedForTexts.title,
          ),
    )
    .data!;

Future<void> openUsedFor(WidgetTester tester) async {
  await tester.ensureVisible(usedForField);
  await tester.pumpAndSettle();
  await tester.tap(usedForField);
  await tester.pumpAndSettle();
  expect(find.byType(UsedForScreen), findsOneWidget);
}

Finder usedForTile(String practice) =>
    find.widgetWithText(CheckboxListTile, practice);

/// Taps each of [practices] in the list, then "Done".
Future<void> tapUsedFor(WidgetTester tester, List<String> practices) async {
  await openUsedFor(tester);
  for (final practice in practices) {
    await tester.ensureVisible(usedForTile(practice));
    await tester.pumpAndSettle();
    await tester.tap(usedForTile(practice));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.byKey(const ValueKey('used-for-done')));
  await tester.pumpAndSettle();
}
