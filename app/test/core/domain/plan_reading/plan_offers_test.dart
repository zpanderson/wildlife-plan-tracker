// S14-4: a read plan beside what is entered (core/domain/plan_reading/
// plan_offers.dart), what the wizard says is still the plan's
// (plan_says.dart), and the words for both (plan_reading_texts.dart;
// plan-reading design 6.1; D94, D96). Every answer is invented.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_offers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_says.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../../support/plan_answer_fixtures.dart';
import '../../../support/plan_word_files.dart' show ranchPlan;

const _new = PlanHeld(propertyName: 'Home Ranch');

/// The offers of [filled] beside [held].
PlanOffers offers(Map<String, String> filled, [PlanHeld held = _new]) =>
    PlanOffers(readWord(filled), held);

ValueOffer of(PlanOffers offers, PlanField field) =>
    offers.values.singleWhere((o) => o.read.target == field);

/// The state and note of the one value for [field].
(OfferState, String?) one(PlanOffers offers, PlanField field) {
  final offer = of(offers, field);
  return (offer.state, offer.note);
}

PlanUse useAll(PlanOffers offers) => offers.use(
  PlanChoices(
    values: Set.identity()..addAll([for (final o in offers.values) o.read]),
  ),
);

void main() {
  test('S14-4: with nothing entered, every exact value starts ticked, and '
      'unsure ones and choices start unticked', () {
    final all = offers(ranchPlan);
    expect(
      [
        for (final offer in all.values)
          if (!offer.startsTicked) offer.read.target,
      ],
      // The property has a name already.
      [PlanField.propertyName],
    );
    final start = all.start;
    expect(start.practices.values, [
      'prescribed_burning',
      'brush_management',
      'spotlight_counts',
    ]);
    // "about 60" isn't only a number.
    expect(start.amounts.single.catalogKey, 'prescribed_burning');
    final use = all.use(start);
    expect(use.problems, isEmpty);
    expect(use.missingActivities, isEmpty);
    expect(use.isEmpty, isFalse);
    expect(
      [for (final p in use.added) (p.catalogKey, p.amount?.value)],
      [
        ('prescribed_burning', 40),
        ('brush_management', null),
        ('spotlight_counts', null),
      ],
    );
    final after = use.after;
    expect((after.startYear, after.endYear), (2027, 2031));
    expect((after.county, after.countyFips), ('Llano County', '48299'));
    expect(after.totalAcres, 500);
    expect(after.targetSpecies, ['Deer', 'Turkey']);
    expect(after.propertyName, 'Home Ranch');
    expect(after.accountNumbers, ['R12345']);
    final owner = after.owners.single;
    expect(
      (
        owner.id,
        owner.name,
        owner.street,
        owner.city,
        owner.state,
        owner.zip,
        owner.phone,
      ),
      (
        null,
        'Pat Sample',
        '12 Example Road',
        'Llano',
        'TX',
        '78643',
        '325-555-0100',
      ),
    );
  });

  test('S14-4: what someone entered is never ticked over: the difference is '
      'shown, and only a tick changes it', () {
    const held = PlanHeld(
      propertyName: 'Home Ranch',
      county: 'Burnet County',
      countyFips: '48053',
      totalAcres: 800,
      wildlifeAcres: 300,
      startYear: 2026,
      targetSpecies: ['Quail', 'deer'],
      preparedByOwner: true,
      activities: [Activity.census],
      legalDescription: 'Abstract 1, Survey 2',
      accountNumbers: ['R 999'],
    );
    final all = offers({...ranchPlan, 'preparer.company': 'Acme'}, held);
    expect(one(all, PlanField.propertyCounty), (
      OfferState.replaces,
      "You have Burnet County. Tick this to use the plan's instead.",
    ));
    expect(one(all, PlanField.propertyTotalAcres).$2, contains('800 acres'));
    expect(one(all, PlanField.planStartYear).$2, contains('You have 2026.'));
    expect(
      one(all, PlanField.planEndYear).$2,
      contains('You have an ongoing plan.'),
    );
    expect(
      one(all, PlanField.planPreparer).$2,
      contains('"I prepared this plan myself"'),
    );
    expect(one(all, PlanField.propertyLegalDescription), (
      OfferState.same,
      OfferNotes.same,
    ));
    expect(one(all, PlanField.accountNumber), (
      OfferState.adds,
      'You already have R 999. Tick this to add it too.',
    ));
    final species = [
      for (final o in all.values)
        if (o.read.target == PlanField.planTargetSpecies) o.state,
    ];
    expect(species, [OfferState.same, OfferState.adds]);
    // Empty beside all that, so still ticked.
    expect(of(all, PlanField.propertyEcoregion).startsTicked, isTrue);

    final after = all.use(all.start).after;
    expect(after.countyFips, '48053');
    expect(after.totalAcres, 800);
    expect((after.startYear, after.endYear), (2026, null));
    expect(after.targetSpecies, ['Quail', 'deer']);
    expect(after.preparedByOwner, isTrue);
    expect(after.activities, [Activity.census]);
    expect(after.accountNumbers, ['R 999']);

    final changed = useAll(all).after;
    expect(changed.countyFips, '48299');
    expect(changed.targetSpecies, ['Quail', 'deer', 'Turkey']);
    expect((changed.preparer, changed.preparedByOwner), ('Acme', false));
    expect(changed.activities, [
      Activity.census,
      Activity.habitatControl,
      Activity.supplementalFood,
    ]);
    expect(changed.accountNumbers, ['R 999', 'R12345']);
  });

  test('S14-4: a county typed before the list, when it is the plan\'s, is '
      'completed; the County leaves the additional counties', () {
    final typed = offers(
      ranchPlan,
      const PlanHeld(
        propertyName: 'A',
        county: 'llano',
        additionalCounties: ['48299', '48053'],
      ),
    );
    expect(one(typed, PlanField.propertyCounty).$1, OfferState.fills);
    expect(typed.use(typed.start).after.additionalCounties, ['48053']);
  });

  group('S14-4: the owner', () {
    const jane = HeldOwner(id: 'o1', name: 'Jane Doe', phone: '555');
    const pat = HeldOwner(id: 'o2', name: 'pat  sample', phone: '555');

    test('S14-4: an owner of that name gets what is empty; another value is '
        'shown', () {
      final all = offers(
        ranchPlan,
        const PlanHeld(propertyName: 'A', owners: [jane, pat]),
      );
      expect(one(all, PlanField.ownerName).$1, OfferState.same);
      expect(one(all, PlanField.ownerMailingCity).$1, OfferState.fills);
      expect(one(all, PlanField.ownerPhone).$1, OfferState.replaces);
      final owners = all.use(all.start).after.owners;
      expect(
        [for (final o in owners) (o.id, o.city, o.phone)],
        [('o1', null, '555'), ('o2', 'Llano', '555')],
      );
    });

    test('S14-4: another name is another owner, added only by a tick, with '
        'what goes with it', () {
      final all = offers(
        ranchPlan,
        const PlanHeld(propertyName: 'A', owners: [jane]),
      );
      expect(one(all, PlanField.ownerName).$1, OfferState.adds);
      expect(one(all, PlanField.ownerPhone), (
        OfferState.adds,
        OfferNotes.withOwner,
      ));
      expect(all.use(all.start).after.owners, [jane]);
      final phone = of(all, PlanField.ownerPhone).read;
      final alone = all.use(PlanChoices()..values.add(phone));
      expect(alone.problems, {phone: OfferNotes.needsOwner});
      final both = all.use(
        PlanChoices()
          ..values.addAll([phone, of(all, PlanField.ownerName).read]),
      );
      expect(both.problems, isEmpty);
      expect(
        [for (final o in both.after.owners) (o.name, o.phone)],
        [('Jane Doe', '555'), ('Pat Sample', '325-555-0100')],
      );
    });

    test('S14-4: with no name on the plan, they are the only owner\'s, or '
        'no one\'s', () {
      const filled = {'part1.phone': '325-555-0100'};
      final only = offers(
        filled,
        const PlanHeld(
          propertyName: 'A',
          owners: [HeldOwner(id: 'o1', name: 'Jane Doe')],
        ),
      );
      expect(only.use(only.start).after.owners.single.phone, '325-555-0100');
      final none = of(offers(filled), PlanField.ownerPhone);
      expect(none.canUse, isFalse);
      expect(none.note, OfferNotes.noOwner);
    });
  });

  test('S14-4: values that don\'t go with what is entered are stopped with '
      'the steps\' own words', () {
    final all = offers(
      ranchPlan,
      const PlanHeld(
        propertyName: 'A',
        totalAcres: 900,
        wildlifeAcres: 700,
        startYear: 2026,
        endYear: 2026,
      ),
    );
    final acres = of(all, PlanField.propertyTotalAcres).read;
    final start = of(all, PlanField.planStartYear).read;
    final use = all.use(PlanChoices()..values.addAll([acres, start]));
    expect(use.problems, {
      acres:
          "You have 700 acres for wildlife. Wildlife acres can't be more "
          'than total acres.',
      start: "End year can't be before the start year",
    });
  });

  group('S14-4: practices', () {
    test('S14-4: chosen under an activity that isn\'t, the activity is asked '
        'for', () {
      // Part V couldn't be read: one of its fields is gone.
      final reading = readAnswers(
        wordAnswers(
          ranchPlan,
          deleted: {
            planForm.fields.firstWhere((f) => f.part == 'part5').number,
          },
        ),
      );
      expect(
        reading.values.where((v) => v.target == PlanField.planActivities),
        isEmpty,
      );
      final all = PlanOffers(reading, _new);
      final use = all.use(all.start);
      expect(use.added, hasLength(3));
      expect(use.missingActivities, [Activity.habitatControl, Activity.census]);
    });

    test('S14-4: one to pick is used only once picked, and not twice', () {
      final all = offers({...ranchPlan, 'food.food_plots.size': '3 acres'});
      final food = all.practices.singleWhere((o) => o.read.choices.length == 2);
      expect(food.startsTicked, isFalse);
      final choices = all.start
        ..practices[food.read] = 'food_plots_cool_season';
      expect(all.use(choices).added.last.catalogKey, 'spotlight_counts');
      expect(
        all.use(choices).added.map((p) => p.catalogKey),
        contains('food_plots_cool_season'),
      );
    });

    test('S14-4: read again, a draft\'s own practices stay as they are, and '
        'nothing is added without a tick', () {
      final all = offers(
        ranchPlan,
        const PlanHeld(
          propertyName: 'A',
          activities: [Activity.habitatControl, Activity.census],
          practices: [
            HeldPractice(
              id: 'p1',
              activity: Activity.habitatControl,
              catalogKey: 'prescribed_burning',
              unit: PracticeUnit.acres,
              targetAmount: 25,
            ),
          ],
        ),
      );
      final use = all.use(all.start);
      expect(use.added, isEmpty);
      expect(use.amounts, isEmpty);
      final burning = all.practices.first;
      expect(burning.isHeld('prescribed_burning'), isTrue);
      expect(burning.amountState('prescribed_burning'), OfferState.replaces);
      final ticked = all.use(all.start..amounts.add(burning.read));
      expect(ticked.added, isEmpty);
      expect(ticked.amounts['p1']?.value, 40);
    });
  });

  group('S14-4: "From your plan"', () {
    final says = PlanSays([readWord(ranchPlan)]);

    test('S14-4: only while the field is what the plan says', () {
      expect(says.value(PlanField.planStartYear, ' 2027 '), isTrue);
      expect(says.value(PlanField.planStartYear, '2028'), isFalse);
      expect(says.value(PlanField.planStartYear, ''), isFalse);
      expect(says.number(PlanField.propertyTotalAcres, 500), isTrue);
      expect(says.number(PlanField.propertyTotalAcres, 501), isFalse);
      const species = PlanField.planTargetSpecies;
      expect(says.list(species, ['turkey', 'Deer']), isTrue);
      expect(says.list(species, ['Deer']), isFalse);
      final (habitat, acres) = (Activity.habitatControl, PracticeUnit.acres);
      expect(says.practice(habitat, 'prescribed_burning', 40, acres), isTrue);
      expect(says.practice(habitat, 'prescribed_burning', 41, acres), isFalse);
      // The plan gives this one no amount the app can use.
      expect(says.practice(habitat, 'brush_management', 7, acres), isTrue);
      expect(says.practice(habitat, 'gully_shaping', null, acres), isFalse);
      expect(says.practice(habitat, null, null, acres), isFalse);
    });

    test('S14-4: with no readable file, never', () {
      const none = PlanSays([]);
      expect(none.value(PlanField.planStartYear, '2027'), isFalse);
      expect(none.list(PlanField.planTargetSpecies, const []), isFalse);
      expect(
        none.practices(Activity.habitatControl, 'prescribed_burning'),
        isEmpty,
      );
    });
  });

  group('S14-4: the words', () {
    test('S14-4: the line under each file', () {
      expect(
        readingLine(readWord({'part2.total_acreage': '5'})),
        "TPWD's plan form: 1 answer found",
      );
      expect(readingLine(readWord({})), contains('no answers found'));
      final lost = readAnswers(
        foundAnswers(
          PlanReadBy.pdf,
          const {},
          loose: const [PlanLooseText('500')],
        ),
      );
      expect(readingLine(lost), contains("answers couldn't be read"));
      String line(PlanReadOutcome outcome) =>
          readingLine(PlanReading.notRead(outcome));
      expect(
        line(PlanReadOutcome.otherForm),
        "This isn't TPWD's plan form, so the app can't read it. It's kept "
        'with your plan.',
      );
      expect(
        line(PlanReadOutcome.unreadable),
        "This file couldn't be read. It may be damaged or need a password. "
        "It's kept with your plan.",
      );
      const notYet =
          "This kind of file can't be read yet. It's kept with your plan.";
      expect(readingLine(null), notYet);
      expect(line(PlanReadOutcome.otherKind), notYet);
      expect(line(PlanReadOutcome.scan), 'A scan');
    });

    test('S14-8: a scan\'s pages that weren\'t read: which, and what to '
        'do', () {
      String line(PlanReadOutcome outcome, List<PlanPageProblem?> pages) =>
          readingLine(
            PlanReading.notRead(
              outcome,
              pagesNotRead: [
                for (final (i, problem) in pages.indexed)
                  if (problem != null)
                    (
                      page: i + 1,
                      of: pages.length,
                      problem: problem,
                      photo: null,
                    ),
              ],
            ),
          );
      const unclear = PlanPageProblem.unclear;
      expect(
        line(PlanReadOutcome.unclear, [null, null, unclear]),
        'Page 3 is too unclear to read. Retake it flat, in good light, '
        'filling the frame.',
      );
      expect(
        line(PlanReadOutcome.unclear, [
          unclear,
          PlanPageProblem.notTheForm,
          unclear,
          PlanPageProblem.failed,
        ]),
        'Pages 1 and 3 are too unclear to read. Retake them flat, in good '
        'light, filling the frame.\n'
        "Page 2 doesn't look like TPWD's plan form, so it wasn't read.\n"
        "Page 4 couldn't be read.",
      );
      expect(
        line(PlanReadOutcome.unclear, [PlanPageProblem.turned]),
        "This page couldn't be read. If it's a page of TPWD's plan form, turn "
        'it the right way up and add it again.',
      );
      expect(
        line(PlanReadOutcome.unclear, [null, PlanPageProblem.unsure]),
        "Page 2 couldn't be read. If it's a page of TPWD's plan form, retake "
        'it flat, in good light, filling the frame.',
      );
      // A photo is the plan's page 3 as often as its first.
      expect(
        line(PlanReadOutcome.unclear, [unclear]),
        'This page is too unclear to read. Retake it flat, in good light, '
        'filling the frame.',
      );
      expect(
        line(PlanReadOutcome.otherForm, [PlanPageProblem.notTheForm]),
        "This isn't TPWD's plan form, so the app can't read it. It's kept "
        'with your plan.',
      );
    });

    test('S14-8: the card and About say what Google\'s text recognition '
        'sends (O96, D98)', () {
      const sends =
          "It uses Google's text recognition, which sends Google usage "
          'statistics but never your plan.';
      final kinds = readingKinds(readsPdf: true, readsScan: true);
      expect(
        [for (final kind in kinds) ?kind.note],
        ['Reading happens on your phone. $sends'],
      );
      expect(kinds[2].note, isNotNull);
      expect(readingKinds(readsPdf: true, readsScan: false)[2].note, isNull);
      expect(
        scanReadingParagraph,
        'Reading a scan of your plan happens on your phone. $sends',
      );
    });

    test('S14-4: the card says a kind works only once a reader takes it', () {
      final now = readingKinds(readsPdf: false, readsScan: false);
      expect(now[0].line, startsWith('Works best.'));
      expect(now[1].line, startsWith("Can't be read yet."));
      expect(now[2].line, startsWith("Can't be read yet."));
      final later = readingKinds(readsPdf: true, readsScan: true);
      expect(later[1].line, startsWith('Works for most answers.'));
      expect(later[2].line, startsWith('Basic.'));
      expect(later.map((k) => k.file), now.map((k) => k.file));
    });

    test('S14-4: where an answer is on the form', () {
      String at(String key, String text) {
        final field = planForm.fieldByKey(key)!;
        return writtenOnForm(planForm, field, text);
      }

      expect(
        at('part2.total_acreage', '500'),
        'Your plan says "500" at "Total Acreage" (Part II).',
      );
      expect(at('part3.deer', 'X'), 'Your plan has "X" at "Deer" (Part III).');
      expect(
        at('part2.high_fence.no', 'X'),
        'Your plan has "X" at "Is Acreage under high fence: No" (Part II).',
      );
      expect(
        at('habitat.prescribed_burning.acres', '40'),
        'Your plan says "40" at "Acres to be burned" (Part VIII).',
      );
      expect(
        at('preparer.company', 'Acme'),
        'Your plan says "Acme" at "Company" (page 10).',
      );
    });
  });
}
