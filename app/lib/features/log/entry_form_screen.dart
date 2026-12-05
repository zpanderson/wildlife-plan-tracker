import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/current_property.dart';
import '../../core/app/today.dart';
import '../../core/app/year_providers.dart';
import '../../core/data/database.dart';
import '../../core/data/document_providers.dart';
import '../../core/data/entry_location.dart';
import '../../core/data/photo_providers.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/log_entry_repository.dart';
import '../../core/data/repositories/map_feature_repository.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/attachments.dart';
import '../../core/domain/document_kind.dart';
import '../../core/domain/advice.dart';
import '../../core/domain/dashboard.dart';
import '../../core/domain/entry_validation.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/map/feature_details.dart';
import '../../core/domain/map/logged_site.dart';
import '../../core/domain/photos/photo_item.dart';
import '../../core/domain/photos/photo_location.dart';
import '../../core/domain/photos/photo_messages.dart';
import '../../core/domain/photos/photo_screening.dart';
import '../../core/domain/photos/prepared_photo.dart';
import '../../core/domain/plan_rules.dart';
import '../../core/domain/practice_unit.dart';
import '../../core/domain/property_input.dart';
import '../../core/domain/write_refusal.dart';
import '../../core/widgets/add_photos_sheet.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/discard_guard.dart';
import '../../core/widgets/document_list.dart';
import '../../core/widgets/documents_section.dart';
import '../../core/widgets/entry_texts.dart';
import '../../core/widgets/form_validation.dart';
import '../../core/widgets/photo_list.dart';
import '../../core/widgets/photo_section.dart';
import '../../core/widgets/system_bar.dart';
import 'entry_providers.dart';
import 'entry_screen.dart' show EntryGone;
import 'map_location_picker.dart';

/// The "Log work" form (S01-11 AC3–AC11): for the planned practice
/// [practiceKey] of the shown year's plan, or for unplanned work under
/// [activity]. Saving stores the entry and closes the form with `true`.
///
/// With [dateToday] (from the Agenda and Home's schedule sections, S02-18
/// AC3), the form is for today's year, so its date is today even when Home
/// shows a past year.
///
/// The form is for [propertyId] when given (a route opened from outside
/// the app, which also makes it current, S03-24 AC4), else for the current
/// property.
///
/// The form takes its property when it opens (observation 81) and its year
/// when it first shows: from then on, they stay. So a form left open over New Year (when "today" and
/// the shown year move on) keeps what was typed and saves for the year it
/// opened in (D03-40), and a form under another property's route (which
/// makes that property current) still saves for its own property (D03-60).
///
/// With [mapFeatureId] ("Log work here", S03-10 AC7), "Location on map"
/// starts with that feature.
class EntryFormScreen extends ConsumerStatefulWidget {
  const EntryFormScreen({
    super.key,
    this.propertyId,
    this.practiceKey,
    this.activity,
    this.dateToday = false,
    this.mapFeatureId,
  });

  final String? propertyId;
  final String? practiceKey;
  final Activity? activity;
  final bool dateToday;
  final String? mapFeatureId;

  @override
  ConsumerState<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends ConsumerState<EntryFormScreen> {
  /// The form's year, kept from the first build that shows the form; null
  /// until then (while the plan loads, the year follows the shown year).
  int? _year;

  /// The form's property: the route's, else the one current when the form
  /// opens (observation 81), so another property's route made current
  /// while this form's plan loads (a tapped notification, S03-5) can't
  /// change it. Null only when no property was known at the open (the
  /// properties still loading); it then follows the current property until
  /// the form shows, and is kept from then on, as [_year] is.
  String? _propertyId;

  @override
  void initState() {
    super.initState();
    _propertyId = widget.propertyId ?? ref.read(currentPropertyIdProvider);
  }

  /// Keeps the property and year the form is shown for (D03-40, D03-60).
  void _keep(String propertyId, int year) {
    _propertyId = propertyId;
    _year = year;
  }

  @override
  Widget build(BuildContext context) {
    final propertyId =
        _propertyId ??
        widget.propertyId ??
        ref.watch(currentPropertyIdProvider);
    final int year =
        _year ??
        (widget.dateToday
            ? ref.watch(todayProvider).year
            : ref.watch(shownYearProvider));
    if (propertyId == null) return const _Message('Add a property first.');
    final yearPlan = ref.watch(
      yearPlanProvider((propertyId: propertyId, year: year)),
    );
    if (yearPlan.hasError) {
      return const _Message("Your plan couldn't be loaded.");
    }
    if (!yearPlan.hasValue) return const _Message(null);
    final (:plans, :plan) = yearPlan.requireValue;

    final key = widget.practiceKey;
    if (key != null) {
      final practice = plan?.practice(key);
      if (practice == null) {
        return _Message("This practice isn't in your plan for $year.");
      }
      _keep(propertyId, year);
      return _EntryForm(
        key: ValueKey('log-$key'),
        propertyId: propertyId,
        year: year,
        plans: plans,
        planned: _plannedOf(practice),
        activity: practice.activity,
        featureIds: {?widget.mapFeatureId},
      );
    }
    final forActivity = widget.activity;
    if (forActivity == null) return const _Message('Choose a practice first.');
    _keep(propertyId, year);
    return _EntryForm(
      key: const ValueKey('log-unplanned'),
      propertyId: propertyId,
      year: year,
      plans: plans,
      activity: forActivity,
      featureIds: {?widget.mapFeatureId},
    );
  }
}

/// The "Log work" form's title.
const _logWorkTitle = 'Log work';

/// A "Log work" (or [title]) screen with [text], or a loading indicator
/// when it is null. [child], when given, is shown instead of [text].
class _Message extends StatelessWidget {
  const _Message(this.text, {this.title = _logWorkTitle, this.child});

