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
          // (large text on a small phone, D03-140); the buttons stay whole.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  primary: false,
                  child: Text(prompt, style: theme.textTheme.bodyLarge),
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
