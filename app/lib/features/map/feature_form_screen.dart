import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/census_providers.dart' show propertySpeciesListProvider;
import '../../core/app/today.dart';
import '../../core/app/year_providers.dart';
import '../../core/catalog/catalog.dart' show placesFor;
import '../../core/catalog/catalog_provider.dart';
import '../../core/data/place_writes.dart' show ShownDates;
import '../../core/data/providers.dart';
import '../../core/data/repositories/map_feature_repository.dart';
import '../../core/data/watch_providers.dart'
    show placeUsesProvider, targetSpeciesProvider;
import '../../core/domain/activity.dart';
import '../../core/domain/advice.dart';
import '../../core/domain/census/nest_box_check.dart'
    show FeatureFactKeys, boxTargetSpecies, boxTypes;
import '../../core/domain/census/species.dart' show unknownSpeciesLabel;
import '../../core/domain/dashboard.dart';
import '../../core/domain/formatting.dart' show formatDate;
import '../../core/domain/map/feature_details.dart' show RemoveTexts;
import '../../core/domain/map/feature_form.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/geojson.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/map_symbol.dart';
import '../../core/domain/map/map_views.dart' show featureHistory;
import '../../core/domain/map/new_feature_saved.dart';
import '../../core/domain/map/place_uses.dart';
import '../../core/domain/map/placement_changes.dart'
    show DateLimits, PastYearAdd, addedDates;
import '../../core/domain/map/placement_checks.dart';
import '../../core/domain/map/placement_texts.dart' show yearAddLine;
import '../../core/domain/map/placements.dart';
import '../../core/domain/plan_rules.dart' show PlannedPracticeInfo;
import '../../core/map/map_providers.dart';
import '../../core/map/map_symbol_icon.dart';
import '../../core/widgets/action_bar.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/change_date.dart';
import '../../core/widgets/destructive.dart';
import '../../core/widgets/discard_guard.dart';
import '../../core/widgets/form_validation.dart';
import '../../core/widgets/species_picker.dart';
import '../../core/widgets/system_bar.dart';
import 'legend_card.dart' show ActivitySwatch;
import 'map_data.dart';
import 'used_for_screen.dart';
import 'place_change_box.dart' show changeBoxButtonHeight;

export '../../core/domain/map/new_feature_saved.dart' show NewFeatureSaved;

/// The feature form's texts (S03-9 AC5, AC6).
/// What "Edit"'s form gives back for its "Remove" (S09-2, M2): the
/// feature's sheet runs its "Remove".
final class FeatureFormRemove {
  const FeatureFormRemove();
}

abstract final class FeatureFormTexts {
  static String newTitle(GeometryKind kind) => switch (kind) {
    GeometryKind.point => 'New point',
    GeometryKind.line => 'New line',
    GeometryKind.area => 'New area',
  };
  static const editTitle = 'Edit feature';
  static const type = 'Type';
  static const name = 'Name';
  static const activity = 'Activity';
  static const notes = 'Notes';
  static const location = 'Location';

  /// What a nest box or a bat house is for (S17-2), its text with none
  /// chosen, and the button that clears it, for a screen reader.
  static const forSpecies = 'For (species)';
  static const noSpecies = 'No species';
  static const clearSpecies = 'Clear species';

  /// The optional date the feature was put in (S05-5 AC4; design 6.1).
  static const since = 'On the property since';

  /// Under it on today's form (design 6.11).
  static const sinceHelp = 'Leave blank if it has always been there.';

  /// The button that clears it, for a screen reader.
  static const clearSince = 'Clear date';

  /// A past year's form: its last section, its switch and the date shown
  /// with it off (S05-11 AC1; design 6.1).
  static const whenThere = 'When was it there?';
  static const stillThere = 'Still there today';
  static const takenDown = 'Taken down on';

  /// "Edit" opened from a past year (S05-11 AC7; design 6.1).
  static const sameEveryYear =
      'Name, type, activity and notes are the same in every year.';

  /// A past year's "Add": Save's box, its title and buttons (S05-11 AC3;
  /// design 6.1, 10).
  static String yearAddTitle(int year) => 'Add to the $year map?';
  static const add = 'Add';
  static const cancel = 'Cancel';

  /// The map's message once a past year's "Add" is saved and the view
  /// shows it (S05-11 AC5; design 6.11).
  static String addedToYear(String name, int year) =>
      '$name added to the $year map.';

  /// The heading of a line's length or an area's acreage (S03-11 AC2).
  static const size = 'Size';
  static const save = 'Save';

  /// The Activity choice for a feature with none (O10).
  static const noActivity = 'No activity';

  /// The button under Activity that adds the activities outside this
  /// year's plan (S04-7 AC2, O26).
  static const showAllActivities = 'Show all activities';

  /// The snackbar on the map once a feature is saved (S03-9 AC6).
  static String added(String name) => '$name added';

  static const saveFailed = "The feature couldn't be saved.";
  static const loadFailed = "The feature couldn't be loaded.";
  static const gone = 'This feature was deleted.';
}

/// The text under "Size" for [shape]: a line's length or an area's
/// acreage, which runs the area's full shape check (`areaAcres`, S03-11
/// AC2); null for a point or a shape this version can't read.
String? shapeSizeLabel(Geometry? shape) => switch (shape) {
  final LineGeometry line => lengthLabel(lengthMeters(line)),
  final AreaGeometry area => acresLabel(areaAcres(area)),
  PointGeometry() || null => null,
};

