import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/route_visibility.dart';
import '../../core/app/today.dart';
import '../../core/data/census_mappers.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/route_visibility_repository.dart';
import '../../core/domain/census/census_records.dart';
import '../../core/domain/census/census_validation.dart';
import '../../core/domain/census/visible_acres.dart';
import '../../core/domain/entry_validation.dart' show notesError;
import '../../core/domain/formatting.dart' show formatDate;
import '../../core/domain/number_input.dart';
import '../../core/domain/write_refusal.dart';
import '../../core/widgets/action_bar.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/discard_guard.dart';
import '../../core/widgets/form_validation.dart';
import '../../core/widgets/system_bar.dart';
import '../../core/widgets/destructive.dart';

/// The first day "In effect from" offers: Jan 1, 1900.
final _earliestDate = DateTime(1900);

/// "Add a measurement" ([measurementId] null) or "Edit measurement" of
/// route [featureId] (S07-6 AC3 to AC5): "In effect from" (a date, or "From
/// the beginning"), "Visible acres", "Miles driven" and "Notes", each
/// checked as typed; "Save" writes, only what changed on an edit (D41), and
/// returns to the list; "Delete measurement" asks first. A measurement from
/// visibility readings (S07-16, made on another phone) shows "From 78
/// visibility readings" in place of "Visible acres", and keeps them.
class MeasurementEditorScreen extends ConsumerStatefulWidget {
  const MeasurementEditorScreen({
    super.key,
    required this.featureId,
    this.measurementId,
  });

  final String featureId;

  /// The measurement to edit; null for a new one.
  final String? measurementId;

  @override
  ConsumerState<MeasurementEditorScreen> createState() =>
      _MeasurementEditorScreenState();
}

class _MeasurementEditorScreenState
    extends ConsumerState<MeasurementEditorScreen> {
  /// The measurement as the editor opened it, kept once found: once it is
  /// deleted from here, the editor closes on its own rather than saying it
  /// is gone.
  RouteVisibilityInfo? _initial;

  /// Whether the route had no measurement when "Add a measurement" opened:
  /// "From the beginning" starts on for its first (AC3).
  bool? _first;

  String get _title => widget.measurementId == null
      ? VisibleAcresTexts.add
      : VisibleAcresTexts.edit;

  @override
  Widget build(BuildContext context) {
    final feature = ref.watch(routeFeatureProvider(widget.featureId));
    final rows = ref.watch(routeMeasurementsProvider(widget.featureId));
    if (feature.hasError || rows.hasError) {
      return _Message(_title, VisibleAcresTexts.loadFailed);
    }
    if (!feature.hasValue || !rows.hasValue) return _Message(_title, null);
    final stored = feature.requireValue;
    if (stored == null || stored.deletedAt != null) {
      return _Message(_title, VisibleAcresTexts.featureDeleted);
    }
    final id = widget.measurementId;
    if (id != null) {
      _initial ??= rows.requireValue.where((row) => row.id == id).firstOrNull;
      if (_initial == null) {
        return _Message(_title, VisibleAcresTexts.measurementDeleted);
      }
    } else {
      _first ??= rows.requireValue.isEmpty;
    }
    return _MeasurementForm(
      key: ValueKey(id ?? 'new'),
      title: _title,
      featureId: widget.featureId,
      propertyId: stored.propertyId,
      initial: _initial,
      first: _first ?? false,
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.title, this.text);

  final String title;

  /// The message, or null while loading.
  final String? text;

  @override
  Widget build(BuildContext context) {
    final text = this.text;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: text == null
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  text,
                  key: const ValueKey('measurement-message'),
                  textAlign: TextAlign.center,
                ),
              ),
      ),
    );
  }
}

class _MeasurementForm extends ConsumerStatefulWidget {
  const _MeasurementForm({
    super.key,
    required this.title,
    required this.featureId,
    required this.propertyId,
    required this.initial,
    required this.first,
  });

  final String title;
  final String featureId;
  final String propertyId;

  /// The measurement edited; null for a new one.
  final RouteVisibilityInfo? initial;

  /// A new measurement is the route's first.
  final bool first;

  @override
  ConsumerState<_MeasurementForm> createState() => _MeasurementFormState();
}

/// A number as the field shows it to edit: "420" for 420.0, "8.4" for 8.4.
String _editText(double? value) {
  if (value == null) return '';
  if (value == value.truncateToDouble() && value.abs() < 1e15) {
    return value.toInt().toString();
  }
  return value.toString();
}

