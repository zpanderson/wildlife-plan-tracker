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
  /// bring their own padding, and are short enough to be built whole, so that
  /// any part can be brought into view.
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
              ? CustomScrollView(
                  scrollCacheExtent: const ScrollCacheExtent.pixels(100000),
                  slivers: slivers,
                )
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
