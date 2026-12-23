// QA round 1 of Sprint 14: which awkward answers start ticked (S14-3; D96;
// core/domain/plan_reading/plan_proposals.dart). Every answer is invented.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading.dart';

import '../../../support/plan_answer_fixtures.dart';

/// What starts ticked of a plan with [filled] typed in, field by field.
List<(PlanField, String?)> _exact(Map<String, String> filled) => [
  for (final value in readWord(filled).values)
    if (value.certainty == ReadCertainty.exact) (value.target, value.value),
];

void main() {
  test('QA S14-3 D14-1 (as built): words that give no value start ticked as '
      'one', () {
    // Expected of each: shown with "The plan gives no value here.",
    // unticked, as "N/A" and "None" are.
    expect(
      _exact(const {
        'part1.account_number': 'See attached',
        'part1.owner_name': 'see above',
        'part1.mailing_address': 'Same as above',
        'part1.phone': 'no phone',
        'part3.species_of_concern.list': 'None known',
        'part3.other_species.list': 'N/A, none',
        'preparer.company': 'TBD',
      }),
      [
        (PlanField.accountNumber, 'See attached'),
        (PlanField.ownerName, 'see above'),
        (PlanField.ownerMailingStreet, 'Same as above'),
        (PlanField.ownerPhone, 'no phone'),
        (PlanField.planTargetSpecies, 'None known'),
        (PlanField.planTargetSpecies, 'N/A'),
        (PlanField.planTargetSpecies, 'none'),
        (PlanField.planPreparer, 'TBD'),
      ],
    );
    // And one settles which practice an item is.
    final plots = readWord(const {
      'part5.supplemental_food': 'X',
      'food.food_plots.checked': 'X',
      'food.food_plots.cool_season.crops': 'none planned',
    }).practices.single;
    expect(plots.catalogKey, 'food_plots_cool_season');
    expect(plots.certainty, ReadCertainty.exact);
  });
}
