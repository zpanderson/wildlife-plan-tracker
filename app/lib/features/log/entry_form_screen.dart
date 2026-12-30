import 'dart:async';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/census_providers.dart';
import '../../core/app/current_property.dart';
import '../../core/app/today.dart';
import '../../core/app/year_providers.dart';
import '../../core/catalog/catalog.dart';
import '../../core/catalog/catalog_provider.dart';
import '../../core/catalog/work_details_provider.dart';
import '../../core/data/attachment_service.dart' show DocumentChanges;
import '../../core/data/census_service.dart';
import '../../core/data/database.dart';
import '../../core/data/document_providers.dart';
import '../../core/data/entry_location.dart';
import '../../core/data/entry_service.dart' show DetailChanges;
import '../../core/data/photo_providers.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/local_settings_repository.dart';
import '../../core/data/repositories/log_entry_repository.dart';
import '../../core/data/repositories/map_feature_repository.dart';
import '../../core/data/repositories/photo_repository.dart' show PhotoChanges;
import '../../core/data/watch_providers.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/attachments.dart';
import '../../core/domain/census/census_amount.dart';
import '../../core/domain/count_word.dart';
import '../../core/domain/census/census_kinds.dart';
import '../../core/domain/census/census_texts.dart';
import '../../core/domain/document_kind.dart';
import '../../core/domain/advice.dart';
import '../../core/domain/dashboard.dart';
import '../../core/domain/details/entry_marks.dart';
import '../../core/domain/details/last_time.dart';
import '../../core/domain/details/work_details.dart';
import '../../core/domain/entry_validation.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/map/amount_source.dart';
import '../../core/domain/map/feature_details.dart';
import '../../core/domain/map/logged_site.dart';
import '../../core/domain/map/map_feature.dart' show MapFeatureInfo;
import '../../core/domain/map/picked_places.dart';
import '../../core/domain/map/plan_amount.dart';
import '../../core/domain/number_input.dart';
import '../../core/domain/photos/photo_item.dart';
import '../../core/domain/photos/photo_location.dart';
import '../../core/domain/photos/photo_messages.dart';
import '../../core/domain/photos/photo_screening.dart';
import '../../core/domain/photos/prepared_photo.dart';
import '../../core/domain/plan_rules.dart';
import '../../core/domain/practice_unit.dart';
import '../../core/domain/property_input.dart';
import '../../core/map/add_place_button.dart';
import '../../core/widgets/action_bar.dart';
import '../../core/widgets/add_photos_sheet.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/discard_guard.dart';
import '../../core/widgets/document_list.dart';
import '../../core/widgets/documents_section.dart';
import '../../core/widgets/entry_texts.dart';
import '../../core/widgets/form_validation.dart';
import '../../core/widgets/more_details.dart';
import '../../core/widgets/photo_list.dart';
import '../../core/widgets/photo_section.dart';
import '../../core/widgets/system_bar.dart';
import 'census/census_part.dart';
import 'census/census_parts.dart';
import 'census/form_place.dart';
import 'census/kind_choice_sheet.dart';
import 'census/tally_screen.dart' show replaceWithTally;
import 'detail_questions.dart';
import 'entry_providers.dart';
import 'entry_screen.dart' show EntryGone;
import 'map_location_picker.dart';
import 'place_picker.dart';
import 'places_field.dart';
import 'setup_row.dart';
import '../../core/widgets/destructive.dart';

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
      final proposals = _censusProposals(propertyId, practice.activity);
      final details = ref.watch(workDetailsProvider);
      final catalog = ref.watch(catalogProvider);
      // The places chosen for it, which may give it a places row (S15-10).
      final uses = ref.watch(placeUsesProvider(propertyId));
      if (proposals == null ||
          !_isRead(details) ||
          !_isRead(catalog) ||
          !_isRead(uses)) {
        return const _Message(null);
      }
      _keep(propertyId, year);
      return _EntryForm(
        key: ValueKey('log-$key'),
        propertyId: propertyId,
        year: year,
        plans: plans,
        planned: _plannedOf(practice),
        details: details.value?.setFor(practice.catalogKey),
        places: _placesOf(catalog.value, _plannedOf(practice)),
        activity: practice.activity,
        featureIds: {?widget.mapFeatureId},
        proposals: proposals,
      );
    }
    final forActivity = widget.activity;
    if (forActivity == null) return const _Message('Choose a practice first.');
    final proposals = _censusProposals(propertyId, forActivity);
    if (proposals == null) return const _Message(null);
    _keep(propertyId, year);
    return _EntryForm(
      key: const ValueKey('log-unplanned'),
      propertyId: propertyId,
      year: year,
      plans: plans,
      activity: forActivity,
      featureIds: {?widget.mapFeatureId},
      proposals: proposals,
    );
  }

  /// The census proposals the form was first shown with, kept from then
  /// on, as its property and year are.
  Map<CensusKind, Object?>? _proposals;

  /// What a new census record of each kind built proposes (S07-8 AC2), for
  /// census work; null while it loads, so the form opens with it and its
  /// discard question compares with it (D42). A kind whose proposals can't
  /// be read proposes nothing. Other work proposes nothing. Once the form
  /// shows, it keeps what it was shown with: a count saved meanwhile (the
  /// form's own Save) never takes the form away to load again.
  Map<CensusKind, Object?>? _censusProposals(
    String propertyId,
    Activity activity,
  ) {
    if (_proposals case final kept?) return kept;
    if (activity != Activity.census) return _proposals = const {};
    final parts = ref.watch(censusPartsProvider);
    final found = <CensusKind, Object?>{};
    for (final MapEntry(key: kind, value: read) in censusProposals.entries) {
      if (!parts.containsKey(kind)) continue;
      final value = ref.watch(
        read((propertyId: propertyId, featureId: widget.mapFeatureId)),
      );
      if (!value.hasValue && !value.hasError) return null;
      found[kind] = value.hasError ? null : value.value;
    }
    return _proposals = found;
  }
}

/// Whether a data file or the places' uses have been read, or can't be: then
/// the form opens without its questions (S10-4) or its places (S12-2,
/// S15-10), as for a practice with none.
bool _isRead(AsyncValue<Object> file) => file.hasValue || file.hasError;

/// What [practice] picks beside its amount (S12-2); null for none, and for
/// census work, whose forms have their own Route field and "Location on
/// map".
PracticePlaces? _placesOf(Catalog? catalog, _Planned practice) {
  if (catalog == null || practice.activity == Activity.census) return null;
  final key = practice.catalogKey;
  return placesFor(key == null ? null : catalog.byKey(key), practice.unit);
}

/// The "Log work" form's title.
const _logWorkTitle = 'Log work';

/// The plain Log work form's "More details" on this phone
/// (`moreDetails.logWork`, S08-4, Q289).
const logWorkMoreDetailsForm = 'logWork';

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
    // And what it has, which says which form (S07-7 AC1, AC3).
    final census = ref.watch(entryCensusProvider(entryId));
    // And what was said about the job (S10-4), with the questions.
    final answers = ref.watch(entryAnswersProvider(entryId));
    final details = ref.watch(workDetailsProvider);
    final catalog = ref.watch(catalogProvider);
    // And the places chosen for its practice (S15-10).
    final uses = ref.watch(placeUsesProvider(saved.propertyId));
    if (plans.hasError ||
        linked.hasError ||
        photos.hasError ||
        documents.hasError ||
        census.hasError ||
        answers.hasError) {
      return const _Message(EntryTexts.loadFailed, title: EntryTexts.editTitle);
    }
    if (!plans.hasValue ||
        !linked.hasValue ||
        !photos.hasValue ||
        !documents.hasValue ||
        !census.hasValue ||
        !answers.hasValue ||
        !_isRead(details) ||
        !_isRead(catalog) ||
        !_isRead(uses)) {
      return const _Message(null, title: EntryTexts.editTitle);
    }
    final key = saved.practiceKey;
    final latest = key == null ? null : plans.requireValue.latestPractice(key);
    final _Planned? planned = key == null
        ? null
        : (
            practiceKey: key,
            description:
                latest?.description ??
                saved.description ??
                saved.activity.label,
            activity: saved.activity,
            unit: saved.unit ?? latest?.unit,
            catalogKey: latest?.catalogKey,
            countWord: latest?.countWord,
          );
    return _EntryForm(
      key: ValueKey('edit-${saved.id}'),
      propertyId: saved.propertyId,
      year: saved.startDate.year,
      plans: plans.requireValue,
      planned: planned,
      // Those of the practice as the plan has it today; what another
      // practice's questions were answered stays stored (S10-4).
      details: details.value?.setFor(latest?.catalogKey),
      places: planned == null ? null : _placesOf(catalog.value, planned),
      answers: answers.requireValue,
      activity: saved.activity,
      saved: saved,
      census: census.requireValue,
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
  String? catalogKey,
  CountWord? countWord,
});

