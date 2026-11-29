/// The guided import's five steps (S01-8, S01-9).
library;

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

/// "Step 3 of 5".
String stepOfTotal(int step) => 'Step $step of $importStepCount';

/// "Step 3 of 5: Activities".
String stepHeading(int step) =>
    '${stepOfTotal(step)}: ${importStepTitles[step - 1]}';
