/// The texts of the Plan screen and the "Edit plan" wizard (S02-13), and
/// the small rules behind them. Pure Dart, so they are unit tested.
library;

import 'formatting.dart';
import 'plan_rules.dart';

/// Home's overflow menu item that opens the Plan screen.
const viewPlanLabel = 'View plan';

/// The Plan screen's AppBar title.
const planScreenTitle = 'Plan';

/// The Plan screen's button, and the edit wizard's AppBar title.
const editPlanLabel = 'Edit plan';

/// Shown on the Plan screen when the property has no saved plan.
const noSavedPlanMessage =
    'This property has no saved plan yet. Import your plan from Home.';

/// Shown on the Plan screen when the plan can't be read.
const planLoadFailedMessage = "Your plan couldn't be loaded.";

/// Shown by the edit wizard when the property has no saved plan to edit.
const noPlanToEditMessage = 'There is no saved plan to edit for this property.';

/// Shown by the practice editor when the edit it belongs to was saved or
/// discarded meanwhile.
const editNoLongerOpenMessage = 'These plan changes are no longer open.';

/// The Plan screen's rows (S02-13 AC1), as on Review (S01-9 AC13).
const planYearsLabel = 'Plan years';
const targetSpeciesLabel = 'Target species';
const preparedByLabel = 'Prepared by';
const planDocumentRowLabel = 'Plan document';

/// Opens the plan's only file.
const openFileLabel = 'Open';

/// Opens the "Plan files" sheet when the plan has two or more files.
const viewFilesLabel = 'View files';

/// The Plan screen's card while an edit draft exists (S02-13 AC6).
const unsavedChangesTitle = 'Unsaved plan changes';

/// Reopens the edit wizard at its saved step (S02-13 AC6).
const continueEditingLabel = 'Continue editing';

/// Discards the edit draft (S02-13 AC6, AC12).
const discardChangesLabel = 'Discard changes';

/// The edit wizard's Review button (S02-13 AC3, AC7).
const saveChangesLabel = 'Save changes';

/// The snackbar after an edit is saved in place (S02-13 AC7).
const planUpdatedMessage = 'Plan updated';

/// The snackbar after an edit is saved as version [number] (S02-13 AC9),
/// the same text as the import's "Plan saved as version 1".
String planSavedAsVersionMessage(int number) => 'Plan saved as version $number';

/// "Version 2".
String versionLabel(int number) => 'Version $number';

/// When a saved version is in effect, read on [today] (a local date-only
/// value): "In effect from Jan 1, 2026" once it has started, else "Takes
/// effect Jan 1, 2027" (S02-13 AC2).
String versionEffectLabel(DateTime effectiveFrom, DateTime today) {
  final from = dateOnly(effectiveFrom);
  return from.isAfter(dateOnly(today))
      ? 'Takes effect ${formatDate(from)}'
      : 'In effect from ${formatDate(from)}';
}

/// "What changed: Dropped burning" (S02-13 AC2).
String changeNoteLabel(String note) => 'What changed: $note';

/// The number a new version gets: the highest saved number plus one, or 1
/// with none (S02-13 AC8, the foundations review).
int nextSavedVersionNumber(Iterable<int> savedNumbers) =>
    savedNumbers.fold(0, (a, b) => a > b ? a : b) + 1;

/// The new-version dialog's title: "Save as version 2" (S02-13 AC8).
String saveAsVersionTitle(int number) => 'Save as version $number';

/// The new-version dialog's text (S02-13 AC8).
String newVersionExplanation(int baseNumber) =>
    'Work is already logged under version $baseNumber, so your changes are '
    'saved as a new version.';

/// The new-version dialog's date field (S02-13 AC8).
const takesEffectLabel = 'Takes effect';

/// The new-version dialog's note field (S02-13 AC8).
const whatChangedLabel = 'What changed';

/// The new-version dialog's save button (S02-13 AC8).
const saveVersionLabel = 'Save version';

