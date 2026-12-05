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
import '../../core/domain/dashboard.dart';
import '../../core/domain/reminder_rule.dart';
import '../../core/domain/reminders/chore_form.dart';
import '../../core/domain/write_refusal.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/discard_guard.dart';
import '../../core/widgets/form_validation.dart';
import '../../core/widgets/saving_notice.dart';
import '../../core/widgets/system_bar.dart';
import '../../core/widgets/time_of_day_tile.dart';

const newChoreTitle = 'Add chore';
const editChoreTitle = 'Edit chore';
const saveChoreLabel = 'Save';

/// A failed Save (S04-34 AC9).
const choreSaveFailedMessage = "The chore couldn't be saved.";

const choreForLabel = 'For';
const somethingElseLabel = 'Something else';
const choreNameLabel = 'Name';
const repeatsLabel = 'Repeats';
const weeklyLabel = 'Weekly';
const monthlyLabel = 'Monthly';
const choreDayOfMonthLabel = 'Day of the month';
const choreDayOfMonthHelper = 'In shorter months it comes on the last day.';
const choreTimeLabel = 'Time';

/// The day chips, Monday first (ISO weekdays 1 to 7).
const weekdayChipLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

const deleteChoreLabel = 'Delete chore';
const deleteChoreQuestion = 'Delete this chore?';
const cancelLabel = 'Cancel';
const deleteLabel = 'Delete';

const choreMissingText = 'This chore no longer exists.';
const choreLoadError = "This chore couldn't be loaded.";

/// The "For" value of "Something else": a chore of its own, with a name.
/// Practice keys are UUIDs, so it can't clash with one.
const _somethingElse = '';

/// The chore editor (S03-4 AC7 to AC10): a new chore for [propertyId], or
/// the chore [choreId].
class ChoreEditorScreen extends ConsumerWidget {
  const ChoreEditorScreen({super.key, required this.propertyId, this.choreId});

  final String propertyId;

