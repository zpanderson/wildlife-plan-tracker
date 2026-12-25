import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/import_steps.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_labels.dart';

void main() {
  group('versionEffectLabel', () {
    final today = DateTime.utc(2026, 11, 29);

    test('S02-13 AC2: a version that has started reads "In effect from"', () {
      expect(
        versionEffectLabel(DateTime.utc(2026, 7, 1), today),
        'In effect from Jul 1, 2026',
      );
      expect(
        versionEffectLabel(DateTime.utc(2026, 1, 1), today),
        'In effect from Jan 1, 2026',
      );
    });

    test('S02-13 AC2: a version starting today is in effect from today', () {
      expect(
        versionEffectLabel(DateTime.utc(2026, 11, 29), today),
        'In effect from Nov 29, 2026',
      );
    });

    test('S02-13 AC2: a later version reads "Takes effect"', () {
      expect(
        versionEffectLabel(DateTime.utc(2027, 1, 1), today),
        'Takes effect Jan 1, 2027',
      );
      expect(
        versionEffectLabel(DateTime.utc(2026, 11, 30), today),
        'Takes effect Nov 30, 2026',
      );
    });

    test('S02-13 AC2: the time of day is ignored', () {
      expect(
        versionEffectLabel(
          DateTime.utc(2026, 11, 29),
          DateTime.utc(2026, 11, 29, 23, 59),
        ),
        'In effect from Nov 29, 2026',
      );
    });
  });

  test('S02-13 AC2: version and change note labels', () {
    expect(versionLabel(2), 'Version 2');
    expect(changeNoteLabel('Dropped burning'), 'What changed: Dropped burning');
  });

  test(
    'S02-13 AC8: the new version gets the highest saved number plus one',
    () {
      expect(nextSavedVersionNumber([1]), 2);
      expect(nextSavedVersionNumber([2, 1, 3]), 4);
      expect(nextSavedVersionNumber(const []), 1);
      expect(saveAsVersionTitle(2), 'Save as version 2');
      expect(
        newVersionExplanation(1),
        'Work is already logged under version 1, so your changes are saved '
        'as a new version.',
      );
    },
  );

  test('S02-13 AC7, AC9: the snackbars', () {
    expect(planUpdatedMessage, 'Plan updated');
    expect(planSavedAsVersionMessage(2), 'Plan saved as version 2');
  });

  group('Discarding an edit (AC12)', () {
    const base =
        'The saved plan stays as it is. Property details you changed, such '
        'as county and acres, are kept. '
        // S15-7 (2026-12-25, D103): what the map keeps.
        "Changes to places are kept for the saved plan's practices, and "
        'places you drew and the boundary stay on the map.';

    test('S02-13 AC12: with no file attached during the edit', () {
      expect(discardEditMessage(0), base);
    });

    test('S02-13 AC12: with one file attached during the edit', () {
      expect(
        discardEditMessage(1),
        '$base The file you attached while editing will be deleted.',
      );
    });

    test('S02-13 AC12: with 3 files attached during the edit', () {
      expect(
        discardEditMessage(3),
        '$base The 3 files you attached while editing will be deleted.',
      );
    });

    test('S02-13 AC12: only files the base version doesn\'t link count as attached', () {
      expect(attachedDuringEdit(['a', 'b'], ['a', 'b']), 0);
      expect(attachedDuringEdit(['b', 'a', 'c'], ['a', 'b']), 1);
      // A file removed during the edit isn't attached.
      expect(attachedDuringEdit(['c', 'd', 'e'], ['a']), 3);
      expect(attachedDuringEdit(const [], ['a']), 0);
    });
  });

  test('S02-13 AC3: the edit wizard\'s steps are the import\'s with step 1 renamed', () {
    expect(
      stepHeading(1, mode: WizardMode.editPlan),
      'Step 1 of 5: Plan document',
    );
    expect(stepHeading(1), 'Step 1 of 5: Attach plan');
    for (var step = 2; step <= 5; step++) {
      expect(stepHeading(step, mode: WizardMode.editPlan), stepHeading(step));
    }
    expect(editStepTitles, [
      'Plan document',
      'Property',
      'Activities',
      'Practices',
      'Review',
    ]);
  });

  test('S02-13 AC13: the practice delete dialog\'s added text', () {
    expect(workLoggedKeptMessage, 'Work already logged for it is kept.');
  });
}
