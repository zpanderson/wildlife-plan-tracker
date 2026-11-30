// S02-23 AC3 (D02-60) on the Entry screen: an entry restored by Undo after
// a new plan version moved its date shows the version now in effect on it.
import 'package:flutter_test/flutter_test.dart';

import 'entry_screen_test.dart'
    show addEntry, fieldTexts, pumpApp, pushEntry, ranch;

void main() {
  testWidgets(
    'S02-23 AC3: an Aug 15 entry deleted, then version 2 saved from Jul 1, then restored shows "Version 2"',
    (tester) async {
      final (app, property, [brush, _]) = await ranch();
      await addEntry(
        app,
        property,
        practice: brush,
        date: DateTime.utc(2026, 3, 1),
        amount: 5,
      );
      final entry = await addEntry(
        app,
        property,
        practice: brush,
        date: DateTime.utc(2026, 8, 15),
        amount: 10,
      );
      final deletion = (await app.entries.softDelete(entry.id))!;
      final draft = await app.plans.startEdit(property.id);
      await app.plans.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2026, 7),
        changeNote: 'New targets',
      );
      expect(await app.entries.restore(deletion), isTrue);

      await pumpApp(tester, app);
      await pushEntry(tester, entry.id);
      expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 2']);
    },
  );
}
