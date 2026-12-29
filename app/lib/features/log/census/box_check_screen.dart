import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_routes.dart';
import '../../../core/app/app_theme.dart';
import '../../../core/app/census_providers.dart';
import '../../../core/app/today.dart';
import '../../../core/app/year_providers.dart';
import '../../../core/data/entry_location.dart';
import '../../../core/data/providers.dart';
import '../../../core/data/repositories/log_entry_repository.dart';
import '../../../core/data/repositories/map_feature_repository.dart';
import '../../../core/domain/activity.dart';
import '../../../core/domain/census/census_amount.dart';
import '../../../core/domain/census/census_kinds.dart';
import '../../../core/domain/census/census_texts.dart';
import '../../../core/domain/census/nest_box_check.dart';
import '../../../core/domain/census/nest_box_rules.dart';
import '../../../core/domain/census/nest_box_texts.dart';
import '../../../core/domain/map/logged_site.dart';
import '../../../core/domain/map/map_feature.dart';
import '../../../core/domain/map/picked_places.dart';
import '../../../core/domain/map/practice_places.dart';
import '../../../core/domain/practice_unit.dart';
import '../../../core/map/add_place_button.dart';
import '../../../core/widgets/entry_texts.dart';
import '../entry_providers.dart';
import '../entry_screen.dart' show EntryGone;
import 'box_card.dart';
import 'form_place.dart';
import 'property_boxes.dart';

/// A nest box check, box by box (S17-6; nest box design 1.3 and 5.5): one
/// card a box, each saved as it is left with "Save and next", from the
/// first box not checked. After the last one, the round's Entry screen.
class BoxCheckScreen extends ConsumerStatefulWidget {
  /// The saved round [entryId], opening on [boxId] when given.
  const BoxCheckScreen({super.key, required String this.entryId, this.boxId})
    : propertyId = null;

  /// "Check this box" on the map: today's round on [propertyId], opening on
  /// [boxId]. With none today, a new one, which is saved with its first box:
  /// leaving before that leaves nothing behind.
  const BoxCheckScreen.today({
    super.key,
    required String this.propertyId,
    required String this.boxId,
  }) : entryId = null;

  final String? entryId;
  final String? propertyId;
  final String? boxId;

  @override
  ConsumerState<BoxCheckScreen> createState() => _BoxCheckScreenState();
}

class _BoxCheckScreenState extends ConsumerState<BoxCheckScreen> {
  /// The round's entry; null for a new round until its first box is saved.
  late String? _entryId = widget.entryId;

  /// Whether today's round was looked for: only then is it known that a new
  /// one starts.
  late var _known = widget.entryId != null;

  /// Whether `initState` is over, so the state may rebuild.
  var _started = false;

  /// Where the phone is, for a new round (LOG-14); null for a saved one.
  Future<LoggedFix?>? _position;

  /// The boxes gone through, in order, as the screen opened with them, so a
  /// box checked doesn't move the others; empty until they are read.
  List<NestBox> _boxes = const [];
  late DateTime _date;
  var _index = 0;

  /// How many boxes were opened: each opening is a card of its own.
  var _visit = 0;

  /// What was saved here, until the database's own answer comes.
  final _saved = <String, BoxCheck>{};

  @override
  void initState() {
    super.initState();
    final propertyId = widget.propertyId;
    if (propertyId == null) return;
    final today = ref.read(todayProvider);
    ref.listenManual(roundOfDayProvider((propertyId: propertyId, day: today)), (
      _,
      round,
    ) {
      if (_known || round.isLoading) return;
      void known() {
        _known = true;
        _entryId = round.value?.id;
        if (_entryId == null) {
          _position = ref.read(entryLocationProvider).request();
        }
      }

      _started ? setState(known) : known();
    }, fireImmediately: true);
    _started = true;
  }

  /// Fixes the boxes to go through and where to start.
  void _begin(PropertyBoxes read, DateTime date, List<String> featureIds) {
    final start = widget.boxId;
    final toCheck = read
        .roundOf(entryId: _entryId, date: date, featureIds: featureIds)
        .toCheck;
    final opensOn = start == null ? null : read.box(start);
    final boxes = [
      ...toCheck,
      if (opensOn != null && toCheck.every((box) => box.id != start)) opensOn,
    ]..sort(compareBoxes);
    if (boxes.isEmpty) return;
    final checked = read.checksOf(_entryId).keys.toSet();
    final first = start != null
        ? boxes.indexWhere((box) => box.id == start)
        : boxes.indexWhere((box) => !checked.contains(box.id));
    _boxes = boxes;
    _date = date;
    _index = first < 0 ? 0 : first;
  }

  /// The round's checks by box, with those just saved here.
  Map<String, BoxCheck> _checks(PropertyBoxes read) {
    final checks = read.checksOf(_entryId);
    for (final MapEntry(key: id, value: own) in _saved.entries) {
      final stored = checks[id];
      if (stored == null || _lastWrite(own).isAfter(_lastWrite(stored))) {
        checks[id] = own;
      }
    }
    return checks;
  }

  static DateTime _lastWrite(BoxCheck check) =>
      check.updatedAt ?? check.createdAt;

  /// The next box not checked, after the one shown; null when none is left.
  int? _next(Map<String, BoxCheck> checks) {
    for (var i = _index + 1; i < _boxes.length; i++) {
      if (!checks.containsKey(_boxes[i].id)) return i;
    }
    return null;
  }

  void _show(int index) => setState(() {
    _index = index;
    _visit++;
  });

