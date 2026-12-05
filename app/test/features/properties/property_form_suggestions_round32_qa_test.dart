// QA round 32 (v0.4.0): the developer's reading 3 for D04-19, on Edit
// property. Save closes the form's address suggesters before its write
// (S04-3 AC6); when the write is refused (S04-34 AC9) the form stays open
// with its values, but its suggesters stay closed, as observation 129's
// were before D04-19's `reopen()` (observation 137).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/features/properties/property_texts.dart'
    show propertySaveFailedMessage;

import '../../support/form_discard_helpers.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';
import 'property_form_discard_test.dart' show fullProperty, openFullEdit;

/// Types [text] into the physical address's street and lets the pause
/// pass.
Future<void> _streetAndPause(WidgetTester tester, String text) async {
  await typeIn(tester, 'Street address', text);
  await tester.pump(lookupPause);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('QA observation 137 (as built): after a refused Save, Edit '
      'property stays open with its values, but an edit of its address asks '
      'no lookup until the form is opened again', (tester) async {
    final app = TestApp()..addressLookup.available = true;
    final property = await fullProperty(app);
    await openFullEdit(tester, app, property);

    await _streetAndPause(tester, '1234 County Road 103');
    expect(app.addressLookup.requests, hasLength(1), reason: 'it suggests');

    await refuseWrites(app.db, 'properties');
    final errors = await tapCatchingErrors(
      tester,
      find.widgetWithText(TextButton, 'Save'),
    );
    expect(errors, isEmpty);
    expect(find.text(propertySaveFailedMessage), findsOneWidget);
    expect(textIn(tester, 'Street address'), '1234 County Road 103');

    await _streetAndPause(tester, '1234 County Road 104');
    await tester.pump(lookupPause * 3);
    expect(app.addressLookup.requests, hasLength(1), reason: 'closed');
    expect(tester.takeException(), isNull);
  });
}
