// S04-49 (NFR-5; v0.4.0 observations 89 and 91): the hint under an owner
// card's disabled box, "Type the property's address above first.", is
// drawn in the theme's helper-text color (onSurfaceVariant) at 4.5:1 or
// more against the card in both themes, the screen reader still hearing
// one node; and the guard row for the checked box finds that box by its
// key. Through the whole app; made-up names and addresses only.
import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';

import '../../support/property_helpers.dart';
import '../../support/system_bar_checks.dart';
import '../../support/system_bar_surfaces.dart';
import '../../support/test_app.dart';

const _boxText = "Mailing address is the property's address";
const _hintText = "Type the property's address above first.";

/// The guard row S04-49 AC4 is about.
const _rowName = "Edit property with an owner card's box checked";

Finder get _boxes => find.byKey(const ValueKey('owner-at-property'));

CheckboxListTile _tile(WidgetTester tester, int index) =>
    tester.widget<CheckboxListTile>(_boxes.at(index));

/// The color [text] is drawn in under the first owner card's box.
Color _colorOf(WidgetTester tester, String text) => tester
    .widget<RichText>(
      find.descendant(
        of: find.descendant(of: _boxes.first, matching: find.text(text)),
        matching: find.byType(RichText),
      ),
    )
    .text
    .style!
    .color!;

/// The opaque color of the card around the first owner card's box.
Color _cardColor(WidgetTester tester) {
  final card = find.ancestor(of: _boxes.first, matching: find.byType(Card));
  final color = tester
      .widget<Material>(
        find.descendant(of: card, matching: find.byType(Material)).first,
      )
      .color!;
  expect(color.a, 1.0, reason: 'the card is opaque');
  return color;
}

/// WCAG's contrast ratio of [foreground] drawn over [background].
double _contrast(Color foreground, Color background) {
  final shown = Color.alphaBlend(foreground, background);
  final luminances = [shown.computeLuminance(), background.computeLuminance()]
    ..sort();
  return (luminances[1] + 0.05) / (luminances[0] + 0.05);
}

/// "Home Ranch" with a physical address and Jane Doe living at it.
Future<Property> _seedAtRanch(TestApp app) => app.propertyService.save(
  fields: PropertyFields(
    name: 'Home Ranch',
    addressStreet: '1234 County Road 102',
    addressCity: 'Llano',
    addressState: 'TX',
    addressZip: '78643',
  ),
  owners: const [
    OwnerFields(
      name: 'Jane Doe',
      mailingStreet: '1234 County Road 102',
      mailingCity: 'Llano',
      mailingState: 'TX',
      mailingZip: '78643',
    ),
  ],
  accounts: const [],
);

