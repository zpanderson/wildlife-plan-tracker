import '../domain/dashboard.dart';
import '../domain/month_day.dart';
import '../domain/plan_rules.dart';
import '../domain/practice_progress.dart';
import '../domain/reminders/chore_form.dart';
import '../domain/reminders/chore_reminders.dart';
import '../domain/reminders/notification_requests.dart';
import '../domain/reminders/plan_reminders.dart';
import '../domain/reminders/planned_notification.dart';
import '../domain/reminders/reminder_settings.dart';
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

/// Brings the phone's scheduled notifications in line with the database
/// (S03-5): builds the S03-2 and S03-3 inputs for every property, plans the
/// next [horizonDays] days' reminders, keeps the earliest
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

  /// How many days ahead reminders are scheduled (S03-5 notes: 90).
  final int horizonDays;

  /// The requests the last run left on the phone; null until a run has
  /// applied every change. A run that plans the same list again makes no
  /// call to the scheduler (AC5).
  List<NotificationRequest>? _applied;

  /// Plans the reminders and applies the difference to the phone.
  ///
  /// Each notification is cancelled or scheduled on its own: one the
  /// phone refuses (its time passed while this ran) doesn't stop the rest,
  /// and the next run tries again.
  Future<void> run() async {
    final planned = notificationRequests(await plan());
    final applied = _applied;
    if (applied != null && _sameRequests(applied, planned)) return;
    _applied = null;
    final diff = diffNotifications(
      pending: await _scheduler.pending(),
      planned: planned,
    );
    var complete = true;
    for (final id in diff.cancel) {
      try {
        await _scheduler.cancel(id);
      } on Object {
        complete = false;
      }
    }
    for (final request in diff.schedule) {
      try {
        await _scheduler.schedule(request);
      } on Object {
        complete = false;
      }
    }
    if (complete) _applied = planned;
  }

  /// Forgets what the last run applied, so the next run reads the phone's
  /// pending notifications again (after a restore, for example).
  void forget() => _applied = null;

  /// The notifications to schedule now, from the database: S03-3's
  /// `planReminders` for every property.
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
    return planReminders(
      now: now,
      settings: settings,
      properties: inputs,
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
      final entries = await _entries.getForYear(property.id, year);
      final marks = await _completions.getCompletions(property.id, year);
      progress[year] = scheduleProgress(
        plans: plans,
        year: year,
        today: today,
        entries: [for (final e in entries) e.toInfo()],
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