  final String? text;
  final String title;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final message = text;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body:
          child ??
          Center(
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

/// The "Edit entry" form at `/log/<id>/edit` (S02-14 AC3–AC9): the "Log
/// work" form in edit mode, filled with the saved entry. Saving closes it
/// with `true` when the entry changed, and `false` when nothing did.
class EditEntryScreen extends ConsumerWidget {
  const EditEntryScreen({super.key, required this.entryId});

  final String entryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entry = ref.watch(entryProvider(entryId));
    if (entry.hasError) {
      return const _Message(EntryTexts.loadFailed, title: EntryTexts.editTitle);
    }
    if (!entry.hasValue) {
      return const _Message(null, title: EntryTexts.editTitle);
    }
    final saved = entry.requireValue;
    if (saved == null) {
      return const _Message(
        EntryTexts.gone,
        title: EntryTexts.editTitle,
        child: EntryGone(),
      );
    }
    final plans = ref.watch(propertyPlansProvider(saved.propertyId));
    // The features it names, deleted ones included (S03-10 AC8).
    final linked = ref.watch(entryLinkedFeaturesProvider(entryId));
    // Its saved photos, as the form opens (S03-16 AC1).
    final photos = ref.watch(entryPhotosProvider(entryId));
    // And its receipts and documents (S03-18 AC1).
    final documents = ref.watch(entryDocumentsProvider(entryId));
    if (plans.hasError ||
        linked.hasError ||
        photos.hasError ||
        documents.hasError) {
      return const _Message(EntryTexts.loadFailed, title: EntryTexts.editTitle);
    }
    if (!plans.hasValue ||
        !linked.hasValue ||
        !photos.hasValue ||
        !documents.hasValue) {
      return const _Message(null, title: EntryTexts.editTitle);
    }
    final key = saved.practiceKey;
    final latest = key == null ? null : plans.requireValue.latestPractice(key);
    return _EntryForm(
      key: ValueKey('edit-${saved.id}'),
      propertyId: saved.propertyId,
      year: saved.startDate.year,
      plans: plans.requireValue,
      planned: key == null
          ? null
          : (
              practiceKey: key,
              description:
                  latest?.description ??
                  saved.description ??
                  saved.activity.label,
              activity: saved.activity,
              unit: saved.unit ?? latest?.unit,
            ),
      activity: saved.activity,
      saved: saved,
      featureIds: {for (final feature in linked.requireValue) feature.id},
      savedPhotos: photos.requireValue,
      savedDocuments: documents.requireValue,
    );
  }
}

/// The planned practice an entry is for: what the form shows and saves.
typedef _Planned = ({
  String practiceKey,
  String description,
  Activity activity,
  PracticeUnit? unit,
});

_Planned _plannedOf(PlannedPracticeInfo practice) => (
  practiceKey: practice.practiceKey,
  description: practice.description,
  activity: practice.activity,
  unit: practice.unit,
);

class _EntryForm extends ConsumerStatefulWidget {
  const _EntryForm({
    super.key,
    required this.propertyId,
    required this.year,
    required this.plans,
    required this.activity,
    this.planned,
    this.saved,
    this.featureIds = const {},
    this.savedPhotos = const [],
    this.savedDocuments = const [],
  });

  final String propertyId;

  /// The shown year: the date defaults to today in the current year, and
  /// to Dec 31 in a past one (Q13). When editing, the entry's year.
  final int year;
  final PropertyPlans plans;

  /// The planned practice; null for unplanned work.
  final _Planned? planned;

