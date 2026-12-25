import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';

/// The primary action bar (S08-2, L1; ux-review.md 3.4): one filled,
/// full-width button [AppSpace.primaryAction] tall (Save, Build PDF,
/// Next), with an optional [secondary] text button to its left. A [label]
/// too long for the button shrinks to one line rather than overflow;
/// screen readers read it in full.
///
/// [note] is a line above the button that stays in view with it.
///
/// Give it to a Scaffold's `bottomNavigationBar`, so the Scaffold knows
/// it: snack bars ("The entry couldn't be saved.") show above it rather
/// than over Save, and the body ends above it (and loses its bottom
/// padding, so `padAboveSystemBar` in the body adds nothing). It rides
/// above the keyboard, and keeps clear of Android's navigation bar when
/// the keyboard is down.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({
    super.key,
    required this.label,
    required this.onPressed,
    this.buttonKey,
    this.secondary,
    this.note,
  });

  /// The button's word: "Save", or what Save waits for ("Saving photos…").
  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// The key of the [FilledButton], for finding it in tests.
  final Key? buttonKey;

  /// A text button to the left, e.g. "Back" or "Export CSV".
  final Widget? secondary;

  /// What the button would keep, e.g. "6.5 acres chosen." (S15-6).
  final Widget? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = this.secondary;
    // Above the keyboard: the Scaffold lays its bottom bar at the screen's
    // foot, under the keyboard, and leaves the lifting to the bar.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final bar = Material(
      key: const ValueKey('bottom-action-bar'),
      color: theme.colorScheme.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(height: 1),
          if (note case final note?)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screenEdge,
                AppSpace.s,
                AppSpace.screenEdge,
                0,
              ),
              child: note,
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.screenEdge,
                vertical: AppSpace.s,
              ),
              child: Row(
                children: [
                  if (secondary != null) ...[
                    secondary,
                    const SizedBox(width: AppSpace.s),
                  ],
                  Expanded(
                    child: FilledButton(
                      key: buttonKey,
                      onPressed: onPressed,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(
                          AppSpace.primaryAction,
                        ),
                        textStyle: theme.textTheme.labelLarge?.copyWith(
                          fontSize: 16,
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(label, maxLines: 1, softWrap: false),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: bar,
    );
  }
}
