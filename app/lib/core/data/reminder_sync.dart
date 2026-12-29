import 'dart:convert';

import '../catalog/catalog.dart';
import '../domain/dashboard.dart';
import '../domain/map/plan_amount.dart' show PropertyPlaces;
import '../domain/month_day.dart';
import '../domain/plan_rules.dart';
import '../domain/practice_progress.dart';
import '../domain/reminders/chore_form.dart';
import '../domain/reminders/chore_reminders.dart';
import '../domain/reminders/notification_requests.dart';
import '../domain/reminders/plan_reminders.dart';
import '../domain/reminders/planned_notification.dart';
import '../domain/reminders/reminder_settings.dart';
import '../domain/reminders/schedule_ends.dart';
import '../domain/reminders/schedule_input.dart';
import '../domain/reminders/schedule_progress.dart';
import '../platform/notification_scheduler.dart';
import 'database.dart';
import 'mappers.dart';
import 'repositories/completion_repository.dart';
import 'repositories/local_settings_repository.dart';
import 'repositories/log_entry_repository.dart';
import 'repositories/plan_repository.dart';
import 'repositories/property_repository.dart';
import 'repositories/reminder_repository.dart';
import 'repositories/stamped_repository.dart' show CurrentUserId;
import 'year_work.dart';

/// Brings the phone's scheduled notifications in line with the database
/// (S03-5): builds the S03-2 and S03-3 inputs for every property, plans the
/// next [horizonDays] days' reminders and the last notification on the
/// last day they cover (S04-20), keeps the earliest
/// [maxScheduledNotifications], and cancels and schedules only what
/// differs from what the phone holds.
///
/// Chores are the current person's only (O5, D4): today the rows whose
/// owner is this install's actor id. The settings are this phone's
/// (`local_settings`, Q33).
class ReminderSync {
  ReminderSync({
    required this._scheduler,
    required this._properties,
    required this._plans,
    required this._entries,
    required this._completions,
    required this._reminders,
    required this._settings,
    required this._currentUserId,
    required this._now,
    this._catalog,
    this._places,
    this.horizonDays = defaultHorizonDays,
  });

  final NotificationScheduler _scheduler;
  final PropertyRepository _properties;
  final PlanRepository _plans;
  final LogEntryRepository _entries;
  final CompletionRepository _completions;
  final ReminderRepository _reminders;
  final LocalSettingsRepository _settings;
  final CurrentUserId _currentUserId;

  /// The phone's local date and time now, as a wall-clock value
  /// (`planned_notification.dart`).
  final DateTime Function() _now;

  /// Reads the practice catalog, which says what a practice picks on the map
  /// (S13-1). Asked only when an entry's amount is its places; without it,
  /// or when it can't be read, places are told apart but not measured.
  final Future<Catalog> Function()? _catalog;

  /// Reads a property's places and what they are used for (S16-1), asked as
  /// [_catalog] is. Without it no place stands for a plan's amount.
  final Future<PropertyPlaces> Function(String propertyId)? _places;

  /// How many days ahead reminders are scheduled (S03-5 notes: 90).
  final int horizonDays;

  /// The key in `local_settings` under which [run] keeps the instant each
  /// id was scheduled for, so that a new start knows them too (D03-100).
  /// JSON, each id's UTC instant: `{"479714355": "2026-12-01T14:00:00.000Z"}`.
  /// A value it can't read counts as nothing remembered, which schedules
  /// each reminder once more. It describes this phone, so a restore clears
  /// it ([SettingKeys.clearedByRestore]).
  static const scheduledAtKey = SettingKeys.remindersScheduledAt;

  /// The requests the last run left on the phone; null until a run has
  /// applied every change. A run that plans the same list again, at the
  /// same instants, makes no call to the scheduler (AC5).
  List<NotificationRequest>? _applied;

  /// The UTC instant each id the phone holds was scheduled for; null until
  /// read from [scheduledAtKey] (D03-100). A request is the same
  /// wall-clock time in every zone, so this is what shows that a change of
  /// the phone's time zone moved it.
  Map<int, DateTime>? _instants;

  /// Plans the reminders and applies the difference to the phone.
  ///
  /// Besides the changes [diffNotifications] names, a request the phone
  /// holds unchanged is scheduled again when the instant its wall-clock
  /// time has now ([NotificationScheduler.instantOf]: the phone's zone,
  /// with daylight saving's rule) isn't the one it was scheduled for, or
  /// isn't known. So after a change of time zone, noticed at the next start
  /// or resume, exactly the reminders whose instant moved are scheduled
  /// again (D03-100). Scheduling an id again replaces it: nothing is
  /// canceled for that, and never all at once.
  ///
  /// Each notification is canceled or scheduled on its own: one the
  /// phone refuses (its time passed while this ran) doesn't stop the rest,
  /// and the next run tries again.
  Future<void> run() async {
    final planned = notificationRequests(await plan());
    final at = {
      for (final request in planned)
        request.id: _scheduler.instantOf(request.fireAt),
    };
    final applied = _applied;
    final remembered = _instants;
    if (applied != null &&
        remembered != null &&
        _sameRequests(applied, planned) &&
        _sameInstants(remembered, at)) {
      return;
    }
    _applied = null;
    final known = remembered ?? await _readInstants();
    final diff = diffNotifications(
      pending: await _scheduler.pending(),
      planned: planned,
    );
    final changed = {for (final request in diff.schedule) request.id};
    final moved = [
      for (final request in planned)
        if (!changed.contains(request.id) &&
            known[request.id] != at[request.id])
          request,
    ];
    final held = {...known};
    var complete = true;
    for (final id in diff.cancel) {
      try {
        await _scheduler.cancel(id);
        held.remove(id);
      } on Object {
        complete = false;
      }
    }
    for (final request in [...diff.schedule, ...moved]) {
      try {
        await _scheduler.schedule(request);
        held[request.id] = at[request.id]!;
      } on Object {
        // Not known now: the next run schedules it again.
        held.remove(request.id);
        complete = false;
      }
    }
    // An id no longer planned has been canceled or has fired.
    held.removeWhere((id, _) => !at.containsKey(id));
    _instants = held;
    if (!_sameInstants(held, known)) await _writeInstants(held);
    if (complete) _applied = planned;
  }

