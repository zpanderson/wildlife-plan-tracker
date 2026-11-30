import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/data/repositories/log_entry_repository.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/advice.dart';
import '../../core/domain/dashboard.dart';
import '../../core/domain/entry_validation.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/plan_rules.dart';
import '../../core/domain/practice_unit.dart';
import '../../core/domain/property_input.dart';
import '../forms/form_validation.dart';
import '../plan/advice_view.dart';
import '../plan/year_providers.dart';
import '../properties/current_property.dart';

/// The "Log work" form (S01-11 AC3–AC11): for the planned practice
/// [practiceKey] of the shown year's plan, or for unplanned work under
/// [activity]. Saving stores the entry and closes the form with `true`.
///
/// With [dateToday] (from the Agenda and Home's schedule sections, S02-18
/// AC3), the form is for today's year, so its date is today even when Home
/// shows a past year.
class EntryFormScreen extends ConsumerWidget {
  const EntryFormScreen({
    super.key,
    this.practiceKey,
    this.activity,
    this.dateToday = false,
  });

  final String? practiceKey;
  final Activity? activity;
  final bool dateToday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final propertyId = ref.watch(currentPropertyIdProvider);
    final year = dateToday
        ? localToday(ref.watch(clockProvider)).year
        : ref.watch(shownYearProvider);
    if (propertyId == null) return const _Message('Add a property first.');
    final yearPlan = ref.watch(
      yearPlanProvider((propertyId: propertyId, year: year)),
    );
    if (yearPlan.hasError) {
      return const _Message("Your plan couldn't be loaded.");
    }
    if (!yearPlan.hasValue) return const _Message(null);
    final (:plans, :plan) = yearPlan.requireValue;

    final key = practiceKey;
    if (key != null) {
      final practice = plan?.practice(key);
      if (practice == null) {
        return _Message("This practice isn't in your plan for $year.");
      }
      return _EntryForm(
        key: ValueKey('log-$key'),
        propertyId: propertyId,
        year: year,
        plans: plans,
        practice: practice,
        activity: practice.activity,
      );
    }
    final forActivity = activity;
    if (forActivity == null) return const _Message('Choose a practice first.');
    return _EntryForm(
      key: const ValueKey('log-unplanned'),
      propertyId: propertyId,
      year: year,
      plans: plans,
      activity: forActivity,
    );
  }
}

/// A "Log work" screen with [text], or a loading indicator when it is null.
class _Message extends StatelessWidget {
  const _Message(this.text);

  final String? text;

  @override
  Widget build(BuildContext context) {
    final message = text;
    return Scaffold(
      appBar: AppBar(title: const Text('Log work')),
      body: Center(
        child: message == null
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Text(message, textAlign: TextAlign.center),
              ),
      ),
    );
  }
}

class _EntryForm extends ConsumerStatefulWidget {
  const _EntryForm({
    super.key,
    required this.propertyId,
    required this.year,
    required this.plans,
    required this.activity,
    this.practice,
  });

  final String propertyId;

  /// The shown year: the date defaults to today in the current year, and
  /// to Dec 31 in a past one (Q13).
  final int year;
  final PropertyPlans plans;

  /// The planned practice; null for unplanned work.
  final PlannedPracticeInfo? practice;

  /// The practice's activity, or the activity picked for unplanned work.
  final Activity activity;

  @override
  ConsumerState<_EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends ConsumerState<_EntryForm> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _hours = TextEditingController();
  final _cost = TextEditingController();
  final _performedBy = TextEditingController();
  final _notes = TextEditingController();
  final _whatWasDone = TextEditingController();
  late final TextEditingController _startText;
  late final TextEditingController _endText;
  late DateTime _start;
  late DateTime _end;
  late Activity _activity;
  PracticeUnit? _unit;
  var _range = false;
  var _saving = false;

  /// Fields checked again when another changes (S02-7 AC6).
  final _startKey = GlobalKey<FormFieldState<String>>();
  final _endKey = GlobalKey<FormFieldState<String>>();
  final _unitKey = GlobalKey<FormFieldState<PracticeUnit>>();

  bool get _isUnplanned => widget.practice == null;

  DateTime _today() => localToday(ref.read(clockProvider));

  @override
  void initState() {
    super.initState();
    final today = _today();
    _start = widget.year >= today.year
        ? today
        : DateTime.utc(widget.year, 12, 31);
    _end = _start;
    _startText = TextEditingController(text: formatDate(_start));
    _endText = TextEditingController(text: formatDate(_end));
    _activity = widget.activity;
  }

