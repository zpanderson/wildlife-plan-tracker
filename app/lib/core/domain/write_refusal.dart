/// A write that was refused or failed (S04-34): what a screen catches to
/// show its message instead of nothing. A refused write is one type,
/// [WriteRefused], with a reason (D45, S05-21).
library;

/// Why a write was refused (D45). The list can grow: sync and roles add
/// theirs (for example not allowed, USR-4) by adding a value. A reason is
/// thrown, never stored, so D6 doesn't apply.
enum WriteRefusalReason {
  /// A value or a combination of values the write doesn't take, such as a
  /// caption that is too long.
  invalid,

  /// The row, or what it belongs to, is gone.
  gone,

  /// The row changed meanwhile, as another writer or phone may change it.
  changed,

  /// The write would pass a limit, such as the photos a feature takes.
  limit,
}

/// A refused write (D45): an [Exception] with its [reason]. A screen
/// chooses its message from the reason ([refusalReason]), never from an
/// error's class. `ArgumentError` and `StateError` mean a caller's mistake
/// (once the existing throw sites convert before sync, review L2).
class WriteRefused implements Exception {
  const WriteRefused(this.reason, [this.detail]);

  final WriteRefusalReason reason;

  /// What was refused, for a developer reading a log; never shown.
  final String? detail;

  @override
  String toString() => detail == null
      ? 'WriteRefused(${reason.name})'
      : 'WriteRefused(${reason.name}): $detail';
}

/// The reason [error] gives for a refused write: [WriteRefused.reason], or
/// null for any other error (a failed write or a bug), whatever its class.
WriteRefusalReason? refusalReason(Object error) =>
    error is WriteRefused ? error.reason : null;

/// Whether [error] is a refused or failed write: an [Exception] (a broken
/// database, a full disk, a [WriteRefused]), an [ArgumentError] (a rule the
/// write path checks) or a [StateError] (a row that is gone or changed
/// meanwhile, as sync may make it). Any other error is a bug and should
/// surface, so it isn't one (S04-34's notes). It narrows to [Exception]
/// before sync, once the write path throws [WriteRefused] (review L2).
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
