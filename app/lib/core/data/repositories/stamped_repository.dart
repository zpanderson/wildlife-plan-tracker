import '../../domain/plan_rules.dart' show dateOnly;
import '../database.dart';
import '../write/change_sink.dart';
import '../write/row_writer.dart';
import '../write/stamp.dart';
import 'change_recorder.dart';

export '../write/stamp.dart';

/// Base for repositories that write to shared tables. Every such write goes
/// through [writer] (S03-21, D5), which stamps the common columns, skips
/// writes that change nothing, and reports each change to the change sink.
///
/// Read the stamp with [stamp] before starting a transaction: a transaction
/// must not wait on work running outside it.
abstract class StampedRepository {
  /// [changeSink] defaults to [ChangeRecorder], which keeps the history of
  /// the tables that have it on (LOG-9).
  StampedRepository(
    this.db, {
    required this._clock,
    required this._currentUserId,
    ChangeSink? changeSink,
  }) : changeSink = changeSink ?? ChangeRecorder(db) {
    writer = RowWriter(db, sink: this.changeSink);
  }

  final AppDatabase db;
  final Clock _clock;
  final CurrentUserId _currentUserId;

  /// The clock and user this repository stamps with, so a service can make
  /// a sibling repository that stamps the same way.
  Clock get clock => _clock;
  CurrentUserId get currentUserId => _currentUserId;

  /// Where [writer] reports changes. Repositories made by this one pass it
  /// on, so every write of a call reaches the same sink.
  final ChangeSink changeSink;

  /// The one write path for shared tables.
  late final RowWriter writer;

  /// The time and user to stamp a write with.
  Future<Stamp> stamp() async =>
      (at: stampTime(_clock()), by: await _currentUserId());

  /// Today's local calendar date by the clock, for validations that depend
  /// on it (a future entry date, the latest plan start year).
  DateTime today() => dateOnly(_clock().toLocal());
}