_Planned _plannedOf(PlannedPracticeInfo practice) => (
  practiceKey: practice.practiceKey,
  description: practice.description,
  activity: practice.activity,
  unit: practice.unit,
  catalogKey: practice.catalogKey,
  countWord: practice.countWord,
);

class _EntryForm extends ConsumerStatefulWidget {
  const _EntryForm({
    super.key,
    required this.propertyId,
    required this.year,
    required this.plans,
    required this.activity,
    this.planned,
    this.details,
    this.places,
    this.answers = const {},
    this.saved,
    this.census,
    this.featureIds = const {},
    this.savedPhotos = const [],
    this.savedDocuments = const [],
    this.proposals = const {},
  });

  final String propertyId;

  /// The shown year: the date defaults to today in the current year, and
  /// to Dec 31 in a past one (Q13). When editing, the entry's year.
  final int year;
  final PropertyPlans plans;

  /// The planned practice; null for unplanned work.
  final _Planned? planned;

  /// What the practice's work is asked (S10-4); null for a practice with no
  /// questions and for unplanned work.
  final DetailSet? details;

  /// What the practice picks on the map, in place of the amount (S12-2);
  /// null for a practice that picks nothing, for census work and for
  /// unplanned work, which keep "Location on map".
  final PracticePlaces? places;

  /// The edited entry's stored answers, by detail key (S10-4), and marks.
  final Map<String, String> answers;

  /// The practice's activity, or the activity picked for unplanned work.
  final Activity activity;

  /// The entry being edited (S02-14); null when logging new work.
  final LogEntry? saved;

  /// The edited entry's census record (S07-7 AC1): its form follows what
  /// it has. Null when logging new work.
  final EntryCensus? census;

  /// The map features "Location on map" starts with: the edited entry's,
  /// or the one "Log work here" names (S03-10 AC7, AC8).
  final Set<String> featureIds;

  /// The edited entry's saved photos (S03-16 AC1).
  final List<PhotoItem> savedPhotos;

  /// The edited entry's saved receipts and documents (S03-18 AC1).
  final List<DocumentItem> savedDocuments;

  /// What a new census record proposes, by kind (S07-8 AC2); empty when
  /// editing.
  final Map<CensusKind, Object?> proposals;

