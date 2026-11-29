// S02-9 AC5: "Prepared by" as shown.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';

void main() {
  test(
    'S02-9 AC5: ticked, the owners with "(landowner)" or "(landowners)"',
    () {
      String? label(List<String> owners) => preparerLabel(
        preparedByOwner: true,
        preparer: 'Ignored',
        owners: owners,
      );
      expect(label(['Jane Doe']), 'Jane Doe (landowner)');
      expect(
        label(['Jane Doe', 'John Doe']),
        'Jane Doe and John Doe (landowners)',
      );
      expect(label(['A', 'B', 'C']), 'A, B and C (landowners)');
      expect(label(['A', 'B', 'C', 'D']), 'A, B, C and 1 more (landowners)');
      expect(
        label(['A', 'B', 'C', 'D', 'E']),
        'A, B, C and 2 more (landowners)',
      );
      expect(label([]), 'The landowner');
      expect(label(['  ', '']), 'The landowner');
    },
  );

  test('S02-9 AC5: not ticked, the preparer text, or null with none', () {
    expect(
      preparerLabel(preparedByOwner: false, preparer: 'TPWD biologist'),
      'TPWD biologist',
    );
    expect(preparerLabel(preparedByOwner: false, preparer: '  Pat  '), 'Pat');
    expect(
      preparerLabel(
        preparedByOwner: false,
        preparer: null,
        owners: ['Jane Doe'],
      ),
      isNull,
    );
    expect(preparerLabel(preparedByOwner: false, preparer: '  '), isNull);
  });

  test('S02-9: capped lists follow the shared labels', () {
    expect(cappedList([]), '');
    expect(cappedList(['A']), 'A');
    expect(cappedList(['A', 'B']), 'A and B');
    expect(cappedList(['A', 'B', 'C']), 'A, B and C');
    expect(cappedList(['A', 'B', 'C', 'D', 'E']), 'A, B, C and 2 more');
    expect(
      noOwnersHelper,
      "Add the owners' names in Edit property to show them here.",
    );
  });
}
