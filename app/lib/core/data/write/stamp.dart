import 'package:uuid/uuid.dart';

/// Returns the current time. The app's clock returns `DateTime.now().toUtc()`;
/// tests pass a fixed one.
typedef Clock = DateTime Function();

/// Returns the actor id of the user making changes (USR-6, D4). Until
/// sign-in exists this is the per-install `local:<uuid>` id (Q8).
typedef CurrentUserId = Future<String> Function();

const _uuid = Uuid();

/// A new UUID v4 string, for row ids and practice keys (D1).
String newId() => _uuid.v4();

/// [time] in UTC, cut to whole milliseconds. Stored timestamps then all have
/// the same text shape, so they sort in time order as text (D2).
DateTime stampTime(DateTime time) => DateTime.fromMillisecondsSinceEpoch(
  time.millisecondsSinceEpoch,
  isUtc: true,
);

/// When and by whom a write happens: the `updated_at` and `updated_by` (and,
/// for a new row, `created_*`) that [RowWriter] stamps.
///
/// The device a change was made on is not part of the stamp: it is the same
/// for every write on a phone, so a [ChangeSink] that needs it (S03-7's
/// `changes.device_id`) takes it when it is made.
typedef Stamp = ({DateTime at, String by});
