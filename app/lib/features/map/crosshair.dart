import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

export '../../core/map/map_crosshair.dart' show MapCrosshair;

/// The crosshair bar's texts (S03-9 AC4).
abstract final class CrosshairTexts {
  static const prompt = 'Move the map to put the crosshair on the spot';
  static const cancel = 'Cancel';
  static const placePoint = 'Place point';
}

/// The height of the bar's buttons (S03-9 AC4; map design 3.4).
const crosshairButtonHeight = 56.0;

/// What the Map tab's body tells the tool's bar under the map (D47, S05-30;
/// `docs/design/map-overlays-small-screens.md` 5.1): the bar is given the
/// whole body, and its cap limits its text, never its buttons. [overCap] is
/// how much of the body lies beyond the cap, so the bar's scrolling text
/// ([ToolBarText]) takes that much less than its column leaves it. The
/// buttons keep the height the layout gives them, so a label that wraps or
/// is translated is counted, and no height for a bar is written down.
class ToolBarCap extends InheritedWidget {
  const ToolBarCap({super.key, required this.overCap, required super.child});

  /// The body's height less the bar's cap, in dp; never under 0.
  final double overCap;

  /// [ToolBarCap.overCap] above [context], or 0 with none (a bar laid out
  /// on its own).
  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ToolBarCap>()?.overCap ?? 0;

  @override
  bool updateShouldNotify(ToolBarCap oldWidget) => oldWidget.overCap != overCap;
}

/// A tool bar's scrolling text (the crosshair's, "Move"'s, the drawing and
/// shape-editing bars'): the height its column leaves it, less
/// [ToolBarCap.overCap], never under 0. So the bar, with its padding, gap
/// and buttons as laid out, ends at its cap when it can, and past that
/// keeps its buttons whole with no text showing (D47; D05-15, D05-16).
class ToolBarText extends StatelessWidget {
  const ToolBarText({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final overCap = ToolBarCap.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: math.max(0.0, constraints.maxHeight - overCap),
        ),
        child: child,
      ),
    );
  }
}

/// The bar under the crosshair: the prompt, "Cancel" and the action
/// ("Place point"; S03-11's "Add point"), each button 56 dp high.
class CrosshairBar extends StatelessWidget {
  const CrosshairBar({
    super.key,
    required this.actionLabel,
    required this.onCancel,
    required this.onAction,
    this.prompt = CrosshairTexts.prompt,
  });

  final String prompt;
  final String actionLabel;
  final VoidCallback onCancel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const buttonSize = Size(0, crosshairButtonHeight);
    return Material(
      key: const ValueKey('crosshair-bar'),
      color: theme.colorScheme.surfaceContainer,
      elevation: 3,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          // The prompt scrolls when the map screen caps the bar's height
          // (large text on a small phone, D03-140); the buttons stay whole,
          // whatever the cap (D47, S05-30).
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: ToolBarText(
                  child: SingleChildScrollView(
                    primary: false,
                    child: Text(prompt, style: theme.textTheme.bodyLarge),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: buttonSize),
                      onPressed: onCancel,
                      child: const Text(CrosshairTexts.cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(minimumSize: buttonSize),
                      onPressed: onAction,
                      child: Text(actionLabel),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
