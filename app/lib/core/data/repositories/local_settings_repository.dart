import 'package:drift/drift.dart';

import '../../domain/settings_store.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// Keys in `local_settings`.
abstract final class SettingKeys {
  /// The per-install user id, `local:<uuid>` (Q8).
  static const currentUserId = 'currentUserId';

  /// The property Home opened last (S01-7).
  static const lastPropertyId = 'lastPropertyId';

  /// This phone's device id, a copy of the one in the device id file
  /// (S03-22, D4). It isn't the actor id: see `DeviceIdentity`.
  static const deviceId = 'deviceId';

  /// The last number this phone gave a `changes` row (`changes.seq`, F1,
  /// S03-7 AC11): read and raised by `ChangeRecorder` in the transaction
  /// that records the change.
  static const changesSeq = 'changes.seq';

  /// The prefix of the map's filters, kept per property
  /// (`map.filters.<propertyId>`, S03-7 AC7). See `MapFilterStore`.
  static const mapFiltersPrefix = 'map.filters.';

  /// Whether the overview draws the county lines and the counties' names,
  /// "true" or "false"; no row reads as off (S04-45 AC2, D34). The app's
  /// first map setting that isn't one property's: how the overview looks,
  /// kept on this phone and never synced. It is a preference, not a fact
  /// about the phone, so it isn't in [clearedByRestore] and a restored
  /// backup keeps it. See `MapLayersStore`.
  static const mapCountyLines = 'map.countyLines';

  /// Whether the maps show their "+" and "−" buttons, "true" or "false",
  /// off when there is no row (S08-12, Q285, O87): pinching zooms, and the
  /// buttons are for gloves. About the phone, like [mapCountyLines], so a
  /// restored backup keeps it. See `MapLayersStore`.
  static const mapZoomButtons = 'map.zoomButtons';

  /// The prefix of each form's "More details" fold, "true" when it was
  /// left open (`moreDetails.<form>`, S08-2, Q289). A preference kept on
  /// this phone, never synced; like [mapCountyLines] it isn't a fact about
  /// the phone, so a restored backup keeps it. See `MoreDetailsStore`.
  static const moreDetailsPrefix = 'moreDetails.';

  /// The prefix of each attached plan file's "its answers were looked at",
  /// "true" once they were (`planReading.reviewed.<documentId>`, S14-4). It
  /// is about the person's own setup, not the phone, so a restored backup
  /// keeps it.
  static const planReviewedPrefix = 'planReading.reviewed.';

  /// Whether this phone has asked for the notification permission, "true"
  /// once it has (S03-5 AC9). It describes the phone, so a restore clears
  /// it.
  static const remindersPermissionAsked = 'reminders.permissionAsked';

  /// Whether an entry form has asked for the location permission, "true"
  /// once it has, whatever the answer (S03-19 AC3): entry forms ask at most
  /// once per install. It describes the phone, so a restore clears it
  /// (D03-191).
  static const locationAskedForEntries = 'location.askedForEntries';

  /// Whether this phone has asked for Android's location prompt, "true"
  /// once anything has (the map, the camera or an entry form), so entry
  /// forms don't ask after the map or the camera has (S03-19 AC3). It
  /// describes the phone, so a restore clears it (D03-191).
  static const locationPermissionAsked = 'location.permissionAsked';

  /// The instant each reminder was scheduled for on this phone, kept by
  /// `ReminderSync` (D03-100). It describes the phone's own scheduled
  /// notifications, not the data, so a restore clears it, and the restored
  /// reminders are scheduled afresh on this phone.
  static const remindersScheduledAt = 'reminders.scheduledAt';

  /// The spotlight count this phone is tallying: its entry's id (S07-9;
  /// D62; census design 6.10). Local, never synced: another phone tallying
  /// the same count names it in its own setting. A value that names no
  /// count in progress is cleared (S07-3 AC14). A restored database is
  /// another phone's, so a restore clears it.
  static const censusActiveRun = 'census.activeRun';

  /// The settings that describe a phone rather than its data, removed after
  /// a restore brings in another phone's database (S03-26 AC6, Q97). The
  /// device id is renewed instead. The location prompt's records follow
  /// D03-191 (Q130): the restored phone's entry forms ask afresh.
  /// `DeviceIdentity.renew` removes them, so a database Android's own
  /// backup brings loses them too (S04-21). The count this phone was
  /// tallying is this phone's too (S07-9 AC14).
  static const clearedByRestore = <String>[
    remindersPermissionAsked,
    remindersScheduledAt,
    locationAskedForEntries,
    locationPermissionAsked,
    censusActiveRun,
  ];
}

