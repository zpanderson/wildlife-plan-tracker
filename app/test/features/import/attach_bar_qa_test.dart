// QA probe for the S02-10 re-check of QA observation 38 (round 6b): step
// 1's empty state at large text, with Roboto (the Android font) loaded from
// the Flutter SDK, so text has real widths rather than the test font's
// 1 em squares.
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

import '../../support/test_app.dart';

/// Roboto Regular and Medium from the SDK's material fonts, found from the
/// test runner's path (`<flutter>/bin/cache/artifacts/engine/...`), or
/// null when the SDK has none.
Directory? materialFonts() {
  var dir = File(Platform.resolvedExecutable).parent;
  while (dir.parent.path != dir.path) {
    final fonts = Directory('${dir.path}/material_fonts');
    if (File('${fonts.path}/Roboto-Regular.ttf').existsSync()) return fonts;
    if (dir.path.endsWith('/artifacts')) break;
    dir = dir.parent;
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final fonts = Directory('$root/bin/cache/artifacts/material_fonts');
    if (File('${fonts.path}/Roboto-Regular.ttf').existsSync()) return fonts;
  }
  return null;
}

Future<void> loadRoboto(Directory fonts) async {
  final loader = FontLoader('Roboto');
  for (final name in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf']) {
    final bytes = File('${fonts.path}/$name').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  final fonts = materialFonts();

  for (final width in [320.0, 360.0, 411.0]) {
    for (final scale in [1.0, 1.3, 1.5, 2.0]) {
      testWidgets(
        'QA S02-10 AC2 (observation 38): with Roboto on a ${width.toInt()} dp screen at ${scale}x text, step 1\'s empty state doesn\'t overflow, "Continue without a document" stays on screen, at least 48 dp tall, and goes on to step 2',
        (tester) async {
          if (fonts == null) {
            fail('No material_fonts/Roboto-Regular.ttf in this Flutter SDK');
          }
          await tester.runAsync(() => loadRoboto(fonts));
          tester.view.physicalSize = Size(width * 2, 1280);
          tester.view.devicePixelRatio = 2;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          final app = TestApp();
          final property = await app.addProperty('Home Ranch');
          await app.setLastProperty(property.id);
          final draft = await app.plans.getOrCreateDraft(property.id);
          await app.plans.updateDraft(
            draft.id,
            const PlanVersionsCompanion(
              importStep: Value(1),
              startYear: Value(2026),
              activities: Value([Activity.census]),
            ),
          );
          await app.pump(tester);
          await tapVisible(tester, find.text('Continue'));
          expect(tester.takeException(), isNull);

          final label = find.text('Continue without a document');
          final button = find.ancestor(
            of: label,
            matching: find.byType(TextButton),
          );
          expect(button, findsOneWidget);
          final rect = tester.getRect(button);
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(width));
          expect(rect.height, greaterThanOrEqualTo(48));
          // The whole label is laid out: none of it is cut off or ellipsized.
          final paragraph = tester.renderObject<RenderParagraph>(label);
          expect(paragraph.didExceedMaxLines, isFalse);
          expect(tester.getRect(label).right, lessThanOrEqualTo(width));
          // Roboto is in use: at 1.0x the label (about 187 px in Roboto,
          // 378 px in the test font) is one line even at 320 dp. At 2.0x on
          // 320 dp it wraps (the case that overflowed before the fix).
          final lineHeight = paragraph.getFullHeightForCaret(
            const TextPosition(offset: 0),
          );
          final lines = (tester.getSize(label).height / lineHeight).round();
          if (scale == 1.0) expect(lines, 1);
          if (scale == 2.0 && width == 320) {
            expect(lines, greaterThanOrEqualTo(2));
          }
          // The buttons in the content are reachable too.
          expect(find.text('Choose documents'), findsOneWidget);
          expect(find.text('Choose page photos'), findsOneWidget);

          await tester.tap(button);
          await tester.pumpAndSettle();
          expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        },
      );
    }
  }
}