  /// The practice's activity, or the activity picked for unplanned work.
  final Activity activity;

  /// The entry being edited (S02-14); null when logging new work.
  final LogEntry? saved;

  /// The map features "Location on map" starts with: the edited entry's,
  /// or the one "Log work here" names (S03-10 AC7, AC8).
  final Set<String> featureIds;

  /// The edited entry's saved photos (S03-16 AC1).
  final List<PhotoItem> savedPhotos;

  /// The edited entry's saved receipts and documents (S03-18 AC1).
  final List<DocumentItem> savedDocuments;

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

  /// Save has checked the form and waits (for photos or the position) or
  /// writes: until the save ends, no field, chip, picker or button can be
  /// changed, so the entry holds what was shown at the tap (S04-25 AC1,
  /// AC5). Set in the same microtask as the tap's checks, so no input
  /// comes between them.
  var _locked = false;

  /// "Saving… The form closes when the entry is saved." shows, on
  /// [_savingMessenger] (S04-25 AC2): while it shows it is the messenger's
  /// current snack bar, since it was shown after hiding the one before.
  var _savingNoticeShown = false;
  ScaffoldMessengerState? _savingMessenger;

  /// "Location on map": the chosen features, kept in memory and written
  /// only on Save, like the other fields (S03-10 AC8).
  late Set<String> _featureIds;

  /// Set once the entry is saved: the form is closing, and Save stays
  /// disabled (D03-41).
  var _closing = false;

  /// The entry's photos on the form: saved ones with pending edits, and new
  /// ones, written only on Save (S03-16 AC1 to AC5).
  late final FormPhotoList _photos;

  /// The entry's receipts and documents on the form, written only on Save
  /// (S03-18 AC1 to AC3).
  late final FormDocumentList _documents;

  /// AC7's and AC16's once-only messages, once while the form is open.
  final _notices = PhotoNotices();

  /// Save was tapped while photos were still being prepared (S03-16 AC2).
  var _waitingForPhotos = false;

  /// Where the phone is (S03-19 AC1): asked for once when a new entry's
  /// form opens, never when editing, and kept in memory. Null when editing.
  Future<LoggedFix?>? _positionRequest;

  /// Whether [_positionRequest] has answered, and its fix (null for none).
  var _positionAnswered = false;
  LoggedFix? _position;

  /// Save waiting for the position, at most [savePositionWait] (AC2).
  _PositionWait? _positionWait;
  var _findingPosition = false;

  /// "Discard" was chosen: the form deletes the new files and closes at
  /// once; photos still being prepared, and receipts still being added, are
  /// deleted when they come back (S04-47 AC4). Save is refused from then on
  /// (D03-170), unless a tapped reminder's navigation that discarded the
  /// form is dropped after all ([_keptAfterDiscard], D04-19).
  var _discarding = false;

  /// The text fields, which change without a rebuild: the guard listens
  /// to them (S04-19).
  late final Listenable _texts;

  /// Fields checked again when another changes (S02-7 AC6).
  final _startKey = GlobalKey<FormFieldState<String>>();
  final _endKey = GlobalKey<FormFieldState<String>>();
  final _unitKey = GlobalKey<FormFieldState<PracticeUnit>>();

  bool get _isUnplanned => widget.planned == null;

  DateTime _today() => ref.read(todayProvider);

  @override
  void initState() {
    super.initState();
    final saved = widget.saved;
    if (saved != null) {
      // Edit mode: the saved values, as the user would type them (S02-14
      // AC3).
      _start = saved.startDate;
      _end = saved.endDate;
      _range = startDateChanged(saved.startDate, saved.endDate);
      _amount.text = _numberText(saved.amount);
      _hours.text = _numberText(saved.hours);
      _cost.text = switch (saved.costCents) {
        final cents? => formatCents(cents),
        null => '',
      };
      _performedBy.text = saved.performedBy ?? '';
      _notes.text = saved.notes ?? '';
      if (_isUnplanned) {
        _whatWasDone.text = saved.description ?? '';
        _unit = saved.unit;
      }
    } else {
      final today = _today();
      _start = widget.year >= today.year
          ? today
          : DateTime.utc(widget.year, 12, 31);
      _end = _start;
    }
    _startText = TextEditingController(text: formatDate(_start));
    _endText = TextEditingController(text: formatDate(_end));
    _texts = Listenable.merge([
      _amount,
      _hours,
      _cost,
      _performedBy,
      _notes,
      _whatWasDone,
      _startText,
      _endText,
    ]);
    _activity = widget.activity;
    _featureIds = {...widget.featureIds};
    final intake = ref.read(photoIntakeProvider);
    _photos = FormPhotoList(
      propertyId: widget.propertyId,
      saved: widget.savedPhotos,
      discardFiles: intake.discard,
    )..addListener(_photosChanged);
    _documents = FormDocumentList(
      saved: widget.savedDocuments,
      discardFiles: ref.read(attachmentServiceProvider).discard,
    )..addListener(_photosChanged);
    // S03-19 AC1: one fix for a new entry, while the user fills in the
    // form; never when editing (NFR-8). The result is ignored once the
    // form has gone.
    if (saved == null) {
      final request = ref.read(entryLocationProvider).request();
      _positionRequest = request;
      unawaited(
        request.then((fix) {
          _positionAnswered = true;
          _position = fix;
          // New photos may fall back to it (S03-19 AC8).
          if (mounted && fix != null) setState(() {});
        }),
      );
    }
  }