/// Device-local settings, never synced.
class LocalSettingsRepository implements SettingsStore {
  LocalSettingsRepository(this._db, {required this._clock});

  final AppDatabase _db;
  final Clock _clock;

  /// Only the resolved value is cached. Each first read runs its query in
  /// the caller's zone, so a read inside a transaction never waits on one
  /// started outside it.
  String? _currentUserId;

  /// The per-install user id, `local:` followed by a UUID v4 (Q8). The first
  /// read creates and stores it; it never changes after that.
  Future<String> currentUserId() async {
    final cached = _currentUserId;
    if (cached != null) return cached;
    var id = await _readUserId();
    if (id == null) {
      final created = 'local:${newId()}';
      final now = stampTime(_clock());
      // Ignore a row another caller inserted first, then read the winner.
      await _db
          .into(_db.localSettings)
          .insert(
            LocalSettingsCompanion.insert(
              id: newId(),
              createdAt: now,
              createdBy: created,
              updatedAt: now,
              updatedBy: created,
              key: SettingKeys.currentUserId,
              value: created,
            ),
            mode: InsertMode.insertOrIgnore,
          );
      id = await _readUserId();
    }
    return _currentUserId = id!;
  }

  /// Read even if soft-deleted: the id must never change.
  Future<String?> _readUserId() async {
    final row = await (_db.select(
      _db.localSettings,
    )..where((s) => s.key.equals(SettingKeys.currentUserId))).getSingleOrNull();
    return row?.value;
  }

  SimpleSelectStatement<$LocalSettingsTable, LocalSetting> _active(
    String key,
  ) =>
      _db.select(_db.localSettings)
        ..where((s) => s.key.equals(key) & s.deletedAt.isNull());

  /// The value stored under [key], or null when unset or removed.
  @override
  Future<String?> getValue(String key) async =>
      (await _active(key).getSingleOrNull())?.value;

  /// The value under [key], emitted again whenever it changes.
  Stream<String?> watchValue(String key) =>
      _active(key).watchSingleOrNull().map((row) => row?.value);

  /// Stores [value] under [key], replacing any earlier or removed value.
  Future<void> setValue(String key, String value) => setValues({key: value});

  /// Stores each of [values] under its key, replacing any earlier or
  /// removed value, in one transaction (S03-4: the reminder settings).
  @override
  Future<void> setValues(Map<String, String> values) async {
    if (values.isEmpty) return;
    final by = await currentUserId();
    final now = stampTime(_clock());
    await _db.transaction(() async {
      for (final MapEntry(:key, :value) in values.entries) {
        final updated =
            await (_db.update(
              _db.localSettings,
            )..where((s) => s.key.equals(key))).write(
              LocalSettingsCompanion(
                value: Value(value),
                updatedAt: Value(now),
                updatedBy: Value(by),
                deletedAt: const Value(null),
              ),
            );
        if (updated == 0) {
          await _db
              .into(_db.localSettings)
              .insert(
                LocalSettingsCompanion.insert(
                  id: newId(),
                  createdAt: now,
                  createdBy: by,
                  updatedAt: now,
                  updatedBy: by,
                  key: key,
                  value: value,
                ),
              );
        }
      }
    });
  }

  /// Soft-deletes the value under [key] only while it is still [value], so
  /// a value set meanwhile stays (S07-9: `census.activeRun` cleared once
  /// it names no count in progress, while another count may be starting).
  /// Whether it removed it.
  Future<bool> removeValue(String key, String value) async {
    if (key == SettingKeys.currentUserId) {
      throw ArgumentError.value(key, 'key', 'the user id is permanent');
    }
    final by = await currentUserId();
    final now = stampTime(_clock());
    final removed =
        await (_db.update(_db.localSettings)..where(
              (s) =>
                  s.key.equals(key) &
                  s.value.equals(value) &
                  s.deletedAt.isNull(),
            ))
            .write(
              LocalSettingsCompanion(
                updatedAt: Value(now),
                updatedBy: Value(by),
                deletedAt: Value(now),
              ),
            );
    return removed > 0;
  }

  /// Soft-deletes the value under [key]. The user id can't be removed.
  Future<void> remove(String key) async {
    if (key == SettingKeys.currentUserId) {
      throw ArgumentError.value(key, 'key', 'the user id is permanent');
    }
    final by = await currentUserId();
    final now = stampTime(_clock());
    await (_db.update(
      _db.localSettings,
    )..where((s) => s.key.equals(key) & s.deletedAt.isNull())).write(
      LocalSettingsCompanion(
        updatedAt: Value(now),
        updatedBy: Value(by),
        deletedAt: Value(now),
      ),
    );
  }
}
