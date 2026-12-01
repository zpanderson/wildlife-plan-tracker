// QA, Sprint 3 round 6b: S03-31 AC11 to AC13 probes on the wizard's
// Property step: all three hidden fields' advice in the form's order, and
// the 100-character limit counted in user-perceived characters.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';

import '../../support/test_app.dart';
import 'property_step_stored_values_test.dart'
    show advice, appAtPropertyStep, openStep;

Finder get _next => find.widgetWithText(FilledButton, 'Next');

void main() {
  testWidgets('QA S03-31 AC11: a stored long name, bad account number and '
      'repeated owner show three pieces of advice, in the form\'s order (Name, '
      'Appraisal account numbers, Owners), and Next saves, keeping all three', (
    tester,
  ) async {
    final (app, property) = await appAtPropertyStep(
      PropertyFields(
        name: '🦌' * 101,
        totalAcres: 100,
        accountNumbers: const ['R#1', 'R2'],
        owners: const ['Jane Doe', 'jane  doe'],
      ),
    );
    await openStep(tester, app);
    expect(advice('name'), findsOneWidget);
    expect(advice('accountNumbers'), findsOneWidget);
    expect(advice('owners'), findsOneWidget);
    expect(
      find.text(
        'Owners: This owner is already listed. This step keeps it as it is. '
        'Fix it in Edit property.',
      ),
      findsOneWidget,
    );
    final name = tester.getRect(advice('name'));
    final accounts = tester.getRect(advice('accountNumbers'));
    final owners = tester.getRect(advice('owners'));
    expect(accounts.top, greaterThan(name.bottom - 1));
    expect(owners.top, greaterThan(accounts.bottom - 1));
    expect(advice('totalAcres'), findsNothing);

    await tester.enterText(field('Total acres'), '150');
    await tester.pumpAndSettle();
    await tapVisible(tester, _next);
    expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
    final saved = (await app.properties.getById(property.id))!;
    expect(saved.totalAcres, 150);
    expect(saved.name, '🦌' * 101);
    expect(saved.accountNumbers, ['R#1', 'R2']);
    expect(saved.owners, ['Jane Doe', 'jane  doe']);
  });

  testWidgets('QA S03-31 AC11: a name of exactly 100 user-perceived '
      'characters (emoji) is valid and shows no advice', (tester) async {
    final (app, _) = await appAtPropertyStep(
      PropertyFields(name: '🦌' * 100, totalAcres: 100),
    );
    await openStep(tester, app);
    expect(advice('name'), findsNothing);
  });
}
