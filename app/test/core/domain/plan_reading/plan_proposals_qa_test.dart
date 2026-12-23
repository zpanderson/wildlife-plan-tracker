// QA round 1 of Sprint 14: which awkward answers start ticked (S14-3; D96;
// core/domain/plan_reading/plan_proposals.dart). Every answer is invented.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_proposals.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading.dart';

import '../../../support/plan_answer_fixtures.dart';

/// What starts ticked of a plan with [filled] typed in, field by field.
List<(PlanField, String?)> _exact(Map<String, String> filled) => [
  for (final value in readWord(filled).values)
    if (value.certainty == ReadCertainty.exact) (value.target, value.value),
];

/// Every value of [filled] with why it doesn't start ticked.
List<(String, String?)> _whys(Map<String, String> filled) => [
  for (final value in readWord(filled).values) (value.asWritten, value.why),
];

void main() {
  test('QA S14-3 D14-1: words that give no value never start ticked, and '
      'say why', () {
    const filled = {
      'part1.account_number': 'See attached',
      'part1.owner_name': 'see above',
      'part1.mailing_address': 'Same as above',
      'part1.phone': 'no phone',
      'part1.tract_name': '(unknown)',
      'part2.legal_description': 'SEE ATTACHED DEED',
      'part3.species_of_concern.list': 'None known',
      'part3.other_species.list': 'N/A, none, Kit fox',
      'preparer.company': 'TBD',
    };
    expect(_exact(filled), [(PlanField.planTargetSpecies, 'Kit fox')]);
    expect(_whys(filled), [
      ('See attached', ReadDoubts.mayNotAnswer),
      ('see above', ReadDoubts.mayNotAnswer),
      ('Same as above', ReadDoubts.mayNotAnswer),
      ('no phone', ReadDoubts.mayNotAnswer),
      ('(unknown)', ReadDoubts.mayNotAnswer),
      ('SEE ATTACHED DEED', ReadDoubts.mayNotAnswer),
      ('None known', ReadDoubts.mayNotAnswer),
      ('N/A', ReadDoubts.saysNothing),
      ('none', ReadDoubts.saysNothing),
      ('Kit fox', null),
      ('TBD', ReadDoubts.mayNotAnswer),
    ]);
    // A name that only begins like one is a name.
    expect(_exact(const {'part1.owner_name': 'Noneman, Pat'}), [
      (PlanField.ownerName, 'Noneman, Pat'),
    ]);
    // Nor does one settle which practice an item is.
    final plots = readWord(const {
      'part5.supplemental_food': 'X',
      'food.food_plots.checked': 'X',
      'food.food_plots.cool_season.crops': 'none planned',
    }).practices.single;
    expect(plots.choices, hasLength(2));
    expect(plots.why, ReadDoubts.pickPractice);
    expect(plots.words.single.text, 'none planned');
    // Beside a season that is named, it is still shown.
    final warm = readWord(const {
      'part5.supplemental_food': 'X',
      'food.food_plots.checked': 'X',
      'food.food_plots.cool_season.crops': 'none planned',
      'food.food_plots.warm_season.crops': 'milo',
    });
    expect(warm.practices.single.catalogKey, 'food_plots_warm_season');
    expect(warm.alsoWritten.single.text, 'none planned');
    // And under an item that isn't ticked, it is no practice.
    final none = readWord(const {
      'habitat.prescribed_burning.burn_date': 'None planned',
    });
    expect(none.practices, isEmpty);
    expect(none.alsoWritten.single.text, 'None planned');
  });

  test('QA S14-3 D14-1, round 2: real answers that look like none still start '
      'ticked', () {
    expect(
      _exact(const {
        'part1.account_number': 'NA12345',
        'part1.owner_name': 'Nathan Seeley',
        'part1.mailing_address': 'N. Main St, Unit 2',
        'part1.city_state_zip': 'Notrees, TX 79759',
        'part1.tract_name': 'Northfork',
        'part2.location': 'Northwest of Notrees 5 miles',
        'part2.legal_description': 'Abstract 1 (see attached deed)',
        'part3.other_species.list': 'Nongame birds, Nighthawk; Seepwillow moth',
        'preparer.company': 'Northfork Wildlife',
      }),
      [
        (PlanField.accountNumber, 'NA12345'),
        (PlanField.ownerName, 'Nathan Seeley'),
        (PlanField.ownerMailingStreet, 'N. Main St, Unit 2'),
        (PlanField.ownerMailingCity, 'Notrees'),
        (PlanField.ownerMailingState, 'TX'),
        (PlanField.ownerMailingZip, '79759'),
        (PlanField.propertyName, 'Northfork'),
        (PlanField.propertyLegalDescription, 'Abstract 1 (see attached deed)'),
        (PlanField.propertyLocationDescription, 'Northwest of Notrees 5 miles'),
        (PlanField.planTargetSpecies, 'Nongame birds'),
        (PlanField.planTargetSpecies, 'Nighthawk'),
        (PlanField.planTargetSpecies, 'Seepwillow moth'),
        (PlanField.planPreparer, 'Northfork Wildlife'),
      ],
    );
  });
}
