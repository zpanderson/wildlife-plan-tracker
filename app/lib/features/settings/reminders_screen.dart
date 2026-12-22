import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/current_property.dart';
import '../../core/app/notifications.dart';
import '../../core/app/reminder_settings.dart';
import '../../core/widgets/advice_banner.dart';
import '../../core/widgets/notice_banner.dart';
import '../../core/widgets/system_bar.dart';
import '../../core/widgets/time_of_day_tile.dart';

/// The screen's title, and Home's menu item (S03-4 AC1).
const remindersScreenTitle = remindersLabel;

/// S09-9 (P5): the three choices replace "Only the monthly plan
/// notification" ([ReminderChoice]).
const monthlyLabel = 'Monthly plan notification';
const monthlyDayLabel = 'Day of the month';
const monthlyTimeLabel = 'Time';
const windowsHeading = 'Practice windows';
const windowOpensLabel = 'When a window opens';
const windowMidpointLabel = 'Halfway through, if not started';
const windowClosingLabel = '2 weeks before it closes, if not done';
const reminderTimeLabel = 'Reminder time';
const reportDueLabel = "Annual report: 30 and 7 days before it's due";
const choresLabel = 'Chore reminders';
const repeatingChoresLabel = 'Repeating chores';

/// Under "Repeating chores" when there is no property to set chores for.
const choresNeedPropertyText = 'Add a property to set up chores.';

/// The footer (S03-4 AC1, changed for O5).
const remindersFooter =
    'These settings are for this phone, and reminders work without signal. '
    'Everyone who uses the app sets their own.';

/// Shown when Android doesn't let the app show notifications (S03-5 AC9).
const notificationsOffText =
    'Notifications are off for Wildlife Plan Tracker. Turn them on in '
    'Android Settings, under Apps.';

/// The button under [notificationsOffText] that asks again.
const notificationsTryAgainLabel = 'Try again';

/// Shown when the settings couldn't be read.
const remindersLoadError = "Your reminder settings couldn't be loaded.";

