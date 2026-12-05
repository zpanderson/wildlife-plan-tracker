/// A write that was refused or failed (S04-34): what a screen catches to
/// show its message instead of nothing.
library;

/// Whether [error] is a refused or failed write: an [Exception] (a broken
/// database, a full disk), an [ArgumentError] (a rule the write path
/// checks) or a [StateError] (a row that is gone or changed meanwhile, as
/// sync may make it). Any other error is a bug and should surface, so it
/// isn't one (S04-34's notes).
bool isWriteRefusal(Object error) =>
    error is Exception || error is ArgumentError || error is StateError;

/// Runs [write]: true when it completed, false when it was refused or
/// failed ([isWriteRefusal]). Any other error is rethrown.
Future<bool> writeSucceeded(Future<void> Function() write) async {
  try {
    await write();
    return true;
  } catch (error) {
    if (!isWriteRefusal(error)) rethrow;
    return false;
  }
}
