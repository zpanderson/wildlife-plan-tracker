import 'package:material_ui/material_ui.dart';

import '../../../core/domain/map/drawing.dart';
import '../../../core/domain/map/feature_form.dart';
import '../../../core/domain/map/geometry.dart';
import '../../../core/widgets/form_validation.dart';
import '../crosshair.dart';

/// The drawing and shape-editing bars' texts (S03-11).
abstract final class DrawingTexts {
  static const undo = 'Undo';
  static const undoLastPoint = 'Undo last point';
  static const undoLastMove = 'Undo last move';
  static const cancel = 'Cancel';
  static const finish = 'Finish';
  static const save = 'Save';
  static const addPoint = 'Add point';
  static const addMyPosition = 'Add my position';

  /// Cancel, back or a tool change with points drawn (S03-11 AC4, AC5).
  static const discardTitle = 'Discard this drawing?';
  static const keepDrawing = 'Keep drawing';
  static const discard = 'Discard';

  /// Cancel or Back with the shape's points moved (S04-33 AC3), with
  /// `DiscardTexts`' "Keep editing" and "Discard" (`askDiscardChanges`).
  static const discardShapeTitle = 'Discard changes to this shape?';

  /// The shape-editing bar's prompt (S03-11 AC6).
  static const editPrompt = 'Drag a point to move it.';

  static const saveFailed = "The shape couldn't be saved.";
}

/// The height of the bars' main buttons, as the crosshair bar's (map design
/// 3.4: "Add point" is 56 dp).
const drawingButtonHeight = crosshairButtonHeight;

/// The bar under the map while a line, an area or the boundary is drawn
/// (S03-11 AC1 to AC5, S03-12 AC1): the prompt; the acreage or length so
/// far, the last GPS point's accuracy and the bar's error; for an area, the
/// tool; "Undo", "Add my position" and "Add point"; then "Cancel" and
/// "Finish", which stay in view while the rest scrolls.
class DrawingBar extends StatelessWidget {
  const DrawingBar({
    super.key,
    required this.drawing,
    required this.onUndo,
    required this.onCancel,
    required this.onFinish,
    required this.onAddPoint,
    required this.onAddMyPosition,
    required this.onTool,
    this.accuracyMeters,
    this.locating = false,
    this.note,
  });

  final Drawing drawing;

  /// A line over the prompt, such as the one for no signal (S15-1). It
  /// gives its room to the bar's error.
  final String? note;

  /// The accuracy of the last point added from a GPS fix, in meters.
  final double? accuracyMeters;

  /// A position is being found: "Add my position" waits.
  final bool locating;

  final VoidCallback onUndo;
  final VoidCallback onCancel;
  final VoidCallback onFinish;
  final VoidCallback onAddPoint;
  final VoidCallback onAddMyPosition;
  final ValueChanged<DrawingTool> onTool;

  @override
  Widget build(BuildContext context) {
    final drawing = this.drawing;
    final measure = switch (drawing.target.closed) {
      true when drawing.shape.length >= 3 => acresLabel(drawing.acres),
      false when drawing.meters != null => lengthLabel(drawing.meters!),
      _ => null,
    };
    return _Bar(
      key: const ValueKey('drawing-bar'),
      note: drawing.error == null ? note : null,
      prompt: drawing.prompt,
      measure: measure,
      // None for an accuracy too large to show (S04-37 AC4).
      accuracy: accuracyLabel(accuracyMeters),
      // Drawing's own wording: nothing is saved here (S04-30 AC4).
      warning: drawingRoughPositionWarning(accuracyMeters),
      error: drawing.error,
      tools: drawing.target.closed
          ? SegmentedButton<DrawingTool>(
              key: const ValueKey('drawing-tool'),
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(minimumSize: const Size(0, 48)),
              segments: [
                for (final tool in DrawingTool.values)
                  ButtonSegment(value: tool, label: Text(tool.label)),
              ],
              selected: {drawing.tool},
              onSelectionChanged: (tools) => onTool(tools.single),
            )
          : null,
      actions: [
        Tooltip(
          message: DrawingTexts.undoLastPoint,
          child: OutlinedButton.icon(
            key: const ValueKey('drawing-undo'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: drawing.canUndo ? onUndo : null,
            icon: const Icon(Icons.undo),
            label: const Text(DrawingTexts.undo),
          ),
        ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: locating ? null : onAddMyPosition,
          icon: const Icon(Icons.person_pin_circle_outlined),
          label: const Text(DrawingTexts.addMyPosition),
        ),
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, drawingButtonHeight),
          ),
          onPressed: onAddPoint,
          icon: const Icon(Icons.add),
          label: const Text(DrawingTexts.addPoint),
        ),
      ],
      cancel: DrawingTexts.cancel,
      onCancel: onCancel,
      done: DrawingTexts.finish,
      onDone: drawing.canFinish ? onFinish : null,
    );
  }
}