  @override
  void dispose() {
    for (final controller in [
      _amount,
      _hours,
      _cost,
      _performedBy,
      _notes,
      _whatWasDone,
      _startText,
      _endText,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  EntryValidation _validate() {
    final today = _today();
    return validateEntry(
      EntryInput(
        startDate: _start,
        endDate: _range ? _end : null,
        isUnplanned: _isUnplanned,
        unit: widget.practice?.unit ?? _unit,
        amount: _amount.text,
        hours: _hours.text,
        cost: _cost.text,
        performedBy: _performedBy.text,
        notes: _notes.text,
        whatWasDone: _whatWasDone.text,
      ),
      today: today,
    );
  }

  /// The advice under the date when the practice isn't in the plan for the
  /// date's year (S02-19 AC17); null for unplanned work.
  Advice? _planYearAdvice() {
    final practice = widget.practice;
    if (practice == null) return null;
    final year = _start.year;
    return entryPlanYearAdvice(
      description: practice.description,
      year: year,
      practiceAppliesInYear:
          widget.plans
              .forYear(year, _today())
              ?.practice(practice.practiceKey) !=
          null,
    );
  }

  String? _error(EntryField field) => _validate()[field];

  void _setStart(DateTime day) {
    _start = day;
    _startText.text = formatDate(day);
    if (!_range) _setEnd(day);
  }

  void _setEnd(DateTime day) {
    _end = day;
    _endText.text = formatDate(day);
  }

  /// Opens the date picker for the start (or only) date, or for the end
  /// date when [end]. It offers Jan 1 of the oldest selectable year through
  /// today (S01-11 AC4).
  Future<void> _pickDate({required bool end}) async {
    final today = _today();
    final oldest = selectableYears(widget.plans.oldestStartYear, today).last;
    final first = DateTime(oldest);
    final last = DateTime(today.year, today.month, today.day);
    final current = end ? _end : _start;
    var initial = DateTime(current.year, current.month, current.day);
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked == null || !mounted) return;
    final day = DateTime.utc(picked.year, picked.month, picked.day);
    setState(() => end ? _setEnd(day) : _setStart(day));
    // A picked date is checked at once, and the end date again when the
    // start changes (S02-7 AC6).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!end) _startKey.currentState?.validate();
      if (_range) _endKey.currentState?.validate();
    });
  }

  void _setRange(bool on) {
    setState(() {
      _range = on;
      if (on) _setEnd(_start);
    });
  }

  /// Amount changed: the acreage warning follows it, and an unplanned
  /// entry's unit is checked again (S02-7 AC6, AC9).
  void _amountChanged(String _) {
    setState(() {});
    if (_isUnplanned) _unitKey.currentState?.validate();
  }

