// S04-43: the checks behind the guard of Android's navigation bar. A
// screen is pumped with a bottom system inset (the bar's height, as
// Flutter reports it when the app is drawn edge to edge), each scroll
// view on it is scrolled to its end, and every control that takes a tap
// or text and shows on screen must lie wholly above the inset; a tap at
// the center of the last one must reach it.
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../features/plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;

/// The guard's screen height, in dp.
const guardScreenHeight = 640.0;

/// The physical pixels per dp the guard pumps at.
const guardPixelRatio = 3.0;

/// How the guard pumps a screen: its width, text scale, theme and bottom
/// system inset (in dp), and, for AC4, a keyboard's height.
class GuardView {
  const GuardView(
    this.label, {
    this.width = 360,
    this.textScale = 1,
    this.brightness = Brightness.light,
    this.inset = 48,
    this.keyboard = 0,
  });

  final String label;
  final double width;
  final double textScale;
  final Brightness brightness;
  final double inset;
  final double keyboard;

  /// The bottom of the area the app may put controls in, in dp.
  double get limit => guardScreenHeight - inset;

  /// AC1: 360 x 640 dp, 1.0x text, light, with 3-button navigation's
  /// 48 dp bar.
  static const phone = GuardView('360 x 640, 1.0x text, light, 48 dp bar');

  /// AC1: 320 x 640 dp with 2.0x text.
  static const narrowLargeText = GuardView(
    '320 x 640, 2.0x text, light, 48 dp bar',
    width: 320,
    textScale: 2,
  );

  /// AC1: the dark theme.
  static const dark = GuardView(
    '360 x 640, 1.0x text, dark, 48 dp bar',
    brightness: Brightness.dark,
  );

  /// AC2: gesture navigation's 24 dp handle.
  static const gesture = GuardView(
    '360 x 640, 1.0x text, light, 24 dp gesture bar',
    inset: 24,
  );

  /// AC1 and AC2's views, in order.
  static const all = [phone, narrowLargeText, dark, gesture];

  /// Sets the test view to this one, with Roboto loaded, and resets it
  /// when the test ends.
  ///
  /// With the keyboard up, Flutter's view padding keeps the bar's height
  /// while its padding is what the keyboard leaves of it: nothing, since
  /// the keyboard covers the bar.
  Future<void> apply(WidgetTester tester) async {
    // Roboto, so text has real widths rather than the test font's squares.
    final fonts = materialFonts();
    if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf in the SDK');
    await tester.runAsync(() => loadRoboto(fonts));
    final view = tester.view;
    view.devicePixelRatio = guardPixelRatio;
    view.physicalSize = Size(
      width * guardPixelRatio,
      guardScreenHeight * guardPixelRatio,
    );
    final bar = inset * guardPixelRatio;
    final covered = keyboard * guardPixelRatio;
    view.viewPadding = FakeViewPadding(bottom: bar);
    view.padding = FakeViewPadding(bottom: math.max(0, bar - covered));
    view.viewInsets = FakeViewPadding(bottom: covered);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }
}

/// A control the guard found: what it is and where it shows, in dp.
class ShownControl {
  ShownControl(this.element, this.rect);

  final Element element;

  /// The part of the control that shows: its box, clipped by the scroll
  /// views it is in.
  final Rect rect;

  RenderObject get renderObject => element.renderObject!;

  @override
  String toString() {
    final texts = <String>[];
    void visit(Element e) {
      final widget = e.widget;
      if (widget is Text) {
        texts.add(widget.data ?? widget.textSpan?.toPlainText() ?? '');
      } else if (widget is Icon) {
        texts.add('icon ${widget.icon?.codePoint.toRadixString(16)}');
      } else if (widget is EditableText) {
        texts.add('text "${widget.controller.text}"');
      }
      if (texts.length < 3) e.visitChildren(visit);
    }

    visit(element);
    final decoration = switch (element.widget) {
      final TextField field => field.decoration?.labelText,
      _ => null,
    };
    return '${element.widget.runtimeType}'
        '${decoration == null ? '' : ' "$decoration"'}'
        '${texts.isEmpty ? '' : ' ${texts.join(' / ')}'}'
        ' at ${_rectText(rect)}';
  }
}

String _rectText(Rect r) =>
    '(${r.left.toStringAsFixed(1)}, ${r.top.toStringAsFixed(1)}) to '
    '(${r.right.toStringAsFixed(1)}, ${r.bottom.toStringAsFixed(1)})';

