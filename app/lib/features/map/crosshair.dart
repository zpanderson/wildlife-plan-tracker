import 'package:material_ui/material_ui.dart';

/// The crosshair bar's texts (S03-9 AC4).
abstract final class CrosshairTexts {
  static const prompt = 'Move the map to put the crosshair on the spot';
  static const cancel = 'Cancel';
  static const placePoint = 'Place point';
}

/// The height of the bar's buttons (S03-9 AC4; map design 3.4).
const crosshairButtonHeight = 56.0;

/// A crosshair at the centre of the space it is given: put it over the map,
/// outside the surface, so it marks the camera's centre (S03-9 AC4; S03-11
/// reuses it). It takes no touches, so the map pans under it.
class MapCrosshair extends StatelessWidget {
  const MapCrosshair({super.key});

  /// The crosshair's size, in dp.
  static const size = 48.0;

  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: Center(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _CrosshairPainter()),
      ),
    ),
  );
}

/// White lines on a black outline, so the crosshair shows on light and dark
/// imagery, with a gap at the centre so the spot itself stays visible.
class _CrosshairPainter extends CustomPainter {
  const _CrosshairPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final half = size.shortestSide / 2;
    const gap = 6.0;
    final segments = [
      (centre.translate(-half, 0), centre.translate(-gap, 0)),
      (centre.translate(gap, 0), centre.translate(half, 0)),
      (centre.translate(0, -half), centre.translate(0, -gap)),
      (centre.translate(0, gap), centre.translate(0, half)),
    ];
    final outline = Paint()
      ..color = const Color(0xFF000000)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final line = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (final paint in [outline, line]) {
      for (final (from, to) in segments) {
        canvas.drawLine(from, to, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_CrosshairPainter oldDelegate) => false;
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(prompt, style: theme.textTheme.bodyLarge),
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