  @override
  ConsumerState<_EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends ConsumerState<_EntryForm>
    with SheetAsking<_EntryForm>
    implements CensusFormHost {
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

  /// The stored end date of a census entry saved with a date range, which
  /// the census part's one "Date" turned off as the form opened (S07-25;
  /// D41): a Save keeps it while the date isn't changed. Null otherwise,
  /// and when the user turned "Date range" off.
  DateTime? _keptEnd;

  /// The form's life: its inputs, question, discard, Save and leaving
  /// (D42, S05-19). While Save runs (waiting for photos or the position
  /// included), Back and a tapped reminder say "Saving… The form closes
  /// when the entry is saved." instead of asking (S04-25 AC2, AC3, AC6),
  /// and once "Discard" was chosen Save is refused (D03-170).
  late final _session = FormSession(
    inputs: _inputs,
    ask: _askLeave,
    discard: _discardNew,
    savingText: EntryTexts.savingWait,
  );

  /// Save has checked the form and waits (for photos or the position) or
  /// writes, or has saved: until the save ends, no field, chip, picker or
  /// button can be changed, so the entry holds what was shown at the tap
  /// (S04-25 AC1, AC5). The session is writing from the same microtask as
  /// the tap's checks, so no input comes between them.
  bool get _locked =>
      _session.phase == FormPhase.writing || _session.phase == FormPhase.closed;

  /// "Location on map": the chosen features, kept in memory and written
  /// only on Save, like the other fields (S03-10 AC8).
  late Set<String> _featureIds;

  /// The features the form opened with (D07-4; D41): a census Save gives
  /// these as "opened", so only the links the user added or removed are
  /// written. [EntryFormScreen.featureIds] follows the database while the
  /// form is open, so a link another writer added meanwhile would read as
  /// removed by the user.
  late final Set<String> _openedFeatureIds;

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

  /// The questions about the job and their answers (S10-4), as the form
  /// opened with them.
  late final DetailAnswersController _answers;

  /// The places added to the map from this form (S12-3). They are on the
  /// map whether or not the entry is saved.
  final _addedPlaces = <String, MapFeatureInfo>{};

  /// Whether the amount is the places' or a typed number (S12-2).
  late final AmountSource _amountSource;

  /// The amount as the form opened: its text, and whether it was the
  /// places'.
  late final String _openedAmount;
  late final bool _openedFollowing;
  final _amountFocus = FocusNode();

  /// Fields checked again when another changes (S02-7 AC6).
  final _startKey = GlobalKey<FormFieldState<String>>();
  final _endKey = GlobalKey<FormFieldState<String>>();
  final _unitKey = GlobalKey<FormFieldState<PracticeUnit>>();

  /// The census part (S07-7; design 6.1): the kind's fields, first in the
  /// form, saved through `CensusService`. Null for the plain Log work form,
  /// which saves through `EntryService` as before.
  CensusPart? _part;

  /// The kinds whose part is built, each with its maker (S07-7 AC1), as
  /// the form opened.
  late final Map<CensusKind, CensusPartMaker> _parts;

  /// Whether "More details" is open (S07-7 AC6).
  var _moreOpen = false;

  /// Opens the plain form's "More details" when it changes (S11-2).
  var _openMoreRequest = 0;

  /// The amount as the form last proposed it, as shown: a harvest's
  /// "Counts as" follows its number harvested while it still holds this
  /// (S07-11 AC10).
  String? _proposedAmountText;

  /// The edited entry's fields as the form opened with them, for a census
  /// Save (D41); null for new work.
  EntryFields? _openedEntry;

  /// Whether `initState` has run: a part's proposals before then change
  /// the form's values without a rebuild.
  var _opened = false;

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
    _activity = widget.activity;
    _featureIds = {...widget.featureIds};
    _openedFeatureIds = Set.unmodifiable(widget.featureIds);
    final intake = ref.read(photoIntakeProvider);
    _photos = FormPhotoList(
      propertyId: widget.propertyId,
      saved: widget.savedPhotos,
      discardFiles: intake.discard,
    )..addListener(_contentChanged);
    _documents = FormDocumentList(
      saved: widget.savedDocuments,
      discardFiles: ref.read(attachmentServiceProvider).discard,
    )..addListener(_contentChanged);
    _answers = DetailAnswersController(
      set: widget.details,
      opened: widget.answers,
    )..addListener(_contentChanged);
    _openedAmount = _amount.text;
    _amountSource = AmountSource(
      measured: widget.places?.measure != null,
      isNew: saved == null,
      text: _amount.text,
      marked: widget.answers[amountFromKey] == amountFromPlaces,
      hasPlaces: _featureIds.isNotEmpty,
    );
    _openedFollowing = _amountSource.follows;
    // S07-7 AC1: the census part the form opens with, if any.
    _openCensus();
    // S07-10 AC3: the part hears the features' types once they are read.
    ref.listenManual(propertyMapFeaturesProvider(widget.propertyId), (_, _) {
      _tellPartFeatures();
      _followMap();
    });
    // A place added here is also chosen for the practice (S16-1).
    ref.listenManual(placeUsesProvider(widget.propertyId), (_, _) {
      _followMap();
    });
    _followMap();
    _opened = true;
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

  void _contentChanged() {
    if (mounted) setState(() {});
  }

  // -------------------------------------------------------------------------
  // The census part (S07-7)

  /// The form a census entry opens with (S07-7 AC1): new work follows its
  /// practice's `catalogKey` (`censusFormFor`), "Edit entry" what the entry
  /// has (`censusKindOf`), never its practice. A kind whose part isn't
  /// built opens the plain form, with the row "Add counts or a harvest
  /// record" while it has no detail row (AC4).
  void _openCensus() {
    _parts = ref.read(censusPartsProvider);
    final saved = widget.saved;
    if (saved == null) {
      final kind = censusFormFor(widget.planned?.catalogKey);
      if (kind != null && _parts.containsKey(kind)) _addPart(kind);
      return;
    }
    _openedEntry = switch (_validate().values) {
      final values? => _entryFields(values),
      null => _storedFields(saved),
    };
    final census = widget.census;
    final maker = switch (census?.kind) {
      final kind? => _parts[kind],
      null => null,
    };
    if (census == null || maker == null) return;
    _setPart(
      maker(
        CensusPartSetup(
          propertyId: widget.propertyId,
          plannedDescription: widget.planned?.description,
          survey: census.survey,
          harvest: census.harvest,
          totals: census.totals,
          host: this,
        ),
      ),
      propose: false,
    );
  }

  /// Whether the edited entry has a detail row: then the row doesn't show
  /// (QA round 2's observation 9), whatever its kind.
  bool get _hasDetail => widget.census?.kind != null;

  /// "Add counts or a harvest record" shows while the activity is Census
  /// and "Date range" is off, until a kind is added, on new work and on a
  /// saved plain entry (S07-7 AC4).
  bool get _showsCensusRow =>
      _part == null &&
      !_hasDetail &&
      _activity == Activity.census &&
      !_range &&
      _parts.isNotEmpty;

  /// The row: a saved entry whose practice names a kind that is built gets
  /// it without asking (design 6.4); otherwise the kinds built are offered.
  Future<void> _addCensus() async {
    final named = censusFormFor(widget.planned?.catalogKey);
    if (widget.saved != null && named != null && _parts.containsKey(named)) {
      setState(() => _addPart(named));
      return;
    }
    final asked = ask();
    final kind = await showKindChoice(context, kinds: builtKinds(_parts));
    if (!asked.still || kind == null) return;
    setState(() => _addPart(kind));
  }

  /// Adds [kind]'s part to the form, with its proposals.
  void _addPart(CensusKind kind) => _setPart(
    _parts[kind]!(
      CensusPartSetup(
        propertyId: widget.propertyId,
        plannedDescription: widget.planned?.description,
        host: this,
        proposals: widget.proposals[kind],
      ),
    ),
    propose: true,
  );

  /// Puts [part] in the form's one place for it. The activity stays Census
  /// and the form has one date (AC4, AC6). With [propose], the amount
  /// (S07-3 AC15) and an unplanned entry's "What was done" (design 6.4)
  /// are proposed once, each only when empty; the user's text then stays.
  void _setPart(CensusPart part, {required bool propose}) {
    _part = part;
    _activity = Activity.census;
    // S07-25: a saved range the form drops here (it opened with it, not
    // the user's choice) keeps its end date while the date stays.
    if (_range) _keptEnd = widget.saved?.endDate;
    _range = false;
    // S07-8 AC2: the part's own proposals (a count's route and observers)
    // come first, so the amount can follow the route's miles.
    if (propose) part.propose();
    _tellPartFeatures();
    final proposed = _proposedAmount(part);
    if (propose) {
      if (_amount.text.trim().isEmpty && proposed != null) {
        _amount.text = _proposedAmountText = formatNumber(proposed);
      }
      if (_isUnplanned && _whatWasDone.text.trim().isEmpty) {
        _whatWasDone.text = censusUnplannedDescription(part.kind);
      }
    }
    // "More details" opens when any of its fields has a value of the
    // user's: the proposed amount isn't one (AC6).
    final amount = _amount.text.trim();
    // A part's own fields there, and the entry's it puts there (S07-11
    // AC3: a harvest's "Hunter" and "Notes", the user's on a saved entry),
    // count too.
    _moreOpen =
        (amount.isNotEmpty &&
            (proposed == null || amount != formatNumber(proposed))) ||
        _hours.text.trim().isNotEmpty ||
        _cost.text.trim().isNotEmpty ||
        _documents.items.isNotEmpty ||
        _answers.foldedHaveValue ||
        part.moreDetailsHaveValue ||
        (widget.saved != null &&
            part.entryFieldsInMoreDetails.any(
              (field) => switch (field) {
                EntryField.performedBy => _performedBy.text.trim().isNotEmpty,
                EntryField.notes => _notes.text.trim().isNotEmpty,
                _ => false,
              },
            ));
  }

  /// Tells the census part the types of the features under "Location on
  /// map", once the property's features are read (S07-10 AC3).
  void _tellPartFeatures() {
    final part = _part;
    final features = ref
        .read(propertyMapFeaturesProvider(widget.propertyId))
        .value;
    if (part == null || features == null) return;
    final byId = {for (final feature in features) feature.id: feature};
    part.featuresChanged([
      for (final id in _featureIds)
        if (byId[id] case final feature?) feature.info.type,
    ]);
  }

  /// The amount [part] proposes (S07-3 AC15), in the practice's unit (an
  /// unplanned entry's chosen one).
  double? _proposedAmount(CensusPart part) => proposedCensusAmount(
    kind: part.kind,
    unit: _isUnplanned ? _unit : widget.planned?.unit,
    quantity: part.quantity,
    miles: part.miles,
  );

  // -------------------------------------------------------------------------
  // What a census part reads and changes (S07-8; CensusFormHost)

  @override
  DateTime get date => _start;

  @override
  String? get entryId => widget.saved?.id;

  @override
  Set<String> get featureIds => {..._featureIds};

  @override
  void setFeatureIds(Set<String> ids) {
    if (!_opened) {
      _featureIds = {...ids};
      return;
    }
    setState(() => _featureIds = {...ids});
  }

  @override
  TextEditingController get performedBy => _performedBy;

  /// S07-11 AC10: a harvest's amount follows its number harvested while
  /// "Counts as" is empty or still holds what the form proposed. S07-23: a
  /// count's, in miles, follows its route the same way (a route chosen
  /// proposes into an empty "Counts as" too, S07-8 AC9; a date moved only
  /// into the form's own value, [whenEmpty] false), and a route or date
  /// that gives no miles empties a value that is still the proposal. A
  /// value typed equal to the proposal reads as the proposal; any other
  /// value of the user's stays. Neither opens "More details" (S07-7 AC6).
  /// The amount of a record opened for editing is never proposed (S07-3
  /// AC15).
  @override
  void proposeAmount({bool whenEmpty = true}) {
    final part = _part;
    if (part == null || part.openedDetail != null) return;
    final unit = _isUnplanned ? _unit : widget.planned?.unit;
    final text = _amount.text.trim();
    final holdsProposal =
        _proposedAmountText != null && text == _proposedAmountText;
    final proposes = part.kind == CensusKind.harvest
        ? text.isEmpty || holdsProposal
        : unit == PracticeUnit.miles &&
              (holdsProposal || (whenEmpty && text.isEmpty));
    if (!proposes) return;
    final proposed = _proposedAmount(part);
    if (proposed == null) {
      // S07-23 AC3: no miles on the date: the form's value goes.
      if (part.kind == CensusKind.count && holdsProposal && text.isNotEmpty) {
        setState(() => _amount.text = _proposedAmountText = '');
      }
      return;
    }
    final shown = formatNumber(proposed);
    if (shown == text) return;
    setState(() => _amount.text = _proposedAmountText = shown);
  }

  @override
  DateTime get today => _today();

  @override
  bool get canSave => _session.canSave;

  @override
  void startCounting() => unawaited(_startCounting());

  @override
  void checkBoxes() => unawaited(_checkBoxes());

  // -------------------------------------------------------------------------
  // "Start counting" (S07-9 AC1; D62; design 6.1)

  /// "Start counting" (or "Continue counting"): a Save (D42) that runs the
  /// form's checks, saves the count with its start time (a new count as
  /// S07-4 AC5's `start`, with the phone's position as any new entry's,
  /// LOG-14; a saved one through `CensusService.update`, D41, writing no
  /// position), makes it this phone's count in progress
  /// (`census.activeRun`, which then names no other count) and puts the
  /// tally in the form's place. A refused write says "The entry couldn't
  /// be saved." and the form stays.
  Future<void> _startCounting() {
    final settings = ref.read(localSettingsRepositoryProvider);
    return _saveAndGoOn(
      _saveStarted,
      // Marked even if the form was covered meanwhile and the tally doesn't
      // open: the banner finds the count.
      saved: (entryId) => _markTallying(settings, entryId),
      open: replaceWithTally,
    );
  }

  /// "Check boxes" (S17-5): a Save (D42) as "Start counting"'s, which puts
  /// the box screen in the form's place.
  Future<void> _checkBoxes() => _saveAndGoOn(
    _saveRound,
    open: (router, entryId) =>
        replaceFormWith(router, AppRoutes.checkBoxes(entryId)),
  );

  /// A Save (D42) that goes on in another screen: the form's checks, then
  /// [write], which returns the entry's id, then what is done once it is
  /// [saved], then the screen that [open] puts in the form's place.
  Future<void> _saveAndGoOn(
    Future<String> Function(EntryValues values) write, {
    Future<void> Function(String entryId)? saved,
    required void Function(GoRouter router, String entryId) open,
  }) {
    EntryValues? values;
    return _session.save<String?>(
      check: () async => (values = await _checkStart()) != null,
      write: () => _writeStart(values!, write, saved),
      refused: CensusTexts.saveFailed,
      done: (entryId) => _goOn(entryId, open),
    );
  }

  /// Save's checks for "Start counting" and "Check boxes": every error
  /// shows and the first is brought into view, as Save's do; the form's
  /// values when there is none.
  Future<EntryValues?> _checkStart() async {
    ref.read(todayProvider.notifier).refresh();
    if (_revealMoreDetails()) return null;
    final asked = ask();
    final valid = await validateAndReveal(_formKey.currentState!);
    if (!asked.still) return null;
    return valid ? _validate().values : null;
  }

  /// An error under a closed "More details" opens it (S07-7 AC6), and once
  /// it shows, every error shows and the first is brought into view.
  /// Whether it opened.
  bool _revealMoreDetails() {
    if (_part == null || _moreOpen || !_moreHasError()) return false;
    setState(() => _moreOpen = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final form = _formKey.currentState;
      if (mounted && form != null) unawaited(validateAndReveal(form));
    });
    return true;
  }

