/// The guided import's five steps (S01-8, S01-9), shared by the "Edit plan"
/// wizard (S02-13).
library;

/// Which wizard the steps are in: the guided import of a new plan, or
/// editing the saved plan (S02-13), which renames step 1, saves with "Save
/// changes" and returns to the Plan screen.
enum WizardMode { importPlan, editPlan }

/// How many steps the wizard has.
const importStepCount = 5;

/// Step titles, in order.
const importStepTitles = [
  'Attach plan',
  'Property',
  'Activities',
  'Practices',
  'Review',
];

/// The "Edit plan" wizard's step titles: the import's, with step 1 renamed
/// (S02-13 AC3).
const editStepTitles = [
  'Plan document',
  'Property',
  'Activities',
  'Practices',
  'Review',
];

/// "Step 3 of 5".
String stepOfTotal(int step) => 'Step $step of $importStepCount';

/// "Step 3 of 5: Activities", or "Step 1 of 5: Plan document" in the
/// "Edit plan" wizard.
String stepHeading(int step, {WizardMode mode = WizardMode.importPlan}) {
  final titles = switch (mode) {
    WizardMode.importPlan => importStepTitles,
    WizardMode.editPlan => editStepTitles,
  };
  return '${stepOfTotal(step)}: ${titles[step - 1]}';
}