  /// The chore to edit; null for a new one.
  final String? choreId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(propertyPlansProvider(propertyId));
    final id = choreId;
    final chores = id == null ? null : ref.watch(choresProvider(propertyId));
    Widget message(String text) => Scaffold(
      appBar: AppBar(title: const Text(editChoreTitle)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(text, textAlign: TextAlign.center),
        ),
      ),
    );
    if (plans.hasError || (chores?.hasError ?? false)) {
      return message(choreLoadError);
    }
    if (!plans.hasValue || !(chores?.hasValue ?? true)) {
      return Scaffold(
        appBar: AppBar(
          title: Text(id == null ? newChoreTitle : editChoreTitle),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    Reminder? chore;
    if (id != null) {
      chore = chores!.requireValue.where((c) => c.id == id).firstOrNull;
      if (chore == null) return message(choreMissingText);
    }
    return _ChoreForm(
      key: ValueKey(chore?.id ?? 'new'),
      propertyId: propertyId,
      initial: chore,
      plans: plans.requireValue,
    );
  }
}

class _ChoreForm extends ConsumerStatefulWidget {
  const _ChoreForm({
    super.key,
    required this.propertyId,
    required this.initial,
    required this.plans,
  });

  final String propertyId;
  final Reminder? initial;
  final PropertyPlans plans;

  @override
  ConsumerState<_ChoreForm> createState() => _ChoreFormState();
}

class _ChoreFormState extends ConsumerState<_ChoreForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.initial?.practiceKey == null ? widget.initial?.title : null,
  );
  late String _for = widget.initial?.practiceKey ?? _somethingElse;
  late var _kind = widget.initial?.ruleKind ?? ReminderRuleKind.weekly;
  late var _weekdays = {...?widget.initial?.weekdays};
  late var _day = widget.initial?.dayOfMonth ?? 1;

  /// Whether a day of the month is chosen: a stored monthly chore's, or
  /// one the user picked. A new chore's day 1 isn't (S03-32 AC9).
  late var _dayChosen =
      widget.initial?.ruleKind == ReminderRuleKind.monthly &&
      widget.initial?.dayOfMonth != null;
  late var _time = widget.initial?.timeOfDay ?? defaultReminderTime;
  final _weekdaysKey = GlobalKey<FormFieldState<Set<int>>>();

  /// From the tap on Save until its save ends, the check of the fields
  /// included: the guard is `busy` (S04-34 AC10).
  var _saving = false;

  /// "Saving… The form closes when it's saved." (S04-34 AC10).
  final _savingNotice = SavingNotice();

  /// Set once Save has written the chore, or "Delete" was chosen: the
  /// editor is closing, and "Discard changes?" doesn't ask (S04-22).
  var _closing = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// The chore's own practice when the active version, which "For" lists,
  /// doesn't have it (AC10): listed last, with its description from the
  /// latest version that has it. Null otherwise.
  ({String key, String title})? _retired(DateTime today) {
    final key = widget.initial?.practiceKey;
    if (key == null) return null;
    if (currentPlanPractices(widget.plans)
        .any((practice) => practice.practiceKey == key)) {
      return null;
    }
    final subject = choreSubject(
      practiceKey: key,
      title: widget.initial?.title,
      plans: widget.plans,
      today: today,
    );
    return (key: key, title: subject.title);
  }

  /// Whether the practice chosen in "For" isn't in the plan in effect
  /// [today], so its advice shows under "For" (AC10, S03-32 AC1, AC2).
  bool _chosenNotInPlan(DateTime today) =>
      _for != _somethingElse &&
      choreSubject(
        practiceKey: _for,
        title: null,
        plans: widget.plans,
        today: today,
      ).notInCurrentPlan;

  void _pickFor(String? value) {
    if (value == null || value == _for) return;
    setState(() {
      _for = value;
      // A preset only while no day is chosen under either kind (S03-32
      // AC9, S04-29 AC4).
      if (!presetApplies(weekdays: _weekdays, dayOfMonthChosen: _dayChosen)) {
        return;
      }
      for (final practice in currentPlanPractices(widget.plans)) {
        if (practice.practiceKey != value) continue;
        final preset = presetForFrequency(practice.frequency);
        if (preset == null) break;
        _kind = preset.kind;
        if (preset.kind == ReminderRuleKind.weekly) {
          _weekdays = {...preset.weekdays};
        } else {
          _day = preset.dayOfMonth;
        }
      }
    });
    // A preset day clears "Choose at least one day".
    if (_weekdaysKey.currentState?.hasError ?? false) {
      _weekdaysKey.currentState?.validate();
    }
  }

  void _close() {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go(AppRoutes.chores(widget.propertyId));
    }
  }

  /// Save: one at a time, and none once the editor is closing. Busy from
  /// the tap until the save ends, so Back and a tapped reminder say
  /// "Saving…" instead of asking (S04-34 AC10).
  Future<void> _save() async {
    if (_saving || _closing) return;
    setState(() => _saving = true);
    try {
      await _validateAndSave();
    } finally {
      _savingNotice.hide();
      if (mounted && !_closing) setState(() => _saving = false);
    }
  }

  Future<void> _validateAndSave() async {
    // Every error shows, and the first is brought into view (S02-7 AC7).
    if (!await validateAndReveal(_formKey.currentState!)) return;
    if (!mounted) return;
    final custom = _for == _somethingElse;
    final weekly = _kind == ReminderRuleKind.weekly;
    final initial = widget.initial;
    final fields = ReminderFields(
      propertyId: widget.propertyId,
      ruleKind: _kind,
      timeOfDay: _time,
      practiceKey: custom ? null : _for,
      title: custom ? _name.text.trim() : null,
      weekdays: weekly ? ([..._weekdays]..sort()) : const [],
      dayOfMonth: weekly ? null : _day,
      enabled: initial?.enabled ?? true,
    );
    final repository = ref.read(reminderRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    // Only the write is caught: the editor stays open with its values, and
    // Save can be tapped again (S04-34 AC9).
    try {
      if (initial == null) {
        await repository.add(fields);
      } else {
        await repository.update(initial.id, fields);
      }
    } catch (error) {
      if (!isWriteRefusal(error)) rethrow;
      messenger.showSnackBar(
        const SnackBar(content: Text(choreSaveFailedMessage)),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _closing = true);
    _close();
  }

  /// The editor's raw inputs for "Discard changes?" (D31, S04-22 AC3):
  /// what Save writes, the name as typed. The name counts only under
  /// "Something else", the days only while weekly and the day of the month
  /// only while monthly, as Save writes nothing else. Whether the chore is
  /// on isn't an input here: Save keeps it as stored.
  List<Object?> _inputs() {
    final weekly = _kind == ReminderRuleKind.weekly;
    return [
      _for,
      _for == _somethingElse ? _name.text : null,
      _kind,
      weekly ? _weekdays : null,
      weekly ? null : _day,
      _time,
    ];
  }

  Future<void> _delete() async {
    final chore = widget.initial;
    if (chore == null) return;
    final delete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(deleteChoreQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(cancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(deleteLabel),
          ),
        ],
      ),
    );
    if (delete != true || !mounted) return;
    final repository = ref.read(reminderRepositoryProvider);
    setState(() => _closing = true);
    // Leave first, so the editor never shows its chore as missing.
    _close();
    await repository.softDelete(chore.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final practices = currentPlanPractices(widget.plans);
    final today = ref.watch(todayProvider);
    final retired = _retired(today);
    final weekly = _kind == ReminderRuleKind.weekly;
    // Back asks before it drops a change (D31, S04-22 AC3).
    return DiscardGuard(
      inputs: _inputs,
      listenable: _name,
      leaving: _closing,
      // While Save runs, Back and a tapped reminder say "Saving…" and the
      // editor stays (S04-34 AC10).
      busy: _saving,
      onBusy: () => _savingNotice.show(context),
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.initial == null ? newChoreTitle : editChoreTitle),
          actions: [
            TextButton(onPressed: _save, child: const Text(saveChoreLabel)),
          ],
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: padAboveSystemBar(context, const EdgeInsets.all(16)),
            children: [
              DropdownButtonFormField<String>(
                key: const ValueKey('chore-for'),
                initialValue: _for,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: choreForLabel,
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final practice in practices)
                    DropdownMenuItem(
                      value: practice.practiceKey,
                      child: Text(
                        practice.description,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  const DropdownMenuItem(
                    value: _somethingElse,
                    child: Text(somethingElseLabel),
                  ),
                  // The chore's practice that left the plan, last (AC10).
                  if (retired != null)
                    DropdownMenuItem(
                      value: retired.key,
                      child: Text(
                        retired.title,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _pickFor,
              ),
              if (_chosenNotInPlan(today))
                const AdviceView(notInCurrentPlanAdvice),
              if (_for == _somethingElse) ...[
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('chore-name'),
                  controller: _name,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  decoration: const InputDecoration(
                    labelText: choreNameLabel,
                    border: OutlineInputBorder(),
                    errorMaxLines: 3,
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  validator: (text) => choreNameError(text ?? ''),
                ),
              ],
              const SizedBox(height: 16),
              Text(repeatsLabel, style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              SegmentedButton<ReminderRuleKind>(
                segments: const [
                  ButtonSegment(
                    value: ReminderRuleKind.weekly,
                    label: Text(weeklyLabel),
                  ),
                  ButtonSegment(
                    value: ReminderRuleKind.monthly,
                    label: Text(monthlyLabel),
                  ),
                ],
                selected: {_kind},
                onSelectionChanged: (selected) =>
                    setState(() => _kind = selected.single),
              ),
              const SizedBox(height: 8),
              if (weekly)
                FormField<Set<int>>(
                  key: _weekdaysKey,
                  initialValue: _weekdays,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (_) => choreWeekdaysError(_kind, _weekdays),
                  builder: (field) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 4,
                        children: [
                          for (final (index, label)
                              in weekdayChipLabels.indexed)
                            FilterChip(
                              label: Text(label),
                              selected: _weekdays.contains(index + 1),
                              onSelected: (selected) {
                                final next = {..._weekdays};
                                selected
                                    ? next.add(index + 1)
                                    : next.remove(index + 1);
                                setState(() => _weekdays = next);
                                field.didChange(next);
                              },
                            ),
                        ],
                      ),
                      if (field.errorText case final error?)
                        Padding(
                          padding: const EdgeInsets.only(left: 12, top: 4),
                          child: Text(
                            error,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.error,
                            ),
                          ),
                        ),
                    ],
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: DropdownButtonFormField<int>(
                    // A new key when a practice presets the day, so the field
                    // shows it.
                    key: ValueKey('chore-day-$_day'),
                    initialValue: _day,
                    decoration: const InputDecoration(
                      labelText: choreDayOfMonthLabel,
                      helperText: choreDayOfMonthHelper,
                      helperMaxLines: 3,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (var day = 1; day <= 31; day++)
                        DropdownMenuItem(value: day, child: Text('$day')),
                    ],
                    onChanged: (day) {
                      if (day == null) return;
                      setState(() {
                        _day = day;
                        _dayChosen = true;
                      });
                    },
                  ),
                ),
              const SizedBox(height: 8),
              TimeOfDayTile(
                key: const ValueKey('chore-time'),
                title: choreTimeLabel,
                minutes: _time,
                contentPadding: EdgeInsets.zero,
                onChanged: (time) => setState(() => _time = time),
              ),
              if (widget.initial != null) ...[
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _delete,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text(deleteChoreLabel),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
