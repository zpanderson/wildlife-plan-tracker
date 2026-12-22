// S04-24 AC1 to AC3: Property details' "Saved imagery" section when a save
// stops: why it stopped, and "Stopping…" while "Stop" waits. A fake
// downloader, store and network check (S03-28's); no network.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_downloader.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart'
    show MapFiltersSheet;

import '../../support/property_helpers.dart';
import 'save_imagery_test.dart'
    show
        SaveTestApp,
        openDetailsSection,
        rectangle,
        saveButton,
        startSaving,
        stopButton;

const storageMessage =
    "Saving stopped: imagery couldn't be stored on this phone. Free some "
    'space and try again.';
const connectionMessage =
    'Saving stopped: the connection was lost. Try again later.';

Future<void> leaveDetails(WidgetTester tester) async {
  // S09-1 (R2): "Saved imagery" is in "Layers"; this closes it.
  Navigator.of(tester.element(find.byType(MapFiltersSheet))).pop();
  await tester.pumpAndSettle();
}

void main() {
  group('S04-24 AC1 AC2: the section says why a save stopped', () {
    for (final (reason, message, criterion) in [
      (ImagerySaveStop.storage, storageMessage, 'AC1'),
      (ImagerySaveStop.connection, connectionMessage, 'AC2'),
    ]) {
      testWidgets('S04-24 $criterion: a save stopped by ${reason.name} reads '
          '"$message" once the open requests end, and can save again', (
        tester,
      ) async {
        useScreenSize(tester);
        final t = SaveTestApp();
        await t.property('Home Ranch', boundary: rectangle);
        await t.pump(tester);
        await openDetailsSection(tester);
        await startSaving(tester);
        t.downloader.progress(8, 21, failed: 1);
        await tester.pumpAndSettle();
        // Until the open requests end, it reads as saving.
        expect(find.text(message), findsNothing);
        expect(find.text('Saving imagery: 8 of 21'), findsOneWidget);

        t.downloader.finish(failed: 1, reason: reason);
        await tester.pumpAndSettle();
        expect(find.text(message), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);
        expect(find.textContaining('Imagery saved'), findsNothing);
        expect(stopButton, findsNothing);
        expect(saveButton, findsOneWidget);
        expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);

        // It stays while the screen shows, and goes when a save starts.
        await tester.pump(const Duration(seconds: 10));
        expect(find.text(message), findsOneWidget);
        await startSaving(tester);
        expect(t.downloader.plans, hasLength(2));
        expect(find.text(message), findsNothing);
        expect(find.text('Saving imagery: 0 of 21'), findsOneWidget);
        t.downloader.finish();
        await tester.pumpAndSettle();
        expect(find.text(message), findsNothing);
        expect(find.text('Imagery saved for offline use'), findsOneWidget);
      });
    }

    testWidgets('S04-24 AC1: a save that stops while Property details is '
        'closed says why when it opens again', (tester) async {
      useScreenSize(tester);
      final t = SaveTestApp();
      await t.property('Home Ranch', boundary: rectangle);
      await t.pump(tester);
      await openDetailsSection(tester);
      await startSaving(tester);
      await leaveDetails(tester);
      t.downloader.finish(reason: ImagerySaveStop.storage);
      await tester.pumpAndSettle();
      await openDetailsSection(tester);
      expect(find.text(storageMessage), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets("S04-24 AC2: another property's section doesn't say why "
        "this property's save stopped", (tester) async {
      useScreenSize(tester);
      final t = SaveTestApp();
      await t.property('Home Ranch', boundary: rectangle);
      final other = await t.app.addProperty('Bar Q');
      await t.app.properties.setBoundary(other.id, rectangle);
      await t.pump(tester);
      await openDetailsSection(tester);
      await startSaving(tester);
      await leaveDetails(tester);
      await t.app.setLastProperty(other.id);
      await tester.pumpAndSettle();
      await openDetailsSection(tester);
      t.downloader.finish(reason: ImagerySaveStop.connection);
      await tester.pumpAndSettle();
      expect(find.text(connectionMessage), findsNothing);
    });
  });

  group('S04-24 AC3: "Stopping…"', () {
    testWidgets('S04-24 AC3: after "Stop" the section reads "Stopping…" with '
        '"Stop" disabled until the open requests end; then it reads as '
        'after a stop before', (tester) async {
      useScreenSize(tester);
      final t = SaveTestApp();
      await t.property('Home Ranch', boundary: rectangle);
      await t.pump(tester);
      await openDetailsSection(tester);
      await startSaving(tester);
      t.downloader.progress(5, 21);
      await tester.pumpAndSettle();
      expect(find.text('Stopping…'), findsNothing);
      expect(tester.widget<OutlinedButton>(stopButton).onPressed, isNotNull);

      await tester.tap(stopButton);
      await tester.pumpAndSettle();
      expect(t.downloader.stop!.stopped, isTrue);
      expect(find.text('Stopping…'), findsOneWidget);
      expect(find.text('Saving imagery: 5 of 21'), findsNothing);
      expect(stopButton, findsOneWidget);
      expect(tester.widget<OutlinedButton>(stopButton).onPressed, isNull);
      expect(saveButton, findsNothing);

      // An open request ends: still stopping.
      t.downloader.progress(6, 21);
      await tester.pumpAndSettle();
      expect(find.text('Stopping…'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(stopButton).onPressed, isNull);

      t.downloader.finish(stopped: true);
      await tester.pumpAndSettle();
      expect(find.text('Stopping…'), findsNothing);
      expect(stopButton, findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text(storageMessage), findsNothing);
      expect(find.text(connectionMessage), findsNothing);
      expect(saveButton, findsOneWidget);
      expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);
    });

    testWidgets('S04-24 AC3: leaving and reopening while it stops still '
        'reads "Stopping…"', (tester) async {
      useScreenSize(tester);
      final t = SaveTestApp();
      await t.property('Home Ranch', boundary: rectangle);
      await t.pump(tester);
      await openDetailsSection(tester);
      await startSaving(tester);
      await tester.tap(stopButton);
      await tester.pumpAndSettle();
      await leaveDetails(tester);
      await openDetailsSection(tester);
      expect(find.text('Stopping…'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(stopButton).onPressed, isNull);
      t.downloader.finish(stopped: true);
      await tester.pumpAndSettle();
      expect(saveButton, findsOneWidget);
    });
  });

  group('S04-24: guidelines', () {
    for (final brightness in Brightness.values) {
      for (final state in ['stopping', 'stopped']) {
        testWidgets('S04-24 AC1 AC3: the section $state passes the '
            'tap-target and contrast guidelines (${brightness.name})', (
          tester,
        ) async {
          useScreenSize(tester);
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          final handle = tester.ensureSemantics();
          final t = SaveTestApp();
          await t.property('Home Ranch', boundary: rectangle);
          await t.pump(tester);
          await openDetailsSection(tester);
          await startSaving(tester);
          await tester.tap(stopButton);
          await tester.pumpAndSettle();
          if (state == 'stopped') {
            t.downloader.finish(reason: ImagerySaveStop.storage);
            await tester.pumpAndSettle();
            expect(find.text(storageMessage), findsOneWidget);
          } else {
            expect(find.text('Stopping…'), findsOneWidget);
          }
          await revealHalfHiddenRow(tester);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          handle.dispose();
        });
      }
    }

    testWidgets('S04-24 AC1: on a 320 dp phone at 2.0x text, the stopped '
        'message fits with nothing overflowing', (tester) async {
      useScreenSize(tester, width: 320, height: 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final t = SaveTestApp();
      await t.property('Home Ranch', boundary: rectangle);
      await t.pump(tester);
      await openDetailsSection(tester);
      await startSaving(tester);
      t.downloader.finish(reason: ImagerySaveStop.storage);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(storageMessage));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final rect = tester.getRect(find.text(storageMessage));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(320));
    });
  });
}