  /// [_saveAndGoOn]'s wait and [write]: as Save's, the photos still being
  /// prepared and the position are waited for (S03-16 AC2, S03-19 AC2).
  /// The entry's id, or null when the form was covered meanwhile.
  Future<String?> _writeStart(
    EntryValues values,
    Future<String> Function(EntryValues values) write,
    Future<void> Function(String entryId)? saved,
  ) async {
    final asked = ask();
    final position = _startPositionWait();
    if (_photos.isPreparing) {
      setState(() => _waitingForPhotos = true);
      await _photos.idle;
      if (!asked.still) return null;
      setState(() => _waitingForPhotos = false);
    }
    if (position != null) {
      if (!position.isDone) setState(() => _findingPosition = true);
      await position.future;
      if (!asked.still) return null;
      if (_findingPosition) setState(() => _findingPosition = false);
    }
    final entryId = await write(values);
    if (!asked.still) {
      unawaited(saved?.call(entryId));
      return null;
    }
    await saved?.call(entryId);
    if (!asked.still) return null;
    return entryId;
  }

  /// Saves the round (S17-5), as Save does. Returns the entry's id.
  Future<String> _saveRound(EntryValues values) async {
    final fields = _entryFields(values);
    final featureIds = _savedFeatureIds();
    final saved = widget.saved;
    if (saved == null) {
      final entry = await ref
          .read(entryServiceProvider)
          .add(
            fields,
            featureIds: featureIds,
            photoChanges: _photos.changes,
            documentChanges: _documents.changes,
            detailChanges: _detailChanges,
            loggedPosition: _position,
          );
      return entry.id;
    }
    await _writeCensus(
      _part!,
      fields,
      featureIds: featureIds,
      photoChanges: _photos.changes,
      documentChanges: _documents.changes,
      detailChanges: _detailChanges,
      loggedPosition: null,
    );
    return saved.id;
  }

  /// Saves the count with its start time (S07-9 AC1): the one the form
  /// holds, else now. Returns the entry's id.
  Future<String> _saveStarted(EntryValues values) async {
    final part = _part!;
    final detail = part.detailNow();
    final now = ref.read(clockProvider)().toLocal();
    final survey = switch (detail) {
      final SurveyFields fields => SurveyFields(
        method: fields.method,
        methodName: fields.methodName,
        startMinute: fields.startMinute ?? now.hour * 60 + now.minute,
        endMinute: fields.endMinute,
        observedFrom: fields.observedFrom,
        temperatureF: fields.temperatureF,
        windMph: fields.windMph,
        windDirection: fields.windDirection,
        cloudCoverPct: fields.cloudCoverPct,
        weatherNotes: fields.weatherNotes,
      ),
      _ => throw StateError('only a count starts counting'),
    };
    final census = ref.read(censusServiceProvider);
    final fields = _entryFields(values);
    final featureIds = _savedFeatureIds();
    final saved = widget.saved;
    if (saved == null) {
      final record = await census.start(
        fields,
        survey,
        featureIds: featureIds,
        counts: part.countsNow(),
        photoChanges: _photos.changes,
        documentChanges: _documents.changes,
        detailChanges: _detailChanges,
        loggedPosition: _position,
      );
      return record.entry.id;
    }
    await census.update(
      saved.id,
      opened: CensusFormValues(
        entry: _openedEntry ?? _storedFields(saved),
        detail: part.openedDetail,
        featureIds: _openedFeatureIds,
        counts: part.openedCounts,
      ),
      now: CensusFormValues(
        entry: fields,
        detail: survey,
        featureIds: featureIds,
        counts: part.countsNow(),
      ),
      photoChanges: _photos.changes,
      documentChanges: _documents.changes,
      detailChanges: _detailChanges,
    );
    return saved.id;
  }

  /// Makes [entryId] this phone's count in progress (`census.activeRun`).
  /// A setting that can't be written leaves the tally to open: the count
  /// is saved, and only the banner won't find it.
  static Future<void> _markTallying(
    LocalSettingsRepository settings,
    String entryId,
  ) async {
    try {
      await settings.setValue(SettingKeys.censusActiveRun, entryId);
    } on Exception {
      // Nothing more to do.
    }
  }

  /// The entry is saved: the form's session ends (D42) and [open]'s screen
  /// takes its place once the frame lets it (D05-1).
  Future<void> _goOn(
    String? entryId,
    void Function(GoRouter router, String entryId) open,
  ) async {
    if (entryId == null) return;
    final router = GoRouter.of(context);
    await _session.leaveAfterFrame(() => open(router, entryId));
  }

  /// Whether a field under "More details" has an error: the entry's, a
  /// question's (S10-4), and the part's own there (S07-11 AC3).
  bool _moreHasError() {
    final errors = _validate();
    final part = _part;
    return [
          EntryField.amount,
          EntryField.unit,
          EntryField.hours,
          EntryField.cost,
          ...?part?.entryFieldsInMoreDetails,
        ].any((field) => errors[field] != null) ||
        _answers.foldedHaveError ||
        (part?.moreDetailsHaveError ?? false);
  }

