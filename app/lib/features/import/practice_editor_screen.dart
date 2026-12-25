import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/import_steps.dart';
import '../../core/app/plan_reading_providers.dart';
import '../../core/app/today.dart';
import '../../core/catalog/catalog.dart';
import '../../core/catalog/catalog_provider.dart';
import '../../core/data/database.dart';
import '../../core/data/mappers.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/plan_repository.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/advice.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/frequency.dart';
import '../../core/domain/form_changes.dart';
import '../../core/domain/map/map_feature.dart' show MapFeatureInfo;
import '../../core/domain/map/practice_on_map.dart';
import '../../core/domain/number_input.dart';
import '../../core/domain/plan_labels.dart';
import '../../core/domain/plan_reading/plan_form.dart' show PracticeWords;
import '../../core/domain/plan_reading/plan_reading.dart';
import '../../core/domain/plan_reading/plan_reading_texts.dart';
import '../../core/domain/plan_rules.dart';
import '../../core/domain/practice_input.dart';
import '../../core/domain/practice_unit.dart';
import '../../core/domain/property_input.dart';
import '../../core/domain/text_input.dart';
import '../../core/domain/timing_window.dart';
import '../../core/widgets/action_bar.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/discard_guard.dart';
import '../../core/widgets/form_validation.dart';
import '../../core/widgets/learn_more.dart';
import '../../core/widgets/practice_places_row.dart';
import '../../core/widgets/system_bar.dart';
import 'target_from_places.dart';
import 'wizard_draft.dart';
import '../../core/widgets/destructive.dart';

/// A failed Save (S04-34 AC9).
const practiceSaveFailedMessage = "The practice couldn't be saved.";

/// The practice editor (S01-9 AC3–AC9): a new practice under [activity]
/// (prefilled from the catalog entry [catalogKey] when given), or the draft
/// practice [practiceId]. Saving writes to the draft at once (IMP-2).
class PracticeEditorScreen extends ConsumerWidget {
  const PracticeEditorScreen({
    super.key,
    required this.propertyId,
    this.practiceId,
    this.activity,
    this.catalogKey,
    this.mode = WizardMode.importPlan,
  });

  final String propertyId;
  final String? practiceId;
  final Activity? activity;
  final String? catalogKey;

  /// The wizard whose draft the practice belongs to (S02-13).
  final WizardMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = practiceId == null ? 'Add practice' : 'Edit practice';
    final draft = ref.watch(wizardDraftProvider(mode, propertyId));
    if (!draft.hasValue) {
      return _Message(title: title, loading: !draft.hasError);
    }
    final version = draft.value;
    if (version == null) {
      return _Message(
        title: title,
        text: switch (mode) {
          WizardMode.importPlan => 'This plan import is no longer open.',
          WizardMode.editPlan => editNoLongerOpenMessage,
        },
      );
    }

    final id = practiceId;
    if (id != null) {
      final practices = ref.watch(practicesProvider(version.id));
      if (!practices.hasValue) {
        return _Message(title: title, loading: !practices.hasError);
      }
      final practice = practices.requireValue
          .where((p) => p.id == id)
          .firstOrNull;
      if (practice == null) {
        return _Message(title: title, text: 'This practice no longer exists.');
      }
      return _PracticeForm(
        key: ValueKey(practice.id),
        propertyId: propertyId,
        draftId: version.id,
        plan: version.toInfo(),
        activity: practice.activity,
        existing: practice,
      );
    }

    final forActivity = activity;
    if (forActivity == null) {
      return _Message(title: title, text: 'Choose an activity first.');
    }
    final key = catalogKey;
    CatalogPractice? entry;
    if (key != null) {
      final catalog = ref.watch(catalogProvider);
      if (!catalog.hasValue) {
        return _Message(title: title, loading: !catalog.hasError);
      }
      entry = catalog.requireValue.byKey(key);
    }
    return _PracticeForm(
      propertyId: propertyId,
      draftId: version.id,
      plan: version.toInfo(),
      activity: forActivity,
      catalogEntry: entry,
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, this.text, this.loading = false});

  final String title;
  final String? text;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: loading
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  text ?? "This practice couldn't be loaded.",
                  textAlign: TextAlign.center,
                ),
              ),
      ),
    );
  }
}