  Future<void> _save() async {
    if (_saving) return;
    // Every error shows, and the first is brought into view (S02-7 AC7).
    if (!await validateAndReveal(_formKey.currentState!)) return;
    if (!mounted) return;
    final values = _validate().values;
    if (values == null) return;
    setState(() => _saving = true);
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final practice = widget.practice;
    try {
      await ref
          .read(logEntryRepositoryProvider)
          .add(
            EntryFields(
              propertyId: widget.propertyId,
              practiceKey: practice?.practiceKey,
              activity: practice?.activity ?? _activity,
              startDate: values.startDate,
              endDate: values.endDate,
              amount: values.amount,
              // The practice's unit is copied onto the entry (LOG-3).
              unit: practice?.unit ?? values.unit,
              description: values.description,
              hours: values.hours,
              costCents: values.costCents,
              performedBy: values.performedBy,
              notes: values.notes,
            ),
          );
      router.pop(true);
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(content: Text("The entry couldn't be saved.")),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final practice = widget.practice;
    const number = TextInputType.numberWithOptions(decimal: true);
    final totalAcres = ref
        .watch(propertyProvider(widget.propertyId))
        .value
        ?.totalAcres;
    final amountWarning = acresOverTotalWarning(
      _amount.text,
      inAcres: (practice?.unit ?? _unit) == PracticeUnit.acres,
      totalAcres: totalAcres,
    );
    final warning = amountWarning == null ? null : FieldWarning(amountWarning);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Log work'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save'),
          ),
        ],
      ),
      // Each field checks itself as the user types (S02-7 AC5); a
      // form-level mode would check every field once any one changed.
      body: Form(
        key: _formKey,
        // A column, not a lazy list, so every field is built and checked.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (practice != null)
                Padding(
                  key: const ValueKey('log-header'),
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        practice.description,
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        practice.activity.label,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                _gap(
                  DropdownButtonFormField<Activity>(
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    initialValue: _activity,
                    decoration: _decoration('Activity'),
                    isExpanded: true,
                    items: [
                      for (final activity in Activity.values)
                        DropdownMenuItem(
                          value: activity,
                          child: Text(activity.label),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _activity = value ?? _activity),
                  ),
                ),
                _gap(
                  TextFormField(
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    controller: _whatWasDone,
                    decoration: _decoration('What was done'),
                    validator: (_) => _error(EntryField.whatWasDone),
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ),
              ],
              if (!_range)
                _dateField(
                  'Date',
                  _startText,
                  EntryField.startDate,
                  end: false,
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: SwitchListTile(
                  title: const Text('Date range'),
                  value: _range,
                  onChanged: _setRange,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                ),
              ),
              if (_range) ...[
                _dateField(
                  'Start date',
                  _startText,
                  EntryField.startDate,
                  end: false,
                ),
                _dateField('End date', _endText, EntryField.endDate, end: true),
              ],
              if (practice != null)
                _gap(
                  TextFormField(
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    controller: _amount,
                    decoration: _decoration('Amount').copyWith(
                      suffixText: practice.unit.label,
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      helper: warning,
                    ),
                    onChanged: _amountChanged,
                    validator: (_) => _error(EntryField.amount),
                    keyboardType: number,
                  ),
                )
              else
                _gap(
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          controller: _amount,
                          decoration: _decoration('Amount')
                              .copyWith(helper: warning),
                          onChanged: _amountChanged,
                          validator: (_) => _error(EntryField.amount),
                          keyboardType: number,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<PracticeUnit>(
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          key: _unitKey,
                          initialValue: _unit,
                          decoration: _decoration('Unit'),
                          isExpanded: true,
                          items: [
                            for (final unit in PracticeUnit.values)
                              DropdownMenuItem(
                                value: unit,
                                child: Text(unit.label),
                              ),
                          ],
                          validator: (_) => _error(EntryField.unit),
                          onChanged: (value) => setState(() => _unit = value),
                        ),
                      ),
                    ],
                  ),
                ),
              _gap(
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _hours,
                  decoration: _decoration('Hours worked'),
                  validator: (_) => _error(EntryField.hours),
                  keyboardType: number,
                ),
              ),
              _gap(
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _cost,
                  decoration: _decoration('Cost').copyWith(
                    prefixText: r'$',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                  ),
                  validator: (_) => _error(EntryField.cost),
                  keyboardType: number,
                ),
              ),
              _gap(
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _performedBy,
                  decoration: _decoration('Performed by'),
                  validator: (_) => _error(EntryField.performedBy),
                  textCapitalization: TextCapitalization.words,
                ),
              ),
              _gap(
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _notes,
                  decoration: _decoration('Notes'),
                  validator: (_) => _error(EntryField.notes),
                  minLines: 2,
                  maxLines: 6,
                  textCapitalization: TextCapitalization.sentences,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dateField(
    String label,
    TextEditingController controller,
    EntryField field, {
    required bool end,
  }) => _gap(
    KeyedSubtree(
      key: ValueKey('date-$label'),
      child: TextFormField(
        autovalidateMode: AutovalidateMode.onUserInteraction,
        key: field == EntryField.startDate ? _startKey : _endKey,
        controller: controller,
        readOnly: true,
        decoration: _decoration(label).copyWith(
          suffixIcon: const Icon(Icons.calendar_today_outlined),
          helper: switch (field == EntryField.startDate
              ? _planYearAdvice()
              : null) {
            final advice? => AdviceView(
              advice,
              key: const ValueKey('plan-year-advice'),
            ),
            null => null,
          },
        ),
        validator: (_) => _error(field),
        onTap: () => _pickDate(end: end),
      ),
    ),
  );

  static InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    border: const OutlineInputBorder(),
    errorMaxLines: 3,
  );

  static Widget _gap(Widget child) =>
      Padding(padding: const EdgeInsets.only(bottom: 16), child: child);
}