  /// The instants stored under [scheduledAtKey]; empty when unset or
  /// unreadable.
  Future<Map<int, DateTime>> _readInstants() async {
    final text = await _settings.getValue(scheduledAtKey);
    if (text == null) return {};
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return {};
    }
    if (json is! Map<String, Object?>) return {};
    return {
      for (final MapEntry(:key, :value) in json.entries)
        if (int.tryParse(key) case final id?)
          if (value is String)
            if (DateTime.tryParse(value) case final instant?)
              id: instant.toUtc(),
    };
  }

  Future<void> _writeInstants(Map<int, DateTime> instants) =>
      _settings.setValue(
        scheduledAtKey,
        jsonEncode({
          for (final MapEntry(:key, :value) in instants.entries)
            '$key': value.toUtc().toIso8601String(),
        }),
      );

  /// The notifications to schedule now, from the database: S03-3's
  /// `planReminders` for every property, with the last notification when a
  /// reminder could ever come (S04-20, `withScheduleEnds`).
  Future<List<PlannedNotification>> plan() async {
    final now = wallClock(_now());
    final today = DateTime.utc(now.year, now.month, now.day);
    final settings = await ReminderSettings.load(_settings);
    final owner = await _currentUserId();
    final years = {now.year, horizonEnd(now, horizonDays).year};
    final inputs = <PropertyScheduleInput>[];
    for (final property in await _properties.getAll()) {
      inputs.add(await _inputOf(property, owner, years, today));
    }
    return withScheduleEnds(
      now: now,
      settings: settings,
      properties: inputs,
      others: planReminders(
        now: now,
        settings: settings,
        properties: inputs,
        horizonDays: horizonDays,
      ),
      horizonDays: horizonDays,
    );
  }

  Future<PropertyScheduleInput> _inputOf(
    Property property,
    String owner,
    Set<int> years,
    DateTime today,
  ) async {
    final versions = await _plans.getVersions(property.id);
    final byVersion = <String, List<PlannedPracticeInfo>>{};
    for (final practice in await _plans.getSavedPractices(property.id)) {
      byVersion
          .putIfAbsent(practice.planVersionId, () => [])
          .add(practice.toInfo());
    }
    final plans = PropertyPlans(
      versions: [for (final v in versions) v.toInfo()],
      practicesByVersion: byVersion,
    );
    final progress = <int, List<PracticeProgress>>{};
    for (final year in years) {
      final work = await _entries.getYearWork(property.id, year);
      final marks = await _completions.getCompletions(property.id, year);
      progress[year] = scheduleProgress(
        plans: plans,
        year: year,
        today: today,
        entries: countedWork(
          work,
          year: year,
          plans: plans,
          catalog: work.places.isEmpty ? null : await _readCatalog(),
          chosen: work.places.isEmpty ? null : await _places?.call(property.id),
          today: today,
        ).entries,
        completions: [for (final c in marks) c.toInfo()],
      );
    }
    final month = property.reportDueMonth;
    final day = property.reportDueDay;
    return PropertyScheduleInput(
      id: property.id,
      name: property.name,
      plans: plans,
      progressByYear: progress,
      reportRequirement: property.reportRequired,
      reportDue: month != null && day != null && MonthDay.isValid(month, day)
          ? MonthDay(month, day)
          : null,
      districtName: property.appraisalDistrict,
      chores: [
        for (final row in await _reminders.getForProperty(property.id, owner))
          ?_choreOf(row),
      ],
    );
  }

  Future<Catalog?> _readCatalog() async {
    try {
      return await _catalog?.call();
    } on Object {
      return null;
    }
  }

  /// [row] as the rules read it, or null when its fields don't make a
  /// chore (a row from another phone this version can't read: skipped,
  /// never thrown, D16's spirit).
  static ChoreInfo? _choreOf(Reminder row) {
    final rule = choreRuleOf(
      kind: row.ruleKind,
      weekdays: row.weekdays,
      dayOfMonth: row.dayOfMonth,
      timeOfDay: row.timeOfDay,
    );
    if (rule == null) return null;
    if (row.practiceKey == null && row.title == null) return null;
    return ChoreInfo(
      id: row.id,
      rule: rule,
      practiceKey: row.practiceKey,
      title: row.title,
      enabled: row.enabled,
    );
  }

  static bool _sameInstants(Map<int, DateTime> a, Map<int, DateTime> b) {
    if (a.length != b.length) return false;
    for (final MapEntry(:key, :value) in a.entries) {
      if (b[key] != value) return false;
    }
    return true;
  }

  static bool _sameRequests(
    List<NotificationRequest> a,
    List<NotificationRequest> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
