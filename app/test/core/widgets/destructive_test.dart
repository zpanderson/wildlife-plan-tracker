// S08-7 (ux-review.md E3): a destructive dialog's verb is in the theme's
// error color, so it doesn't look like "Cancel" or "Keep editing".
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_labels.dart';
import 'package:wildlife_plan_tracker/core/widgets/discard_edit.dart';
import 'package:wildlife_plan_tracker/core/widgets/discard_guard.dart';

Future<void> _open(
  WidgetTester tester,
  ThemeData theme,
  Future<Object?> Function(BuildContext context) ask,
) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ask(context),
              child: const Text('Ask'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Ask'));
  await tester.pumpAndSettle();
}

Color? _colorIn(WidgetTester tester, String label) => tester
    .renderObject<RenderParagraph>(
      find.descendant(of: find.byType(AlertDialog), matching: find.text(label)),
    )
    .text
    .style
    ?.color;

void main() {
  for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
    testWidgets(
      'S08-7 E3 ($name): "Discard changes?" shows "Discard" in the error '
      'color and "Keep editing" not',
      (tester) async {
        await _open(tester, theme, askDiscardChanges);
        expect(_colorIn(tester, DiscardTexts.discard), theme.colorScheme.error);
        expect(
          _colorIn(tester, DiscardTexts.keepEditing),
          isNot(theme.colorScheme.error),
        );
      },
    );

    testWidgets(
      'S08-7 E3 ($name): "Discard this edit?" shows "Discard" in the error '
      'color and "Keep draft" not',
      (tester) async {
        await _open(tester, theme, askDiscardUnchangedEdit);
        expect(_colorIn(tester, discardLabel), theme.colorScheme.error);
        expect(
          _colorIn(tester, keepDraftLabel),
          isNot(theme.colorScheme.error),
        );
      },
    );
  }
}