/// "Reminders" (S03-4 AC1 to AC4): which reminders this phone shows, and
/// when. Every change is saved at once to `local_settings`; the settings
/// apply to every property on the phone (SCH-8, Q33).
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(reminderSettingsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(remindersScreenTitle)),
      body: switch (settings) {
        AsyncValue(hasValue: true, :final ReminderSettings value) =>
          _SettingsList(settings: value),
        AsyncValue(hasError: true) => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(remindersLoadError, textAlign: TextAlign.center),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _SettingsList extends ConsumerWidget {
  const _SettingsList({required this.settings});

  final ReminderSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void change(ReminderSettings Function(ReminderSettings s) edit) =>
        ref.read(reminderSettingsProvider.notifier).change(edit);
    final theme = Theme.of(context);
    final propertyId = ref.watch(currentPropertyIdProvider);
    final choice = settings.choice;
    final all = choice == ReminderChoice.all;
    return ListView(
      padding: padAboveSystemBar(
        context,
        const EdgeInsets.symmetric(vertical: 8),
      ),
      children: [
        const _NotificationsOff(),
        // One choice of three (S09-9, P5), stored in today's keys.
        RadioGroup<ReminderChoice>(
          groupValue: choice,
          onChanged: (value) {
            if (value != null) change((s) => s.withChoice(value));
          },
          child: Column(
            children: [
              for (final option in ReminderChoice.values)
                RadioListTile<ReminderChoice>(
                  key: ValueKey('reminders-choice-${option.name}'),
                  value: option,
                  title: Text(option.label),
                ),
            ],
          ),
        ),
        if (choice != ReminderChoice.none) ...[
          const Divider(),
          if (all)
            SwitchListTile(
              title: const Text(monthlyLabel),
              value: settings.monthly,
              onChanged: (value) => change((s) => s.copyWith(monthly: value)),
            ),
          if (settings.monthlyOn) ...[
            ListTile(
              title: const Text(monthlyDayLabel),
              trailing: DropdownButton<int>(
                key: const ValueKey('reminders-monthly-day'),
                value: settings.monthlyDay,
                underline: const SizedBox.shrink(),
                items: [
                  for (
                    var day = 1;
                    day <= ReminderSettings.maxMonthlyDay;
                    day++
                  )
                    DropdownMenuItem(value: day, child: Text(ordinalDay(day))),
                ],
                onChanged: (day) {
                  if (day != null) change((s) => s.copyWith(monthlyDay: day));
                },
              ),
            ),
            TimeOfDayTile(
              key: const ValueKey('reminders-monthly-time'),
              title: monthlyTimeLabel,
              minutes: settings.monthlyTime,
              onChanged: (time) => change((s) => s.copyWith(monthlyTime: time)),
            ),
          ],
        ],
        // The kinds, under "All reminders" only (S09-9); their values are
        // kept while another choice is made.
        if (all) ...[
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(windowsHeading, style: theme.textTheme.titleSmall),
          ),
          SwitchListTile(
            title: const Text(windowOpensLabel),
            value: settings.windowOpens,
            onChanged: (value) => change((s) => s.copyWith(windowOpens: value)),
          ),
          SwitchListTile(
            title: const Text(windowMidpointLabel),
            value: settings.windowMidpoint,
            onChanged: (value) =>
                change((s) => s.copyWith(windowMidpoint: value)),
          ),
          SwitchListTile(
            title: const Text(windowClosingLabel),
            value: settings.windowClosing,
            onChanged: (value) =>
                change((s) => s.copyWith(windowClosing: value)),
          ),
          TimeOfDayTile(
            key: const ValueKey('reminders-time'),
            title: reminderTimeLabel,
            minutes: settings.time,
            onChanged: (time) => change((s) => s.copyWith(time: time)),
          ),
          const Divider(),
          SwitchListTile(
            title: const Text(reportDueLabel),
            value: settings.reportDue,
            onChanged: (value) => change((s) => s.copyWith(reportDue: value)),
          ),
          SwitchListTile(
            title: const Text(choresLabel),
            value: settings.chores,
            onChanged: (value) => change((s) => s.copyWith(chores: value)),
          ),
        ],
        const Divider(),
        ListTile(
          title: const Text(repeatingChoresLabel),
          subtitle: propertyId == null
              ? const Text(choresNeedPropertyText)
              : null,
          trailing: const Icon(Icons.chevron_right),
          enabled: propertyId != null,
          onTap: propertyId == null
              ? null
              : () => context.push(AppRoutes.chores(propertyId)),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Text(
            remindersFooter,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// [notificationsOffText] with "Try again", while Android doesn't let the
/// app show notifications (S03-5 AC9); nothing otherwise, or when it can't
/// tell. Checked again when the app comes back from Android's settings.
class _NotificationsOff extends ConsumerStatefulWidget {
  const _NotificationsOff();

  @override
  ConsumerState<_NotificationsOff> createState() => _NotificationsOffState();
}

class _NotificationsOffState extends ConsumerState<_NotificationsOff> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(notificationsEnabledProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _tryAgain() async {
    try {
      await ref.read(notificationSchedulerProvider).requestPermission();
    } on Object {
      // Checked again below either way.
    }
    if (mounted) ref.invalidate(notificationsEnabledProvider);
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(notificationsEnabledProvider).value != false) {
      return const SizedBox.shrink();
    }
    final (_, foreground) = noticeColors(
      Theme.of(context).colorScheme,
      NoticeTone.caution,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      // The advice card (S08-2): amber, with its own icon and action.
      child: AdviceBanner.card(
        icon: Icons.notifications_off_outlined,
        text: notificationsOffText,
        action: TextButton(
          style: TextButton.styleFrom(foregroundColor: foreground),
          onPressed: _tryAgain,
          child: const Text(notificationsTryAgainLabel),
        ),
      ),
    );
  }
}
