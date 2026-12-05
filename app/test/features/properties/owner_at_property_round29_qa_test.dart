// QA round 29 (2026-12-05): S04-49 AC4. The guard row "Edit property with
// an owner card's box checked" finds the owner card's box by its key only
// while it is checked: not the same box unchecked (disabled on a new
// owner card, or enabled on a saved owner whose mailing address is
// elsewhere), and once it is ticked, that box. Made-up names and
// addresses only.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';

import '../../support/property_helpers.dart';
import '../../support/system_bar_surfaces.dart';
import '../../support/test_app.dart';

Finder get _box => find.byKey(const ValueKey('owner-at-property'));

Finder get _shows => barSurfaces
    .singleWhere(
      (s) => s.name == "Edit property with an owner card's box checked",
    )
    .shows!;

void main() {
  group("QA S04-49 AC4 (round 29): the guard row's shows only while the "
      'box is checked', () {
    testWidgets('QA S04-49 AC4: on Add property, a new owner card\'s box '
        '(unchecked and disabled) isn\'t found', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      await openAdd(tester, app);
      await tapVisible(tester, find.text('Add owner'));
      expect(_box, findsOneWidget);
      expect(tester.widget<CheckboxListTile>(_box).value, isFalse);
      expect(_shows, findsNothing);
    });

    testWidgets('QA S04-49 AC4: on Edit property, a saved owner\'s box '
        'unchecked (mailing address elsewhere) isn\'t found; ticked, it is', (
      tester,
    ) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await app.propertyService.save(
        fields: PropertyFields(
          name: 'Home Ranch',
          addressStreet: '1234 County Road 102',
          addressCity: 'Llano',
          addressState: 'TX',
          addressZip: '78643',
        ),
        owners: const [
          OwnerFields(
            name: 'Jane Doe',
            mailingStreet: 'PO Box 55',
            mailingCity: 'Austin',
            mailingState: 'TX',
            mailingZip: '78701',
          ),
        ],
        accounts: const [],
      );
      await openEdit(tester, app, property);
      expect(_box, findsOneWidget);
      final tile = tester.widget<CheckboxListTile>(_box);
      expect(tile.value, isFalse);
      expect(tile.enabled, isNot(false));
      expect(_shows, findsNothing);

      await tapVisible(tester, _box);
      expect(tester.widget<CheckboxListTile>(_box).value, isTrue);
      expect(_shows, findsOneWidget);
      expect(
        tester.widget<CheckboxListTile>(_shows).key,
        const ValueKey('owner-at-property'),
      );
    });
  });
}