/// Whether [widget] is a control that takes a tap or text.
bool isControl(Widget widget) => switch (widget) {
  ButtonStyleButton() || IconButton() || FloatingActionButton() => true,
  TextField() => true,
  Checkbox() || Switch() || Slider() => true,
  InkResponse(:final onTap, :final onLongPress, :final onTapDown) =>
    onTap != null || onLongPress != null || onTapDown != null,
  _ => false,
};

/// Whether [element] is on the screen's top surface: its route, and each
/// route its navigator is in, is the current one. A page under a sheet,
/// a dialog or another page isn't.
bool onTopSurface(Element element) {
  BuildContext? context = element;
  while (context != null) {
    final route = ModalRoute.of(context);
    if (route == null) return true;
    if (!route.isCurrent) return false;
    context = route.navigator?.context;
  }
  return true;
}

/// [element]'s box in global dp, clipped by the viewports it is in, or
/// null when nothing of it shows.
Rect? shownRect(Element element, Rect screen) {
  final box = element.renderObject;
  if (box is! RenderBox || !box.hasSize || !box.attached) return null;
  var rect = MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
  RenderObject? parent = box.parent;
  while (parent != null) {
    if (parent is RenderAbstractViewport && parent is RenderBox) {
      final viewport = parent as RenderBox;
      final clip = MatrixUtils.transformRect(
        viewport.getTransformTo(null),
        Offset.zero & viewport.size,
      );
      rect = rect.intersect(clip);
      if (rect.width <= 0.5 || rect.height <= 0.5) return null;
    }
    parent = parent.parent;
  }
  rect = rect.intersect(screen);
  if (rect.width <= 0.5 || rect.height <= 0.5) return null;
  return rect;
}

/// The controls that show on the top surface of [screen] (in dp), from
/// top to bottom.
List<ShownControl> shownControls(Rect screen) {
  final controls = <ShownControl>[];
  final taken = <Element>{};
  for (final element
      in find.byWidgetPredicate(isControl).evaluate().cast<Element>()) {
    // A button and the InkWell inside it are one control: the outer one.
    var inside = false;
    element.visitAncestorElements((ancestor) {
      inside = taken.contains(ancestor);
      return !inside;
    });
    if (inside || !onTopSurface(element)) continue;
    final rect = shownRect(element, screen);
    if (rect == null) continue;
    taken.add(element);
    controls.add(ShownControl(element, rect));
  }
  controls.sort((a, b) => a.rect.bottom.compareTo(b.rect.bottom));
  return controls;
}

/// Scrolls each vertical scroll view that shows to its end, again until
/// none grows (a lazy list builds more rows as it scrolls).
Future<void> scrollAllToEnd(WidgetTester tester) async {
  for (var round = 0; round < 12; round++) {
    var moved = false;
    for (final element in find.byType(Scrollable).evaluate().toList()) {
      if (!element.mounted) continue;
      final state = (element as StatefulElement).state as ScrollableState;
      final position = state.position;
      if (position.axis != Axis.vertical) continue;
      if (!position.hasContentDimensions) continue;
      final end = position.maxScrollExtent;
      if ((position.pixels - end).abs() > 0.5) {
        position.jumpTo(end);
        moved = true;
      }
    }
    await tester.pumpAndSettle();
    if (!moved) return;
  }
}

/// S04-43 AC1's check of the screen as it is, for [view]: scrolled to the
/// end of each scroll view, every control that shows lies wholly above
/// the inset, and a tap at the center of the last one reaches it.
///
/// [surface] names the screen in the failure message. Returns the last
/// control.
Future<ShownControl> expectClearOfBar(
  WidgetTester tester,
  GuardView view, {
  required String surface,
}) async {
  await scrollAllToEnd(tester);
  final controls = shownControls(
    Offset.zero & Size(view.width, guardScreenHeight),
  );
  expect(controls, isNotEmpty, reason: '$surface: no control shows');
  final under = [
    for (final control in controls)
      if (control.rect.bottom > view.limit + 0.01) control,
  ];
  expect(
    under,
    isEmpty,
    reason:
        '$surface (${view.label}): these controls reach below '
        '${view.limit} dp, under the navigation bar',
  );
  final last = controls.last;
  final result = HitTestResult();
  tester.binding.hitTestInView(result, last.rect.center, tester.view.viewId);
  expect(
    result.path.any((entry) => entry.target == last.renderObject),
    isTrue,
    reason:
        '$surface (${view.label}): a tap at the center of $last '
        "doesn't reach it",
  );
  return last;
}