  void _photosChanged() {
    if (mounted) setState(() {});
  }

  static String _numberText(double? value) =>
      value == null ? '' : formatNumber(value);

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
    _photos
      ..removeListener(_photosChanged)
      ..dispose();
    _documents
      ..removeListener(_photosChanged)
      ..dispose();
    _positionWait?.cancel();
    super.dispose();
  }

  EntryValidation _validate() {
    final today = _today();
    return validateEntry(
      EntryInput(
        startDate: _start,
        endDate: _range ? _end : null,
        isUnplanned: _isUnplanned,
        unit: _isUnplanned ? _unit : widget.planned?.unit,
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
  /// date's year (S02-19 AC17); null for unplanned work. When editing, only
  /// once the start date changed, and for the version in effect on it
  /// (S02-14 AC7), naming "Retired" for a practice retired that year
  /// (S02-23 AC7).
  Advice? _planYearAdvice() {
    final practice = widget.planned;
    if (practice == null) return null;
    final saved = widget.saved;
    if (saved != null) {
      return editedEntryPlanYearAdvice(
        plans: widget.plans,
        practiceKey: practice.practiceKey,
        description: practice.description,
        savedStartDate: saved.startDate,
        startDate: _start,
        today: _today(),
      );
    }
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
  /// today (S01-11 AC4), or from the edited entry's year when it is older.
  Future<void> _pickDate({required bool end}) async {
    ref.read(todayProvider.notifier).refresh();
    final today = _today();
    var oldest = selectableYears(widget.plans.oldestStartYear, today).last;
    final savedYear = widget.saved?.startDate.year;
    if (savedYear != null && savedYear < oldest) oldest = savedYear;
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

  /// Closes the form with [result]: back to the screen under it, or, when
  /// the form was opened on its own (with `go`, as a notification or a cold
  /// start opens it), to Home for the form's property (D03-41).
  Future<void> _close(GoRouter router, bool result) async {
    if (router.canPop()) {
      router.pop(result);
      return;
    }
    // The entry is saved: Home opens even if the property can't be made
    // current (it then shows the current one).
    try {
      if (mounted) await selectCurrentProperty(ref, widget.propertyId);
    } on Exception {
      // Nothing to undo.
    }
    router.go(AppRoutes.home);
  }

  Future<void> _save() async {
    // One save at a time, and none after one succeeded (D03-41) or once
    // Discard was chosen (D03-170): the button is disabled from the first
    // tap.
    if (_saving || _closing || _discarding) return;
    setState(() => _saving = true);
    try {
      await _validateAndSave();
    } finally {
      // The save has ended: "Saving…" has nothing more to say, and
      // "The entry couldn't be saved." shows at once (S04-25 AC4).
      final messenger = _savingMessenger;
      if (_savingNoticeShown && messenger != null && messenger.mounted) {
        messenger.hideCurrentSnackBar();
      }
      if (mounted && !_closing) {
        setState(() {
          _saving = false;
          _locked = false;
        });
      }
    }
  }

  /// Back or a tapped reminder while Save waits (S04-25 AC2, AC3, AC6):
  /// the form stays, and says why. Once while it shows, so repeated taps
  /// don't queue it.
  void _savingNotice() {
    if (!mounted || !_saving || _savingNoticeShown) return;
    final messenger = ScaffoldMessenger.of(context);
    _savingMessenger = messenger;
    _savingNoticeShown = true;
    messenger.hideCurrentSnackBar();
    unawaited(
      messenger
          .showSnackBar(const SnackBar(content: Text(EntryTexts.savingWait)))
          .closed
          .then((_) => _savingNoticeShown = false),
    );
  }

  Future<void> _validateAndSave() async {
    // The date is checked against today as it is now, as the repository
    // checks it (S03-24 AC2).
    ref.read(todayProvider.notifier).refresh();
    // Every error shows, and the first is brought into view (S02-7 AC7).
    if (!await validateAndReveal(_formKey.currentState!)) return;
    if (!mounted) return;
    final values = _validate().values;
    if (values == null) return;
    // From here until the save ends, nothing on the form can change
    // (S04-25 AC1, AC5).
    setState(() => _locked = true);
    // S03-19 AC2: from Save, the position gets at most 5 more seconds.
    final position = _startPositionWait();
    // Photos still being prepared are saved with the entry (S03-16 AC2).
    if (_photos.isPreparing) {
      setState(() => _waitingForPhotos = true);
      await _photos.idle;
      if (!mounted) return;
      setState(() => _waitingForPhotos = false);
    }
    // Still being found: "Finding your position…", then saved with it or
    // without it (AC2).
    if (position != null) {
      if (!position.isDone) setState(() => _findingPosition = true);
      await position.future;
      if (!mounted) return;
      if (_findingPosition) setState(() => _findingPosition = false);
    }
    // Whatever has come by now, even after the 5 seconds ran out while
    // Save waited for photos (D03-190): the entry is written after it.
    final loggedPosition = _position;
    final photoChanges = _photos.changes;
    final documentChanges = _documents.changes;
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final practice = widget.planned;
    final saved = widget.saved;
    final entries = ref.read(entryServiceProvider);
    final featureIds = _savedFeatureIds();
    final bool result;
    try {
      if (saved == null) {
        await entries.add(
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
          featureIds: featureIds,
          photoChanges: photoChanges,
          documentChanges: documentChanges,
          loggedPosition: loggedPosition,
        );
        result = true;
      } else {
        // A planned entry keeps its practice, activity, unit and text; an
        // unplanned one takes the form's (Q27).
        final updated = await entries.update(
          saved.id,
          EntryFields(
            propertyId: saved.propertyId,
            practiceKey: saved.practiceKey,
            activity: practice == null ? _activity : saved.activity,
            startDate: values.startDate,
            endDate: values.endDate,
            amount: values.amount,
            unit: practice == null
                ? values.unit
                : saved.unit ?? (values.amount == null ? null : practice.unit),
            description: practice == null
                ? values.description
                : saved.description,
            hours: values.hours,
            costCents: values.costCents,
            performedBy: values.performedBy,
            notes: values.notes,
          ),
          featureIds: featureIds,
          photoChanges: photoChanges,
          documentChanges: documentChanges,
        );
        // Unchanged, nothing was written: no "Entry updated" (S02-14 AC5).
        // A change of links or photos alone counts (S03-10 AC8, S03-16
        // AC4).
        result = updated.changed;
      }
    } on Object catch (error) {
      // A refused write (the repositories' ArgumentError or StateError, for
      // example photos that no longer fit, S03-16 AC3) leaves everything
      // as it was, like a failed one (`isWriteRefusal`, S04-35 AC16).
      if (!isWriteRefusal(error)) rethrow;
      messenger.showSnackBar(
        const SnackBar(content: Text("The entry couldn't be saved.")),
      );
      return;
    }
    // Saved: Save stays disabled while the form closes, and leaving no
    // longer asks about new photos.
    await _markClosing();
    await _close(router, result);
  }

  /// The wait for the position Save starts (S03-19 AC2): none when editing
  /// or when the request has already answered, else at most
  /// [savePositionWait] from now.
  _PositionWait? _startPositionWait() {
    final request = _positionRequest;
    if (request == null || _positionAnswered) return null;
    _positionWait?.cancel();
    return _positionWait = _PositionWait(request);
  }

  /// "Add photos" (S03-16 AC1, AC2): S03-15's sheet; each photo shows at
  /// once with a progress indicator until it is prepared.
  ///
  /// The prepared photos reach the form through [FormPhotoList.preparing],
  /// which discards them if the form has gone meanwhile.
  Future<void> _addPhotos() async {
    final prepared = Completer<List<PreparedPhoto>>();
    try {
      final photos = await addPhotos(
        context,
        ref,
        target: PhotoIntakeTarget(
          kind: PhotoTarget.entry,
          propertyId: widget.propertyId,
          existing: _photos.existing,
          // Photos still being prepared count toward the 20 (D03-172).
          reserved: _photos.preparingCount,
        ),
        notices: _notices,
        onPicked: (count, origin) =>
            _photos.preparing(count, prepared.future, origin: origin),
        // Photos ready after "Discard", or after the form has gone, are
        // deleted ([FormPhotoList.preparing]), so no message may say they
        // were added or kept in the app (D04-16). It reads only this
        // state's own fields, never `ref` or `context` (S04-26 AC4).
        onPrepared: (_) async => !mounted || _discarding
            ? const PreparedOutcome.notStored([])
            : const PreparedOutcome(),
      );
      if (!prepared.isCompleted) prepared.complete(photos);
    } on Exception {
      if (!prepared.isCompleted) prepared.complete(const []);
    }
  }

  /// Opens the viewer at [item] over the form's photos (S03-16 AC6, AC9).
  Future<void> _openPhoto(PhotoItem item) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await context.push<Object?>(
      AppRoutes.formPhoto(item.id),
      extra: _photos,
    );
    if (result == photoViewerDeletedLast) {
      messenger.showSnackBar(
        const SnackBar(content: Text(photoDeletedMessage)),
      );
    }
  }

  /// The form's raw inputs (D31, S04-19 AC1, AC3): every field's text as
  /// typed, every selection, the chosen places, and the photos and
  /// receipts on the form with their pending edits. The guard compares
  /// them with those when the form opened (an edit's, once loaded).
  ///
  /// Only what Save would write counts: the end date only while "Date
  /// range" is on, since it is hidden and not saved when it is off
  /// (observation 59).
  List<Object?> _inputs() => [
    _activity,
    _whatWasDone.text,
    _startText.text,
    _range,
    _range ? _endText.text : null,
    _amount.text,
    _unit,
    _hours.text,
    _cost.text,
    _performedBy.text,
    _notes.text,
    _featureIds,
    [
      for (final item in _photos.items)
        (item.id, item.caption, item.includeInReport),
    ],
    [for (final item in _documents.items) (item.id, item.kind)],
  ];

  /// Whether the form holds new photos or files, ones still being
  /// prepared included (D03-173).
  bool get _hasNewFiles =>
      _photos.newPhotos.isNotEmpty ||
      _photos.isPreparing ||
      _photos.preparingCount > 0 ||
      _documents.newDocuments.isNotEmpty;

  /// The question before the form's changes are dropped (S04-19 AC3): with
  /// new photos or files, S03-16 AC5's and S03-18 AC8's "Discard 3 new
  /// photos?", whatever else changed; else "Discard changes?". One dialog
  /// at most. True for "Discard".
  Future<bool> _askLeave() =>
      _hasNewFiles ? _confirmLeave() : askDiscardChanges(context);

  /// Asks "Discard 3 new photos?" (S03-16 AC5). Its Discard deletes the
  /// app's files of the new photos ([_discardNew]); gallery copies stay.
  Future<bool> _confirmLeave() async {
    // Photos still being prepared are new photos too (D03-173).
    final count = _photos.newPhotos.length + _photos.preparingCount;
    final files = _documents.newDocuments.length;
    // S03-33: the gallery sentence only claims copies that were saved.
    final gallery = discardGalleryText([
      ..._photos.newCameraGalleryCopies,
      ..._documents.newCameraGalleryCopies,
    ]);
    final text = [
      discardNewText(count, files),
      if (gallery.isNotEmpty) gallery,
    ].join(' ');
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(discardNewTitle(count, files)),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(keepEditingLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(discardLabel),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  /// "Discard" was chosen: Save is refused from then on (D03-170), and the
  /// new photos' and files' copies are deleted at once. The form doesn't
  /// wait for photos still being prepared (S04-47 AC4): each is deleted
  /// when its preparation ends ([FormPhotoList.discardNew]). Nothing is
  /// written.
  Future<void> _discardNew() async {
    if (mounted) setState(() => _discarding = true);
    await _photos.discardNew();
    await _documents.discardNew();
  }

  /// The tapped reminder whose "Discard" ran [_discardNew] was dropped after
  /// all (a form under this one whose discard threw; S04-35 AC13, D04-19):
  /// the form is usable again with its values, Save included. The new
  /// photos and files whose copies were deleted leave the form, since they
  /// are gone; photos and receipts still being prepared are added when
  /// they are ready, as before "Discard". Saved photos and documents, and
  /// their pending edits, are as they were.
  void _keptAfterDiscard() {
    _photos.keptAfterDiscard();
    _documents.keptAfterDiscard();
    if (mounted) setState(() => _discarding = false);
  }

  /// Marks the form as closing and waits for the frame that lets the route
  /// pop: until then, the guard's `PopScope` would still hold it (S03-16
  /// AC5).
  Future<void> _markClosing() async {
    if (!mounted) return;
    setState(() => _closing = true);
    await WidgetsBinding.instance.endOfFrame;
  }

  /// "Add receipt photo" (S03-18 AC1, AC2): a receipt on the form. One
  /// that comes back after the form has gone, or after "Discard" (S04-47
  /// AC4: the form no longer waits for photos then), is discarded.
  Future<void> _addReceiptPhoto() async {
    final service = ref.read(attachmentServiceProvider);
    final documents = await addReceiptPhoto(
      context,
      ref,
      propertyId: widget.propertyId,
      existing: _documents.count,
      target: AttachmentTarget.entry,
      kind: DocumentKind.receipt,
      notices: _notices,
    );
    if (documents.isEmpty) return;
    if (!mounted || _discarding) {
      await service.discard(documents);
      return;
    }
    _documents.add(documents);
  }

  /// "Attach files" (S03-18 AC1): receipts on the form, discarded when
  /// they come back after the form has gone or after "Discard".
  Future<void> _attachFiles() async {
    final service = ref.read(attachmentServiceProvider);
    final documents = await attachFiles(
      context,
      ref,
      propertyId: widget.propertyId,
      existing: _documents.count,
      target: AttachmentTarget.entry,
      kind: DocumentKind.receipt,
    );
    if (documents.isEmpty) return;
    if (!mounted || _discarding) {
      await service.discard(documents);
      return;
    }
    _documents.add(documents);
  }

  /// The property's features, deleted ones included, by id; null while
  /// they load.
  Map<String, StoredMapFeature>? _propertyFeatures() {
    final features = ref
        .watch(propertyMapFeaturesProvider(widget.propertyId))
        .value;
    if (features == null) return null;
    return {for (final feature in features) feature.id: feature};
  }

  /// The chosen features to save: those of the form's property, so a
  /// feature id from elsewhere is never written (S03-10, Q110).
  Set<String> _savedFeatureIds() {
    final known = ref
        .read(propertyMapFeaturesProvider(widget.propertyId))
        .value;
    if (known == null) return {..._featureIds};
    final ids = {for (final feature in known) feature.id};
    return {
      for (final id in _featureIds)
        if (ids.contains(id)) id,
    };
  }

  /// Opens "Choose locations on the map" (S03-10 AC8).
  Future<void> _chooseLocations() async {
    final chosen = await chooseMapLocations(
      context,
      propertyId: widget.propertyId,
      activity: widget.planned?.activity ?? _activity,
      chosen: _featureIds,
    );
    if (chosen == null || !mounted) return;
    setState(() => _featureIds = chosen);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final practice = widget.planned;
    const number = TextInputType.numberWithOptions(decimal: true);
    final totalAcres = ref
        .watch(propertyProvider(widget.propertyId))
        .value
        ?.totalAcres;
    final amountWarning = acresOverTotalWarning(
      _amount.text,
      inAcres: (practice == null ? _unit : practice.unit) == PracticeUnit.acres,
      totalAcres: totalAcres,
    );
    final warning = amountWarning == null ? null : FieldWarning(amountWarning);
    _photos.place = _photoPlace();
    // S04-19: Back asks while the form has changes. While Save runs
    // (waiting for photos included) leaving isn't offered: the save goes on
    // and closes the form (D03-170); Back and a tapped reminder show
    // "Saving…" instead, and the form is registered, changed or not
    // (S04-25 AC2, AC3, AC6); a reminder whose route is pushed is dropped
    // with it (S04-47 AC1). Once Discard is chosen, Save is refused, so
    // only Discard closes the form, unless the reminder's navigation is
    // dropped after all (D04-19).
    return DiscardGuard(
      inputs: _inputs,
      listenable: _texts,
      leaving: _closing,
      busy: _saving || _discarding,
      onBusy: _savingNotice,
      ask: _askLeave,
      discard: _discardNew,
      onKept: _keptAfterDiscard,
      close: () => _close(GoRouter.of(context), false),
      child: _scaffold(theme, practice, number, warning),
    );
  }

  /// What the form's photos fall back to (S03-16 AC11): the one feature
  /// under "Location on map", and where the entry was logged.
  PhotoPlace _photoPlace() {
    final features = _propertyFeatures() ?? const {};
    final saved = widget.saved;
    return entryPhotoPlace(
      linked: [
        for (final id in _featureIds)
          if (features[id] case final feature?) photoFeatureOf(feature),
      ],
      // A new entry's position as found so far (S03-19 AC8).
      loggedAt: saved == null ? _position?.point : loggedPointOf(saved),
      loggedAccuracyMeters: saved == null
          ? _position?.accuracyMeters
          : saved.loggedAccuracyM,
      boundary: ref
          .watch(propertyBoundaryProvider(widget.propertyId))
          .value
          ?.area,
    );
  }

  Widget _scaffold(
    ThemeData theme,
    _Planned? practice,
    TextInputType number,
    FieldWarning? warning,
  ) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.saved == null ? _logWorkTitle : EntryTexts.editTitle,
        ),
        actions: [
          TextButton(
            onPressed: _saving || _discarding ? null : _save,
            child: _SaveLabel(
              _waitingForPhotos
                  ? savingPhotosLabel
                  : _findingPosition
                  ? findingPositionLabel
                  : 'Save',
            ),
          ),
        ],
      ),
      // Each field checks itself as the user types (S02-7 AC5); a
      // form-level mode would check every field once any one changed.
      body: Form(
        key: _formKey,
        // A column, not a lazy list, so every field is built and checked.
        child: SingleChildScrollView(
          padding: padAboveSystemBar(context, const EdgeInsets.all(16)),
          // While Save waits, the form still scrolls, but nothing on it
          // takes a tap or the keyboard's focus (S04-25 AC1).
          child: IgnorePointer(
            ignoring: _locked,
            child: ExcludeFocus(
              excluding: _locked,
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
                    _dateField(
                      'End date',
                      _endText,
                      EntryField.endDate,
                      end: true,
                    ),
                  ],
                  if (practice != null)
                    _gap(
                      TextFormField(
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        controller: _amount,
                        decoration: _decoration('Amount').copyWith(
                          suffixText: practice.unit?.label,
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
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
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
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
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
                              onChanged: (value) =>
                                  setState(() => _unit = value),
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
                  _gap(_locationOnMap()),
                  // S03-16 AC1: below "Location on map".
                  _gap(
                    PhotoSection(
                      items: _photos.items,
                      onOpen: _openPhoto,
                      onAdd: _addPhotos,
                    ),
                  ),
                  // S03-18 AC1: below "Photos"; changes apply with Save.
                  _gap(
                    DocumentsSection(
                      title: receiptsSectionTitle,
                      items: _documents.items,
                      removeTarget: PhotoTarget.entry.thisLabel,
                      onOpen: (item) => openDocumentItem(context, ref, item),
                      onKindChanged: (item, kind) =>
                          _documents.setKind(item.id, kind),
                      onRemove: (item) => _documents.remove(item.id),
                      buttons: [
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                          onPressed: _addReceiptPhoto,
                          icon: const Icon(Icons.receipt_long_outlined),
                          label: const Text(addReceiptPhotoLabel),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                          onPressed: _attachFiles,
                          icon: const Icon(Icons.attach_file),
                          label: const Text(attachFilesLabel),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// "Location on map": "None", or the chosen features in section 1's
  /// "Linked features" format. Tapping it opens the picker (S03-10 AC8).
  Widget _locationOnMap() {
    final features = _propertyFeatures() ?? const {};
    final text = linkedFeaturesText([
      for (final id in _featureIds)
        if (features[id] case final feature?) linkedFeatureOf(feature),
    ]);
    return InkWell(
      key: const ValueKey('location-on-map'),
      onTap: _chooseLocations,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: _decoration(LocationOnMapTexts.field).copyWith(
          suffixIcon: const Icon(Icons.chevron_right),
          floatingLabelBehavior: FloatingLabelBehavior.always,
        ),
        child: Text(text ?? LocationOnMapTexts.none),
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

/// The app bar's Save label (D03-193): "Save", or while Save waits
/// "Saving photos…" (S03-16 AC2) or "Finding your position…" (S03-19
/// AC2). It takes at most [maxWidthFactor] of the screen's width, leaving
/// room for Back and the title, and a label wider than that shrinks to fit
/// on one line rather than overflow. The text itself stays, so screen
/// readers read it in full.
class _SaveLabel extends StatelessWidget {
  const _SaveLabel(this.label);

  final String label;

  /// The share of the screen's width the label may take.
  static const maxWidthFactor = 0.4;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width * maxWidthFactor,
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(label, maxLines: 1, softWrap: false),
    ),
  );
}

/// Save's wait for the position (S03-19 AC2): done when the request
/// answers or [savePositionWait] has passed, whichever is first.
final class _PositionWait {
  _PositionWait(Future<LoggedFix?> request) {
    _timer = Timer(savePositionWait, () => _finish(null));
    unawaited(request.then(_finish));
  }

  final _done = Completer<LoggedFix?>();
  late final Timer _timer;

  bool get isDone => _done.isCompleted;

  /// The fix, or null when none came in time.
  Future<LoggedFix?> get future => _done.future;

  void _finish(LoggedFix? fix) {
    if (_done.isCompleted) return;
    _timer.cancel();
    _done.complete(fix);
  }

  /// Ends the wait with no position, as when the form closes.
  void cancel() => _finish(null);
}
