import 'package:uuid/uuid.dart';

import '../database.dart';

/// Returns the current time. The app's clock returns `DateTime.now().toUtc()`;
/// tests pass a fixed one.
typedef Clock = DateTime Function();

/// Returns the id of the user making changes (USR-6). Until sign-in exists
/// this is the per-install `local:<uuid>` id (Q8).
typedef CurrentUserId = Future<String> Function();

const _uuid = Uuid();

/// A new UUID v4 string, for row ids and practice keys.
String newId() => _uuid.v4();

/// [time] in UTC, cut to whole milliseconds. Stored timestamps then all have
/// the same text shape, so they sort in time order as text.
DateTime stampTime(DateTime time) => DateTime.fromMillisecondsSinceEpoch(
  time.millisecondsSinceEpoch,
  isUtc: true,
);

/// When and by whom a write happens.
typedef Stamp = ({DateTime at, String by});

/// Base for repositories that stamp the common columns on every write.
///
/// Read the stamp with [stamp] before starting a transaction: a transaction
/// must not wait on work running outside it.
abstract class StampedRepository {
  StampedRepository(
    this.db, {
    required this._clock,
    required this._currentUserId,
  });

  final AppDatabase db;
  final Clock _clock;
  final CurrentUserId _currentUserId;

  /// The time and user to stamp a write with.
  Future<Stamp> stamp() async =>
      (at: stampTime(_clock()), by: await _currentUserId());
}