class _MeasurementFormState extends ConsumerState<_MeasurementForm>
    with SheetAsking<_MeasurementForm> {
  final _formKey = GlobalKey<FormState>();
  final _dateKey = GlobalKey<FormFieldState<String>>();

  /// Today as the editor opened: the date a later measurement starts on,
  /// and the last day the picker offers.
  late final DateTime _today = ref.read(todayProvider);

  late var _fromStart = switch (widget.initial) {
    null => widget.first,
    final initial => initial.effectiveFromText == null,
  };

  /// The date while "From the beginning" is off. A stored date that isn't
  /// a real date reads as none (D16): it is kept unless a date is picked
  /// or "From the beginning" is on when Save is tapped (S07-20).
  late DateTime? _date = switch (widget.initial) {
    null => _today,
    final initial when initial.effectiveFromText == null => _today,
    final initial => initial.effectiveFrom,
  };

  /// The readings behind a measurement made from them (S07-16): kept as
  /// they are, so "Visible acres" isn't asked (the backlog's S07-6 notes).
  late final List<VisibilityReading>? _readings = widget.initial?.readings;

  late final _dateText = TextEditingController(text: _dateLabel(_date));
  late final _acres = TextEditingController(
    text: _editText(widget.initial?.visibleAcres),
  );
  late final _miles = TextEditingController(
    text: _editText(widget.initial?.routeMiles),
  );
  late final _notes = TextEditingController(text: widget.initial?.notes ?? '');

  /// The fields as the editor opened them, for D41's "only what changed":
  /// a stored date that isn't a real date is kept as its text (S07-20).
  late final MeasurementFields? _opened = switch (widget.initial) {
    null => null,
    final initial => MeasurementFields.opened(initial),
  };

  /// The editor's life (D42): its inputs, Save and leaving.
  late final _session = FormSession(inputs: _inputs);

  /// "Delete measurement" is writing: nothing more is done meanwhile.
  var _deleting = false;

  @override
  void initState() {
    super.initState();
    // Read now, while the editor is mounted: a date field never shown is
    // still disposed.
    _dateText;
  }

  @override
  void dispose() {
    _session.dispose();
    _dateText.dispose();
    _acres.dispose();
    _miles.dispose();
    _notes.dispose();
    super.dispose();
  }

  String _dateLabel(DateTime? date) =>
      date == null ? widget.initial?.effectiveFromText ?? '' : formatDate(date);

  /// What Save writes, as typed (D42): the date only while "From the
  /// beginning" is off, the acres only without readings.
  List<Object?> _inputs() => [
    _fromStart,
    _fromStart ? null : _date,
    _readings == null ? _acres : null,
    _miles,
    _notes,
  ];

  MeasurementFields _now() {
    final notes = _notes.text.trim();
    return MeasurementFields(
      effectiveFrom: _fromStart ? null : _date,
      // Off with no date picked: the stored text that isn't a real date,
      // kept as it is (S07-20 AC3); on, from the beginning (AC1).
      unreadableDate: _fromStart || _date != null
          ? null
          : widget.initial?.unreadableDate,
      visibleAcres: _readings == null
          ? readPositiveNumber(_acres.text).value
          : widget.initial?.visibleAcres,
      readings: _readings,
      routeMiles: readPositiveNumber(_miles.text).value,
      notes: notes.isEmpty ? null : notes,
    );
  }

  void _close() {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go(AppRoutes.routeVisibility(widget.featureId));
    }
  }

  /// Save (AC3, AC4): every field checked, then the write, then back to the
  /// list. A refused or failed write says "The measurement couldn't be
  /// saved." and the editor stays with its values (AC5).
  Future<void> _save() {
    if (_deleting) return Future.value();
    return _session.save(
      check: () => validateAndReveal(_formKey.currentState!),
      write: _write,
      refused: VisibleAcresTexts.saveFailed,
      done: (_) {
        _session.leave();
        _close();
      },
    );
  }

  /// A new measurement is added (the route's first with its derived id,
  /// S07-4 AC9); an edit writes only what changed from [_opened] (D41).
  Future<RouteVisibilityInfo> _write() {
    final repository = ref.read(routeVisibilityRepositoryProvider);
    final initial = widget.initial;
    final opened = _opened;
    if (initial == null || opened == null) {
      return repository.add(
        propertyId: widget.propertyId,
        featureId: widget.featureId,
        fields: _now(),
      );
    }
    return repository.update(initial.id, opened: opened, now: _now());
  }

  /// "In effect from"'s picker: a day up to today, opened on the date set.
  /// The day picked is used only while the editor's route is current
  /// (D48).
  Future<void> _pickDate() async {
    final last = DateTime(_today.year, _today.month, _today.day);
    final set = _date;
    var initial = set == null ? last : DateTime(set.year, set.month, set.day);
    if (initial.isAfter(last)) initial = last;
    if (initial.isBefore(_earliestDate)) initial = _earliestDate;
    final asked = ask();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: _earliestDate,
      lastDate: last,
    );
    if (!asked.still || picked == null) return;
    setState(() {
      _date = DateTime.utc(picked.year, picked.month, picked.day);
      _dateText.text = _dateLabel(_date);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _dateKey.currentState?.validate();
    });
  }

  /// "Delete measurement" (AC4): "Delete this measurement?" with what
  /// counts will use instead, then a soft delete and back to the list. A
  /// refused or failed delete says "The measurement couldn't be deleted."
  /// and the editor stays (AC5). Each answer is used only while the
  /// editor's route is current (D48).
  Future<void> _delete() async {
    final initial = widget.initial;
    if (initial == null || _deleting || !_session.canSave) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final repository = ref.read(routeVisibilityRepositoryProvider);
    final asked = ask();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text(VisibleAcresTexts.deleteTitle),
        content: Text(deleteMeasurementText(initial.toMeasurement())),
        actions: [
          TextButton(
            key: const ValueKey('measurement-delete-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(VisibleAcresTexts.cancel),
          ),
          TextButton(
            style: destructiveTextStyle(context),
            key: const ValueKey('measurement-delete-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(VisibleAcresTexts.deleteButton),
          ),
        ],
      ),
    );
    if (!asked.still || confirmed != true) return;
    setState(() => _deleting = true);
    final deleted = await writeSucceeded(
      () => repository.softDelete(initial.id),
    );
    if (!asked.still) {
      // Covered or closed meanwhile: nothing leaves or is said (D48); a
      // form still there can be used again.
      if (mounted) setState(() => _deleting = false);
      return;
    }
    if (!deleted) {
      setState(() => _deleting = false);
      messenger?.showSnackBar(
        const SnackBar(content: Text(VisibleAcresTexts.deleteFailed)),
      );
      return;
    }
    _session.leave();
    _close();
  }

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    border: const OutlineInputBorder(),
    errorMaxLines: 3,
  );

  Widget _gap(Widget child) =>
      Padding(padding: const EdgeInsets.only(bottom: 16), child: child);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final readings = _readings;
    const decimal = TextInputType.numberWithOptions(decimal: true);
    return DiscardGuard(
      session: _session,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        // Save is in the bottom bar (S08-2, L1).
        bottomNavigationBar: ListenableBuilder(
          listenable: _session,
          builder: (context, _) => BottomActionBar(
            buttonKey: const ValueKey('measurement-save'),
            label: VisibleAcresTexts.save,
            onPressed: _session.canSave && !_deleting ? _save : null,
          ),
        ),
        body: Form(
          key: _formKey,
          // A column, not a lazy list, so every field is built and checked.
          child: SingleChildScrollView(
            padding: padAboveSystemBar(context, const EdgeInsets.all(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    VisibleAcresTexts.inEffectFrom,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                SwitchListTile(
                  key: const ValueKey('measurement-from-start'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text(VisibleAcresTexts.fromTheBeginning),
                  value: _fromStart,
                  onChanged: (on) => setState(() => _fromStart = on),
                ),
                if (!_fromStart)
                  _gap(
                    Semantics(
                      key: const ValueKey('measurement-date'),
                      label: VisibleAcresTexts.inEffectFrom,
                      child: TextFormField(
                        key: _dateKey,
                        controller: _dateText,
                        readOnly: true,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          errorMaxLines: 3,
                          suffixIcon: Icon(Icons.calendar_today_outlined),
                        ),
                        validator: (_) => measurementDateError(_date, _today),
                        onTap: _pickDate,
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 8),
                if (readings != null)
                  _gap(
                    Text(
                      fromReadingsText(readings.length),
                      key: const ValueKey('measurement-readings'),
                      style: theme.textTheme.bodyLarge,
                    ),
                  )
                else
                  _gap(
                    TextFormField(
                      key: const ValueKey('measurement-acres'),
                      controller: _acres,
                      keyboardType: decimal,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      decoration: _decoration(VisibleAcresTexts.visibleAcres),
                      // Needed without readings: a measurement with neither
                      // says nothing (design 6.2).
                      validator: (text) => (text ?? '').trim().isEmpty
                          ? acresNotPositiveMessage
                          : visibleAcresError(text!),
                    ),
                  ),
                _gap(
                  TextFormField(
                    key: const ValueKey('measurement-miles'),
                    controller: _miles,
                    keyboardType: decimal,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    decoration: _decoration(VisibleAcresTexts.milesDriven),
                    validator: (text) => routeMilesError(text ?? ''),
                  ),
                ),
                _gap(
                  TextFormField(
                    key: const ValueKey('measurement-notes'),
                    controller: _notes,
                    minLines: 2,
                    maxLines: 6,
                    textCapitalization: TextCapitalization.sentences,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    decoration: _decoration(VisibleAcresTexts.notes),
                    validator: (text) => notesError(text ?? ''),
                  ),
                ),
                if (widget.initial != null)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        key: const ValueKey('measurement-delete'),
                        style: destructiveOutlinedStyle(context).merge(
                          OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                        ),
                        onPressed: _deleting ? null : _delete,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text(VisibleAcresTexts.delete),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
