// QA round 13a, S03-28 AC4 to AC6: the end message when the save belongs
// to another property, "Stop" then leaving, "Clear saved imagery" while
// another property saves, and the dialog and the section at 320 dp with
// 1.3x and 2.0x text in both themes. A fake downloader, store and network
// check; no network.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart'
    show MapFiltersSheet;

import 'save_imagery_test.dart'
    show
        SaveTestApp,
        large,
        openDetailsSection,
        rectangle,
        saveButton,
        startSaving,
        stopButton,
        tapSave;

Finder get clearButton =>
    find.widgetWithText(OutlinedButton, 'Clear saved imagery');

/// Closes "Layers", where "Saved imagery" is since S09-1 (R2; it was on
/// Property details, which this closed).
Future<void> leaveDetails(WidgetTester tester) async {
  Navigator.of(tester.element(find.byType(MapFiltersSheet))).pop();
  await tester.pumpAndSettle();
}

void main() {
  group('QA S03-28 AC4 AC5: the end message', () {
    testWidgets("QA S03-28 AC5: a save that ends while another property's "
        'details show says nothing there, and says it when its own '
        "property's details open", (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final t = SaveTestApp();
      final home = await t.property('Home Ranch', boundary: rectangle);
      final other = await t.app.addProperty('Bar Q');
      await t.pump(tester);
      await openDetailsSection(tester);
      await startSaving(tester);
      await leaveDetails(tester);

      await t.app.setLastProperty(other.id);
      await tester.pumpAndSettle();
      await openDetailsSection(tester);
      // Clearing waits for the other property's save too: one store.
      expect(tester.widget<OutlinedButton>(clearButton).onPressed, isNull);
      t.downloader.finish();
      await tester.pumpAndSettle();
      expect(find.text('Imagery saved for offline use'), findsNothing);
      expect(tester.widget<OutlinedButton>(clearButton).onPressed, isNotNull);
      await leaveDetails(tester);

      await t.app.setLastProperty(home.id);
      await tester.pumpAndSettle();
      await openDetailsSection(tester);
      expect(find.text('Imagery saved for offline use'), findsOneWidget);
      // Once only.
      await leaveDetails(tester);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      await openDetailsSection(tester);
      expect(find.text('Imagery saved for offline use'), findsNothing);
    });

    testWidgets('QA S03-28 AC4: after "Stop", leaving and coming back says '
        'nothing, and "Save imagery for offline use" is offered again', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final t = SaveTestApp();
      await t.property('Home Ranch', boundary: rectangle);
      await t.pump(tester);
      await openDetailsSection(tester);
      await startSaving(tester);
      t.downloader.progress(5, 21);
      await tester.pumpAndSettle();
      await tester.tap(stopButton);
      await tester.pumpAndSettle();
      await leaveDetails(tester);
      t.downloader.finish(stopped: true);
      await tester.pumpAndSettle();
      await openDetailsSection(tester);
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);
    });

    testWidgets('QA S03-28 AC4: large counts read with thousands separators, '
        'and one failed tile is "1 tile"', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final t = SaveTestApp();
      await t.property('Home Ranch', boundary: rectangle);
      await t.pump(tester);
      await openDetailsSection(tester);
      await startSaving(tester);
      t.downloader.progress(4999, 5000);
      await tester.pumpAndSettle();
      expect(find.text('Saving imagery: 4,999 of 5,000'), findsOneWidget);
      t.downloader.finish(failed: 1);
      await tester.pumpAndSettle();
      expect(
        find.text(
          "Imagery saved, except 1 tile that couldn't be loaded. Try again "
          'later.',
        ),
        findsOneWidget,
      );
    });
  });

  group('QA S03-28 AC4 AC6: 320 dp with large text, both themes', () {
    for (final brightness in Brightness.values) {
      for (final scale in [1.3, 2.0]) {
        testWidgets('QA S03-28 AC4 AC6: on a 320 dp phone at ${scale}x '
            '(${brightness.name}), the dialog of a large property fits, with '
            '"Cancel" and "Save" whole, and the saving section fits', (
          tester,
        ) async {
          tester.view.physicalSize = const Size(320, 568) * 3;
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          final t = SaveTestApp();
          await t.property('Big Ranch', boundary: large);
          await t.pump(tester);
          await openDetailsSection(tester);
          await tapSave(tester);
          expect(tester.takeException(), isNull);
          final dropped = find.text(
            "This property is large, so the most detailed imagery won't be "
            'saved.',
          );
          await tester.ensureVisible(dropped);
          await tester.pumpAndSettle();
          expect(dropped, findsOneWidget);
          for (final label in ['Cancel', 'Save']) {
            final button = find.widgetWithText(TextButton, label);
            final rect = tester.getRect(button);
            expect(rect.left, greaterThanOrEqualTo(0), reason: label);
            expect(rect.right, lessThanOrEqualTo(320), reason: label);
            expect(rect.bottom, lessThanOrEqualTo(568), reason: label);
            expect(rect.top, greaterThanOrEqualTo(0), reason: label);
            expect(rect.height, greaterThanOrEqualTo(48), reason: label);
          }
          await tester.tap(find.widgetWithText(TextButton, 'Save'));
          await tester.pumpAndSettle();
          t.downloader.progress(1234, 4321, bytes: 2000000);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          for (final button in [stopButton, clearButton]) {
            await tester.ensureVisible(button);
            await tester.pumpAndSettle();
            final rect = tester.getRect(button);
            expect(rect.left, greaterThanOrEqualTo(0));
            expect(rect.right, lessThanOrEqualTo(320));
            expect(rect.height, greaterThanOrEqualTo(48));
          }
          expect(find.text('Saving imagery: 1,234 of 4,321'), findsOneWidget);
          // The tap-target guideline isn't run here: at this size, a button
          // of another section (S03-18's "Add document") sits half
          // scrolled out at the list's edge and is measured clipped. AC6's
          // own tests run both guidelines in both themes.
          final handle = tester.ensureSemantics();
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          handle.dispose();
        });
      }
    }
  });
}
