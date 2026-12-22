import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';

/// A section of a screen in a card (S08-2; ux-review.md 3.4): outlined
/// with 12 dp corners (the theme's card: white in light mode, Q286), 16 dp
/// inside, an optional [title] in the section style with one optional
/// [action] at its end, then [children] top to bottom.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.title,
    this.action,
    required this.children,
    this.margin = EdgeInsets.zero,
    this.padding = const EdgeInsets.all(AppSpace.cardPadding),
    this.outlined = true,
  });

  /// The heading, e.g. "Photos" or "Weather".
  final String? title;

  /// One trailing action beside the heading, e.g. an "Edit" text button.
  final Widget? action;

  final List<Widget> children;

  /// Space around the card; none by default, so a list decides the gaps
  /// ([AppSpace.betweenCards]).
  final EdgeInsetsGeometry margin;

  /// Space inside the card; [AppSpace.cardPadding] by default. A form of
  /// cards may narrow it so its fields keep their width (S09-4).
  final EdgeInsetsGeometry padding;

  /// Whether it is drawn as a card. A form of fields doesn't: their own
  /// outlines inside the card's would look doubled (S09-4, QA Sprint 9
  /// round 1); the section keeps its heading and spacing.
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = this.title;
    final action = this.action;
    final body = Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null || action != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s),
              child: Row(
                children: [
                  Expanded(
                    child: title == null
                        ? const SizedBox.shrink()
                        : Semantics(
                            header: true,
                            child: Text(title, style: theme.sectionText),
                          ),
                  ),
                  ?action,
                ],
              ),
            ),
          ...children,
        ],
      ),
    );
    if (!outlined) return Padding(padding: margin, child: body);
    return Card(
      margin: margin,
      // Its rows are the screen's, for screen readers and for what a
      // scroll view cuts at its edge (S09-3).
      semanticContainer: false,
      child: body,
    );
  }
}
