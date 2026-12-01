// Shared helpers for the S03-4 widget tests: the Reminders screen, the
// time picker and the chores screens.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Opens Home's overflow menu and taps "Reminders" (S03-4 AC1).
Future<void> openReminders(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Reminders'));
  await tester.pumpAndSettle();
}

/// The switch row titled [label].
SwitchListTile switchRow(WidgetTester tester, String label) =>
    tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, label));

/// Whether the switch row [label] is on.
bool isOn(WidgetTester tester, String label) => switchRow(tester, label).value;

/// Whether the switch row [label] can be changed.
bool isEnabled(WidgetTester tester, String label) =>
    switchRow(tester, label).onChanged != null;

/// Taps the row [row] that opens the time picker, picks [hour]:[minute]
/// (12-hour clock, [pm] for PM) in its text input mode, and taps OK.
Future<void> pickTime(
  WidgetTester tester,
  Finder row, {
  required int hour,
  required int minute,
  required bool pm,
}) async {
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Switch to text input mode'));
  await tester.pumpAndSettle();
  final dialog = find.byType(Dialog);
  final fields = find.descendant(of: dialog, matching: find.byType(TextField));
  await tester.enterText(fields.at(0), '$hour');
  await tester.enterText(fields.at(1), minute.toString().padLeft(2, '0'));
  await tester.tap(
    find.descendant(of: dialog, matching: find.text(pm ? 'PM' : 'AM')),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: dialog, matching: find.text('OK')));
  await tester.pumpAndSettle();
}

/// The texts under [finder], in order.
List<String> textsUnder(WidgetTester tester, Finder finder) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: finder, matching: find.byType(Text)),
  ))
    text.data ?? text.textSpan?.toPlainText() ?? '',
];