/// The bar under the map while a line's or an area's points are moved
/// (S03-11 AC6): the prompt, the acreage or length as it moves, the
/// crossing or Save's error, "Undo" (the last move), then "Cancel" and
/// "Save".
class ShapeEditBar extends StatelessWidget {
  const ShapeEditBar({
    super.key,
    required this.edit,
    required this.onUndo,
    required this.onCancel,
    required this.onSave,
    this.saving = false,
  });

  final ShapeEdit edit;
  final VoidCallback onUndo;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  /// Save is running: it waits.
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final edit = this.edit;
    return _Bar(
      key: const ValueKey('shape-edit-bar'),
      prompt: DrawingTexts.editPrompt,
      measure: edit.closed
          ? acresLabel(edit.acres)
          : lengthLabel(edit.meters ?? 0),
      error: edit.error,
      actions: [
        Tooltip(
          message: DrawingTexts.undoLastMove,
          child: OutlinedButton.icon(
            key: const ValueKey('shape-edit-undo'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: edit.canUndo ? onUndo : null,
            icon: const Icon(Icons.undo),
            label: const Text(DrawingTexts.undo),
          ),
        ),
      ],
      cancel: DrawingTexts.cancel,
      onCancel: onCancel,
      done: DrawingTexts.save,
      onDone: saving ? null : onSave,
    );
  }
}

/// The bars' shared layout: everything but the last row scrolls when larger
/// text makes it too tall, and "Cancel" with the bar's main button stays in
/// view at the bottom. The map screen's cap limits the scrolling part
/// ([ToolBarText]), never the last row (D47, S05-30).
class _Bar extends StatelessWidget {
  const _Bar({
    super.key,
    required this.prompt,
    required this.actions,
    required this.cancel,
    required this.onCancel,
    required this.done,
    required this.onDone,
    this.note,
    this.measure,
    this.accuracy,
    this.warning,
    this.error,
    this.tools,
  });

  final String? note;
  final String prompt;
  final String? measure;
  final String? accuracy;
  final String? warning;
  final String? error;
  final Widget? tools;
  final List<Widget> actions;
  final String cancel;
  final VoidCallback onCancel;
  final String done;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final note = this.note;
    final measure = this.measure;
    final accuracy = this.accuracy;
    final warning = this.warning;
    final error = this.error;
    final tools = this.tools;
    const buttonSize = Size(0, drawingButtonHeight);
    return Material(
      color: scheme.surfaceContainer,
      elevation: 3,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: ToolBarText(
                  child: SingleChildScrollView(
                    primary: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (note != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              note,
                              key: const ValueKey('drawing-note'),
                              style: secondary,
                            ),
                          ),
                        Text(
                          prompt,
                          key: const ValueKey('drawing-prompt'),
                          style: theme.textTheme.bodyLarge,
                        ),
                        if (measure != null)
                          Text(
                            measure,
                            key: const ValueKey('drawing-measure'),
                            style: theme.textTheme.titleMedium,
                          ),
                        if (accuracy != null)
                          Text(
                            accuracy,
                            key: const ValueKey('drawing-accuracy'),
                            style: secondary,
                          ),
                        if (warning != null) FieldWarning(warning),
                        if (error != null) _ErrorLine(error),
                        if (tools != null) ...[
                          const SizedBox(height: 8),
                          tools,
                        ],
                        const SizedBox(height: 8),
                        Wrap(spacing: 8, runSpacing: 8, children: actions),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: buttonSize),
                      onPressed: onCancel,
                      child: Text(cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(minimumSize: buttonSize),
                      onPressed: onDone,
                      child: Text(done),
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

/// The bar's error: a data validation that blocks Finish or Save (O12),
/// in the theme's error colors.
class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey('drawing-error'),
        margin: const EdgeInsets.only(top: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: 18, color: scheme.onErrorContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: scheme.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
