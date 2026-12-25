// D04-3 (S04-7): the closed Activity field is as tall as the Type and
// Practice fields beside it for a one-line label, and grows only by a
// wrapped label's extra lines, while the open menu's items keep their
// padding and 48 dp (D04-2).
import 'package:flutter/rendering.dart' show RenderParagraph, SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;
import '../../support/used_for_helpers.dart';
import 'add_point_test.dart' show PointTestApp, activityField, p, typeField;
import 'feature_activity_list_test.dart'
    show editFeature, marked, threeActivityPlan;

/// Sets a [width] x [height] dp screen at [scale]x text in [brightness],
/// with Roboto, so text is measured as on a phone.
Future<void> phone(
  WidgetTester tester, {
  required double width,
  required double height,
  required double scale,
  Brightness brightness = Brightness.light,
}) async {
  final fonts = materialFonts();
  if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf');
  await tester.runAsync(() => loadRoboto(fonts));
  tester.view.physicalSize = Size(width, height) * 3;
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

/// Opens the form of an "Other point" with [activity] on a plan covering
/// Habitat control, Supplemental food and Census counts.
Future<void> editOtherPoint(WidgetTester tester, Activity? activity) async {
  final map = PointTestApp();
  final propertyId = await threeActivityPlan(map);
  final feature = await map.addPoint(
    propertyId,
    'Brush pile',
    p(30.75, -98.68),
    type: MapFeatureType.otherPoint,
    activity: activity,
  );
  await editFeature(tester, map, feature.id);
  expect(tester.takeException(), isNull);
}

/// The frame (`InputDecorator`) of [field], as round 3's measure has it.
Finder frameOf(Finder field) =>
    find.descendant(of: field, matching: find.byType(InputDecorator)).first;

double frameHeight(WidgetTester tester, Finder field) =>
    tester.getSize(frameOf(field)).height;

/// The height of [paragraph]'s text on one line.
double oneLineHeight(RenderParagraph paragraph) =>
    paragraph.getMinIntrinsicHeight(double.infinity);

/// How many lines [paragraph] takes at its width.
int lineCount(RenderParagraph paragraph) =>
    (paragraph.size.height / oneLineHeight(paragraph)).round();

void main() {
  group('D04-3 AC1: a one-line label at 360 x 640 dp and 1.0x text', () {
    for (final (activity, label) in [
      (Activity.supplementalFood, 'Supplemental food'),
      (null, 'No activity'),
    ]) {
      testWidgets('D04-3 AC1: with "$label", the closed Activity field is as '
          'tall as the Type and "Used for" fields, within 2 dp', (
        tester,
      ) async {
        await phone(tester, width: 360, height: 640, scale: 1);
        await editOtherPoint(tester, activity);

        final inField = find.descendant(
          of: activityField(),
          matching: find.text(label),
        );
        expect(inField, findsOneWidget);
        expect(lineCount(tester.renderObject(inField)), 1);

        final type = frameHeight(tester, typeField);
        final practice = frameHeight(tester, usedForField);
        final activityHeight = frameHeight(tester, activityField());
        expect(activityHeight, moreOrLessEquals(type, epsilon: 2));
        expect(activityHeight, moreOrLessEquals(practice, epsilon: 2));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('D04-3 AC2: the marked label, wrapped, in the closed field', () {
    for (final (width, height, scale) in [
      (360.0, 640.0, 1.0),
      (320.0, 568.0, 2.0),
    ]) {
      for (final brightness in Brightness.values) {
        testWidgets('D04-3 AC2: at $width dp and ${scale}x text '
            '(${brightness.name}), "Supplemental shelter (not in this year\'s '
            'plan)" is whole inside the field, which is taller than the Type '
            "field by no more than the label's lines after the first", (
          tester,
        ) async {
          await phone(
            tester,
            width: width,
            height: height,
            scale: scale,
            brightness: brightness,
          );
          await editOtherPoint(tester, Activity.supplementalShelter);
          const label = "Supplemental shelter (not in this year's plan)";
          expect(marked(Activity.supplementalShelter), label);

          await tester.ensureVisible(activityField());
          await tester.pumpAndSettle();
          final inField = find.descendant(
            of: activityField(),
            matching: find.text(label),
          );
          expect(inField, findsOneWidget);
          final paragraph = tester.renderObject<RenderParagraph>(inField);
          expect(paragraph.text.toPlainText(), label);
          expect(paragraph.overflow, isNot(TextOverflow.ellipsis));
          expect(paragraph.maxLines, isNull);
          expect(paragraph.didExceedMaxLines, isFalse);
          expect(lineCount(paragraph), greaterThan(1), reason: 'it wraps');

          // Whole inside the field's frame and the screen.
          final frame = tester.getRect(frameOf(activityField()));
          final text = tester.getRect(inField);
          expect(text.top, greaterThanOrEqualTo(frame.top));
          expect(text.bottom, lessThanOrEqualTo(frame.bottom));
          expect(text.left, greaterThanOrEqualTo(frame.left));
          expect(text.right, lessThanOrEqualTo(frame.right));
          expect(frame.left, greaterThanOrEqualTo(0));
          expect(frame.right, lessThanOrEqualTo(width));

          // Taller than the Type field by at most the extra lines.
          final extraLines = paragraph.size.height - oneLineHeight(paragraph);
          final type = frameHeight(tester, typeField);
          expect(frame.height, greaterThan(type));
          expect(frame.height, lessThanOrEqualTo(type + extraLines + 2));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('D04-3 AC3: the open menu keeps its items as before', () {
    for (final (width, height, scale) in [
      (360.0, 640.0, 1.0),
      (320.0, 568.0, 2.0),
    ]) {
      testWidgets('D04-3 AC3: at $width dp and ${scale}x text, every menu '
          'item is at least 48 dp, with 8 dp of padding above and below its '
          'label, and the marked one wraps', (tester) async {
        await phone(tester, width: width, height: height, scale: scale);
        await editOtherPoint(tester, Activity.supplementalShelter);
        const label = "Supplemental shelter (not in this year's plan)";

        await tester.ensureVisible(activityField());
        await tester.pumpAndSettle();
        await tester.tap(activityField());
        await tester.pumpAndSettle();

        // The closed field holds no menu items any more; the menu does.
        expect(
          find.descendant(
            of: activityField(),
            matching: find.byType(DropdownMenuItem<String>),
          ),
          findsNothing,
        );
        // The open menu's items: those outside every field's frame (the
        // closed Practice field still holds its own items).
        final items = find.byElementPredicate(
          (element) =>
              element.widget is DropdownMenuItem<String> &&
              element.findAncestorWidgetOfExactType<InputDecorator>() == null,
        );
        // The plan's three, the marked one, and "No activity"; at 2.0x the
        // menu scrolls, so only those in view are built.
        expect(items, scale == 1 ? findsNWidgets(5) : findsAtLeast(3));
        for (final item in items.evaluate()) {
          final finder = find.byWidget(item.widget);
          expect(tester.getSize(finder).height, greaterThanOrEqualTo(48));
          final padding = tester.widget<Padding>(
            find.descendant(of: finder, matching: find.byType(Padding)).first,
          );
          expect(padding.padding, const EdgeInsets.symmetric(vertical: 8));
        }

        final inMenu = find.text(label).last;
        expect(find.text(label), findsNWidgets(2));
        final paragraph = tester.renderObject<RenderParagraph>(inMenu);
        expect(paragraph.maxLines, isNull);
        expect(paragraph.overflow, isNot(TextOverflow.ellipsis));
        expect(lineCount(paragraph), greaterThan(1));
        final item = tester.getRect(
          find.ancestor(
            of: inMenu,
            matching: find.byType(DropdownMenuItem<String>),
          ),
        );
        final text = tester.getRect(inMenu);
        expect(text.top - item.top, greaterThanOrEqualTo(8 - 0.01));
        expect(item.bottom - text.bottom, greaterThanOrEqualTo(8 - 0.01));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('D04-4: the closed field shows the chosen entry only', () {
    testWidgets('D04-4: at 360 x 640 dp and 2.0x text, the closed field '
        'holds and reads only the chosen entry; the menu still lists every '
        'entry; a choice from it shows in the field at its own height', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await phone(tester, width: 360, height: 640, scale: 2);
      await editOtherPoint(tester, null);
      await tester.ensureVisible(activityField());
      await tester.pumpAndSettle();

      const others = ['Habitat control', 'Supplemental food', 'Census counts'];
      void expectShowsOnly(String chosen) {
        final texts = tester
            .widgetList<Text>(
              find.descendant(
                of: activityField(),
                matching: find.byType(Text, skipOffstage: false),
                skipOffstage: false,
              ),
            )
            .map((text) => text.data)
            .where((data) => data != 'Activity');
        expect(texts, [chosen]);
        // What a screen reader hears for the field: its label and the
        // chosen entry, and no other entry.
        final node = tester.getSemantics(frameOf(activityField()));
        final heard = [
          node.label,
          node.value,
          for (final child in _descendants(node)) ...[child.label, child.value],
        ].join(' ');
        expect(heard, contains(chosen));
        for (final other in [...others, 'No activity']) {
          if (other != chosen) expect(heard, isNot(contains(other)));
        }
      }

      expectShowsOnly('No activity');
      final type = frameHeight(tester, typeField);
      expect(
        frameHeight(tester, activityField()),
        moreOrLessEquals(type, epsilon: 2),
      );

      // The menu: every entry, each at least 48 dp.
      await tester.tap(activityField());
      await tester.pumpAndSettle();
      for (final label in [...others, 'No activity']) {
        final item = find.ancestor(
          of: find.text(label).last,
          matching: find.byType(DropdownMenuItem<String>),
        );
        expect(item, findsOneWidget, reason: label);
        expect(tester.getSize(item).height, greaterThanOrEqualTo(48));
      }

      // "Supplemental food" wraps at 2.0x: the field grows by its extra
      // line only.
      await tester.tap(find.text('Supplemental food').last);
      await tester.pumpAndSettle();
      expectShowsOnly('Supplemental food');
      final food = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: activityField(),
          matching: find.text('Supplemental food'),
        ),
      );
      expect(lineCount(food), 2);
      expect(
        frameHeight(tester, activityField()),
        moreOrLessEquals(
          type + food.size.height - oneLineHeight(food),
          epsilon: 2,
        ),
      );

      // Back to a one-line entry: as tall as Type again.
      await tester.tap(activityField());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Census counts').last);
      await tester.pumpAndSettle();
      expectShowsOnly('Census counts');
      expect(
        frameHeight(tester, activityField()),
        moreOrLessEquals(type, epsilon: 2),
      );
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  });
}

/// Every node under [node] in the semantics tree.
Iterable<SemanticsNode> _descendants(SemanticsNode node) sync* {
  final children = <SemanticsNode>[];
  node.visitChildren((child) {
    children.add(child);
    return true;
  });
  for (final child in children) {
    yield child;
    yield* _descendants(child);
  }
}