void _useBrightness(WidgetTester tester, Brightness brightness) {
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

void main() {
  group('S04-49 AC1: the hint in the helper-text color', () {
    for (final brightness in Brightness.values) {
      testWidgets('S04-49 AC1: under a disabled box, "$_hintText" is drawn in '
          'onSurfaceVariant, not the disabled color, at 4.5:1 or more against '
          'the card (${brightness.name}); the box and its label still show '
          'as disabled', (tester) async {
        _useBrightness(tester, brightness);
        useScreenSize(tester, height: 2600);
        final app = TestApp();
        await openAdd(tester, app);
        await tapVisible(tester, find.text('Add owner'));
        expect(_tile(tester, 0).enabled, isFalse);
        expect(_tile(tester, 0).value, isFalse);

        final scheme = Theme.of(tester.element(_boxes.first)).colorScheme;
        expect(scheme.brightness, brightness);
        final hint = _colorOf(tester, _hintText);
        expect(hint, scheme.onSurfaceVariant);
        expect(hint.a, 1.0);
        final card = _cardColor(tester);
        final ratio = _contrast(hint, card);
        expect(ratio, greaterThanOrEqualTo(4.5), reason: 'ratio $ratio');

        // The label keeps the disabled color (translucent onSurface), and
        // the box's checkbox is disabled.
        final label = _colorOf(tester, _boxText);
        expect(label.a, lessThan(0.5), reason: 'the disabled color');
        expect(label, isNot(hint));
        expect(
          tester
              .widget<Checkbox>(
                find.descendant(
                  of: _boxes.first,
                  matching: find.byType(Checkbox),
                ),
              )
              .onChanged,
          isNull,
        );
      });
    }
  });

  group('S04-49 AC2: one node for a screen reader, and the checked box', () {
    testWidgets('S04-49 AC2: a screen reader hears one node with the label, '
        'the hint, unchecked and disabled, and a double tap changes '
        'nothing', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      await openAdd(tester, app);
      await tapVisible(tester, find.text('Add owner'));

      final handle = tester.ensureSemantics();
      try {
        final SemanticsNode node = tester.getSemantics(_boxes.first);
        expect(node.label, contains(_boxText));
        expect(node.label, contains(_hintText));
        expect(
          node,
          isSemantics(
            hasEnabledState: true,
            isEnabled: false,
            hasCheckedState: true,
            isChecked: false,
            hasTapAction: false,
          ),
        );
        // The label and the hint are that one node, not nodes of their own.
        for (final text in [_boxText, _hintText]) {
          expect(
            tester.getSemantics(
              find.descendant(of: _boxes.first, matching: find.text(text)),
            ),
            same(node),
            reason: text,
          );
        }
      } finally {
        handle.dispose();
      }

      // A double tap (two taps) changes nothing.
      await tester.tap(_boxes.first);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(_boxes.first);
      await tester.pumpAndSettle();
      expect(_tile(tester, 0).value, isFalse);
      expect(_tile(tester, 0).enabled, isFalse);
      expect(textIn(tester, 'Street or PO box'), '');
    });

    for (final brightness in Brightness.values) {
      testWidgets('S04-49 AC2: checked over an empty physical address, the '
          'hint shows as built (S04-44\'s reading 1) in the same color '
          '(${brightness.name})', (tester) async {
        _useBrightness(tester, brightness);
        useScreenSize(tester, height: 2600);
        final app = TestApp();
        final property = await _seedAtRanch(app);
        await openEdit(tester, app, property);
        expect(_tile(tester, 0).value, isTrue);
        expect(find.text(_hintText), findsNothing);
        await typeIn(tester, 'Street address', '');
        await typeIn(tester, 'City', '');
        await typeIn(tester, 'ZIP', '');
        expect(_tile(tester, 0).value, isTrue);
        expect(_tile(tester, 0).enabled, isTrue);
        expect(
          find.descendant(of: _boxes.first, matching: find.text(_hintText)),
          findsOneWidget,
        );
        final scheme = Theme.of(tester.element(_boxes.first)).colorScheme;
        final hint = _colorOf(tester, _hintText);
        expect(hint, scheme.onSurfaceVariant);
        expect(_contrast(hint, _cardColor(tester)), greaterThanOrEqualTo(4.5));
      });
    }
  });

  group("S04-49 AC4: the guard row's shows is the owner card's box", () {
    final row = barSurfaces.singleWhere((s) => s.name == _rowName);

    testWidgets('S04-49 AC4: the row opens Edit property and its shows finds '
        'the checked box by its key', (tester) async {
      await GuardView.all.first.apply(tester);
      final world = await GuardWorld.seed();
      await row.open!(tester, world);
      expect(row.shows, findsOneWidget);
      expect(
        tester.widget<CheckboxListTile>(row.shows!).key,
        const ValueKey('owner-at-property'),
      );
      expect(tester.widget<CheckboxListTile>(row.shows!).value, isTrue);
    });

    testWidgets("S04-49 AC4 (probe): on the plan wizard's activities step, "
        "with its checked tiles, the row's shows finds nothing", (
      tester,
    ) async {
      await GuardView.all.first.apply(tester);
      final world = await GuardWorld.seed();
      await editPlanStep(3)(tester, world);
      expect(find.text('Tick each activity your plan includes.'), findsOne);
      // The old finder, any checked CheckboxListTile, finds the step's.
      expect(
        find.byWidgetPredicate(
          (widget) => widget is CheckboxListTile && widget.value == true,
        ),
        findsWidgets,
      );
      expect(row.shows, findsNothing);
    });
  });
}