/// How the feature form works out its "Size": [shapeSizeLabel]. A seam,
/// so a test can count the shape checks (S04-33 AC2).
final shapeSizeLabelProvider = Provider<String? Function(Geometry? shape)>(
  (ref) => shapeSizeLabel,
);

/// The value of the "No activity" choice in the dropdown. Activity names are
/// never empty.
const _none = '';

/// The feature form (S03-9 AC5): a new feature of [geometry] on property
/// [propertyId] ([FeatureFormScreen.add]), or the stored feature
/// [featureId] ([FeatureFormScreen.edit], for S03-10).
///
/// Saving writes through `MapFeatureRepository` and closes the form with
/// the feature's name, which the map shows as "Feeder 4 added" (AC6).
///
/// With [year], the route's past year in view (S05-11): "Add" asks when the
/// feature was there and adds it to that year's map; "Edit" says what
/// isn't kept by year. A value that isn't a past year opens today's form
/// (`readFormYear`, AC6).
class FeatureFormScreen extends ConsumerWidget {
  const FeatureFormScreen.add({
    super.key,
    required String this.propertyId,
    required Geometry this.geometry,
    this.accuracyMeters,
    this.type,
    this.name,
    this.year,
  }) : featureId = null;

  const FeatureFormScreen.edit({
    super.key,
    required String this.featureId,
    this.year,
  }) : propertyId = null,
       geometry = null,
       accuracyMeters = null,
       type = null,
       name = null;

  final String? propertyId;
  final Geometry? geometry;

  /// A GPS point's accuracy, in meters; null for a point placed on the map.
  final double? accuracyMeters;

  /// A new feature's type and name as the form opens (S12-3): what a list
  /// on "Log work" was asked for. Null for the user to choose.
  final MapFeatureType? type;
  final String? name;

  final String? featureId;

  /// The route's `year`, as text (S05-11 AC6).
  final String? year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = featureId;
    if (id == null) {
      return _withPlans(
        ref,
        propertyId!,
        title: FeatureFormTexts.newTitle(geometry!.kind),
        build: (plans, names, _, _) => _FeatureForm(
          propertyId: propertyId!,
          geometry: geometry!,
          accuracyMeters: accuracyMeters,
          type: type,
          name: name,
          plans: plans,
          existingNames: names,
          year: year,
        ),
      );
    }
    final stored = ref.watch(_storedFeatureProvider(id));
    if (stored.hasError) {
      return const _Message(
        FeatureFormTexts.editTitle,
        FeatureFormTexts.loadFailed,
      );
    }
    if (!stored.hasValue) {
      return const _Message(FeatureFormTexts.editTitle, null);
    }
    final feature = stored.requireValue;
    if (feature == null || feature.deletedAt != null) {
      return const _Message(FeatureFormTexts.editTitle, FeatureFormTexts.gone);
    }
    return _withPlans(
      ref,
      feature.propertyId,
      title: FeatureFormTexts.editTitle,
      build: (plans, names, uses, targets) => _FeatureForm(
        key: ValueKey('edit-${feature.id}'),
        propertyId: feature.propertyId,
        geometry: feature.info.geometry,
        plans: plans,
        existingNames: names,
        initial: feature,
        usedFor: uses.practicesOf(feature.id),
        targetSpecies: targets[feature.id],
        year: year,
      ),
    );
  }

  /// [build] once the property's plans, feature names, what its places are
  /// used for and what its boxes are for are loaded.
  static Widget _withPlans(
    WidgetRef ref,
    String propertyId, {
    required String title,
    required Widget Function(
      PropertyPlans plans,
      List<String> names,
      PlaceUses uses,
      Map<String, String> targets,
    )
    build,
  }) {
    final plans = ref.watch(propertyPlansProvider(propertyId));
    final features = ref.watch(mapFeaturesProvider(propertyId));
    final uses = ref.watch(placeUsesProvider(propertyId));
    final targets = ref.watch(targetSpeciesProvider(propertyId));
    if (plans.hasError ||
        features.hasError ||
        uses.hasError ||
        targets.hasError) {
      return _Message(title, "The form couldn't be loaded.");
    }
    if (!plans.hasValue ||
        !features.hasValue ||
        !uses.hasValue ||
        !targets.hasValue) {
      return _Message(title, null);
    }
    return build(
      plans.requireValue,
      [for (final feature in features.requireValue) feature.name],
      uses.requireValue,
      targets.requireValue,
    );
  }
}

/// A stored feature by id, deleted or not (S03-10's "Edit").
final _storedFeatureProvider = FutureProvider.autoDispose
    .family<StoredMapFeature?, String>(
      (ref, id) => ref.watch(mapFeatureRepositoryProvider).getFeature(id),
    );

class _Message extends StatelessWidget {
  const _Message(this.title, this.text);

  final String title;

  /// The message, or null while loading.
  final String? text;