/// The title of the dialog that discards an edit (S02-13 AC12).
const discardEditTitle = 'Discard your plan changes?';

/// The text of the dialog that discards an edit, for [attachedCount] files
/// attached during the edit (S02-13 AC12).
String discardEditMessage(int attachedCount) {
  const base =
      'The saved plan stays as it is. Property details you changed, such as '
      'county and acres, are kept. Changes to places are kept for the saved '
      "plan's practices, and places you drew and the boundary stay on the "
      'map.';
  return switch (attachedCount) {
    <= 0 => base,
    1 => '$base The file you attached while editing will be deleted.',
    _ =>
      '$base The $attachedCount files you attached while editing will be '
          'deleted.',
  };
}

/// How many of an edit draft's files were attached during the edit: those
/// the version it is based on doesn't link (S02-13 AC12).
int attachedDuringEdit(
  Iterable<String> draftDocumentIds,
  Iterable<String> baseDocumentIds,
) {
  final base = baseDocumentIds.toSet();
  return draftDocumentIds.toSet().where((id) => !base.contains(id)).length;
}

/// Added to "Delete this practice?" when work is logged for the practice
/// (S02-13 AC13).
const workLoggedKeptMessage = 'Work already logged for it is kept.';

/// Shown for an optional plan field that is empty.
const notSetLabel = 'Not set';

/// The Plan screen's link under its details while any is unset (S09-7,
/// P2): it opens "Edit plan".
const addPlanDetailsLabel = 'Add plan details';

/// A dialog's button that changes nothing.
const cancelLabel = 'Cancel';

/// The button that discards an edit (S02-13 AC12).
const discardLabel = 'Discard';

/// Work logged for no practice of the plan (PLN-11): the heading on Home,
/// the row of "Pick a practice" and its screen's title. Plain words (S08-8
/// L6, 2026-12-21); was "Unplanned work".
const unplannedWorkLabel = "Work that isn't in the plan";

/// The title of the dialog that offers to discard an unchanged edit
/// (S03-30 AC2).
const discardUnchangedEditTitle = 'Discard this edit?';

/// The text of that dialog (S03-30 AC2).
const discardUnchangedEditMessage =
    "You haven't changed the plan. Property details you changed, such as "
    'county and acres, are kept either way. So are places you chose or drew, '
    'and the boundary.';

/// The button of that dialog that keeps the draft for later (S03-30 AC2).
const keepDraftLabel = 'Keep draft';

/// The advice's text when a new version takes effect in a year before its
/// plan years start (S03-30 AC5). With one year affected: "Version 2's plan
/// years start in 2027, so 2026 will have no plan from Jul 1. To keep
/// version 1 for the rest of 2026, choose Jan 1, 2027." With more, the
/// years read "2026 and 2027" or "2025 to 2027", the date "Jul 1, 2026",
/// and the end "To keep version 1 until then, choose Jan 1, 2028."
String noPlanBeforeStartYearMessage({
  required DateTime effectiveFrom,
  required int startYear,
  required int newVersionNumber,
  required int previousVersionNumber,
}) {
  final first = effectiveFrom.year;
  final last = startYear - 1;
  final suggested = formatDate(DateTime.utc(startYear));
  final opening =
      "Version $newVersionNumber's plan years start in $startYear, so";
  if (first == last) {
    return '$opening $first will have no plan from '
        '${formatMonthDay(effectiveFrom)}. To keep version '
        '$previousVersionNumber for the rest of $first, choose $suggested.';
  }
  final years = last - first == 1 ? '$first and $last' : '$first to $last';
  return '$opening $years will have no plan from '
      '${formatDate(effectiveFrom)}. To keep version $previousVersionNumber '
      'until then, choose $suggested.';
}

/// The button under that advice that picks Jan 1 of the start year: "Use
/// Jan 1, 2027" (S03-30 AC6).
String useSuggestedDateLabel(DateTime date) => 'Use ${formatDate(date)}';