/// Labels for the "Frequency" choices.
const _frequencyLabels = {
  FrequencyKind.once: 'Once',
  FrequencyKind.times: 'Set number of times',
  FrequencyKind.weekly: 'Weekly',
  FrequencyKind.monthly: 'Monthly',
  FrequencyKind.ongoing: 'Ongoing',
};

class _PracticeForm extends ConsumerStatefulWidget {
  const _PracticeForm({
    super.key,
    required this.propertyId,
    required this.draftId,
    required this.plan,
    required this.activity,
    this.existing,
    this.catalogEntry,
  });

  final String propertyId;
  final String draftId;

  /// The draft the practice belongs to, for its plan years (S02-15).
  final PlanVersionInfo plan;
  final Activity activity;
  final PlannedPractice? existing;
  final CatalogPractice? catalogEntry;

  @override
  ConsumerState<_PracticeForm> createState() => _PracticeFormState();
}

class _PracticeFormState extends ConsumerState<_PracticeForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _description;
  late final TextEditingController _target;
  late final TextEditingController _location;
  late final TextEditingController _times;
  PracticeUnit? _unit;
  late int _startMonth;
  late int _endMonth;
  late FrequencyKind _frequency;

  /// "Every plan year" (S02-15 AC1): on means `years` is empty.
  late bool _everyYear;

  /// The chosen plan years while "Every plan year" is off.
  late final Set<int> _years;

  /// The years offered as chips, worked out once from the plan's years,
  /// today and the saved years (S02-15 AC1, AC2).
  late final List<int> _yearChoices;

  /// The editor's life: its inputs, Save and leaving (D42, S05-19). While
  /// Save runs, Back and a tapped reminder say "Saving… The form closes
  /// when it's saved." (S04-34 AC10); once it has saved, or "Delete" was
  /// chosen, "Discard changes?" doesn't ask (S04-22).
  late final _session = FormSession(
    inputs: _inputs,
    ask: () => askDiscardChanges(
      context,
      text: DiscardTexts.withPlaces(DiscardTexts.text, _drawnMeanwhile()),
    ),
  );

  /// The places ticked here (S15-7); null until "Choose places" or "Choose
  /// it" changed them. They are kept here until Save writes them with the
  /// practice, and go with the editor otherwise (D103).
  Set<String>? _ticked;

  /// The ids of the property's places as the editor opened.
  Set<String>? _placesBefore;

  /// The names of the places put on the map from here, which stay there.
  List<String> _drawnMeanwhile() => [
    if (_placesBefore case final before?)
      for (final place in _live)
        if (!before.contains(place.id)) place.name,
  ];

  List<MapFeatureInfo> get _live =>
      ref.read(livePlacesProvider(widget.propertyId)).value ?? const [];

  /// The places the practice has on the map; none for a new one.
  Set<String> get _saved => switch (widget.existing) {
    final existing? =>
      ref
              .read(placeUsesProvider(widget.propertyId))
              .value
              ?.placesOf(existing.practiceKey) ??
          const {},
    null => const {},
  };

  /// Ticks [ids]; the ones it has already are no change.
  void _tick(Set<String> ids) =>
      setState(() => _ticked = setEquals(ids, _saved) ? null : {...ids});

  Future<void> _choosePlaces() async {
    // The keyboard doesn't come back over the row.
    FocusManager.instance.primaryFocus?.unfocus();
    final words = _description.text.trim();
    final ids = await context.push<Set<String>>(
      AppRoutes.choosePlaces(
        widget.propertyId,
        practice: words.isEmpty ? thisPracticeLabel : words,
        catalogKey: _catalogKey,
        unit: _unit,
        target: readPositiveNumber(_target.text).value,
        planWords: trimToNull(collapseSpaces(_location.text)),
        chosen: _ticked ?? _saved,
      ),
    );
    if (ids != null && mounted) _tick(ids);
  }

  String? get _catalogKey => switch (widget.existing) {
    final existing? => existing.catalogKey,
    null => widget.catalogEntry?.key,
  };

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final entry = widget.catalogEntry;
    final target = existing?.targetAmount;
    _description = TextEditingController(
      text: existing?.description ?? entry?.name,
    );
    _target = TextEditingController(
      text: target == null ? '' : formatNumber(target),
    );
    _location = TextEditingController(text: existing?.location);
    _unit = existing?.unit ?? entry?.defaultUnit;
    final window = existing == null
        ? entry?.defaultWindow ?? TimingWindow.yearRound
        : TimingWindow(existing.windowStartMonth, existing.windowEndMonth);
    _startMonth = window.startMonth;
    _endMonth = window.endMonth;
    final frequency = existing == null
        ? entry?.defaultFrequency ?? Frequency.once
        : Frequency.of(existing.frequencyKind, existing.frequencyCount);
    _frequency = frequency.kind;
    _times = TextEditingController(text: frequency.count?.toString());
    final savedYears = existing?.years ?? const <int>[];
    _everyYear = savedYears.isEmpty;
    _years = {...savedYears};
    _yearChoices = practiceYearChoices(
      startYear: widget.plan.startYear,
      endYear: widget.plan.endYear,
      currentYear: ref.read(todayProvider).year,
      saved: savedYears,
    );
  }

  /// The years to save: empty for every plan year, else the chosen ones,
  /// ascending (S02-15 AC4).
  List<int> get _savedYears =>
      _everyYear ? const [] : (_years.toList()..sort());

  /// The editor's raw inputs for "Discard changes?" (D31, S04-22 AC4):
  /// what Save writes, each text as typed. "Times a year" counts only with
  /// "Set number of times", and the years only with "Every plan year" off,
  /// as Save writes nothing else.
  List<Object?> _inputs() => [
    _description,
    _target,
    _unit,
    _location,
    _startMonth,
    _endMonth,
    _frequency,
    _frequency == FrequencyKind.times ? _times : null,
    _everyYear,
    _savedYears,
    _ticked,
  ];

  @override
  void dispose() {
    _session.dispose();
    _description.dispose();
    _target.dispose();
    _location.dispose();
    _times.dispose();
    super.dispose();
  }

  /// Save: one at a time, and none once the editor is closing. Busy from
  /// the tap until the save ends, so Back and a tapped reminder say
  /// "Saving…" instead of asking (S04-34 AC10). Only the write is caught:
  /// the editor stays open with its values, and Save can be tapped again
  /// (S04-34 AC9).
  Future<void> _save() {
    final router = GoRouter.of(context);
    return _session.save(
      // Every error shows, and the first is brought into view (S02-7 AC7).
      check: () => validateAndReveal(_formKey.currentState!),
      write: _write,
      refused: practiceSaveFailedMessage,
      done: (_) {
        // Saved: Back no longer asks, and the form isn't registered
        // (S04-22).
        _session.leave();
        router.pop();
      },
    );
  }

  Future<void> _write() async {
    final existing = widget.existing;
    final fields = PracticeFields(
      activity: widget.activity,
      description: _description.text.trim(),
      unit: _unit!,
      targetAmount: readPositiveNumber(_target.text).value,
      location: trimToNull(collapseSpaces(_location.text)),
      catalogKey: _catalogKey,
      years: _savedYears,
      window: TimingWindow(_startMonth, _endMonth),
      frequency: _frequency == FrequencyKind.times
          ? Frequency.times(int.parse(_times.text.trim()))
          : Frequency.of(_frequency),
    );
    final plans = ref.read(planRepositoryProvider);
    if (existing == null) {
      await plans.addPractice(
        widget.draftId,
        fields,
        placeIds: _ticked ?? const {},
      );
    } else {
      await plans.updatePractice(existing.id, fields, placeIds: _ticked);
    }
  }

  /// "Delete this practice?" (S01-9 AC9), which also says the practice's
  /// logged work is kept when it has entries (S02-13 AC13).
  Future<void> _delete(PlannedPractice practice) async {
    final keys = await ref
        .read(logEntryRepositoryProvider)
        .getRecentPracticeKeys(widget.propertyId);
    if (!mounted) return;
    final hasWork = keys.contains(practice.practiceKey);
    final delete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this practice?'),
        content: hasWork ? const Text(workLoggedKeptMessage) : null,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: destructiveTextStyle(context),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (delete != true || !mounted) return;
    final plans = ref.read(planRepositoryProvider);
    _session.leave();
    // Leave first, so this screen never shows the practice as missing.
    GoRouter.of(context).pop();
    await plans.deletePractice(practice.id);
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    final unit = _unit;
    final totalAcres = ref
        .watch(propertyProvider(widget.propertyId))
        .value
        ?.totalAcres;
    final targetWarning = acresOverTotalWarning(
      _target.text,
      inAcres: unit == PracticeUnit.acres,
      totalAcres: totalAcres,
    );
    // What the attached plan says of this practice (S14-4): its words beside
    // the amount and the months, and a mark while the amount is still its.
    final says = ref.watch(planSaysProvider(widget.draftId));
    final catalogKey = _catalogKey;
    final read = says.practices(widget.activity, catalogKey);
    final amountFromPlan = says.amount(
      widget.activity,
      catalogKey,
      readPositiveNumber(_target.text).value,
      unit,
    );
    // Its places on the map, saved or ticked here, which may measure its
    // target (S15-7, S15-8).
    final loaded =
        ref.watch(placeUsesProvider(widget.propertyId)).hasValue &&
        ref.watch(catalogProvider).hasValue;
    final live = ref.watch(livePlacesProvider(widget.propertyId)).value;
    if (live != null) _placesBefore ??= {for (final place in live) place.id};
    final placeIds = _ticked ?? _saved;
    final monthItems = [
      for (var month = 1; month <= 12; month++)
        DropdownMenuItem(value: month, child: Text(monthShortName(month))),
    ];
    // Back asks before it drops a change (D31, S04-22 AC4); the wizard's
    // own prompts are on its screens, under this one.
    return DiscardGuard(
      session: _session,
      child: Scaffold(
        appBar: AppBar(
          title: Text(existing == null ? 'Add practice' : 'Edit practice'),
        ),
        // Each field checks itself as the user types (S02-7 AC5); a
        // form-level mode would check every field once any one changed.
        // Save is in the bottom bar (S08-2, L1).
        bottomNavigationBar: ListenableBuilder(
          listenable: _session,
          builder: (context, _) => BottomActionBar(
            label: 'Save',
            onPressed: _session.canSave ? _save : null,
          ),
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: padAboveSystemBar(context, const EdgeInsets.all(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.activity.label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                _gap(
                  TextFormField(
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    controller: _description,
                    decoration: _fieldDecoration('Description'),
                    validator: (text) => practiceDescriptionError(text ?? ''),
                    // The plan-years advice names the practice (S02-15 AC7).
                    onChanged: (_) => setState(() {}),
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ),
                _WhereSection(
                  propertyId: widget.propertyId,
                  catalogKey: catalogKey,
                  unit: unit,
                  placeIds: placeIds,
                  location: _location,
                  onChoose: loaded && live != null ? _choosePlaces : null,
                  onTick: (id) => _tick({...placeIds, id}),
                ),
                _gap(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        controller: _target,
                        decoration: _fieldDecoration('Target amount').copyWith(
                          suffixText: unit?.label,
                          helper: targetWarning == null
                              ? (amountFromPlan
                                    ? const Text(fromYourPlanLabel)
                                    : null)
                              : FieldWarning(targetWarning),
                        ),
                        // The warning follows the amount as it is typed (AC9).
                        onChanged: (_) => setState(() {}),
                        validator: (text) => targetAmountError(text ?? ''),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      TargetFromPlaces(
                        propertyId: widget.propertyId,
                        placeIds: placeIds,
                        catalogKey: catalogKey,
                        unit: unit,
                        target: _target,
                        onUse: (amount) =>
                            setState(() => _target.text = formatNumber(amount)),
                      ),
                    ],
                  ),
                ),
                _PlanWords(
                  key: const ValueKey('plan-words-amount'),
                  words: [
                    for (final practice in read) ...[
                      ...?practice.amount?.written,
                      for (final words in practice.words)
                        if (!_besideMonths(words)) words,
                    ],
                  ],
                ),
                _gap(
                  DropdownButtonFormField<PracticeUnit>(
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    initialValue: unit,
                    isExpanded: true,
                    decoration: _fieldDecoration('Unit'),
                    items: [
                      for (final value in PracticeUnit.values)
                        DropdownMenuItem(
                          value: value,
                          child: Text(value.label),
                        ),
                    ],
                    validator: (value) =>
                        value == null ? 'Choose a unit' : null,
                    onChanged: (value) => setState(() => _unit = value),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        initialValue: _startMonth,
                        isExpanded: true,
                        decoration: _fieldDecoration('Window starts'),
                        items: monthItems,
                        onChanged: (value) =>
                            setState(() => _startMonth = value ?? _startMonth),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        initialValue: _endMonth,
                        isExpanded: true,
                        decoration: _fieldDecoration('Window ends'),
                        items: monthItems,
                        onChanged: (value) =>
                            setState(() => _endMonth = value ?? _endMonth),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        windowPreview(TimingWindow(_startMonth, _endMonth)),
                        key: const ValueKey('window-preview'),
                      ),
                      _CatalogWindowAdvice(
                        catalogKey: existing == null
                            ? widget.catalogEntry?.key
                            : existing.catalogKey,
                        window: TimingWindow(_startMonth, _endMonth),
                      ),
                    ],
                  ),
                ),
                _PlanWords(
                  key: const ValueKey('plan-words-months'),
                  words: [
                    for (final practice in read)
                      for (final words in practice.words)
                        if (_besideMonths(words)) words,
                  ],
                ),
                _gap(
                  DropdownButtonFormField<FrequencyKind>(
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    initialValue: _frequency,
                    // Long labels ("Set number of times") wrap to the width
                    // instead of overflowing on narrow screens or large text.
                    isExpanded: true,
                    decoration: _fieldDecoration('Frequency'),
                    items: [
                      for (final MapEntry(:key, :value)
                          in _frequencyLabels.entries)
                        DropdownMenuItem(value: key, child: Text(value)),
                    ],
                    onChanged: (value) =>
                        setState(() => _frequency = value ?? _frequency),
                  ),
                ),
                if (_frequency == FrequencyKind.times)
                  _gap(
                    TextFormField(
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      controller: _times,
                      decoration: _fieldDecoration('Times a year'),
                      validator: (text) => timesAYearError(text ?? ''),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                _PlanYearsSection(
                  choices: _yearChoices,
                  everyYear: _everyYear,
                  selected: _years,
                  advice: practiceYearsAdvice(
                    PlannedPracticeInfo(
                      practiceKey: existing?.practiceKey ?? '',
                      activity: widget.activity,
                      description: _description.text.trim().isEmpty
                          ? thisPracticeLabel
                          : _description.text.trim(),
                      unit: unit ?? PracticeUnit.acres,
                      years: _savedYears,
                    ),
                    widget.plan,
                  ),
                  onEveryYearChanged: (value) =>
                      setState(() => _everyYear = value),
                  onToggle: (year, selected) => setState(
                    () => selected ? _years.add(year) : _years.remove(year),
                  ),
                ),
                LearnMoreSection(
                  catalogKey: existing == null
                      ? widget.catalogEntry?.key
                      : existing.catalogKey,
                ),
                if (existing != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _delete(existing),
                      style: destructiveTextStyle(context),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete practice'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The plan's dates, and its "Additional Information", which often says
  /// when; its other words go beside the amount.
  static bool _besideMonths(ReadWords words) =>
      words.kind == PracticeWords.dates || words.kind == PracticeWords.notes;

  static Widget _gap(Widget child) =>
      Padding(padding: const EdgeInsets.only(bottom: 16), child: child);
}

InputDecoration _fieldDecoration(String label) => InputDecoration(
  labelText: label,
  border: const OutlineInputBorder(),
  errorMaxLines: 3,
);

/// The words of the editor's "Where" (S15-7).
abstract final class WhereTexts {
  static const title = 'Where';
  static const placesOnMap = 'Places on the map';
  static const planWords = "In the plan's words";
  static const chooseIt = 'Choose it';

  static String onYourMap(String name) => '"$name" is on your map.';
}

/// "Where" (S15-7; docs/design/plan-places.md 2 and 4.3): the practice's
/// places on the map, which a tap changes, and the plan's own words, which
/// are never turned into a place unasked (D104). Words that are exactly a
/// place's name offer that place.
class _WhereSection extends ConsumerWidget {
  const _WhereSection({
    required this.propertyId,
    required this.catalogKey,
    required this.unit,
    required this.placeIds,
    required this.location,
    required this.onChoose,
    required this.onTick,
  });

  final String propertyId;
  final String? catalogKey;
  final PracticeUnit? unit;

  /// The places chosen, saved or not.
  final Set<String> placeIds;
  final TextEditingController location;

  /// Null while the places load.
  final VoidCallback? onChoose;
  final ValueChanged<String> onTick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(livePlacesProvider(propertyId)).value;
    final catalog = ref.watch(catalogProvider).value;
    final today = ref.watch(todayProvider);
    final onMap = live == null || catalog == null
        ? null
        : practiceOnMap(
            catalog,
            catalogKey: catalogKey,
            unit: unit,
            target: null,
            chosenIds: placeIds,
            live: live,
            today: today,
          );
    return Padding(
      key: const ValueKey('practice-where'),
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              WhereTexts.title,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          PlacesRow(
            label: WhereTexts.placesOnMap,
            labelWidth: 144,
            value: onMap?.chosenText ?? '',
            detail: onMap?.names,
            onTap: onChoose,
          ),
          const SizedBox(height: 8),
          TextFormField(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: location,
            decoration: _fieldDecoration(WhereTexts.planWords),
            validator: (text) => locationError(text ?? ''),
            textCapitalization: TextCapitalization.sentences,
          ),
          ValueListenableBuilder(
            valueListenable: location,
            builder: (context, typed, _) {
              final place = placeInPlanWords(
                typed.text,
                live ?? const [],
                chosen: placeIds,
                today: today,
              );
              if (place == null || onChoose == null) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                child: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(WhereTexts.onYourMap(place.name)),
                    OutlinedButton(
                      key: const ValueKey('choose-plan-words'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: () => onTick(place.id),
                      child: const Text(WhereTexts.chooseIt),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// The attached plan's own words about a practice (S14-4), or nothing.
class _PlanWords extends StatelessWidget {
  const _PlanWords({super.key, required this.words});

  final List<ReadWords> words;

  @override
  Widget build(BuildContext context) {
    if (words.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(yourPlanSaysLabel, style: theme.textTheme.labelLarge),
          for (final line in words)
            Text(otherWords(line), style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

/// The advice under the window preview while a catalog practice keeps the
/// catalog's default window (S02-19 AC9). Nothing for a custom practice,
/// once the window is changed, or while the catalog loads.
class _CatalogWindowAdvice extends ConsumerWidget {
  const _CatalogWindowAdvice({required this.catalogKey, required this.window});

  final String? catalogKey;
  final TimingWindow window;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = catalogKey;
    final entry = key == null
        ? null
        : ref.watch(catalogProvider).value?.byKey(key);
    final first = entry?.references.firstOrNull;
    final advice = catalogWindowAdvice(
      defaultWindow: entry?.defaultWindow,
      window: window,
      tpwdRef: entry?.tpwdRef,
      firstReference: first == null
          ? null
          : AdviceLink(title: first.title, url: first.url),
    );
    return advice == null
        ? const SizedBox.shrink()
        : AdviceView(advice, key: const ValueKey('catalog-window-advice'));
  }
}

/// The editor's "Plan years" (S02-15 AC1–AC3, AC7): the switch "Every plan
/// year" and, when it is off, one `FilterChip` per year in [choices]. With
/// none chosen, Save shows "Choose at least one year" under the chips and
/// doesn't save. A practice limited only to years outside the plan's shows
/// [advice], which never blocks.
class _PlanYearsSection extends StatelessWidget {
  const _PlanYearsSection({
    required this.choices,
    required this.everyYear,
    required this.selected,
    required this.advice,
    required this.onEveryYearChanged,
    required this.onToggle,
  });

  final List<int> choices;
  final bool everyYear;
  final Set<int> selected;
  final Advice? advice;
  final ValueChanged<bool> onEveryYearChanged;
  final void Function(int year, bool selected) onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final advice = this.advice;
    return Padding(
      key: const ValueKey('practice-years'),
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              practiceYearsSectionLabel,
              style: theme.textTheme.titleSmall,
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(everyPlanYearLabel),
            value: everyYear,
            onChanged: onEveryYearChanged,
          ),
          if (!everyYear)
            FormField<Set<int>>(
              key: const ValueKey('practice-years-field'),
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (_) =>
                  practiceYearsError(everyYear: everyYear, selected: selected),
              builder: (field) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final year in choices)
                        FilterChip(
                          label: Text('$year'),
                          selected: selected.contains(year),
                          onSelected: (value) {
                            onToggle(year, value);
                            field.didChange(selected);
                          },
                        ),
                    ],
                  ),
                  if (field.errorText case final error?)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, left: 12),
                      child: Text(
                        error,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (!everyYear && advice != null)
            AdviceView(advice, key: const ValueKey('practice-years-advice')),
        ],
      ),
    );
  }
}
