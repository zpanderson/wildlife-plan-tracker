import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database.dart';
import '../data/providers.dart';
import '../data/watch_providers.dart';
import '../domain/reminders/reminder_settings.dart';

export '../domain/reminders/reminder_settings.dart';

/// The menu item on Home that opens the Reminders screen, and its title
/// (S03-4 AC1).
const remindersLabel = 'Reminders';

/// This phone's reminder settings (S03-4), loaded from `local_settings`.
/// Every change is saved at once ([ReminderSettingsNotifier.change]).
class ReminderSettingsNotifier extends AsyncNotifier<ReminderSettings> {
  @override
  Future<ReminderSettings> build() =>
      ReminderSettings.load(ref.watch(localSettingsRepositoryProvider));

  /// The last save, so saves are written in the order of the changes.
  Future<void> _saved = Future.value();

  /// Applies [edit] to the settings now shown, shows the result and saves
  /// every key to `local_settings` (S03-4 AC4). It edits the latest value,
  /// so quick taps in a row each keep the ones before, and the last change
  /// is the one stored. Does nothing while the settings load.
  Future<void> change(
    ReminderSettings Function(ReminderSettings current) edit,
  ) {
    final current = state.value;
    if (current == null) return Future.value();
    final next = edit(current);
    state = AsyncData(next);
    final store = ref.read(localSettingsRepositoryProvider);
    // A failed save doesn't stop the next one.
    return _saved = _saved
        .catchError((Object _) {})
        .then((_) => next.save(store));
  }
}

final reminderSettingsProvider =
    AsyncNotifierProvider<ReminderSettingsNotifier, ReminderSettings>(
      ReminderSettingsNotifier.new,
      retry: noRetry,
    );

/// The current person's live chores for the property with this id, oldest
/// first (S03-4 AC6, O5): the `reminders` rows whose owner is this
/// install's actor id (D4).
final choresProvider = StreamProvider.autoDispose
    .family<List<Reminder>, String>((ref, propertyId) async* {
      final repository = ref.watch(reminderRepositoryProvider);
      final owner = await ref.watch(currentUserIdProvider)();
      yield* repository.watchForProperty(propertyId, owner);
    }, retry: noRetry);