  /// On to the next box, or, with none left, to the round's Entry screen. A
  /// new round with no box saved is no entry: back to where it was opened.
  void _goOn(int? next) {
    if (next != null) return _show(next);
    final router = GoRouter.of(context);
    if (_entryId case final entryId?) {
      leaveForEntry(
        router,
        entryId,
        messenger: ScaffoldMessenger.of(context),
        entries: ref.read(entryServiceProvider),
      );
    } else if (router.canPop()) {
      router.pop();
    } else {
      router.go(AppRoutes.home);
    }
  }

  /// Saves what was found in [box]; a new round's entry with its first.
  Future<void> _save(NestBox box, BoxFinding now, BoxFinding? opened) {
    final entryId = _entryId;
    final Future<BoxCheck> check;
    if (entryId != null) {
      check = ref
          .read(nestBoxCheckRepositoryProvider)
          .save(entryId, box.id, now, opened: opened);
    } else {
      final census = ref.read(censusServiceProvider);
      final round = _newRound(widget.propertyId!);
      check = (_position ?? Future<LoggedFix?>.value())
          .timeout(savePositionWait, onTimeout: () => null)
          .then(
            (fix) => census.startRound(round, box.id, now, loggedPosition: fix),
          );
    }
    return check.then((check) {
      _entryId = check.entryId;
      _saved[box.id] = check;
    });
  }

  /// A new round's entry (sprint 17's change 6): under this year's "Nest box
  /// checks", else unplanned work called that.
  EntryFields _newRound(String propertyId) {
    final plans = ref.read(propertyPlansProvider(propertyId)).value;
    final practice = plans
        ?.forYear(_date.year, _date)
        ?.practices
        .where((p) => p.catalogKey == CensusPracticeKeys.nestBoxChecks)
        .firstOrNull;
    final unit = practice == null ? PracticeUnit.each : practice.unit;
    final amount = proposedCensusAmount(
      kind: CensusKind.nestBoxCheck,
      unit: unit,
    );
    return EntryFields(
      propertyId: propertyId,
      practiceKey: practice?.practiceKey,
      activity: Activity.census,
      startDate: _date,
      amount: amount,
      unit: unit,
      description: practice == null
          ? censusUnplannedDescription(CensusKind.nestBoxCheck)
          : null,
    );
  }

  /// A box added from here is the one to check.
  void _added(MapFeatureInfo place, DateTime date) => setState(() {
    _boxes = [NestBox(id: place.id, name: place.name, type: place.type)];
    _date = date;
    _index = 0;
  });

  @override
  Widget build(BuildContext context) {
    if (!_known) return const _Page(child: _loading);
    final entryId = _entryId;
    final entry = entryId == null ? null : ref.watch(entryProvider(entryId));
    if (entry != null && entry.hasValue && entry.value == null) {
      return const _Page(child: EntryGone());
    }
    final propertyId = widget.propertyId ?? entry?.value?.propertyId;
    final linked = entryId == null
        ? null
        : ref.watch(entryLinkedFeaturesProvider(entryId));
    if ((entry?.hasError ?? false) || (linked?.hasError ?? false)) {
      return const _Page(child: _failed);
    }
    if (propertyId == null) return const _Page(child: _loading);
    // Read for a new round's practice; without a plan it is unplanned work.
    final plans = ref.watch(propertyPlansProvider(propertyId));
    final boxes = ref.watch(propertyBoxesProvider(propertyId));
    if (boxes.hasError) return const _Page(child: _failed);
    final read = boxes.value;
    if (read == null) return const _Page(child: _loading);
    if (_boxes.isEmpty) {
      final DateTime date;
      if (entry == null) {
        if (!plans.hasValue && !plans.hasError) {
          return const _Page(child: _loading);
        }
        date = ref.read(todayProvider);
      } else {
        final row = entry.value;
        if (row == null || !linked!.hasValue) {
          return const _Page(child: _loading);
        }
        date = row.startDate;
      }
      _begin(read, date, [
        for (final place in linked?.value ?? const <StoredMapFeature>[])
          place.id,
      ]);
      if (_boxes.isEmpty) {
        return _Page(
          child: _NoBoxes(
            propertyId: propertyId,
            onAdded: (place) => _added(place, date),
          ),
        );
      }
    }
    final checks = _checks(read);
    final box = _boxes[_index];
    final next = _next(checks);
    return BoxCard(
      key: ValueKey('box-card-${box.id}-$_visit'),
      propertyId: propertyId,
      box: box,
      position: BoxCheckTexts.position(_index, _boxes.length),
      date: _date,
      entryId: _entryId,
      checks: read.checks,
      species: read.species,
      opened: checks[box.id]?.finding,
      isLast: next == null,
      onSave: (now, opened) => _save(box, now, opened),
      onNext: () => _goOn(next),
      onPrevious: _index == 0 ? null : () => _show(_index - 1),
    );
  }
}

const _loading = Center(child: CircularProgressIndicator());
const _failed = Center(child: Text(EntryTexts.loadFailed));

/// The screen while it has no box to show.
class _Page extends StatelessWidget {
  const _Page({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: GoRouter.of(context).canPop()
          ? null
          : BackButton(onPressed: () => context.go(AppRoutes.home)),
      title: const Text(nestBoxCheckLabel),
    ),
    body: SafeArea(top: false, child: child),
  );
}

/// No box on the map that day, with the way to add one, as the places field
/// has it.
class _NoBoxes extends StatelessWidget {
  const _NoBoxes({required this.propertyId, required this.onAdded});

  final String propertyId;
  final ValueChanged<MapFeatureInfo> onAdded;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AppSpace.screenEdge),
    children: [
      Text(BoxCheckTexts.noBoxes, style: Theme.of(context).bodyText),
      const SizedBox(height: AppSpace.s),
      AddPlaceButton(
        propertyId: propertyId,
        words: PlaceWords(PracticePlaces(types: boxTypes), unit: null),
        onAdded: onAdded,
      ),
    ],
  );
}
