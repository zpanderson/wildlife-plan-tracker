import 'package:material_ui/material_ui.dart';

/// A wizard step: scrolling [content] above a bar of [actions] that stays
/// in view.
class WizardStepBody extends StatelessWidget {
  const WizardStepBody({
    super.key,
    required List<Widget> this.content,
    required this.actions,
  }) : slivers = null;

  /// A step whose scrolling part is [slivers], e.g. a list that can be
  /// reordered by dragging and scrolls while a row is dragged. The slivers
  /// bring their own padding.
  const WizardStepBody.slivers({
    super.key,
    required List<Widget> this.slivers,
    required this.actions,
  }) : content = null;

  final List<Widget>? content;
  final List<Widget>? slivers;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final slivers = this.slivers;
    return Column(
      children: [
        Expanded(
          child: slivers != null
              ? CustomScrollView(slivers: slivers)
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: content!,
                  ),
                ),
        ),
        const Divider(height: 1),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: actions),
          ),
        ),
      ],
    );
  }
}

/// The usual step actions: "Back" (when [onBack] is given) and the primary
/// button on the right.
List<Widget> stepActions({
  VoidCallback? onBack,
  required String primary,
  required VoidCallback? onPrimary,
}) => [
  if (onBack != null) TextButton(onPressed: onBack, child: const Text('Back')),
  const Spacer(),
  FilledButton(onPressed: onPrimary, child: Text(primary)),
];

/// An error line under a step's content, e.g. "Tick at least one activity
/// to continue."
class StepError extends StatelessWidget {
  const StepError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Semantics(
        liveRegion: true,
        child: Text(message, style: TextStyle(color: color)),
      ),
    );
  }
}