  @override
  Widget build(BuildContext context) {
    final message = text;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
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

class _FeatureForm extends ConsumerStatefulWidget {
  const _FeatureForm({
    super.key,
    required this.propertyId,
    required this.geometry,
    required this.plans,
    required this.existingNames,
    this.accuracyMeters,
    this.type,
    this.name,
    this.initial,
    this.usedFor = const {},
    this.targetSpecies,
    this.year,
  });

  final String propertyId;

  /// The shape; null for a stored shape this version can't read (D16),
  /// which an edit keeps as it is.
  final Geometry? geometry;
  final double? accuracyMeters;

  /// A new feature's type and name to open with; see [FeatureFormScreen].
  final MapFeatureType? type;
  final String? name;
  final PropertyPlans plans;

  /// The property's feature names, for the default name (S03-6 AC9).
  final List<String> existingNames;

  /// The feature being edited; null for a new one.
  final StoredMapFeature? initial;

  /// The practices [initial] is used for (S15-5).
  final Set<String> usedFor;

  /// The species chosen for [initial], a box (S17-2); null for none.
  final String? targetSpecies;

  /// The route's `year`, as text; read once, as the form opens (S05-11
  /// AC6).
  final String? year;

  @override
  ConsumerState<_FeatureForm> createState() => _FeatureFormState();
}

class _FeatureFormState extends ConsumerState<_FeatureForm>
    with SheetAsking<_FeatureForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameKey = GlobalKey<FormFieldState<String>>();
  late final TextEditingController _name;
  late final TextEditingController _notes;
  MapFeatureType? _type;
  Activity? _activity;

  /// The practices ticked in "Used for", and those stored as the form opened
  /// (S15-5): the activity is the place's color and says nothing of them.
  late final Set<String> _storedUses;
  late Set<String> _usedFor;

  /// "For (species)" (S17-2): the key chosen, or null. It counts only while
  /// the type is a box.
  late String? _targetSpecies = widget.targetSpecies;
  bool get _isBox => boxTypes.contains(_type);

  /// The name and activity follow the type until the user changes them
  /// (AC5). An edited feature's are the user's own.
  late bool _nameEdited;
  late bool _activityEdited;

  /// Set by "Show all activities": the Activity list offers every activity
  /// for the rest of this form (S04-7 AC2).
  var _showAllActivities = false;

  /// "On the property since" (S05-5 AC4): the first place's date, or null
  /// for "from the beginning" (blank).
  DateTime? _since;
  final _sinceKey = GlobalKey<FormFieldState<String>>();
  late final TextEditingController _sinceText;

  /// The past year in view when the form opened, from its route (S05-11
  /// AC6); null for today's form. A new feature's form then asks "When was
  /// it there?" and Save asks "Add to the 2023 map?"; an edit's says what
  /// isn't kept by year (AC7).
  int? _year;

  /// "Still there today" and "Taken down on" (S05-11 AC1): a past year's
  /// new feature only. The date counts only while the switch is off; it
  /// keeps the day last chosen when the switch goes on and off again.
  var _stillThere = true;
  DateTime? _takenDown;
  final _takenDownKey = GlobalKey<FormFieldState<String>>();
  late final TextEditingController _takenDownText;

  /// An edited feature's places, read when the form opens, and its first
  /// place, whose date "On the property since" changes; null for a new
  /// feature (or one with no place with a shape). The write names it with
  /// the dates the form was shown (D40).
  PlaceHistory? _history;
  Place? _firstPlace;

  /// The form's life: its inputs, Save and leaving (D42, S05-19). While
  /// Save runs, Back and a tapped reminder say "Saving… The form closes
  /// when it's saved." (S04-34 AC10); once the feature is saved, the form
  /// is closing and Save stays disabled, so a second tap can't add it
  /// twice.
  late final _session = FormSession(inputs: _inputs);

  bool get _isNew => widget.initial == null;

  /// "Size" and the shape it was worked out for: once per shape, not at
  /// each rebuild, since an area's runs its full shape check (S04-33 AC2,
  /// observation 217).
  ({Geometry shape, String? label})? _size;

  String? _sizeLabel(Geometry shape) {
    final size = _size;
    if (size != null && (identical(size.shape, shape) || size.shape == shape)) {
      return size.label;
    }
    final label = ref.read(shapeSizeLabelProvider)(shape);
    _size = (shape: shape, label: label);
    return label;
  }

  GeometryKind get _kind => widget.geometry?.kind ?? widget.initial!.info.kind;

  @override
  void initState() {
    super.initState();
    final info = widget.initial?.info;
    // S12-3: a type the form was opened for fills in what choosing it does;
    // the name still follows a type chosen instead.
    final given = info == null && widget.type?.kind == widget.geometry?.kind
        ? widget.type
        : null;
    // A name comes with its type, or alone (S15-7: the plan's words); one
    // whose type is another shape's isn't used.
    final name = given != null || widget.type == null ? widget.name : null;
    _name = TextEditingController(
      text:
          info?.name ??
          name ??
          (given == null
              ? ''
              : defaultFeatureName(given, widget.existingNames)),
    );
    _notes = TextEditingController(text: info?.notes ?? '');
    _type = info?.type ?? given;
    _activity = info?.activity ?? given?.suggestedActivity;
    _storedUses = _usedFor = {...widget.usedFor};
    // A numbered name ("Box 14") goes with its type; any other was given, as
    // the plan's words are (S15-7), and stays when a type is chosen.
    _nameEdited =
        info != null ||
        (name != null && (given == null || !_numbered.hasMatch(name)));
    _activityEdited = info != null;
    if (info != null) {
      final history = featureHistory(info);
      _history = history;
      for (final place in history.places) {
        if (place.isNotThere) continue;
        _firstPlace = place;
        break;
      }
      _since = _firstPlace?.firstDay;
    }
    _year = readFormYear(widget.year, today: _today());
    // A past year's dates, filled in before the snapshot (S05-11 AC1, AC4):
    // Jan 1 of the year, and Jan 1 of the next once the switch goes off.
    if (_yearAdd case final add?) {
      _since = add.sinceDefault;
      _takenDown = add.takenDownDefault;
    }
    _sinceText = TextEditingController(text: _sinceLabel(_since));
    _takenDownText = TextEditingController(text: _sinceLabel(_takenDown));
  }

  /// A past year's "Add" (S05-11): its dates' defaults and limits; null
  /// for today's form and for an edit.
  PastYearAdd? get _yearAdd {
    final year = _year;
    return _isNew && year != null ? PastYearAdd(year, _today()) : null;
  }

  static final _numbered = RegExp(r' \d+$');

  static String _sinceLabel(DateTime? date) =>
      date == null ? '' : formatDate(date);

  @override
  void dispose() {
    _session.dispose();
    _name.dispose();
    _notes.dispose();
    _sinceText.dispose();
    _takenDownText.dispose();
    super.dispose();
  }

  DateTime _today() => ref.read(todayProvider);

  /// "Used for" (S15-5): the practices to tick. Those written on Save.
  Future<void> _chooseUsedFor() async {
    final type = _type;
    final catalog = ref.read(catalogProvider).value;
    bool picks(PlannedPracticeInfo practice) {
      final key = practice.catalogKey;
      final entry = key == null ? null : catalog?.byKey(key);
      final places = placesFor(entry, practice.unit);
      return places?.types.contains(type) ?? false;
    }

    final asked = ask();
    final chosen = await chooseUsedFor(
      context,
      choices: usedForChoices(
        plans: widget.plans,
        today: _today(),
        picks: picks,
        used: _usedFor,
      ),
      symbols: ref.read(symbolChoicesOrDefaultsProvider(widget.propertyId)),
      chosen: _usedFor,
    );
    if (!asked.still || chosen == null) return;
    setState(() => _usedFor = chosen);
  }

  /// "For (species)" (S17-2): the species picker, box species first.
  Future<void> _chooseSpecies() async {
    final asked = ask();
    final picked = await SpeciesPicker.open(
      context,
      propertyId: widget.propertyId,
      boxSpeciesFirst: true,
    );
    if (!asked.still || picked == null) return;
    setState(() => _targetSpecies = picked.key);
  }

  /// "On the property since"'s error (S05-13 AC6): no date in the future,
  /// checked as the write checks it (D11): a new feature's by
  /// `whenThereProblems` (`addPlaced`), an edited one's first place by
  /// `placementDateProblem` (`setDate`).
  String? _sinceProblem() {
    final first = _firstPlace;
    if (first == null) return _whenThereProblems().since;
    return placementDateProblem(first.placement, _since, today: _today());
  }

  /// "Taken down on"'s error (S05-11 AC2): needed, not in the future, and
  /// after "On the property since", as `addPlaced` checks it; none while
  /// "Still there today" is on.
  String? _takenDownProblem() => _whenThereProblems().takenDown;

  /// A new feature's dates, checked as `addPlaced` checks them (D11). On
  /// today's form "Still there today" is always on.
  ({String? since, String? takenDown}) _whenThereProblems() =>
      whenThereProblems(
        since: _since,
        stillThere: _stillThere,
        takenDown: _takenDown,
        today: _today(),
      );

  /// The day a new feature is taken down: "Taken down on" while "Still
  /// there today" is off, else none.
  DateTime? get _takenDownSaved => _stillThere ? null : _takenDown;

  /// The advice when "On the property since" passes another place's date
  /// (S05-5 AC4, AC9; S05-13 AC7): "That is after the place from Mar 3,
  /// 2024, so the order of places changes.", or "… the removal on Jun 2,
  /// 2025, …"; null when the order stays, and for a new feature.
  Advice? _sinceAdvice() {
    final history = _history;
    final first = _firstPlace;
    if (history == null || first == null) return null;
    return dateOrderAdvice(history: history, id: first.id, date: _since);
  }

  /// Opens the date picker for "On the property since": any day up to
  /// today, opened on the date set, else today (S05-13 AC6). The day
  /// picked is used only while the form's route is current (D44): a form
  /// a reminder's route has covered or closed meanwhile takes none.
  ///
  /// On a past year's form it opens on Jan 1 of the year once cleared
  /// (S05-11 AC1).
  Future<void> _pickSince() async {
    final today = calendarDate(_today());
    final asked = ask();
    final picked = await pickChangeDate(
      context,
      limits: DateLimits(null, today),
      initial: _since ?? _yearAdd?.sinceDefault ?? today,
    );
    if (!asked.still || picked == null) return;
    _setSince(picked);
  }

  void _setSince(DateTime? date) {
    setState(() {
      _since = date;
      _sinceText.text = _sinceLabel(date);
    });
    // A date picked or cleared is checked at once, as the entry form's, and
    // so is "Taken down on", which must come after it (S05-11 AC2).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sinceKey.currentState?.validate();
      _takenDownKey.currentState?.validate();
    });
  }

  /// Opens the date picker for "Taken down on" (S05-11 AC1): the days after
  /// "On the property since" (any day when it is blank) up to today
  /// (`PastYearAdd.takenDownLimits`), opened on the date set. With no day
  /// left (put in today), the field says why instead. The day picked is
  /// used only while the form's route is current (D44).
  Future<void> _pickTakenDown() async {
    final add = _yearAdd;
    if (add == null) return;
    final limits = add.takenDownLimits(_since);
    if (limits.first case final first? when first.isAfter(limits.last)) {
      _takenDownKey.currentState?.validate();
      return;
    }
    final asked = ask();
    final picked = await pickChangeDate(
      context,
      limits: limits,
      initial: _takenDown ?? add.takenDownDefault,
    );
    if (!asked.still || picked == null) return;
    _setTakenDown(picked);
  }

  void _setTakenDown(DateTime date) {
    setState(() {
      _takenDown = date;
      _takenDownText.text = _sinceLabel(date);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _takenDownKey.currentState?.validate();
    });
  }

  /// "Still there today" (S05-11 AC1): off, "Taken down on" shows with the
  /// day last chosen, Jan 1 of the next year at first (filled in as the
  /// form opened).
  void _setStillThere(bool on) => setState(() => _stillThere = on);

  MapFeatureFieldErrors _errors() =>
      validateFeatureFields(type: _type, name: _name.text, notes: _notes.text);

  void _setType(MapFeatureType? type) {
    if (type == null || type == _type) return;
    setState(() {
      _type = type;
      if (!_nameEdited) {
        _name.text = defaultFeatureName(type, widget.existingNames);
      }
      if (!_activityEdited) _activity = type.suggestedActivity;
    });
    // A name filled in clears "Enter a name" (S02-7 AC6).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      revalidateDependent(_nameKey.currentState);
    });
  }

  void _setActivity(String? value) {
    final activity = value == null || value == _none
        ? null
        : Activity.values.byName(value);
    if (activity == _activity) return;
    setState(() {
      _activityEdited = true;
      _activity = activity;
    });
  }

  /// Save. A refusal (an `ArgumentError` or a `StateError`) says so as a
  /// failed write does (S04-34 AC9).
  ///
  /// On a past year's form, "Add to the 2023 map?" is asked once the fields
  /// are checked and before the write: the session's question phase, so
  /// the form isn't busy while the box shows (S05-11 AC3, S05-19 AC7, D42).
  Future<void> _save() => _session.save(
    // Every error shows, and the first is brought into view (S02-7 AC7).
    check: () => validateAndReveal(_formKey.currentState!),
    confirm: _yearAdd == null ? null : _askYearAdd,
    write: _write,
    refused: FeatureFormTexts.saveFailed,
    done: (result) {
      // Saved: the form is closing, so Back no longer asks and the form
      // isn't registered (S04-22).
      _session.leave();
      _close(result);
    },
  );

  /// "Add to the 2023 map?" (S05-11 AC3; design 6.1): the dates the new
  /// feature will hold and the maps, named; true for "Add". "Cancel", Back
  /// and a box closed from outside (a reminder's "Discard") are false, and
  /// so is an answer that comes once the form's route isn't current (D44).
  Future<bool> _askYearAdd() async {
    final add = _yearAdd;
    if (add == null) return true;
    final today = _today();
    final takenDown = _takenDownSaved;
    final dates = addedDates(since: _since, takenDown: takenDown, today: today);
    final asked = ask();
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => FeatureYearAddDialog(
        year: add.year,
        line: yearAddLine(_name.text.trim(), dates),
        advice: addOffYearAdvice(
          year: add.year,
          since: _since,
          takenDown: takenDown,
          today: today,
        ),
      ),
    );
    if (!asked.still) return false;
    return answer ?? false;
  }

  Future<Object> _write() async {
    final type = _type!;
    final name = _name.text.trim();
    final notes = _notes.text.trim();
    final geometry = widget.geometry;
    final fields = MapFeatureFields(
      type: type,
      name: name,
      // An edit keeps the stored shape (S03-10 changes it).
      geometry: _isNew ? toGeoJson(geometry!) : null,
      notes: notes.isEmpty ? null : notes,
      activity: _activity,
    );
    final initial = widget.initial;
    if (initial == null) {
      // "Add": on the map from "On the property since", or from the
      // beginning when it is blank (S05-5 AC4); on a past year, until
      // "Taken down on" when it isn't still there: the feature and its
      // rows in one write (S05-11 AC3, S05-1 AC4).
      return NewFeatureSaved(
        (await ref
                .read(featureServiceProvider)
                .add(
                  widget.propertyId,
                  fields,
                  since: _since,
                  takenDown: _takenDownSaved,
                  usedFor: _usedFor,
                  facts: _changedFacts(),
                ))
            .info,
        year: _yearAdd?.year,
      );
    }
    // The first place's date changes only when "On the property since"
    // did, so an edit of the name alone writes no place (S05-5 AC4).
    final first = _firstPlace;
    final sinceChanged = first != null && _since != first.firstDay;
    await ref
        .read(featureServiceProvider)
        .update(
          initial.id,
          fields,
          firstPlace: sinceChanged ? ShownDates.of(first) : null,
          since: _since,
          usedFor: setEquals(_usedFor, _storedUses) ? null : _usedFor,
          facts: _changedFacts(),
        );
    return name;
  }

  /// The place's own facts this form changed (S17-2, D41). A place that is
  /// no box keeps what it said while it was one.
  Map<String, String?> _changedFacts() => {
    if (_isBox && _targetSpecies != widget.targetSpecies)
      FeatureFactKeys.targetSpecies: _targetSpecies,
  };

  /// The form's raw inputs for "Discard changes?" (D31, S04-22 AC2): what
  /// Save writes, each text as typed.
  List<Object?> _inputs() => [
    _type,
    _name,
    _activity,
    _usedFor.toList()..sort(),
    _isBox ? _targetSpecies : null,
    _notes,
    // "On the property since" (S05-5 AC4, D31).
    _since,
    // "Still there today" and "Taken down on", whose date counts only while
    // it shows (S05-11 AC4). A past year's dates are filled in before the
    // snapshot, so an untouched form isn't changed.
    _stillThere,
    _takenDownSaved,
  ];

  /// "Remove" (S09-2, M2): back to the feature's sheet, which asks; what
  /// was typed here is dropped, as the feature is going.
  void _removeFromEdit() {
    // As Save's: the form is closing, so Back no longer asks (S04-22).
    _session.leave();
    _close(const FeatureFormRemove());
  }

  /// Back to the map with [result] (a [NewFeatureSaved], or an edit's
  /// name): to the screen under the form, or the property's map when the
  /// form was opened on its own.
  void _close(Object result) {
    final router = GoRouter.maybeOf(context);
    if (router == null) {
      Navigator.of(context).pop(result);
    } else if (router.canPop()) {
      router.pop(result);
    } else {
      router.go(AppRoutes.mapOf(widget.propertyId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final types = [
      for (final type in MapFeatureType.values)
        if (type.kind == _kind) type,
    ];
    final usedFor = placeUsesText(
      placeUsesOf(
        _usedFor,
        plans: widget.plans,
        today: ref.watch(todayProvider),
      ),
    );
    // Read when "Used for" opens; watched, so it has loaded by then.
    ref.watch(catalogProvider);
    // The property's own icons, which the Type and Activity lists draw
    // (S04-9); the defaults while they load.
    final symbolChoices = ref.watch(
      symbolChoicesOrDefaultsProvider(widget.propertyId),
    );
    // The plan's activities first, then the others behind "Show all
    // activities", then "No activity" (S04-7, O26). The current activity
    // is always listed, so the dropdown holds its value.
    final activityChoices = featureActivityChoices(
      widget.plans,
      ref.watch(todayProvider),
      selected: _activity,
    );
    final showAll = _showAllActivities || !activityChoices.hasPlan;
    final activities = [
      ...activityChoices.listed,
      if (showAll) ...activityChoices.others,
    ];
    // The Activity list's entries, "No activity" last, and the row each
    // shows: its swatch and its label, wrapped, never cut off (D04-2).
    final activityItems = [...activities, null];
    Widget activityRow(Activity? activity) => Row(
      children: [
        ActivitySwatch(
          activity: activity,
          picture: symbolChoices.pictureFor(activitySymbol(activity)),
          size: 24,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(switch (activity) {
            null => FeatureFormTexts.noActivity,
            // Wording only, never an error color or a block (NFR-15,
            // O18).
            _ when activity == activityChoices.outsidePlan =>
              outsidePlanActivityLabel(activity),
            _ => activity.label,
          }),
        ),
      ],
    );
    final scheme = Theme.of(context).colorScheme;
    // Back asks before it drops a change (D31, S04-22 AC2).
    return DiscardGuard(
      session: _session,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _isNew
                ? FeatureFormTexts.newTitle(_kind)
                : FeatureFormTexts.editTitle,
          ),
        ),
        // Save is in the bottom bar (S08-2, L1).
        bottomNavigationBar: ListenableBuilder(
          listenable: _session,
          builder: (context, _) => BottomActionBar(
            label: FeatureFormTexts.save,
            onPressed: _session.canSave ? _save : null,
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
                // "Edit" from a past year: what isn't kept by year (S05-11
                // AC7). "On the property since" still changes the first
                // place's date.
                if (!_isNew && _year != null)
                  _gap(
                    Text(
                      FeatureFormTexts.sameEveryYear,
                      key: const ValueKey('feature-same-every-year'),
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                _gap(
                  DropdownButtonFormField<MapFeatureType>(
                    key: const ValueKey('feature-type'),
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    initialValue: _type,
                    isExpanded: true,
                    itemHeight: 56,
                    decoration: _decoration(FeatureFormTexts.type),
                    items: [
                      for (final type in types)
                        DropdownMenuItem(
                          value: type,
                          child: Row(
                            children: [
                              // Each type as a feature of it with the
                              // form's activity would look (S04-6 AC6, Q173).
                              MapSymbolIcon(
                                symbolChoices.pictureFor(
                                  featureSymbol(type, _activity),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  type.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    validator: (_) => _errors().type,
                    onChanged: _setType,
                  ),
                ),
                _gap(
                  TextFormField(
                    key: _nameKey,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    controller: _name,
                    decoration: _decoration(FeatureFormTexts.name),
                    textCapitalization: TextCapitalization.sentences,
                    validator: (_) => _errors().name,
                    onChanged: (_) => _nameEdited = true,
                  ),
                ),
                _gap(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        // A new key when the type presets the activity, so the
                        // field shows it.
                        key: ValueKey('feature-activity-${_activity?.name}'),
                        initialValue: _activity?.name ?? _none,
                        isExpanded: true,
                        // Each item as tall as its text: labels wrap instead
                        // of being cut off, so "(not in this year's plan)" is
                        // read in full in the field and the menu (D04-2).
                        // Items stay at least 48 dp. Not dense: a dense
                        // field fixes its height to one line of text.
                        itemHeight: null,
                        isDense: false,
                        decoration: _decoration(FeatureFormTexts.activity),
                        items: [
                          for (final activity in activityItems)
                            DropdownMenuItem(
                              value: activity?.name ?? _none,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: activityRow(activity),
                              ),
                            ),
                        ],
                        // The closed field shows the chosen entry's row
                        // without the menu items' padding and 48 dp minimum,
                        // so at any text size a one-line label is as tall as
                        // the Type field's and a wrapped one grows only by
                        // its extra lines (D04-3). The other entries are
                        // empty: the field stacks them all and takes the
                        // tallest one's height (D04-4). The field's key
                        // follows `_activity`, so it is the field's value.
                        // The menu's items keep their padding.
                        selectedItemBuilder: (_) => [
                          for (final activity in activityItems)
                            activity == _activity
                                ? activityRow(activity)
                                : const SizedBox.shrink(),
                        ],
                        onChanged: _setActivity,
                      ),
                      if (activityChoices.offersShowAll && !_showAllActivities)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton(
                            key: const ValueKey('feature-show-all-activities'),
                            onPressed: () =>
                                setState(() => _showAllActivities = true),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              tapTargetSize: MaterialTapTargetSize.padded,
                            ),
                            child: const Text(
                              FeatureFormTexts.showAllActivities,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                _gap(
                  InkWell(
                    key: const ValueKey('feature-used-for'),
                    onTap: _chooseUsedFor,
                    borderRadius: BorderRadius.circular(4),
                    child: InputDecorator(
                      decoration: _decoration(
                        UsedForTexts.title,
                      ).copyWith(suffixIcon: const Icon(Icons.chevron_right)),
                      child: Text(
                        usedFor ?? UsedForTexts.none,
                        // As the fields around it (D04-3).
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                ),
                if (_isBox) _gap(_speciesField()),
                _gap(
                  TextFormField(
                    key: const ValueKey('feature-notes'),
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    controller: _notes,
                    decoration: _decoration(FeatureFormTexts.notes),
                    minLines: 2,
                    maxLines: 6,
                    textCapitalization: TextCapitalization.sentences,
                    validator: (_) => _errors().notes,
                  ),
                ),
                if (widget.geometry case PointGeometry(:final point))
                  _PointLocation(
                    point: point,
                    accuracyMeters: _isNew ? widget.accuracyMeters : null,
                  ),
                if (widget.geometry case final shape?
                    when shape is LineGeometry || shape is AreaGeometry)
                  _ShapeSize(_sizeLabel(shape) ?? ''),
                // When it was put in, after where it is (S05-5 AC4). An
                // edited feature's first place; none to change when it has
                // no place with a shape (only rows another phone left). On
                // a past year's new feature, "When was it there?" (S05-11
                // AC1).
                if (_yearAdd != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: _whenThere(),
                  )
                else if (_isNew || _firstPlace != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: KeyedSubtree(
                      key: const ValueKey('feature-since'),
                      child: _sinceField(),
                    ),
                  ),
                // "Remove" is inside Edit (S09-2, M2): the form closes and
                // the feature's sheet asks its "Remove Feeder 4?" (S05-5).
                if (!_isNew)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        key: const ValueKey('feature-form-remove'),
                        style: destructiveOutlinedStyle(context).merge(
                          OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                        ),
                        onPressed: _removeFromEdit,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text(RemoveTexts.remove),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// "For (species)" (S17-2): optional; a tap opens the species picker, and
  /// the clear button goes back to none, which for a bat house is bats.
  Widget _speciesField() {
    final species = ref.watch(propertySpeciesListProvider(widget.propertyId));
    final text = switch (boxTargetSpecies(_type!, _targetSpecies)) {
      null => FeatureFormTexts.noSpecies,
      final key when species.hasValue => species.requireValue.info(key).name,
      _ => species.hasError ? unknownSpeciesLabel : '',
    };
    return InkWell(
      key: const ValueKey('feature-for-species'),
      onTap: _chooseSpecies,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: _decoration(FeatureFormTexts.forSpecies).copyWith(
          suffixIcon: _targetSpecies == null
              ? const Icon(Icons.chevron_right)
              : IconButton(
                  key: const ValueKey('feature-for-species-clear'),
                  tooltip: FeatureFormTexts.clearSpecies,
                  onPressed: () => setState(() => _targetSpecies = null),
                  icon: const Icon(Icons.clear),
                ),
        ),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }

  /// "On the property since" (S05-5 AC4): optional; a tap picks the date,
  /// the clear button makes it blank again ("from the beginning"). Under
  /// it, "Leave blank if it has always been there." (on today's form only,
  /// [help]) and the advice when the date passes another place's.
  Widget _sinceField({bool help = true}) {
    final advice = _sinceAdvice();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: _sinceKey,
          controller: _sinceText,
          readOnly: true,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          decoration: _decoration(FeatureFormTexts.since).copyWith(
            helperText: help ? FeatureFormTexts.sinceHelp : null,
            helperMaxLines: 3,
            suffixIcon: _since == null
                ? const Icon(Icons.calendar_today_outlined)
                : IconButton(
                    key: const ValueKey('feature-since-clear'),
                    tooltip: FeatureFormTexts.clearSince,
                    onPressed: () => _setSince(null),
                    icon: const Icon(Icons.clear),
                  ),
          ),
          validator: (_) => _sinceProblem(),
          onTap: _pickSince,
        ),
        if (advice != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: AdviceView(
              advice,
              key: const ValueKey('feature-since-advice'),
            ),
          ),
      ],
    );
  }

  /// A past year's "When was it there?" (S05-11 AC1; design 6.1, 6.11):
  /// "On the property since" (Jan 1 of the year, which can be cleared),
  /// "Still there today" (on), and with it off "Taken down on" (Jan 1 of
  /// the next year). Under them, the box's sentence without the name, and
  /// the advice when the dates keep the feature off the year shown. Both
  /// wait for valid dates: the fields' errors say what is wrong first.
  Widget _whenThere() {
    final add = _yearAdd!;
    final theme = Theme.of(context);
    final problems = _whenThereProblems();
    final valid = problems.since == null && problems.takenDown == null;
    final today = _today();
    final takenDown = _takenDownSaved;
    final advice = valid
        ? addOffYearAdvice(
            year: add.year,
            since: _since,
            takenDown: takenDown,
            today: today,
          )
        : null;
    return Column(
      key: const ValueKey('feature-when-there'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            FeatureFormTexts.whenThere,
            style: theme.textTheme.titleSmall,
          ),
        ),
        const SizedBox(height: 12),
        KeyedSubtree(
          key: const ValueKey('feature-since'),
          child: _sinceField(help: false),
        ),
        SwitchListTile(
          key: const ValueKey('feature-still-there'),
          contentPadding: EdgeInsets.zero,
          title: const Text(FeatureFormTexts.stillThere),
          value: _stillThere,
          onChanged: _setStillThere,
        ),
        if (!_stillThere)
          TextFormField(
            key: _takenDownKey,
            controller: _takenDownText,
            readOnly: true,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: _decoration(
              FeatureFormTexts.takenDown,
            ).copyWith(suffixIcon: const Icon(Icons.calendar_today_outlined)),
            validator: (_) => _takenDownProblem(),
            onTap: _pickTakenDown,
          ),
        if (valid) ...[
          const SizedBox(height: 12),
          Text(
            yearAddLine(
              'It',
              addedDates(since: _since, takenDown: takenDown, today: today),
            ),
            key: const ValueKey('feature-when-there-line'),
            style: theme.textTheme.bodyMedium,
          ),
        ],
        if (advice != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: AdviceView(
              advice,
              key: const ValueKey('feature-when-there-advice'),
            ),
          ),
      ],
    );
  }

  static InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    border: const OutlineInputBorder(),
    errorMaxLines: 3,
  );

  static Widget _gap(Widget child) =>
      Padding(padding: const EdgeInsets.only(bottom: 16), child: child);
}

/// A past year's "Add to the 2023 map?" (S05-11 AC3, AC9; design 6.1): the
/// [line] that names the dates the new feature will hold and the maps
/// (`yearAddLine`), the [advice] when they keep it off the year shown,
/// "Cancel" and "Add", each at least 48 dp. True for "Add".
class FeatureYearAddDialog extends StatelessWidget {
  const FeatureYearAddDialog({
    super.key,
    required this.year,
    required this.line,
    this.advice,
  });

  final int year;
  final String line;
  final Advice? advice;

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(
      minimumSize: const Size(64, changeBoxButtonHeight),
    );
    final advice = this.advice;
    return AlertDialog(
      key: const ValueKey('feature-year-add-box'),
      scrollable: true,
      title: Text(FeatureFormTexts.yearAddTitle(year)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(line, key: const ValueKey('feature-year-add-line')),
          if (advice != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: AdviceView(advice),
            ),
        ],
      ),
      actions: [
        TextButton(
          style: style,
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(FeatureFormTexts.cancel),
        ),
        TextButton(
          key: const ValueKey('feature-year-add'),
          style: style,
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(FeatureFormTexts.add),
        ),
      ],
    );
  }
}

/// A point's coordinates and, for a GPS point, its accuracy and the
/// warning beyond 100 ft (AC2, AC5).
class _PointLocation extends StatelessWidget {
  const _PointLocation({required this.point, required this.accuracyMeters});

  final GeoPoint point;
  final double? accuracyMeters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Neither for an accuracy too large to show (S04-37 AC4).
    final accuracy = accuracyLabel(accuracyMeters);
    final warning = roughPositionWarning(accuracyMeters);
    return Column(
      key: const ValueKey('feature-location'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(FeatureFormTexts.location, style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(
          formatCoordinates(point),
          key: const ValueKey('feature-coordinates'),
          style: theme.textTheme.bodyLarge,
        ),
        if (accuracy != null)
          Text(
            accuracy,
            key: const ValueKey('feature-accuracy'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        if (warning != null) FieldWarning(warning),
      ],
    );
  }
}

/// A line's length or an area's acreage (S03-11 AC2), e.g. "12.4 acres".
class _ShapeSize extends StatelessWidget {
  const _ShapeSize(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      key: const ValueKey('feature-size'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(FeatureFormTexts.size, style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(
          text,
          key: const ValueKey('feature-measure'),
          style: theme.textTheme.bodyLarge,
        ),
      ],
    );
  }
}