  /// The saved entry's fields as stored: what a census Save compares with
  /// when the form's own values couldn't be read as it opened.
  static EntryFields _storedFields(LogEntry saved) => EntryFields(
    propertyId: saved.propertyId,
    practiceKey: saved.practiceKey,
    activity: saved.activity,
    startDate: saved.startDate,
    endDate: saved.endDate,
    amount: saved.amount,
    unit: saved.unit,
    description: saved.description,
    hours: saved.hours,
    costCents: saved.costCents,
    performedBy: saved.performedBy,
    notes: saved.notes,
  );

  static String _numberText(double? value) =>
      value == null ? '' : formatNumber(value);

  @override
  void dispose() {
    _session.dispose();
    _amountFocus.dispose();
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
      ..removeListener(_contentChanged)
      ..dispose();
    _documents
      ..removeListener(_contentChanged)
      ..dispose();
    _answers
      ..removeListener(_contentChanged)
      ..dispose();
    _part?.dispose();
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

  /// "Use these" (S11-2): the questions hold what [last] says, and "More
  /// details" opens when one under it was filled. Nothing else of that
  /// entry is copied.
  void _useLastTime(LastTime last) {
    _answers.fill(last.values);
    if (!_answers.foldedHaveValue) return;
    setState(() {
      _moreOpen = true;
      _openMoreRequest++;
    });
  }

  /// The chosen features that are the property's, deleted ones included.
  List<StoredMapFeature> _chosenFeatures() {
    final features =
        ref.read(propertyMapFeaturesProvider(widget.propertyId)).value ??
        const [];
    return [
      for (final feature in features)
        if (_featureIds.contains(feature.id)) feature,
    ];
  }

  /// What the map makes of the chosen places on the form's date (S12-2),
  /// with one just added before the map is read again.
  PlacesAmount _mapAmount() {
    final places = widget.places;
    if (places == null) return const PlacesAmount();
    final read = _chosenFeatures();
    final ids = {for (final feature in read) feature.id};
    return workAmount(
      places,
      [
        for (final feature in read) namedFeatureOf(feature),
        for (final place in _addedPlaces.values)
          if (_featureIds.contains(place.id) && !ids.contains(place.id))
            (info: place, deleted: false),
      ],
      _start,
      plan: _planAmount(places),
    );
  }

  /// The plan's amount the practice's own places may stand for (S16-1), in
  /// the plan of the form's date.
  PlanAmount? _planAmount(PracticePlaces places) {
    final uses = ref.read(placeUsesProvider(widget.propertyId)).value;
    final features = ref
        .read(propertyMapFeaturesProvider(widget.propertyId))
        .value;
    if (uses == null || features == null) return null;
    return planAmountOf(
      plans: widget.plans,
      practiceKey: widget.planned?.practiceKey,
      picks: places,
      unit: widget.planned?.unit,
      places: (
        uses: uses,
        live: [
          for (final feature in features)
            if (feature.deletedAt == null) feature.info,
        ],
      ),
      year: _start.year,
      today: _today(),
    );
  }

  /// A place added from the form is on the map and chosen (S12-3).
  void _placeAdded(MapFeatureInfo place) {
    _addedPlaces[place.id] = place;
    _choose({..._featureIds, place.id});
  }

  /// The places are [ids] now, and the amount follows them.
  void _choose(Set<String> ids) => setState(() {
    _featureIds = ids;
    _amount.text = _amountSource.placesChanged(_amount.text, _mapAmount());
  });

  /// New work's amount follows the map as it is read ("Log work here" names
  /// a place before the map is); a saved entry's only what the person
  /// changes.
  void _followMap() {
    if (widget.saved != null || !_amountSource.follows || _featureIds.isEmpty) {
      return;
    }
    final text = _amountSource.placesChanged(_amount.text, _mapAmount());
    if (text == _amount.text && _amountSource.follows) return;
    _amount.text = text;
    if (_opened) setState(() {});
  }

  /// Opens the places' list (S12-2); the amount follows the new ticks.
  Future<void> _choosePlaces(PlaceWords words) async {
    final chosen = await choosePlaces(
      context,
      PlacePick(
        propertyId: widget.propertyId,
        practiceKey: widget.planned?.practiceKey,
        words: words,
        date: _start,
        entryId: widget.saved?.id,
        createdAt: widget.saved?.createdAt,
        position: _position?.point,
        measures: _amountSource.wouldFollow(_amount.text),
        added: _addedNames,
        onAdded: (place) {
          if (mounted) setState(() => _addedPlaces[place.id] = place);
        },
      ),
      chosen: _featureIds,
    );
    if (chosen == null || !mounted || setEquals(chosen, _featureIds)) return;
    _choose(chosen);
  }

  void _typeNumber() {
    setState(() => _amount.text = _amountSource.typeInstead(_amount.text));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _amountFocus.requestFocus();
    });
  }

  void _useTheMap(double amount) => setState(
    () => _amount.text = _amountSource.useTheMap(_amount.text, amount),
  );

  /// The answers' changes with the entry's mark (S12-2; D90): that its
  /// amount is its places', cleared once it isn't. With the amount and the
  /// places as they opened, the mark stays as it is stored.
  DetailChanges get _detailChanges {
    final answers = _answers.changes;
    final stored = widget.answers[amountFromKey];
    final now = _amountSource.isFromPlaces(_amount.text)
        ? amountFromPlaces
        : null;
    final asOpened =
        _amount.text == _openedAmount &&
        _amountSource.follows == _openedFollowing &&
        setEquals(_featureIds, _openedFeatureIds);
    if (now == stored || (widget.saved != null && asOpened)) return answers;
    return DetailChanges(
      opened: {...answers.opened, amountFromKey: ?stored},
      now: {...answers.now, amountFromKey: now},
      kinds: {...answers.kinds, amountFromKey: DetailKind.choice},
    );
  }

  void _setStart(DateTime day) {
    final before = _mapAmount();
    _start = day;
    _amount.text = _amountSource.dateChanged(
      _amount.text,
      before,
      _mapAmount(),
    );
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
    _amountSource.typed();
    setState(() {});
    if (_isUnplanned) _unitKey.currentState?.validate();
  }

  /// Closes the form with [result]: back to the screen under it, or, when
  /// the form was opened on its own (with `go`, as a notification or a cold
  /// start opens it), to Home for the form's property (D03-41). [leaving]
  /// runs just before it pops or goes: after Save, the form is busy until
  /// then, so a reminder pushed while the property is made current is
  /// dropped rather than replaced by the `go` (S05-19 AC9, observation
  /// 103).
  Future<void> _close(
    GoRouter router,
    bool result, {
    VoidCallback? leaving,
  }) async {
    if (router.canPop()) {
      leaving?.call();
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
    leaving?.call();
    router.go(AppRoutes.home);
  }

  /// Save. One at a time, and none after one succeeded (D03-41) or once
  /// Discard was chosen (D03-170): the button is disabled from the first
  /// tap. A refused write (the repositories' ArgumentError or StateError,
  /// for example photos that no longer fit, S03-16 AC3) leaves everything
  /// as it was, like a failed one (S04-35 AC16), and "The entry couldn't be
  /// saved." shows at once (S04-25 AC4).
  Future<void> _save() {
    EntryValues? values;
    return _session.save(
      check: () async {
        // The date is checked against today as it is now, as the
        // repository checks it (S03-24 AC2).
        ref.read(todayProvider.notifier).refresh();
        // S07-7 AC6: an error under a closed "More details" opens it, and
        // once it shows, every error shows and the first is brought into
        // view. Nothing is written.
        if (_revealMoreDetails()) return false;
        // Every error shows, and the first is brought into view (S02-7
        // AC7).
        if (!await validateAndReveal(_formKey.currentState!)) return false;
        if (!mounted) return false;
        values = _validate().values;
        return values != null;
      },
      // From here until the save ends, nothing on the form can change
      // (S04-25 AC1, AC5).
      write: () => _write(values!),
      refused: "The entry couldn't be saved.",
      done: _closeSaved,
    );
  }

  /// Saved: Save stays disabled while the form closes, and leaving no
  /// longer asks about new photos. The route pops once the frame lets it
  /// (S03-16 AC5); until it has, a reminder pushed over the form is
  /// dropped, since the pop would close it instead (D05-1).
  Future<void> _closeSaved(bool result) async {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      await _session.leaveAfterFrame(() => router.pop(result));
      return;
    }
    await _close(router, result, leaving: _session.leave);
  }

  /// The wait and the write after Save's check (S04-25): the result is
  /// whether "Entry saved" or "Entry updated" has something to say.
  Future<bool> _write(EntryValues values) async {
    // S03-19 AC2: from Save, the position gets at most 5 more seconds.
    final position = _startPositionWait();
    // Photos still being prepared are saved with the entry (S03-16 AC2).
    if (_photos.isPreparing) {
      setState(() => _waitingForPhotos = true);
      await _photos.idle;
      // Gone: the session goes no further.
      if (!mounted) return false;
      setState(() => _waitingForPhotos = false);
    }
    // Still being found: "Finding your position…", then saved with it or
    // without it (AC2).
    if (position != null) {
      if (!position.isDone) setState(() => _findingPosition = true);
      await position.future;
      if (!mounted) return false;
      if (_findingPosition) setState(() => _findingPosition = false);
    }
    // Whatever has come by now, even after the 5 seconds ran out while
    // Save waited for photos (D03-190): the entry is written after it.
    final loggedPosition = _position;
    final photoChanges = _photos.changes;
    final documentChanges = _documents.changes;
    final detailChanges = _detailChanges;
    final saved = widget.saved;
    final featureIds = _savedFeatureIds();
    final fields = _entryFields(values);
    // S07-7 AC7: a form with a census part saves through CensusService.
    // A new round of the boxes (S17-5) is its entry alone until a box is
    // checked.
    if (_part case final part?
        when saved != null || part.kind != CensusKind.nestBoxCheck) {
      return _writeCensus(
        part,
        fields,
        featureIds: featureIds,
        photoChanges: photoChanges,
        documentChanges: documentChanges,
        detailChanges: detailChanges,
        loggedPosition: loggedPosition,
      );
    }
    final entries = ref.read(entryServiceProvider);
    if (saved == null) {
      await entries.add(
        fields,
        featureIds: featureIds,
        photoChanges: photoChanges,
        documentChanges: documentChanges,
        detailChanges: detailChanges,
        loggedPosition: loggedPosition,
      );
      return true;
    } else {
      final updated = await entries.update(
        saved.id,
        fields,
        featureIds: featureIds,
        photoChanges: photoChanges,
        documentChanges: documentChanges,
        detailChanges: detailChanges,
      );
      // Unchanged, nothing was written: no "Entry updated" (S02-14 AC5).
      // A change of links or photos alone counts (S03-10 AC8, S03-16
      // AC4).
      return updated.changed;
    }
  }

  /// The entry's fields from the form's checked [values]: for new work,
  /// the practice's (its unit copied onto the entry, LOG-3) or the form's;
  /// when editing, a planned entry keeps its practice, activity, unit and
  /// text, and an unplanned one takes the form's (Q27).
  EntryFields _entryFields(EntryValues values) {
    final practice = widget.planned;
    final saved = widget.saved;
    if (saved == null) {
      return EntryFields(
        propertyId: widget.propertyId,
        practiceKey: practice?.practiceKey,
        activity: practice?.activity ?? _activity,
        startDate: values.startDate,
        endDate: values.endDate,
        amount: values.amount,
        unit: practice?.unit ?? values.unit,
        description: values.description,
        hours: values.hours,
        costCents: values.costCents,
        performedBy: values.performedBy,
        notes: values.notes,
      );
    }
    final keptEnd = _keptEnd;
    return EntryFields(
      propertyId: saved.propertyId,
      practiceKey: saved.practiceKey,
      activity: practice == null ? _activity : saved.activity,
      startDate: values.startDate,
      // S07-25: the stored end date stays unless the date is changed;
      // changed, the entry has the one date, as a new census entry does.
      endDate:
          keptEnd != null &&
              !startDateChanged(saved.startDate, values.startDate)
          ? keptEnd
          : values.endDate,
      amount: values.amount,
      unit: practice == null
          ? values.unit
          : saved.unit ?? (values.amount == null ? null : practice.unit),
      description: practice == null ? values.description : saved.description,
      hours: values.hours,
      costCents: values.costCents,
      performedBy: values.performedBy,
      notes: values.notes,
    );
  }

  /// A census form's write (S07-7 AC7; S07-4 AC1 to AC3): new work is the
  /// entry with its detail row, links, counts and photos in one
  /// transaction; an edit gives the values the form opened with beside the
  /// values now, so only what changed is written (D41), and the row's
  /// detail row on a saved plain entry is added with them. The result is
  /// whether "Entry updated" has something to say.
  Future<bool> _writeCensus(
    CensusPart part,
    EntryFields fields, {
    required Set<String> featureIds,
    required PhotoChanges photoChanges,
    required DocumentChanges documentChanges,
    required DetailChanges detailChanges,
    required LoggedFix? loggedPosition,
  }) async {
    final census = ref.read(censusServiceProvider);
    final saved = widget.saved;
    final detail = part.detailNow();
    final counts = part.countsNow();
    if (saved == null) {
      await census.add(
        fields,
        detail!,
        featureIds: featureIds,
        counts: counts,
        photoChanges: photoChanges,
        documentChanges: documentChanges,
        detailChanges: detailChanges,
        loggedPosition: loggedPosition,
      );
      return true;
    }
    final updated = await census.update(
      saved.id,
      opened: CensusFormValues(
        entry: _openedEntry ?? _storedFields(saved),
        detail: part.openedDetail,
        featureIds: _openedFeatureIds,
        counts: part.openedCounts,
      ),
      now: CensusFormValues(
        entry: fields,
        detail: detail,
        featureIds: featureIds,
        counts: counts,
      ),
      photoChanges: photoChanges,
      documentChanges: documentChanges,
      detailChanges: detailChanges,
    );
    return updated.changed;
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
  /// once with a progress indicator until it is prepared. With [only] (a
  /// harvest's "Take photo", S07-11 AC6), that source at once, no sheet.
  ///
  /// The prepared photos reach the form through [FormPhotoList.preparing],
  /// which discards them if the form has gone meanwhile.
  Future<void> _addPhotos({AddPhotosChoice? only}) async {
    final prepared = Completer<List<PreparedPhoto>>();
    try {
      final photos = await addPhotos(
        context,
        ref,
        only: only,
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
        onPrepared: (_) async => !mounted || _session.discardStarted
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
  /// (observation 59). A census part's inputs are the part's (S07-7 AC7).
  List<Object?> _inputs() => [
    _activity,
    _whatWasDone,
    _startText,
    _range,
    _range ? _endText : null,
    // The places' amount is theirs and the date's; both are here.
    _amountSource.measured
        ? FormInput(
            _amountSource.follows || _amount.text.trim().isEmpty
                ? null
                : _amount.text,
            listenables: [_amount],
          )
        : _amount,
    _unit,
    _hours,
    _cost,
    _performedBy,
    _notes,
    _featureIds,
    FormInput(
      [
        for (final item in _photos.items)
          (item.id, item.caption, item.includeInReport),
      ],
      listenables: [_photos],
    ),
    FormInput(
      [for (final item in _documents.items) (item.id, item.kind)],
      listenables: [_documents],
    ),
    // S10-4: the answers of the questions that show.
    FormInput(_answers.inputs, listenables: [_answers]),
    // S07-7 AC7: the census part's inputs, counts included; a part added
    // with the row is a change.
    switch (_part) {
      final part? => FormInput([part.kind, part.inputs], listenables: [part]),
      null => null,
    },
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
            style: destructiveTextStyle(context),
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
    await _photos.discardNew();
    await _documents.discardNew();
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
    if (!mounted || _session.discardStarted) {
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
    if (!mounted || _session.discardStarted) {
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
    final ids = {for (final feature in known) feature.id, ..._addedPlaces.keys};
    return {
      for (final id in _featureIds)
        if (ids.contains(id)) id,
    };
  }

  /// Opens "Choose locations on the map" (S03-10 AC8), grouped by the
  /// entry's start date as it is now (S05-7 AC2).
  Future<void> _chooseLocations() async {
    final chosen = await chooseMapLocations(
      context,
      propertyId: widget.propertyId,
      activity: widget.planned?.activity ?? _activity,
      date: _start,
      chosen: _featureIds,
    );
    if (chosen == null || !mounted) return;
    setState(() => _featureIds = chosen);
    _tellPartFeatures();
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
    // "Saving…" instead, and the form counts as registered, changed or not
    // (S04-25 AC2, AC3, AC6); a reminder whose route is pushed is dropped
    // with it (S04-47 AC1). Once Discard is chosen, Save is refused, and
    // the form closes or is replaced (D42). The session says which (S05-19).
    return DiscardGuard(
      session: _session,
      close: () => _close(GoRouter.of(context), false),
      child: ListenableBuilder(
        listenable: _session,
        builder: (context, _) => _scaffold(theme, practice, number, warning),
      ),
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
      // A photo with no time taken is dated by the entry (S05-7 AC4).
      entryDate: _start,
      // A new entry's position as found so far (S03-19 AC8).
      loggedAt: saved == null ? _position?.point : loggedPointOf(saved),
      loggedAccuracyMeters: saved == null
          ? _position?.accuracyMeters
          : saved.loggedAccuracyM,
      // The boundary on the entry's start date as the form has it (S05-8
      // AC3).
      boundary: ref
          .watch(
            loggedSiteBoundaryProvider((
              propertyId: widget.propertyId,
              date: _start,
            )),
          )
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
      ),
      // Save is in the bottom bar, full width, under the thumb (S08-2, L1).
      bottomNavigationBar: BottomActionBar(
        onPressed: _session.canSave ? _save : null,
        label: _waitingForPhotos
            ? savingPhotosLabel
            : _findingPosition
            ? findingPositionLabel
            : 'Save',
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
                children: _fields(theme, practice, number, warning),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The form's fields, top to bottom. A census form (S07-7 AC6) has its
  /// part first, one "Date" and no "Date range", "Observers" for
  /// "Performed by", and the entry's amount ("Counts as"), hours, cost and
  /// receipts under "More details".
  List<Widget> _fields(
    ThemeData theme,
    _Planned? practice,
    TextInputType number,
    FieldWarning? warning,
  ) {
    final part = _part;
    // S11-4: what the amount counts; the warning takes its place.
    final help = ref
        .watch(catalogProvider)
        .value
        ?.amountHelpOf(practice?.catalogKey, practice?.unit);
    final amount = practice != null
        ? TextFormField(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: _amount,
            focusNode: _amountFocus,
            decoration:
                _decoration(
                  part != null
                      ? CensusTexts.countsAs
                      // D08-1 (L3): the label says what is counted,
                      // "Acres", "Boxes", "How many times".
                      : switch (practice.unit) {
                          final unit? => amountFieldLabel(
                            unit,
                            word: practice.countWord,
                          ),
                          null => 'Amount',
                        },
                ).copyWith(
                  // S07-31 AC1: "1 count", "2 observations". The plain
                  // form's label already names the unit (D08-1).
                  suffixText: part == null
                      ? null
                      : censusUnitWord(
                          practice.unit,
                          part.kind,
                          readPositiveNumber(_amount.text).value ?? 1,
                        ),
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  helper: warning,
                  helperText: warning == null ? help : null,
                  helperMaxLines: fieldHelpMaxLines,
                  errorMaxLines: fieldHelpMaxLines,
                ),
            onChanged: _amountChanged,
            validator: (_) => _error(EntryField.amount),
            keyboardType: number,
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _amount,
                  decoration: _decoration(
                    part == null ? 'Amount' : CensusTexts.countsAs,
                  ).copyWith(helper: warning),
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
                      DropdownMenuItem(value: unit, child: Text(unit.label)),
                  ],
                  validator: (_) => _error(EntryField.unit),
                  onChanged: (value) => setState(() => _unit = value),
                ),
              ),
            ],
          );
    final hours = TextFormField(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      controller: _hours,
      decoration: _decoration('Hours worked'),
      validator: (_) => _error(EntryField.hours),
      keyboardType: number,
    );
    final cost = TextFormField(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      controller: _cost,
      decoration: _decoration('Cost').copyWith(
        prefixText: r'$',
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
      validator: (_) => _error(EntryField.cost),
      keyboardType: number,
    );
    final performedBy = TextFormField(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      controller: _performedBy,
      decoration: _decoration(
        part == null
            ? EntryTexts.performedBy
            : censusPerformedByLabel(part.kind),
      ),
      validator: (_) => _error(EntryField.performedBy),
      textCapitalization: TextCapitalization.words,
    );
    final notes = TextFormField(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      controller: _notes,
      decoration: _decoration('Notes'),
      validator: (_) => _error(EntryField.notes),
      minLines: 2,
      maxLines: 6,
      textCapitalization: TextCapitalization.sentences,
    );
    // S03-16 AC1: below "Location on map".
    // S11-1: with the year's setup, of the entry's year, under them.
    final photos = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _gap(
          PhotoSection(
            items: _photos.items,
            onOpen: _openPhoto,
            onAdd: _addPhotos,
          ),
        ),
        SetupRow(
          propertyId: widget.propertyId,
          year: _start.year,
          set: widget.details,
        ),
      ],
    );
    // S03-18 AC1: below "Photos"; changes apply with Save.
    final receipts = DocumentsSection(
      title: receiptsSectionTitle,
      items: _documents.items,
      removeTarget: PhotoTarget.entry.thisLabel,
      onOpen: (item) => openDocumentItem(context, ref, item),
      onKindChanged: (item, kind) => _documents.setKind(item.id, kind),
      onRemove: (item) => _documents.remove(item.id),
      buttons: [
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: _addReceiptPhoto,
          icon: const Icon(Icons.receipt_long_outlined),
          label: const Text(addReceiptPhotoLabel),
        ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: _attachFiles,
          icon: const Icon(Icons.attach_file),
          label: const Text(attachFilesLabel),
        ),
      ],
    );
    // S10-4: the first questions, and the folded ones.
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // S11-2: "Same as Apr 20, 2025?".
        LastTimeOffer(
          answers: _answers,
          propertyId: widget.propertyId,
          practiceKey: practice?.practiceKey,
          date: _start,
          entryId: widget.saved?.id,
          createdAt: widget.saved?.createdAt,
          onUse: _useLastTime,
        ),
        DetailQuestionsView(answers: _answers, place: DetailAsk.first),
      ],
    );
    final foldedDetails = DetailQuestionsView(
      answers: _answers,
      place: DetailAsk.more,
    );
    // "More details" (S07-7 AC6), with the folded questions (S10-4) and a
    // part's own fields first (S07-11 AC3).
    Widget moreDetailsWith(List<Widget> leading) => MoreDetails(
      toggleKey: const ValueKey('census-more-details'),
      fieldsKey: const ValueKey('census-more-details-fields'),
      label: CensusTexts.moreDetails,
      open: _moreOpen,
      onToggle: () => setState(() => _moreOpen = !_moreOpen),
      children: [
        foldedDetails,
        ...leading,
        _gap(amount),
        _gap(hours),
        _gap(cost),
        _gap(receipts),
      ],
    );
    return [
      if (practice != null)
        Padding(
          key: const ValueKey('log-header'),
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(practice.description, style: theme.textTheme.titleMedium),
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
                DropdownMenuItem(value: activity, child: Text(activity.label)),
            ],
            // S07-7 AC4: once a kind is added, or the entry has a detail
            // row, the activity stays Census.
            onChanged: part != null || _hasDetail
                ? null
                : (value) => setState(() => _activity = value ?? _activity),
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
      // S07-7 AC4: "Add counts or a harvest record", at the top.
      if (_showsCensusRow) _gap(_CensusRow(onTap: _addCensus)),
      // S07-7 AC6: the census part comes first; it places the entry's own
      // fields among its own (S07-8 AC2).
      if (part != null)
        ...part.layout(
          context,
          CensusFormSlots(
            date: _dateField(
              'Date',
              _startText,
              EntryField.startDate,
              end: false,
            ),
            details: details,
            performedBy: _gap(performedBy),
            notes: _gap(notes),
            locationOnMap: _gap(switch (part.places) {
              final places? => _placesField(
                places,
                amount: amount,
                warning: warning,
              ),
              null => _locationOnMap(),
            }),
            photos: photos,
            moreDetails: moreDetailsWith(const []),
            moreDetailsWith: moreDetailsWith,
            takePhoto: () =>
                unawaited(_addPhotos(only: AddPhotosChoice.camera)),
          ),
        ),
      // S08-4 (L2, L7): the date, a link for a range, the amount, notes
      // and photos first; the rest under "More details".
      if (part == null && !_range)
        _dateField('Date', _startText, EntryField.startDate, end: false),
      if (_range) ...[
        _dateField('Start date', _startText, EntryField.startDate, end: false),
        _dateField('End date', _endText, EntryField.endDate, end: true),
      ],
      if (part == null) ...[
        _rangeLink(),
        // With an amount from the map, the places come first; places that
        // only say where come after it.
        if (widget.places?.measure == null) _gap(amount),
        if (_shownPlaces() case final places?)
          _gap(_placesField(places, amount: amount, warning: warning)),
        details,
        _gap(notes),
        photos,
        RememberedMoreDetails(
          form: logWorkMoreDetailsForm,
          openAtStart: _plainMoreHasValue,
          forceOpen: _plainMoreHasError,
          openRequest: _openMoreRequest,
          children: [
            foldedDetails,
            _gap(hours),
            _gap(cost),
            _gap(performedBy),
            if (_shownPlaces() == null) _gap(_locationOnMap()),
            _gap(receipts),
          ],
        ),
      ],
    ];
  }

  /// "Took more than one day?" under the date, and "Just one day" under
  /// a range's dates (S08-4, L7): a link, not a switch.
  Widget _rangeLink() => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        key: const ValueKey('date-range-toggle'),
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        onPressed: () => _setRange(!_range),
        child: Text(
          _range ? EntryTexts.oneDayOnly : EntryTexts.tookMoreThanOneDay,
        ),
      ),
    ),
  );

  /// Whether a field under the plain form's "More details" holds a value,
  /// which opens it (S08-4, L2).
  bool get _plainMoreHasValue =>
      _hours.text.trim().isNotEmpty ||
      _cost.text.trim().isNotEmpty ||
      _performedBy.text.trim().isNotEmpty ||
      (_shownPlaces() == null && _featureIds.isNotEmpty) ||
      _documents.items.isNotEmpty ||
      _answers.foldedHaveValue;

  /// Whether a field under the plain form's "More details" has an error,
  /// which keeps it open (S08-4).
  bool get _plainMoreHasError =>
      _answers.foldedHaveError ||
      [
        EntryField.hours,
        EntryField.cost,
        EntryField.performedBy,
      ].any((field) => _error(field) != null);

  List<String> get _addedNames => [
    for (final place in _addedPlaces.values) place.name,
  ];

  /// The ids of the places chosen for the practice (S15-4); none for
  /// unplanned work.
  Set<String> _placesForPractice() =>
      ref
          .watch(placeUsesProvider(widget.propertyId))
          .value
          ?.placesOf(widget.planned?.practiceKey) ??
      const {};

  /// What the form's places row picks; null when "Location on map" stands
  /// in for it. Places that only say where have a row once one of their
  /// types is on the map, or once places are chosen for the practice: then
  /// also for a practice that names no types (S15-10), but for census work,
  /// whose places are its Route field's and "Location on map"'s.
  PracticePlaces? _shownPlaces() {
    final places = widget.places;
    if (places?.measure != null) return places;
    if (places != null && _anyOnMap(places)) return places;
    return widget.activity != Activity.census && _placesForPractice().isNotEmpty
        ? places ?? PracticePlaces(types: const [])
        : null;
  }

  /// Whether a place [places] picks, or one chosen for the practice, is on
  /// the property's map, on any date, or is a deleted one this entry names.
  bool _anyOnMap(PracticePlaces places) =>
      _placesForPractice().isNotEmpty ||
      (_propertyFeatures() ?? const {}).values.any(
        (feature) =>
            places.types.contains(feature.info.type) &&
            (feature.deletedAt == null || _featureIds.contains(feature.id)),
      );

  /// The places the practice picks, with their amount or [amount]'s field
  /// (S12-2), in place of the amount and of "Location on map".
  Widget _placesField(
    PracticePlaces places, {
    required Widget amount,
    required Widget? warning,
  }) {
    final practice = widget.planned;
    final words = PlaceWords(
      places,
      unit: practice?.unit,
      countWord: practice?.countWord,
    );
    final read = _propertyFeatures();
    final features = read ?? const {};
    final chosen = [for (final id in _featureIds) ?features[id]];
    final used = _placesForPractice();
    final groups = placeGroups(
      places: places,
      used: used,
      date: _start,
      live: [
        for (final feature in features.values)
          if (feature.deletedAt == null) feature.info,
      ],
    );
    // "12 of 14" is of the places chosen for the practice, when it has any
    // there that day (S15-10), else of its types; one ticked beside them is
    // counted too.
    final offered = {
      for (final place
          in groups.forPractice.isEmpty ? groups.offered : groups.forPractice)
        place.id,
    };
    final chosenHere = {
      for (final feature in chosen)
        if (used.contains(feature.id) || words.picks(feature.info)) feature.id,
    };
    final pickable = offered.union(chosenHere).length;
    return PlacesField(
      words: words,
      chosen: chosenHere.length,
      offered: pickable,
      // Until the map is read, neither "none" nor the field shows.
      onMap: read == null || _anyOnMap(places),
      addPlace: AddPlaceButton(
        propertyId: widget.propertyId,
        words: words,
        onAdded: _placeAdded,
      ),
      added: _addedNames,
      names: linkedFeaturesText([
        for (final feature in chosen) linkedFeatureOf(feature),
      ]),
      onChoose: () => unawaited(_choosePlaces(words)),
      decoration: _decoration(words.rowLabel),
      advice: entryFeaturesAdvice([
        for (final feature in chosen) namedFeatureOf(feature),
      ], date: _start),
      follows: _amountSource.follows && (read == null || pickable > 0),
      amount: readPositiveNumber(_amount.text).value,
      mapAmount: _mapAmount(),
      warning: warning,
      amountField: amount,
      onTypeNumber: _typeNumber,
      onUseMap: _useTheMap,
    );
  }

  /// "Location on map": "None", or the chosen features in section 1's
  /// "Linked features" format. Tapping it opens the picker (S03-10 AC8).
  /// Under it, advice for each chosen feature that wasn't on the map on the
  /// entry's start date (S05-7 AC3); it never blocks Save (O18).
  Widget _locationOnMap() {
    final features = _propertyFeatures() ?? const {};
    final chosen = [for (final id in _featureIds) ?features[id]];
    final text = linkedFeaturesText([
      for (final feature in chosen) linkedFeatureOf(feature),
    ]);
    final advice = entryFeaturesAdvice([
      for (final feature in chosen) namedFeatureOf(feature),
    ], date: _start);
    final field = InkWell(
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
    if (advice.isEmpty) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        field,
        Padding(
          key: const ValueKey('location-on-map-advice'),
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final a in advice) AdviceView(a)],
          ),
        ),
      ],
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

  /// Every field's label floats above it, so the form reads as one
  /// column of labels (S08-4, L4).
  static InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    border: const OutlineInputBorder(),
    errorMaxLines: 3,
    floatingLabelBehavior: FloatingLabelBehavior.always,
  );

  static Widget _gap(Widget child) =>
      Padding(padding: const EdgeInsets.only(bottom: 16), child: child);
}

/// "Add counts or a harvest record" (S07-7 AC4; design 6.1, rule 2): the
/// row at the top of a census entry's Log work form.
class _CensusRow extends StatelessWidget {
  const _CensusRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card.outlined(
    margin: EdgeInsets.zero,
    child: ListTile(
      key: const ValueKey('census-add-row'),
      minTileHeight: 56,
      leading: const Icon(Icons.add_chart_outlined),
      title: const Text(CensusTexts.addRow),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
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
