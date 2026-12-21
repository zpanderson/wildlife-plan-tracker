import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/reminder_settings.dart';
import '../../core/app/today.dart';
import '../../core/app/year_providers.dart';
import '../../core/data/database.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/reminder_repository.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/dashboard.dart';
import '../../core/domain/reminders/chore_form.dart';
import '../../core/domain/reminders/chore_reminders.dart';
import '../../core/widgets/notice_banner.dart' show adviceCautionIcon;
import '../../core/widgets/system_bar.dart';

/// The screen's title (S03-4 AC6).
const choresScreenTitle = 'Repeating chores';

/// The text with no chores (S03-4 AC6).
const noChoresText = 'No chores yet. Add one to get a reminder on set days.';

/// The FAB (S03-4 AC6).
const addChoreLabel = 'Add chore';

const choresLoadError = "The chores couldn't be loaded.";
const choresPropertyMissing = 'This property no longer exists.';

/// "Repeating chores" (S03-4 AC6, AC9, AC10): the current person's chores
/// for [propertyId] (O5), each with its title, its rule and its own switch.
class ChoresScreen extends ConsumerWidget {
  const ChoresScreen({super.key, required this.propertyId});

  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final property = ref.watch(propertyProvider(propertyId));
    final chores = ref.watch(choresProvider(propertyId));
    final plans = ref.watch(propertyPlansProvider(propertyId));
    final missing = property.hasValue && property.value == null;
    return Scaffold(
      appBar: AppBar(title: const Text(choresScreenTitle)),
      floatingActionButton: missing
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.push(AppRoutes.newChore(propertyId)),
              icon: const Icon(Icons.add),
              label: const Text(addChoreLabel),
            ),
      body: () {
        if (missing) return const _Message(choresPropertyMissing);
        if (chores.hasError || plans.hasError || property.hasError) {
          return const _Message(choresLoadError);
        }
        if (!chores.hasValue || !plans.hasValue) {
          return const Center(child: CircularProgressIndicator());
        }
        final rows = chores.requireValue;
        if (rows.isEmpty) return const _Message(noChoresText);
        return ListView(
          // Room for the FAB below the last row.
          padding: padAboveSystemBar(
            context,
            const EdgeInsets.only(top: 8, bottom: 88),
          ),
          children: [
            for (final chore in rows)
              _ChoreRow(
                key: ValueKey('chore-${chore.id}'),
                chore: chore,
                plans: plans.requireValue,
              ),
          ],
        );
      }(),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
}

/// The fields of [chore] as stored, with [enabled] when given.
ReminderFields choreFields(Reminder chore, {bool? enabled}) => ReminderFields(
  propertyId: chore.propertyId,
  ruleKind: chore.ruleKind,
  timeOfDay: chore.timeOfDay,
  practiceKey: chore.practiceKey,
  title: chore.title,
  weekdays: chore.weekdays,
  dayOfMonth: chore.dayOfMonth,
  enabled: enabled ?? chore.enabled,
);

/// One chore: its title, the S03-3 rule label, "Not in the current plan"
/// when its practice isn't in the plan in effect today (AC10, S03-32 AC1),
/// and its switch (AC9).
/// Tapping it opens the editor.
class _ChoreRow extends ConsumerWidget {
  const _ChoreRow({super.key, required this.chore, required this.plans});

  final Reminder chore;
  final PropertyPlans plans;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subject = choreSubject(
      practiceKey: chore.practiceKey,
      title: chore.title,
      plans: plans,
      today: ref.watch(todayProvider),
    );
    final rule = choreRuleOf(
      kind: chore.ruleKind,
      weekdays: chore.weekdays,
      dayOfMonth: chore.dayOfMonth,
      timeOfDay: chore.timeOfDay,
    );
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return ListTile(
      title: Text(subject.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (rule != null) Text(choreRuleLabel(rule), style: muted),
          if (subject.notInCurrentPlan)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                children: [
                  Icon(
                    adviceCautionIcon,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Flexible(child: Text(notInCurrentPlanText, style: muted)),
                ],
              ),
            ),
        ],
      ),
      trailing: Switch(
        value: chore.enabled,
        onChanged: (value) => ref
            .read(reminderRepositoryProvider)
            .update(chore.id, choreFields(chore, enabled: value)),
      ),
      onTap: () =>
          context.push(AppRoutes.editChore(chore.propertyId, chore.id)),
    );
  }
}
