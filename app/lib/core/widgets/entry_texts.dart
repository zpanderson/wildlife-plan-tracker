/// The texts of the Entry screen and the "Edit entry" form (S02-14).
abstract final class EntryTexts {
  /// The Entry screen's title (AC1).
  static const screenTitle = 'Entry';

  /// The edit form's title (AC3).
  static const editTitle = 'Edit entry';

  /// The AppBar actions' tooltips (AC3, AC10).
  static const editTooltip = 'Edit entry';
  static const deleteTooltip = 'Delete entry';

  /// The field labels (AC1).
  static const amount = 'Amount';
  static const hours = 'Hours worked';
  static const cost = 'Cost';
  // S08-8 L6 (2026-12-21): plain words; was "Performed by".
  static const performedBy = 'Who did it';
  static const notes = 'Notes';
  static const planVersion = 'Plan version';

  /// What was said about the job (S10-5), and how many of the answers this
  /// build can't read.
  static const details = 'Details';
  static String newerAnswers(int count) => count == 1
      ? '1 answer from a newer version of the app'
      : '$count answers from a newer version of the app';

  /// The block at the foot with the record's details (S09-6, E4).
  static const recordDetails = 'Record details';

  /// The link under the date that turns a date range on, and off again
  /// (S08-4, L7).
  static const tookMoreThanOneDay = 'Took more than one day?';
  static const oneDayOnly = 'Just one day';

  /// The chips (AC1, S02-19 AC18, LOG-8).
  static const unplannedChip = 'Unplanned';
  static const outsidePlanYearsChip = 'Outside plan years';
  static const lateChip = 'Late';

  /// The delete dialog (AC10).
  static const deleteTitle = 'Delete this entry?';
  static String deleteMessage(int year) =>
      'It will no longer count toward $year progress.';
  static const cancel = 'Cancel';
  static const delete = 'Delete';

  /// The snackbars (AC4, AC10).
  static const updated = 'Entry updated';
  static const deleted = 'Entry deleted';
  static const undo = 'Undo';
  static const notDeleted = "The entry couldn't be deleted.";
  static const notRestored = "The entry couldn't be restored.";

  /// A deleted or unknown entry (AC12).
  static const gone = 'This entry was deleted.';
  static const back = 'Back';

  /// Back, or a tapped reminder, while the entry form's Save waits
  /// (S04-25 AC2, AC3, AC6).
  static const savingWait = 'Saving… The form closes when the entry is saved.';

  /// The entry or its plan couldn't be read.
  static const loadFailed = "This entry couldn't be loaded.";
}
