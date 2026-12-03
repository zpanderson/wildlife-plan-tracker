// QA, Sprint 3 round 6b: S03-31 AC11 to AC13 probes on the wizard's
// Property step: the hidden fields' advice in the form's order, and
// the 100-character limit counted in user-perceived characters.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';

import '../../support/test_app.dart';
import 'property_step_stored_values_test.dart'
    show advice, appAtPropertyStep, openStep;

Finder get _next => find.widgetWithText(FilledButton, 'Next');

void main() {
  // Since S03-29 (AC3) owners and account numbers are rows the step neither
  // shows nor saves: no advice for them. S03-29's new fields, which the step
  // doesn't show either, get it instead.
  testWidgets('QA S03-31 AC11 (S03-29 AC3): a stored long name, street '
      'address and high fence note show three pieces of advice, in the form\'s '
      'order (Name, Street address, High fence note); a bad account number and '
      'a repeated owner show none; Next saves, keeping them all', (
    tester,
  ) async {
    final (app, property) = await appAtPropertyStep(
      PropertyFields(
        name: '🦌' * 101,
        totalAcres: 100,
        addressStreet: 'S' * 201,
        highFenceNote: 'H' * 501,
      ),
      accountNumbers: const ['R#1', 'R2'],
      owners: const ['Jane Doe', 'jane  doe'],
    );
    await openStep(tester, app);
    expect(advice('name'), findsOneWidget);
    expect(advice('addressStreet'), findsOneWidget);
    expect(advice('highFenceNote'), findsOneWidget);
    expect(advice('accountNumbers'), findsNothing);
    expect(advice('owners'), findsNothing);
    expect(
      find.text(
        'High fence note: Use 500 characters or fewer. This step keeps it as '
        'it is. Fix it in Edit property.',
      ),
      findsOneWidget,
    );
    final name = tester.getRect(advice('name'));
    final street = tester.getRect(advice('addressStreet'));
    final fence = tester.getRect(advice('highFenceNote'));
    expect(street.top, greaterThan(name.bottom - 1));
    expect(fence.top, greaterThan(street.bottom - 1));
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
    expect(saved.addressStreet, 'S' * 201);
    expect(saved.highFenceNote, 'H' * 501);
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
